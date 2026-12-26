//! 相对已打开目录的身份核对与改名；父路径改名或替换不能将发布重定向到其他目录。
use std::{
    ffi::{CStr, CString},
    fs::{File, Metadata, OpenOptions},
    io,
    os::{
        fd::{AsRawFd, FromRawFd, RawFd},
        unix::{
            ffi::OsStrExt,
            fs::{MetadataExt, OpenOptionsExt},
        },
    },
    path::Path,
};

fn rename_noreplace(
    source_parent: RawFd,
    source: &CStr,
    target_parent: RawFd,
    target: &CStr,
) -> io::Result<()> {
    #[cfg(any(target_os = "linux", target_os = "android"))]
    // Bionic 的 renameat2 符号要求 API 30；旧 Android 可用 syscall，libc 提供各架构调用号。
    let result = unsafe {
        libc::syscall(
            libc::SYS_renameat2,
            source_parent,
            source.as_ptr(),
            target_parent,
            target.as_ptr(),
            libc::RENAME_NOREPLACE as libc::c_uint,
        )
    };
    #[cfg(any(target_os = "macos", target_os = "ios"))]
    let result = unsafe {
        libc::renameatx_np(
            source_parent,
            source.as_ptr(),
            target_parent,
            target.as_ptr(),
            libc::RENAME_EXCL,
        )
    };
    if result < 0 {
        Err(io::Error::last_os_error())
    } else {
        Ok(())
    }
}

pub(super) fn is_unsupported(error: &io::Error) -> bool {
    matches!(error.raw_os_error(), Some(libc::ENOSYS | libc::EOPNOTSUPP))
}

pub(super) struct Snapshot(Metadata);
impl Snapshot {
    pub(super) fn of(file: &File) -> io::Result<Self> {
        file.metadata().map(Self)
    }
    /// 同一时刻读取的两份快照是否指向同一个普通文件。
    pub(super) fn same(&self, other: &Self) -> bool {
        let (a, b) = (&self.0, &other.0);
        a.is_file()
            && b.is_file()
            && a.dev() == b.dev()
            && a.ino() == b.ino()
            && a.len() == b.len()
            && a.mtime() == b.mtime()
            && a.mtime_nsec() == b.mtime_nsec()
    }
    /// 同一描述符在提交前后的快照是否一致。
    pub(super) fn unchanged(&self, later: &Self) -> bool {
        self.same(later)
    }
}

pub(super) struct Place {
    directory: File,
    name: CString,
}
impl Place {
    pub(super) fn open(path: &Path) -> io::Result<Self> {
        let parent = path
            .parent()
            .filter(|p| !p.as_os_str().is_empty())
            .unwrap_or(Path::new("."));
        let directory = OpenOptions::new()
            .read(true)
            .custom_flags(libc::O_DIRECTORY | libc::O_NOFOLLOW | libc::O_CLOEXEC)
            .open(parent)?;
        let name = path
            .file_name()
            .ok_or_else(|| io::Error::from(io::ErrorKind::InvalidInput))?;
        let name = CString::new(name.as_bytes()).map_err(|_| io::ErrorKind::InvalidInput)?;
        Ok(Self { directory, name })
    }

    pub(super) fn open_file(&self) -> io::Result<File> {
        let raw = unsafe {
            libc::openat(
                self.directory.as_raw_fd(),
                self.name.as_ptr(),
                libc::O_RDONLY | libc::O_NOFOLLOW | libc::O_CLOEXEC | libc::O_NONBLOCK,
            )
        };
        if raw < 0 {
            Err(io::Error::last_os_error())
        } else {
            Ok(unsafe { File::from_raw_fd(raw) })
        }
    }

    pub(super) fn rename_to(&self, target: &Self, replace: bool) -> io::Result<()> {
        if !replace {
            return rename_noreplace(
                self.directory.as_raw_fd(),
                &self.name,
                target.directory.as_raw_fd(),
                &target.name,
            );
        }
        let result = unsafe {
            libc::renameat(
                self.directory.as_raw_fd(),
                self.name.as_ptr(),
                target.directory.as_raw_fd(),
                target.name.as_ptr(),
            )
        };
        if result < 0 {
            Err(io::Error::last_os_error())
        } else {
            Ok(())
        }
    }

    pub(super) fn sync(&self) -> io::Result<()> {
        self.directory.sync_all()
    }
}
