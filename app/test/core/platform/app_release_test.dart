import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/platform/app_release.dart';
import 'package:fscrcpy/core/platform/app_update_installer.dart';
import 'package:fscrcpy/core/platform/app_update_notifier.dart';
import 'package:fscrcpy/core/platform/app_update_target.dart';
import 'package:fscrcpy/core/platform/app_update_provider.dart';
import 'package:fscrcpy/core/platform/models/app_update_package.dart';
import 'package:fscrcpy/core/platform/models/app_update_state.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

void main() {
  final entry = Uri.parse('https://github.com/project/app/releases/latest');
  final asset = Uri.parse('https://release-assets.githubusercontent.com/feed');

  group('应用内更新', () {
    const tag = 'v1.1.0-preview.2';
    final page = Uri.parse('https://github.com/project/app/releases/tag/$tag');
    final valid = {
      'bytes': 3,
      'sha256': sha256.convert(utf8.encode('apk')).toString(),
    };
    AppUpdatePackage? select(Abi abi, {AppUpdateFormat? format}) =>
        AppUpdatePackage.select(
          page: page,
          tag: tag,
          installers: {
            for (final suffix in [
              'android-arm64-v8a.apk',
              'android-universal.apk',
              'windows-arm64-setup.exe',
              'windows-arm64-portable.zip',
              'linux-arm64.AppImage',
              'linux-x64.tar.gz',
              'windows-x64-setup.exe',
              'macos-x64.dmg',
              'linux-arm64.deb',
              'linux-x64.rpm',
            ])
              'fscrcpy-$tag-$suffix': valid,
          },
          cdns: ['https://mirror.example.org/fscrcpy'],
          abi: abi,
          target: format != null
              ? AppUpdateTarget(format, '')
              : AppUpdateTarget.detect(
                  abi: abi,
                  executable: 'FScrcpy.exe',
                  environment: const {},
                  exists: (_) => false,
                ),
        );
    final package = select(Abi.androidArm64)!;
    final release = AppRelease(
      version: '1.1.0',
      build: 8,
      preview: 2,
      notes: const [],
      url: page,
      publishedAt: DateTime(2026),
      package: package,
    );
    final origin = package.sources['GitHub']!;
    final cdn = package.sources.values.elementAt(1);
    final proxy = package.sources['GH Proxy']!;
    late Directory cache;
    late ProviderContainer container;
    late AppUpdateNotifier task;
    late List<File> opened;
    setUp(() {
      cache = Directory.systemTemp.createTempSync('app-update-');
      final before = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _Paths(cache.path);
      addTearDown(() {
        PathProviderPlatform.instance = before;
        cache.deleteSync(recursive: true);
      });
      opened = [];
      container = ProviderContainer.test(
        overrides: [
          updateInstallerProvider.overrideWithValue((file, target) async {
            opened.add(file);
            return opened.length > 1
                ? AppInstallResult.started
                : AppInstallResult.failed;
          }),
        ],
      );
      task = container.read(appUpdateProvider.notifier);
    });
    Future<void> download(_FeedClient client, {String? source}) =>
        HttpOverrides.runZoned(
          () => task.download(release, source: source),
          createHttpClient: (_) => client,
        );

    test('只选择适合主控的安装器，缺少对应 ABI 时回退通用 APK', () {
      for (final (abi, format, suffix) in [
        (Abi.androidArm64, null, 'android-arm64-v8a.apk'),
        (Abi.androidArm, null, 'android-universal.apk'),
        (Abi.windowsArm64, null, 'windows-arm64-portable.zip'),
        (Abi.linuxArm64, AppUpdateFormat.appImage, 'linux-arm64.AppImage'),
        (Abi.linuxX64, AppUpdateFormat.bundle, 'linux-x64.tar.gz'),
        (Abi.windowsArm64, AppUpdateFormat.setup, 'windows-arm64-setup.exe'),
        (Abi.windowsX64, AppUpdateFormat.setup, 'windows-x64-setup.exe'),
        (Abi.macosX64, AppUpdateFormat.dmg, 'macos-x64.dmg'),
        (Abi.linuxArm64, AppUpdateFormat.deb, 'linux-arm64.deb'),
        (Abi.linuxX64, AppUpdateFormat.rpm, 'linux-x64.rpm'),
      ]) {
        expect(select(abi, format: format)?.name, 'fscrcpy-$tag-$suffix');
      }
      expect(select(Abi.iosArm64), isNull);
      expect(select(Abi.linuxArm64), isNull);
      expect(
        origin.toString(),
        'https://github.com/project/app/releases/download/$tag/${package.name}',
      );
      expect(
        cdn.toString(),
        'https://mirror.example.org/fscrcpy/$tag/${package.name}',
      );
      expect(proxy.toString(), 'https://gh-proxy.com/$origin');
    });

    test('直连跳转不安全、CDN 内容错误时换源，用户确认前不打开安装器，打开失败能重试', () async {
      final client = _FeedClient({
        origin: _FeedResponse.redirect('http://example.org/package'),
        cdn: _FeedResponse.ok('bad'),
        proxy: _FeedResponse.ok('apk'),
      });
      await download(client);
      expect(client.requests, [origin, cdn, proxy]);
      expect(container.read(appUpdateProvider)?.stage, AppUpdateStage.ready);
      expect(opened, isEmpty);
      await task.install();
      expect(
        container.read(appUpdateProvider)?.stage,
        AppUpdateStage.openFailed,
      );
      await task.install();
      expect(container.read(appUpdateProvider)?.stage, AppUpdateStage.ready);
      expect(opened.last.readAsStringSync(), 'apk');
    });

    test('指定镜像时校验失败不换源、不留下半包、不允许安装', () async {
      for (final content in ['ap', 'apkx', 'bad']) {
        final client = _FeedClient({proxy: _FeedResponse.ok(content)});
        await download(client, source: 'GH Proxy');
        expect(client.requests, [proxy]);
        expect(
          container.read(appUpdateProvider)?.stage,
          AppUpdateStage.verificationFailed,
        );
        await task.install();
        expect(opened, isEmpty);
        expect(cache.listSync(recursive: true).whereType<File>(), isEmpty);
      }
    });

    test('安装前复查已下载的文件，拒绝被替换的同大小包', () async {
      await download(_FeedClient({origin: _FeedResponse.ok('apk')}));
      container.read(appUpdateProvider)!.file!.writeAsStringSync('bad');
      await task.install();
      expect(
        container.read(appUpdateProvider)?.stage,
        AppUpdateStage.verificationFailed,
      );
      expect(opened, isEmpty);
    });

    test('取消下载不会改走镜像或留下可安装文件', () async {
      final client = _FeedClient({origin: _FeedResponse.ok('apk')});
      container.listen(appUpdateProvider, (_, next) {
        if (next?.source == 'GitHub') task.cancel();
      });
      await download(client);
      expect(container.read(appUpdateProvider), isNull);
      expect(client.requests, isNot(contains(proxy)));
      expect(cache.listSync(recursive: true).whereType<File>(), isEmpty);
    });
  });

  test('读取通过 HTTPS 跳转提供的发布清单', () async {
    final client = _FeedClient({
      entry: _FeedResponse.redirect(asset.toString()),
      asset: _FeedResponse.ok('''
[
  {
    "version": "0.2.0",
    "build": 2,
    "publishedAt": "2026-11-23T00:00:00Z",
    "notes": ["修复连接"],
    "url": "https://github.com/project/app/releases/tag/v0.2.0"
  }
]
'''),
    });

    final releases = await HttpOverrides.runZoned(
      () => readAppReleases(entry),
      createHttpClient: (_) => client,
    );

    expect(client.requests, [entry, asset]);
    expect(releases.single.version, '0.2.0');
    expect(releases.single.notes, ['修复连接']);
  });

  group('预览版', () {
    final previews = Uri.parse(
      'https://api.github.com/repos/project/app/releases?per_page=30',
    );
    final feed = Uri.parse('https://github.com/project/app/preview-feed');
    String record(String version, int build, {int? preview}) =>
        '[{"version":"$version","build":$build,"preview":$preview,'
        '"publishedAt":"2026-11-2${build}T00:00:00Z","notes":[],'
        '"url":"https://github.com/project/app/releases"}]';
    String listing =
        '''
[
  {"draft": false, "prerelease": false, "assets": [
    {"name": "release-feed.json", "browser_download_url": "https://example.com/stable"}]},
  {"draft": false, "prerelease": true, "assets": [
    {"name": "release-feed.json", "browser_download_url": "$feed"}]},
  {"draft": false, "prerelease": true, "assets": []}
]''';
    Future<List<AppRelease>> read(_FeedClient client, bool previews) =>
        HttpOverrides.runZoned(
          () => readAppReleases(entry, includePreviews: previews),
          createHttpClient: (_) => client,
        );

    test('只在用户选择接收时查询，并标明预览序号', () async {
      final client = _FeedClient({
        entry: _FeedResponse.ok(record('1.0.0', 4)),
        previews: _FeedResponse.ok(listing),
        feed: _FeedResponse.ok(record('1.1.0', 5, preview: 2)),
      });
      final releases = await read(client, true);
      expect(releases.map((release) => release.label), [
        '1.1.0 Preview 2',
        '1.0.0',
      ]);

      final stable = _FeedClient({entry: _FeedResponse.ok(record('1.0.0', 4))});
      expect((await read(stable, false)).single.label, '1.0.0');
      expect(stable.requests, [entry]);
    });

    test('已被正式版取代的预览版不再列出', () async {
      final client = _FeedClient({
        entry: _FeedResponse.ok(record('1.1.0', 6)),
        previews: _FeedResponse.ok(listing),
        feed: _FeedResponse.ok(record('1.1.0', 5, preview: 2)),
      });
      expect((await read(client, true)).single.label, '1.1.0');
    });

    test('没有附带清单的早期预览版不影响检查', () async {
      final client = _FeedClient({
        entry: _FeedResponse.ok(record('1.0.0', 4)),
        previews: _FeedResponse.ok(
          '[{"draft": false, "prerelease": true, "assets": []}]',
        ),
      });
      expect((await read(client, true)).single.label, '1.0.0');
    });
  });

  test('拒绝降级到 HTTP 的跳转', () async {
    final client = _FeedClient({
      entry: _FeedResponse.redirect('http://release-assets.example/feed'),
    });

    await expectLater(
      HttpOverrides.runZoned(
        () => readAppReleases(entry),
        createHttpClient: (_) => client,
      ),
      throwsFormatException,
    );
    expect(client.requests, [entry]);
  });
}

class _FeedClient extends Fake implements HttpClient {
  _FeedClient(this.responses);

  final Map<Uri, _FeedResponse> responses;
  final requests = <Uri>[];

  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    requests.add(url);
    return _FeedRequest(responses[url]!);
  }

  @override
  void close({bool force = false}) {}
}

class _FeedRequest extends Fake implements HttpClientRequest {
  _FeedRequest(this.response);
  final _FeedResponse response;

  @override
  bool followRedirects = true;

  @override
  Future<HttpClientResponse> close() async {
    expect(followRedirects, isFalse);
    return response;
  }
}

class _FeedResponse extends StreamView<List<int>>
    implements HttpClientResponse {
  _FeedResponse.redirect(String location)
    : statusCode = HttpStatus.found,
      headers = _FeedHeaders(location),
      super(const Stream.empty());

  _FeedResponse.ok(String body)
    : statusCode = HttpStatus.ok,
      headers = _FeedHeaders(null),
      super(Stream.value(utf8.encode(body)));

  @override
  final int statusCode;

  @override
  final HttpHeaders headers;

  @override
  bool get isRedirect => statusCode == HttpStatus.found;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FeedHeaders extends Fake implements HttpHeaders {
  _FeedHeaders(this.location);
  final String? location;

  @override
  String? value(String name) =>
      name == HttpHeaders.locationHeader ? location : null;
}

class _Paths extends PathProviderPlatform {
  _Paths(this.path);
  final String path;
  @override
  Future<String?> getApplicationCachePath() async => path;
}
