import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../scripts/src/cargo.dart';
import '../../../scripts/src/repository_tooling.dart' show runTool, streamTool;
import 'build_ffmpeg.dart' as ffmpeg;
import 'sources.dart';

/// Xcode 在编译 Swift 包之前运行。Cargo 管理缓存，Xcode 只接收本配置的链接输入。
Future<void> main() async {
  final env = Platform.environment;
  // xcodebuild clean build 会分别运行两次方案操作。清理阶段不能创建产品目录。
  if (env['ACTION'] == 'clean') return;
  final sdk = env['PLATFORM_NAME']!;
  final platform = switch (sdk) {
    'macosx' => 'macos',
    'iphoneos' || 'iphonesimulator' => 'ios',
    _ => throw ArgumentError('Unsupported Apple SDK: $sdk'),
  };
  final products = env['BUILT_PRODUCTS_DIR']!;
  final rust = Directory(
    p.normalize(p.join(mediaRoot, '../../rust/media_codec')),
  );
  final metadata = await cargoMetadata(rust, 'Cargo.toml');
  final cargo = cargoExecutable;
  final sysroot = ffmpeg.capture('xcrun', ['--sdk', sdk, '--show-sdk-path']);
  final clang = ffmpeg.capture('xcrun', ['--sdk', sdk, '--find', 'clang']);
  const name = 'libmedia_codec_native.a';
  final libraries = <String>[];
  final architectures = env['ARCHS']!.trim().split(RegExp(r'\s+'));
  for (final arch in architectures) {
    final target = switch ((sdk, arch)) {
      ('macosx', 'arm64') => 'aarch64-apple-darwin',
      ('macosx', 'x86_64') => 'x86_64-apple-darwin',
      ('iphoneos', 'arm64') => 'aarch64-apple-ios',
      ('iphonesimulator', 'arm64') => 'aarch64-apple-ios-sim',
      ('iphonesimulator', 'x86_64') => 'x86_64-apple-ios',
      _ => throw ArgumentError('Unsupported Apple target: $sdk/$arch'),
    };
    final prefix = await ffmpeg.prepare(
      platform,
      arch == 'arm64' ? 'arm64' : 'x64',
      sdk,
      external: env['MEDIA_CODEC_FFMPEG_ROOT'],
    );
    await streamTool(
      [cargo, 'build', '--release', '--lib', '--locked', '--target', target],
      cwd: rust,
      environment: {
        'MEDIA_CODEC_FFMPEG_ROOT': prefix,
        'MEDIA_CODEC_SYSROOT': sysroot,
        'LIBCLANG_PATH':
            env['LIBCLANG_PATH'] ??
            p.normalize(p.join(p.dirname(clang), '../lib')),
        'SDKROOT': sysroot,
        'IPHONEOS_DEPLOYMENT_TARGET': ffmpeg.iosDeploymentTarget,
        'MACOSX_DEPLOYMENT_TARGET': ffmpeg.macosDeploymentTarget,
      },
    );
    libraries.add(
      p.join(metadata['target_directory'] as String, target, 'release', name),
    );
    link(prefix, '$products/media_codec_native/$arch');
    if (arch == architectures.first) {
      link('$mediaRoot/native', '$products/include/media_codec_native');
      for (final dir in ['libavutil', 'libswscale']) {
        link('$prefix/include/$dir', '$products/include/$dir');
      }
    }
  }

  // install -C 保持内容相同的归档时间戳，避免触发 SwiftPM 重新链接。
  Future<void> install(String path) async {
    await runTool(['install', '-C', '-m', '644', path, '$products/$name']);
  }

  if (libraries.length == 1) return install(libraries.single);
  final temp = Directory.systemTemp.createTempSync('media_codec_');
  try {
    final universal = p.join(temp.path, name);
    await runTool([
      'xcrun',
      'lipo',
      '-create',
      ...libraries,
      '-output',
      universal,
    ]);
    await install(universal);
  } finally {
    temp.deleteSync(recursive: true);
  }
}

void link(String source, String path) {
  final dest = Link(path);
  if (!FileSystemEntity.isLinkSync(path)) {
    dest.createSync(source, recursive: true);
  } else if (dest.targetSync() != source) {
    dest.updateSync(source);
  }
}
