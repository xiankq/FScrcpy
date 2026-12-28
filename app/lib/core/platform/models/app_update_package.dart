import 'dart:ffi';

import '../app_update_target.dart';

/// 文件名只从发布版本和本机 ABI 构造，镜像和重定向不能决定要打开的本地文件。
final class AppUpdatePackage {
  const AppUpdatePackage._(
    this.target,
    this.name,
    this.bytes,
    this.sha256,
    this.sources,
  );

  final AppUpdateTarget target;
  final String name;
  final int bytes;
  final String sha256;
  final Map<String, Uri> sources;

  static AppUpdatePackage? select({
    required Uri page,
    required String tag,
    required Object? installers,
    required Object? cdns,
    required Abi abi,
    required AppUpdateTarget? target,
  }) {
    if (target == null ||
        installers == null ||
        page.host != 'github.com' ||
        page.pathSegments.length != 5 ||
        page.pathSegments.skip(2).join('/') != 'releases/tag/$tag') {
      return null;
    }
    if (installers is! Map<String, Object?> ||
        cdns != null && cdns is! List<Object?>) {
      throw const FormatException('安装包清单格式不正确。');
    }
    final suffix = switch (abi) {
      Abi.androidArm64 => 'android-arm64-v8a.apk',
      Abi.androidArm => 'android-armeabi-v7a.apk',
      Abi.androidX64 => 'android-x86_64.apk',
      Abi.windowsX64 || Abi.windowsArm64 =>
        'windows-${abi == Abi.windowsArm64 ? "arm64" : "x64"}-${target.format == AppUpdateFormat.setup ? "setup.exe" : "portable.zip"}',
      Abi.macosX64 => 'macos-x64.dmg',
      Abi.macosArm64 => 'macos-arm64.dmg',
      Abi.linuxX64 || Abi.linuxArm64 =>
        'linux-${abi == Abi.linuxArm64 ? "arm64" : "x64"}.${target.format.extension}',
      _ => null,
    };
    if (suffix == null) return null;
    var name = 'fscrcpy-$tag-$suffix';
    if (!installers.containsKey(name) && suffix.endsWith('.apk')) {
      name = 'fscrcpy-$tag-android-universal.apk';
    }
    final entry = installers[name];
    if (entry == null) return null;
    if (entry case {'bytes': final int bytes, 'sha256': final String sha256}
        when bytes > 0 && RegExp(r'^[a-f0-9]{64}$').hasMatch(sha256)) {
      final origin = Uri.https(
        'github.com',
        '/${page.pathSegments.take(2).join("/")}/releases/download/$tag/$name',
      );
      final sources = {'GitHub': origin};
      for (final base in (cdns as List<Object?>?) ?? const []) {
        final uri = base is String ? Uri.tryParse(base) : null;
        if (uri == null ||
            uri.scheme != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty ||
            uri.hasQuery ||
            uri.hasFragment) {
          throw const FormatException('CDN 地址无效。');
        }
        sources['CDN · ${uri.host}'] = Uri.parse('$uri/$tag/$name');
      }
      sources['GH Proxy'] = Uri.parse('https://gh-proxy.com/$origin');
      return AppUpdatePackage._(
        target,
        name,
        bytes,
        sha256,
        Map.unmodifiable(sources),
      );
    }
    throw const FormatException('安装包校验信息无效。');
  }
}
