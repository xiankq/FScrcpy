//! 无需硬链接权限的本地禁止覆盖发布。
use crate::file_system::{FileError, FileResult};
use std::{fs::File, io, path::Path};

#[cfg(unix)]
#[path = "file_publication/unix.rs"]
mod platform;
#[cfg(windows)]
#[path = "file_publication/windows.rs"]
mod platform;
use platform::{Place, Snapshot};

/// 发布前调用方保留已完成并同步的临时文件。
pub(crate) fn publish_file(source: &File, from: &Path, to: &Path) -> FileResult<()> {
    publish_file_mode(source, from, to, false)
}

pub(crate) fn publish_file_replace(source: &File, from: &Path, to: &Path) -> FileResult<()> {
    publish_file_mode(source, from, to, true)
}

fn publish_file_mode(source: &File, from: &Path, to: &Path, replace: bool) -> FileResult<()> {
    let from = Place::open(from)?;
    let to = Place::open(to)?;
    let before = Snapshot::of(source)?;
    if !before.same(&Snapshot::of(&from.open_file()?)?) {
        return Err(FileError::new(
            "source_changed",
            "暂存文件在提交前变化，未发布替换内容。",
        ));
    }
    from.rename_to(&to, replace).map_err(|error| {
        if error.kind() == io::ErrorKind::AlreadyExists {
            FileError::new(
                "conflict",
                "保存时出现同名目标，原文件未被覆盖；临时文件保留。",
            )
        } else if platform::is_unsupported(&error) {
            FileError::new(
                "atomic_save_unavailable",
                "保存位置不支持原子防覆盖提交；临时文件保留。",
            )
        } else {
            FileError::new("atomic_save_failed", error.to_string())
        }
    })?;
    // rename 后失败意味着目标可能已发布；禁止重试、删除目标或降格为普通发布前错误。
    let verify = || -> io::Result<bool> {
        let current = Snapshot::of(source)?;
        if !current.same(&Snapshot::of(&to.open_file()?)?) || !before.unchanged(&current) {
            return Ok(false);
        }
        to.sync()?;
        from.sync()?;
        Ok(true)
    };
    match verify() {
        Ok(true) => Ok(()),
        _ => Err(FileError::new(
            "result_unknown",
            "提交后暂存身份或目录同步无法确认，请核对目标；不会自动重试。",
        )),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::{fs, io::Write};

    /// 与下载端一致：独占创建，并在提交期间保持写句柄打开。
    pub(super) fn part(path: &Path, bytes: &[u8]) -> File {
        let mut file = File::create_new(path).unwrap();
        file.write_all(bytes).unwrap();
        file.sync_all().unwrap();
        file
    }

    #[test]
    fn verified_part_publishes_without_replacing_an_existing_file() {
        let directory = tempfile::tempdir().unwrap();
        let from = directory.path().join(".part");
        let target = directory.path().join("file");
        fs::write(&target, b"existing").unwrap();
        let source = part(&from, b"received");

        let error = publish_file(&source, &from, &target).unwrap_err();
        assert_eq!(error.code, "conflict");
        assert_eq!(fs::read(&target).unwrap(), b"existing");
        assert_eq!(fs::read(&from).unwrap(), b"received");

        fs::remove_file(&target).unwrap();
        publish_file(&source, &from, &target).unwrap();
        assert_eq!(fs::read(&target).unwrap(), b"received");
        let published = Snapshot::of(&File::open(&target).unwrap()).unwrap();
        assert!(Snapshot::of(&source).unwrap().same(&published));
        assert!(!from.exists());
    }

    #[test]
    fn replacing_overwrites_a_file_but_never_a_directory() {
        let directory = tempfile::tempdir().unwrap();
        let from = directory.path().join(".part");
        let folder = directory.path().join("folder");
        let target = directory.path().join("file");
        fs::create_dir(&folder).unwrap();
        fs::write(&target, b"existing").unwrap();
        let source = part(&from, b"received");

        let error = publish_file_replace(&source, &from, &folder).unwrap_err();
        assert_eq!(error.code, "atomic_save_failed");
        assert!(folder.is_dir());
        assert_eq!(fs::read(&from).unwrap(), b"received");

        publish_file_replace(&source, &from, &target).unwrap();
        assert_eq!(fs::read(&target).unwrap(), b"received");
        assert!(!from.exists());
    }

    #[test]
    fn part_swapped_before_commit_is_not_published() {
        let directory = tempfile::tempdir().unwrap();
        let from = directory.path().join(".part");
        let target = directory.path().join("file");
        let source = part(&from, b"received");
        fs::rename(&from, directory.path().join("moved")).unwrap();
        fs::write(&from, b"replaced").unwrap();

        let error = publish_file(&source, &from, &target).unwrap_err();

        assert_eq!(error.code, "source_changed");
        assert!(!target.exists());
        assert_eq!(fs::read(&from).unwrap(), b"replaced");
    }
}
