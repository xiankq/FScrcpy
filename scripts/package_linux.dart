import 'dart:io';

import 'package:crypto/crypto.dart';

import 'src/packaging.dart';
import 'src/repository_tooling.dart';

const _tool = {
  "x86_64": "ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0",
  "aarch64": "f0837e7448a0c1e4e650a93bb3e85802546e60654ef287576f46c71c126a9158",
};
const _runtime = {
  "x86_64": "2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d",
  "aarch64": "00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444",
};

Future<void> _download(String url, File destination, String expected) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 60);
  try {
    final response = await (await client.getUrl(Uri.parse(url))).close();
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
    }
    await response
        .timeout(const Duration(seconds: 60))
        .pipe(destination.openWrite());
    if ((await sha256.bind(destination.openRead()).first).toString() !=
        expected) {
      throw StateError('SHA256 mismatch: $url');
    }
  } finally {
    client.close(force: true);
  }
}

Future<void> packageLinux(
  Directory bundle,
  String prefix,
  String arch,
  String version,
  String appId,
  PackagingLog log,
) async {
  final (machine, debArch) = switch (arch) {
    'x64' => ('x86_64', 'amd64'),
    'arm64' => ('aarch64', 'arm64'),
    _ => throw ArgumentError.value(arch),
  };
  final debDeps = arch == 'arm64' ? ', libusb-1.0-0, zlib1g' : '';
  final rpmDeps = arch == 'arm64'
      ? 'Requires: libusb-1.0.so.0()(64bit), libz.so.1()(64bit)\n'
      : '';
  final work = File(prefix).parent.createTempSync('fscrcpy-linux-');
  try {
    final root = '${work.path}/root';
    final app = '$root/opt/fscrcpy';
    log.begin('desktop metadata');
    Directory('$root/opt').createSync(recursive: true);
    Directory('$root/usr/bin').createSync(recursive: true);
    await streamTool(['cp', '-a', bundle.absolute.path, app]);
    await streamTool(['cp', '-a', '$app/share', '$root/usr/share']);
    final metadata = '$root/usr/share/metainfo';
    await streamTool([
      'appstreamcli',
      'validate',
      '--no-net',
      '$metadata/$appId.metainfo.xml',
    ]);
    Link('$root/usr/bin/fscrcpy').createSync('../../opt/fscrcpy/fscrcpy');
    log.begin('DEB');
    final control = File('$root/DEBIAN/control');
    control.parent.createSync();
    control.writeAsStringSync('''Package: fscrcpy
Version: $version
Architecture: $debArch
Maintainer: FScrcpy contributors
Section: utils
Priority: optional
Depends: libc6 (>= 2.39), libgtk-3-0t64 | libgtk-3-0, libepoxy0, libdrm2, libva2, libva-drm2, libstdc++6$debDeps
Recommends: android-sdk-platform-tools-common, libayatana-appindicator3-1
Description: Cross-device Android control and file workspace
''');
    final deb = '${work.path}/fscrcpy.deb';
    await streamTool([
      'dpkg-deb',
      '-Zzstd',
      '-z3',
      '--root-owner-group',
      '--build',
      root,
      deb,
    ]);
    await runTool(['dpkg-deb', '--contents', deb], quiet: true);
    control.parent.deleteSync(recursive: true);
    log.begin('RPM');
    final top = Directory('${work.path}/rpm')..createSync();
    final spec = File('${work.path}/fscrcpy.spec');
    spec.writeAsStringSync('''%global __os_install_post %{nil}
%global __provides_exclude_from ^/opt/fscrcpy/platform-tools/.*\$
%global __requires_exclude_from ^/opt/fscrcpy/platform-tools/.*\$
Name: fscrcpy
Version: $version
Release: 1
Summary: Cross-device Android control and file workspace
License: See repository LICENSE
$rpmDeps# 托盘图标运行时按需加载；缺少时关闭主窗口直接退出。
Recommends: libayatana-appindicator-gtk3
%description
Control Android devices and transfer files.
%install
mkdir -p "%{buildroot}"
cp -a "$root/." "%{buildroot}/"
%files
/opt/fscrcpy
/usr/bin/fscrcpy
/usr/share/applications/$appId.desktop
/usr/share/icons/hicolor/scalable/apps/$appId.svg
/usr/share/metainfo/$appId.metainfo.xml
''');
    await streamTool([
      'rpmbuild',
      '-bb',
      '--target',
      machine,
      '--define',
      '_topdir ${top.path}',
      spec.path,
    ]);
    final rpm = Directory('${top.path}/RPMS')
        .listSync(recursive: true)
        .whereType<File>()
        .singleWhere((f) => f.path.endsWith('.rpm'));
    await runTool(['rpm', '-qlp', rpm.path], quiet: true);
    File('$root/usr/share/applications/$appId.desktop')
        .copySync('$root/$appId.desktop');
    File('$root/usr/share/icons/hicolor/scalable/apps/$appId.svg')
        .copySync('$root/$appId.svg');
    Link('$metadata/$appId.appdata.xml').createSync('$appId.metainfo.xml');
    final launcher = File('$root/AppRun')
      ..writeAsStringSync(r'''#!/bin/sh
set -eu
app_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
exec "$app_dir/opt/fscrcpy/fscrcpy" "$@"
''');
    final tool = File('${work.path}/appimagetool');
    final runtime = File('${work.path}/runtime');
    log.begin('AppImage tools');
    await _download(
      'https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-$machine.AppImage',
      tool,
      _tool[machine]!,
    );
    await _download(
      'https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-$machine',
      runtime,
      _runtime[machine]!,
    );
    await streamTool(['chmod', '755', tool.path, launcher.path]);
    final image = '${work.path}/FScrcpy.AppImage';
    log.begin('AppImage');
    await streamTool(
      [tool.path, '--runtime-file', runtime.path, root, image],
      environment: {'ARCH': machine, 'APPIMAGE_EXTRACT_AND_RUN': '1'},
    );
    const adb = 'opt/fscrcpy/platform-tools/adb';
    await runTool(
      [
        'unsquashfs',
        '-offset',
        '${runtime.lengthSync()}',
        image,
        'AppRun',
        adb,
      ],
      cwd: work,
      quiet: true,
    );
    for (final name in ['AppRun', adb]) {
      await runTool(['cmp', '$root/$name', 'squashfs-root/$name'], cwd: work);
    }
    for (final (file, ext) in [
      (deb, 'deb'),
      (rpm.path, 'rpm'),
      (image, 'AppImage'),
    ]) {
      File(file).renameSync('$prefix.$ext');
    }
  } finally {
    work.deleteSync(recursive: true);
  }
}
