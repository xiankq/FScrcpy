//! 精确子进程和专用启动回执；不解析 ADB 命令或身份目录。
use std::{collections::HashMap, io, pin::Pin};
use tokio::io::{AsyncRead, AsyncWrite};
#[cfg(unix)]
#[path = "server_process/unix.rs"]
mod platform;
#[cfg(windows)]
#[path = "server_process/windows.rs"]
mod platform;
#[cfg(not(any(unix, windows)))]
compile_error!("当前宿主没有官方 ADB 子进程实现");
pub(super) use platform::Process;
pub(super) type Reader = Pin<Box<dyn AsyncRead + Send>>;
pub(super) type Writer = Pin<Box<dyn AsyncWrite + Send>>;
pub(super) struct Spawned {
    pub process: Process,
    pub input: Writer,
    pub output: Reader,
    pub error: Reader,
    pub ack: Option<Reader>,
}
pub(super) async fn spawn(
    executable: &str,
    arguments: &[String],
    environment: &HashMap<String, String>,
    ack: bool,
) -> io::Result<Spawned> {
    platform::spawn(executable, arguments, environment, ack).await
}
#[cfg(test)]
mod tests {
    use super::*;
    use std::io::BufRead;
    use std::time::{Duration, Instant};
    const ROLE: &str = "INTEROP_ADB_LIFETIME_TEST_ROLE";
    const TEST: &str = "target_dies_with_force_killed_host";

    /// 宿主被强杀（Unix SIGKILL、Windows TerminateProcess）后，它启动的目标必须随之退出。
    /// 测试二进制自身充当宿主和目标，按环境变量区分角色。
    #[test]
    fn target_dies_with_force_killed_host() {
        match std::env::var(ROLE).as_deref() {
            Ok("host") => return host(),
            Ok("target") => return std::thread::sleep(Duration::from_secs(600)),
            _ => {}
        }
        let mut host = std::process::Command::new(std::env::current_exe().expect("测试二进制"))
            .args([
                test_name().as_str(),
                "--exact",
                "--nocapture",
                "--test-threads=1",
            ])
            .env(ROLE, "host")
            .stdout(std::process::Stdio::piped())
            .spawn()
            .expect("启动宿主");
        let mut lines = std::io::BufReader::new(host.stdout.take().expect("宿主输出")).lines();
        let pid = loop {
            let line = lines.next().expect("宿主未报告目标").expect("读取宿主输出");
            // libtest 先输出不换行的 "test <名称> ... "，标记可能出现在行中。
            if let Some((_, pid)) = line.split_once("target-pid=") {
                break pid.trim().parse::<u32>().expect("目标 PID");
            }
        };
        assert!(alive(pid), "目标未运行");
        host.kill().expect("强杀宿主");
        host.wait().expect("回收宿主");
        let deadline = Instant::now() + Duration::from_secs(10);
        while alive(pid) {
            if Instant::now() > deadline {
                #[cfg(unix)]
                unsafe {
                    libc::kill(pid as i32, libc::SIGKILL);
                }
                panic!("宿主被强杀后目标 {pid} 仍在运行");
            }
            std::thread::sleep(Duration::from_millis(50));
        }
    }
    /// 经监督器启动时，目标的真实退出码原样回到宿主。
    #[cfg(unix)]
    #[tokio::test]
    async fn target_exit_code_reaches_host() {
        let arguments = ["-c".to_owned(), "exit 3".to_owned()];
        let mut spawned = spawn("/bin/sh", &arguments, &HashMap::new(), false)
            .await
            .expect("启动目标");
        assert_eq!(spawned.process.wait().await.expect("等待目标"), Some(3));
    }
    fn test_name() -> String {
        let path = module_path!();
        let path = &path[path.find("::").expect("crate 前缀") + 2..];
        format!("{path}::{TEST}")
    }
    fn host() {
        let runtime = tokio::runtime::Runtime::new().expect("运行时");
        runtime.block_on(async {
            let executable = std::env::current_exe().expect("测试二进制");
            let arguments = [test_name(), "--exact".into(), "--nocapture".into()];
            let environment = HashMap::from([(ROLE.to_owned(), "target".to_owned())]);
            let spawned = spawn(
                executable.to_str().expect("UTF-8 路径"),
                &arguments,
                &environment,
                false,
            )
            .await
            .expect("启动目标");
            let pid = spawned.process.id().expect("目标 PID");
            println!("target-pid={pid}");
            std::future::pending::<()>().await;
        });
    }
    #[cfg(unix)]
    fn alive(pid: u32) -> bool {
        // 僵尸进程已不再运行；孤儿由 init/launchd 回收前也可能短暂处于此态。
        let output = std::process::Command::new("ps")
            .args(["-o", "stat=", "-p", &pid.to_string()])
            .output()
            .expect("运行 ps");
        let state = String::from_utf8_lossy(&output.stdout);
        let state = state.trim();
        !state.is_empty() && !state.starts_with('Z')
    }
    #[cfg(windows)]
    fn alive(pid: u32) -> bool {
        use windows_sys::Win32::{Foundation::*, System::Threading::*};
        unsafe {
            let handle = OpenProcess(PROCESS_SYNCHRONIZE, 0, pid);
            if handle.is_null() {
                return false;
            }
            let running = WaitForSingleObject(handle, 0) == WAIT_TIMEOUT;
            CloseHandle(handle);
            running
        }
    }
}
