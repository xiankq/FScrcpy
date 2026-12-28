import 'dart:ffi';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 当前主控的安装位置来自运行环境，不接受发布清单指定的本地路径。
enum AppUpdateFormat {
  apk('apk'),
  dmg('dmg'),
  setup('exe'),
  portable('zip'),
  deb('deb'),
  rpm('rpm'),
  appImage('AppImage'),
  bundle('tar.gz');

  const AppUpdateFormat(this.extension);
  final String extension;
}

final class AppUpdateTarget {
  const AppUpdateTarget(this.format, this.path, {this.usePackageKit = false});
  final AppUpdateFormat format;
  final String path;
  final bool usePackageKit;

  bool get restarts => switch (format) {
    AppUpdateFormat.apk => false,
    AppUpdateFormat.deb || AppUpdateFormat.rpm => usePackageKit,
    _ => true,
  };

  static final current = detect(
    abi: Abi.current(),
    executable: Platform.resolvedExecutable,
    environment: Platform.environment,
    exists: (path) => File(path).existsSync(),
  );

  static AppUpdateTarget? detect({
    required Abi abi,
    required String executable,
    required Map<String, String> environment,
    required bool Function(String) exists,
  }) {
    switch (abi) {
      case Abi.androidArm || Abi.androidArm64 || Abi.androidX64:
        return const AppUpdateTarget(AppUpdateFormat.apk, '');
      case Abi.windowsX64 || Abi.windowsArm64:
        final directory = p.windows.dirname(executable);
        final installed =
            exists(p.windows.join(directory, 'unins000.dat')) &&
            exists(p.windows.join(directory, 'unins000.exe'));
        return AppUpdateTarget(
          installed ? AppUpdateFormat.setup : AppUpdateFormat.portable,
          directory,
        );
      case Abi.macosX64 || Abi.macosArm64:
        final bundle = p.posix.dirname(
          p.posix.dirname(p.posix.dirname(executable)),
        );
        if (!bundle.endsWith('.app') ||
            !executable.startsWith('$bundle/Contents/MacOS/')) {
          return null;
        }
        return AppUpdateTarget(AppUpdateFormat.dmg, bundle);
      case Abi.linuxX64 || Abi.linuxArm64:
        final image = environment['APPIMAGE'];
        final mount = environment['APPDIR'];
        // AppImage 运行时会把环境变量传给子进程，只认当前挂载目录里的 FScrcpy。
        if (mount != null &&
            executable == p.posix.join(mount, 'opt/fscrcpy/fscrcpy') &&
            image != null &&
            p.posix.isAbsolute(image) &&
            exists(image)) {
          return AppUpdateTarget(AppUpdateFormat.appImage, image);
        }
        if (executable == '/opt/fscrcpy/fscrcpy') {
          if (exists('/etc/debian_version')) {
            return AppUpdateTarget(
              AppUpdateFormat.deb,
              executable,
              usePackageKit: exists('/usr/bin/pkcon'),
            );
          }
          if (exists('/etc/redhat-release') || exists('/usr/bin/rpm')) {
            return AppUpdateTarget(
              AppUpdateFormat.rpm,
              executable,
              usePackageKit: exists('/usr/bin/pkcon'),
            );
          }
          return null;
        }
        if (p.posix.basename(executable) != 'fscrcpy') return null;
        return AppUpdateTarget(
          AppUpdateFormat.bundle,
          p.posix.dirname(executable),
        );
      default:
        return null;
    }
  }
}
