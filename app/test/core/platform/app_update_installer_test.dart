import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/platform/app_update_installer.dart';
import 'package:fscrcpy/core/platform/app_update_target.dart';
import 'package:path/path.dart' as p;

void main() {
  test('按启动位置区分安装版和便携版，忽略从其他 AppImage 继承的环境变量', () {
    AppUpdateTarget? detect(Abi abi, String path, Set<String> files) =>
        AppUpdateTarget.detect(
          abi: abi,
          executable: path,
          environment: const {
            'APPIMAGE': '/home/me/FScrcpy.AppImage',
            'APPDIR': '/tmp/.mount_example',
          },
          exists: files.contains,
        );

    const windows = r'C:\FScrcpy\FScrcpy.exe';
    expect(
      detect(Abi.windowsArm64, windows, {})?.format,
      AppUpdateFormat.portable,
    );
    expect(
      detect(Abi.windowsX64, windows, {
        r'C:\FScrcpy\unins000.dat',
        r'C:\FScrcpy\unins000.exe',
      })?.format,
      AppUpdateFormat.setup,
    );
    const mac = '/Applications/FScrcpy.app/Contents/MacOS/FScrcpy';
    expect(detect(Abi.macosArm64, mac, {})?.path, '/Applications/FScrcpy.app');
    const installed = '/opt/fscrcpy/fscrcpy';
    const image = '/home/me/FScrcpy.AppImage';
    expect(
      detect(Abi.linuxX64, installed, {'/etc/debian_version'})?.restarts,
      isFalse,
    );
    expect(
      detect(Abi.linuxX64, installed, {
        '/usr/bin/pkcon',
        '/etc/debian_version',
      })?.restarts,
      isTrue,
    );
    expect(
      detect(Abi.linuxX64, installed, {image, '/etc/debian_version'})?.format,
      AppUpdateFormat.deb,
    );
    expect(
      detect(Abi.linuxArm64, installed, {'/usr/bin/rpm'})?.format,
      AppUpdateFormat.rpm,
    );
    expect(
      detect(Abi.linuxArm64, '/tmp/.mount_example$installed', {image})?.path,
      image,
    );
    expect(
      detect(Abi.linuxX64, '/home/me/bundle/fscrcpy', {
        image,
        '/etc/debian_version',
      })?.format,
      AppUpdateFormat.bundle,
    );
    expect(detect(Abi.iosArm64, '/app/Runner', {}), isNull);
  });

  group('桌面安装', () {
    late Directory root;
    late Process host;
    setUp(() async {
      root = await Directory.systemTemp.createTemp('fscrcpy 更新 ');
      host = await Process.start('/bin/cat', []);
      addTearDown(() async {
        host.kill();
        await host.exitCode;
        await root.delete(recursive: true);
      });
    });
    Future<bool> quit() async {
      await host.stdin.close();
      await host.exitCode;
      return true;
    }

    test('取消退出时保留原文件且清除暂存的新版', () async {
      final current = File(p.join(root.path, 'FScrcpy.AppImage'))
        ..writeAsStringSync('old');
      final next = File(p.join(root.path, 'new'))..writeAsStringSync('new');
      final installer = AppUpdateInstaller(
        AppUpdateTarget(AppUpdateFormat.appImage, current.path),
        processId: host.pid,
        requestExit: () async => false,
      );
      expect(await installer.install(next), AppInstallResult.cancelled);
      expect(current.readAsStringSync(), 'old');
      expect(root.listSync().whereType<Directory>(), isEmpty);
    });

    test('新版启动失败后还原并重新打开原 AppImage', () async {
      final current = File(p.join(root.path, '旧 文件.AppImage'))
        ..writeAsStringSync('#!/bin/sh\ntouch "${root.path}/restored"\n');
      final next = File(p.join(root.path, 'new'))
        ..writeAsStringSync('#!/bin/sh\nexit 1\n');
      await Process.run('/bin/chmod', ['755', current.path]);
      final restored = root.watch().firstWhere(
        (e) => p.basename(e.path) == 'restored',
      );
      final installer = AppUpdateInstaller(
        AppUpdateTarget(AppUpdateFormat.appImage, current.path),
        processId: host.pid,
        requestExit: quit,
      );
      expect(await installer.install(next), AppInstallResult.started);
      await restored.timeout(const Duration(seconds: 10));
      expect(current.readAsStringSync(), contains('restored'));
    });

    test('tar.gz 更新后保留用户文件，重启原路径下的程序', () async {
      final directory = Directory(p.join(root.path, '用户目录'))..createSync();
      final launcher = File(p.join(directory.path, 'fscrcpy'))
        ..writeAsStringSync('old');
      final user = File(p.join(directory.path, 'notes'))
        ..writeAsStringSync('keep');
      final archive = File(p.join(root.path, 'fscrcpy.tar.gz'));
      final bundle = Directory(p.join(root.path, 'bundle'))..createSync();
      for (final name in [
        'data/flutter_assets/AssetManifest.bin',
        'lib/libflutter_linux_gtk.so',
      ]) {
        File(p.join(bundle.path, name)).createSync(recursive: true);
      }
      final program = File(p.join(bundle.path, 'fscrcpy'))
        ..writeAsStringSync(
          '#!/bin/sh\ntouch "${root.path}/started"\nexec /bin/cat "${root.path}/stop"\n',
        );
      await Process.run('/bin/chmod', ['755', program.path]);
      await Process.run('mkfifo', [p.join(root.path, 'stop')]);
      await Process.run('/usr/bin/tar', [
        '-czf',
        archive.path,
        '-C',
        root.path,
        'bundle',
      ]);
      final cleaned = directory.watch().firstWhere(
        (e) =>
            p.basename(e.path).startsWith('.fscrcpy-update-') &&
            !Directory(e.path).existsSync(),
      );
      final installer = AppUpdateInstaller(
        AppUpdateTarget(AppUpdateFormat.bundle, directory.path),
        processId: host.pid,
        requestExit: quit,
      );
      expect(await installer.install(archive), AppInstallResult.started);
      await cleaned.timeout(const Duration(seconds: 10));
      expect(File(p.join(root.path, 'started')).existsSync(), isTrue);
      expect(launcher.readAsStringSync(), program.readAsStringSync());
      expect(user.readAsStringSync(), 'keep');
      await File(p.join(root.path, 'stop')).writeAsString('done');
    });
  }, skip: Platform.isWindows);
}
