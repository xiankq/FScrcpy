import 'dart:io';

import 'package:path/path.dart' as p;

import 'app_update_target.dart';

/// 主进程退出后才可替换正在使用的 DLL。脚本固定，所有路径都作为数据传递。
Future<Process> startDesktopUpdateWorker({
  required Directory stage,
  required AppUpdateTarget target,
  required int processId,
}) async {
  final windows =
      target.format == AppUpdateFormat.setup ||
      target.format == AppUpdateFormat.portable;
  final program = windows
      ? p.join(
          Platform.environment['SystemRoot']!,
          'System32',
          'WindowsPowerShell',
          'v1.0',
          'powershell.exe',
        )
      : '/bin/sh';
  final worker = await Process.start(
    program,
    windows
        ? ['-NoLogo', '-NoProfile', '-NonInteractive', '-Command', _windows]
        : ['-c', _posix],
    workingDirectory: stage.parent.path,
    environment: {
      'UPDATE_PARENT': '$processId',
      'UPDATE_STAGE': stage.path,
      'UPDATE_TARGET': target.path,
      'UPDATE_FORMAT': target.format.name,
    },
    mode: ProcessStartMode.detachedWithStdio,
  );
  await worker.stdin.close();
  return worker;
}

// 先备份再改名。失败时只还原本轮已移动的文件，未成功还原的备份留在原地。
const _posix = r'''
set -u
original_path=$PATH
PATH=/usr/bin:/bin
work=$UPDATE_STAGE
target=$UPDATE_TARGET
format=$UPDATE_FORMAT
parent=$UPDATE_PARENT
unset UPDATE_STAGE UPDATE_TARGET UPDATE_FORMAT UPDATE_PARENT
[ -d "$work/new" ] && [ -e "$target" ] || exit 1
echo ready
while kill -0 "$parent" 2>/dev/null; do
  [ -d "$work" ] || exit 1
  sleep 0.2
done
exec </dev/null >/dev/null 2>&1
[ -d "$work/new" ] || exit 1
case "$format" in
  dmg|appImage)
    base=${target%/*}
    printf '%s\n' "${target##*/}" >"$work/files" || exit 1
    executable=$target ;;
  bundle) base=$target; executable=$target/fscrcpy ;;
  deb|rpm) find "$work" -depth -delete; PATH=$original_path exec "$target" ;;
  *) exit 1 ;;
esac

launch() {
  if [ "$format" = dmg ]; then
    /usr/bin/open -n "$executable"
  else
    unset APPDIR APPIMAGE ARGV0 OWD
    PATH=$original_path "$executable" &
    child=$!
    sleep 1
    ps -p "$child" -o stat= | grep -Eq '^[[:space:]]*[^Z[:space:]]'
  fi
}

replace() {
  while IFS= read -r name; do
    new=$work/new/$name
    old=$work/old/$name
    dst=$base/$name
    mkdir -p "${old%/*}" "${dst%/*}" || return 1
    if [ -e "$dst" ]; then mv "$dst" "$old" || return 1; fi
    mv "$new" "$dst" || return 1
  done <"$work/files"
}

if replace && launch; then
  find "$work" -depth -delete
  exit 0
fi
while IFS= read -r name; do
  new=$work/new/$name
  old=$work/old/$name
  dst=$base/$name
  if [ ! -e "$new" ] && [ ! -L "$new" ]; then mv "$dst" "$new" || exit 1; fi
  if [ -e "$old" ]; then mv "$old" "$dst" || exit 1; fi
done <"$work/files"
find "$work" -depth -delete
launch
''';

const _windows = r'''
$ErrorActionPreference = 'Stop'
$work = $env:UPDATE_STAGE
$root = $env:UPDATE_TARGET
$installer = $env:UPDATE_FORMAT -eq 'setup'
$exe = [IO.Path]::Combine($root, 'FScrcpy.exe')
$parent = [Diagnostics.Process]::GetProcessById([int]$env:UPDATE_PARENT)
if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { exit 1 }
if (!$installer) {
  $files = [IO.File]::ReadAllLines([IO.Path]::Combine($work, 'files'))
}
[Console]::WriteLine('ready')
$parent.WaitForExit()
if (![IO.Directory]::Exists($work)) { exit 1 }
$changed = [Collections.Generic.Stack[string]]::new()
try {
  if ($installer) {
    $setup = [IO.Path]::Combine($work, 'setup.exe')
    $argsForSetup = '/SILENT /NORESTART /DIR=' + [char]34 + $root + [char]34
    $result = Start-Process -FilePath $setup -ArgumentList $argsForSetup -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw 'Setup failed' }
  } else {
    foreach ($name in $files) {
      $new = [IO.Path]::Combine($work, 'new', $name)
      $old = [IO.Path]::Combine($work, 'old', $name)
      $dest = [IO.Path]::Combine($root, $name)
      [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
      if ([IO.File]::Exists($dest)) {
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($old))
        [IO.File]::Replace($new, $dest, $old)
      } else {
        [IO.File]::Move($new, $dest)
      }
      $changed.Push($name)
    }
  }
  $app = Start-Process -FilePath $exe -WorkingDirectory $root -PassThru
  if (!$installer -and $app.WaitForExit(1000)) { throw 'Startup failed' }
} catch {
  foreach ($name in $changed) {
    $dest = [IO.Path]::Combine($root, $name)
    $old = [IO.Path]::Combine($work, 'old', $name)
    [IO.File]::Move($dest, [IO.Path]::Combine($work, 'new', $name))
    if ([IO.File]::Exists($old)) { [IO.File]::Move($old, $dest) }
  }
  [IO.Directory]::Delete($work, $true)
  Start-Process -FilePath $exe -WorkingDirectory $root
  exit 1
}
[IO.Directory]::Delete($work, $true)
''';
