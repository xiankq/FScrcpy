//! 固定父目录后的身份核对与 `MoveFileExW` 改名。
use std::{
    ffi::OsString,
    fs::{File, Metadata, OpenOptions},
    io,
    os::windows::{
        ffi::OsStrExt,
        fs::{MetadataExt, OpenOptionsExt},
        io::AsRawHandle,
    },
    path::{Component, Path, PathBuf, Prefix},
};
use windows_sys::Win32::{
    Foundation::{ERROR_CALL_NOT_IMPLEMENTED, ERROR_INVALID_FUNCTION, ERROR_NOT_SUPPORTED},
    Storage::FileSystem::{
        BY_HANDLE_FILE_INFORMATION, FILE_FLAG_BACKUP_SEMANTICS, FILE_FLAG_OPEN_REPARSE_POINT,
        FILE_SHARE_READ, FILE_SHARE_WRITE, GetFileInformationByHandle, MOVEFILE_REPLACE_EXISTING,
        MOVEFILE_WRITE_THROUGH, MoveFileExW,
    },
};

pub(super) fn is_unsupported(error: &io::Error) -> bool {
    matches!(
        error.raw_os_error().map(|code| code as u32),
        Some(ERROR_INVALID_FUNCTION | ERROR_NOT_SUPPORTED | ERROR_CALL_NOT_IMPLEMENTED)
    )
}

pub(super) struct Snapshot {
    metadata: Metadata,
    volume: u32,
    index: (u32, u32),
}
impl Snapshot {
    pub(super) fn of(file: &File) -> io::Result<Self> {
        // std 的卷序列号和文件索引接口尚未稳定，身份直接取自系统调用。
        let mut information = BY_HANDLE_FILE_INFORMATION::default();
        if unsafe { GetFileInformationByHandle(file.as_raw_handle(), &mut information) } == 0 {
            return Err(io::Error::last_os_error());
        }
        Ok(Self {
            metadata: file.metadata()?,
            volume: information.dwVolumeSerialNumber,
            index: (information.nFileIndexHigh, information.nFileIndexLow),
        })
    }
    /// 同一时刻读取的两份快照是否指向同一个普通文件。
    pub(super) fn same(&self, other: &Self) -> bool {
        let (a, b) = (&self.metadata, &other.metadata);
        a.is_file()
            && b.is_file()
            && self.volume == other.volume
            && self.index == other.index
            && a.len() == b.len()
            && a.last_write_time() == b.last_write_time()
    }
    /// 同一句柄在提交前后的快照是否一致。
    ///
    /// 只比较长度：写句柄关闭前系统可推迟更新最后写入时间，FAT 改名还可能改变文件索引；
    /// 比较这两项会把已成功的提交误报为结果未知。
    pub(super) fn unchanged(&self, later: &Self) -> bool {
        self.metadata.len() == later.metadata.len()
    }
}

pub(super) struct Place {
    /// 不共享删除权限；持有期间父目录不能被改名或替换，按路径改名不会落到其他目录。
    _directory: File,
    path: PathBuf,
}
impl Place {
    pub(super) fn open(path: &Path) -> io::Result<Self> {
        let parent = path
            .parent()
            .filter(|_| path.file_name().is_some())
            .ok_or_else(|| io::Error::from(io::ErrorKind::InvalidInput))?;
        let directory = OpenOptions::new()
            .read(true)
            .custom_flags(FILE_FLAG_BACKUP_SEMANTICS | FILE_FLAG_OPEN_REPARSE_POINT)
            .share_mode(FILE_SHARE_READ | FILE_SHARE_WRITE)
            .open(parent)?;
        // 打开的是链接本身，符号链接和目录联接在这里不算目录；云盘占位目录仍可使用。
        if !directory.metadata()?.is_dir() {
            return Err(io::ErrorKind::NotADirectory.into());
        }
        Ok(Self {
            _directory: directory,
            path: path.to_owned(),
        })
    }

    pub(super) fn open_file(&self) -> io::Result<File> {
        OpenOptions::new()
            .read(true)
            .custom_flags(FILE_FLAG_OPEN_REPARSE_POINT)
            .open(&self.path)
    }

    /// 不带 `MOVEFILE_COPY_ALLOWED`：跨卷时直接失败，不退化为可能只写出一半的复制。
    pub(super) fn rename_to(&self, target: &Self, replace: bool) -> io::Result<()> {
        let source = wide(&self.path)?;
        let destination = wide(&target.path)?;
        let flags = MOVEFILE_WRITE_THROUGH
            | if replace {
                MOVEFILE_REPLACE_EXISTING
            } else {
                0
            };
        if unsafe { MoveFileExW(source.as_ptr(), destination.as_ptr(), flags) } == 0 {
            Err(io::Error::last_os_error())
        } else {
            Ok(())
        }
    }

    /// `MOVEFILE_WRITE_THROUGH` 在改名落盘后才返回，目录无需另行同步。
    pub(super) fn sync(&self) -> io::Result<()> {
        Ok(())
    }
}

/// std 打开文件时会替长路径补 `\\?\`，直接调用系统接口则不会；
/// 缺少前缀时，超过 `MAX_PATH` 的文件可以下载完成却无法提交。
fn wide(path: &Path) -> io::Result<Vec<u16>> {
    let path = std::path::absolute(path)?;
    let (prefix, skipped) = match path.components().next() {
        Some(Component::Prefix(prefix)) => match prefix.kind() {
            Prefix::Disk(_) => (r"\\?\", 0),
            Prefix::UNC(..) => (r"\\?\UNC\", 2),
            _ => ("", 0),
        },
        _ => ("", 0),
    };
    Ok(OsString::from(prefix)
        .encode_wide()
        .chain(path.as_os_str().encode_wide().skip(skipped))
        .chain([0])
        .collect())
}

#[cfg(test)]
mod tests {
    use super::super::{publish_file, publish_file_replace, tests::part};
    use std::{fs, os::windows::fs::OpenOptionsExt};
    use windows_sys::Win32::Storage::FileSystem::FILE_SHARE_READ;

    #[test]
    fn path_longer_than_max_path_publishes() {
        let directory = tempfile::tempdir().unwrap();
        let parent = directory.path().join("a".repeat(200)).join("b".repeat(200));
        fs::create_dir_all(&parent).unwrap();
        let from = parent.join(".part");
        let target = parent.join("file");
        let source = part(&from, b"received");

        publish_file(&source, &from, &target).unwrap();

        assert_eq!(fs::read(&target).unwrap(), b"received");
        assert!(!from.exists());
    }

    #[test]
    fn target_held_open_by_another_program_is_kept_when_replacing() {
        let directory = tempfile::tempdir().unwrap();
        let from = directory.path().join(".part");
        let target = directory.path().join("file");
        fs::write(&target, b"existing").unwrap();
        let source = part(&from, b"received");
        let _held = fs::OpenOptions::new()
            .read(true)
            .share_mode(FILE_SHARE_READ)
            .open(&target)
            .unwrap();

        let error = publish_file_replace(&source, &from, &target).unwrap_err();

        assert_eq!(error.code, "atomic_save_failed");
        assert_eq!(fs::read(&target).unwrap(), b"existing");
        assert_eq!(fs::read(&from).unwrap(), b"received");
    }
}
