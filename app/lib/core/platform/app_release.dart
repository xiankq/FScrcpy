import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'app_update_target.dart';
import 'models/app_info.dart';
import 'models/app_update_package.dart';

final class AppRelease {
  const AppRelease({
    required this.version,
    required this.build,
    required this.publishedAt,
    required this.notes,
    required this.url,
    this.preview,
    this.bytes,
    this.package,
  });

  final String version;
  final int build;
  final DateTime publishedAt;
  final List<String> notes;
  final Uri url;

  /// 公开预览版的序号，正式版为 null。
  final int? preview;
  final int? bytes;
  final AppUpdatePackage? package;

  String get label => preview == null ? version : '$version Preview $preview';

  bool matches(AppInfo installed) =>
      installed.version == version &&
      int.tryParse(installed.buildNumber) == build;

  int compareTo(AppRelease other) =>
      _compare(version, build, other.version, other.build);

  bool isNewerThan(AppInfo installed) =>
      _compare(
        version,
        build,
        installed.version,
        int.tryParse(installed.buildNumber) ?? 0,
      ) >
      0;

  static final _stableVersion = RegExp(r'^\d+\.\d+\.\d+$');

  static int _compare(
    String first,
    int firstBuild,
    String second,
    int secondBuild,
  ) {
    final a = first.split('.');
    final b = second.split('.');
    for (var index = 0; index < a.length; index++) {
      final difference = int.parse(a[index]).compareTo(int.parse(b[index]));
      if (difference != 0) return difference;
    }
    return firstBuild.compareTo(secondBuild);
  }

  factory AppRelease.fromJson(Map<String, Object?> data) {
    final version = data['version'];
    final build = data['build'];
    final date = data['publishedAt'];
    final notes = data['notes'];
    final url = data['url'];
    final preview = data['preview'];
    final bytes = data['bytes'];
    if (version is! String ||
        !_stableVersion.hasMatch(version) ||
        build is! int ||
        build < 0 ||
        date is! String ||
        DateTime.tryParse(date) == null ||
        notes is! List ||
        !notes.every((note) => note is String) ||
        url is! String ||
        preview != null && (preview is! int || preview <= 0) ||
        bytes != null && (bytes is! int || bytes <= 0)) {
      throw const FormatException('版本发布记录格式不正确。');
    }
    final page = _httpsUrl(Uri.parse(url));
    final package = AppUpdatePackage.select(
      page: page,
      tag: 'v$version${preview == null ? '' : '-preview.$preview'}',
      installers: data['installers'],
      cdns: data['cdns'],
      abi: Abi.current(),
      target: AppUpdateTarget.current,
    );
    return AppRelease(
      version: version,
      build: build,
      publishedAt: DateTime.parse(date),
      notes: List.unmodifiable(notes.cast<String>()),
      url: page,
      package: package,
      preview: preview as int?,
      bytes: package?.bytes ?? bytes as int?,
    );
  }
}

Uri _httpsUrl(Uri uri) {
  if (uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    throw const FormatException('更新渠道需要有效的 HTTPS 地址。');
  }
  return uri;
}

/// 读取正式版清单。[includePreviews] 时再查最近的公开预览版，仅在它比最新正式版更新时加入。
Future<List<AppRelease>> readAppReleases(
  Uri url, {
  bool includePreviews = false,
}) async {
  final stable = await _readFeed(url);
  final preview = includePreviews
      ? await _readLatestPreview(url)
      : const <AppRelease>[];
  return [
    ...stable,
    for (final release in preview)
      if (stable.every((other) => release.compareTo(other) > 0)) release,
  ]..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
}

/// GitHub 的 latest 地址只指向正式版，预览版从同一仓库的发布列表查找。
Future<List<AppRelease>> _readLatestPreview(Uri feed) async {
  final [owner, repository, ...] = feed.pathSegments;
  final records = await _readJsonList(
    Uri.https('api.github.com', '/repos/$owner/$repository/releases', {
      'per_page': '30',
    }),
  );
  for (final record in records) {
    if (record case {
      'prerelease': true,
      'draft': false,
      'assets': final List<Object?> assets,
    }) {
      for (final asset in assets) {
        // 早期预览版没有附带清单，跳过。
        if (asset case {
          'name': 'release-feed.json',
          'browser_download_url': final String download,
        }) {
          return _readFeed(Uri.parse(download));
        }
      }
    }
  }
  return const [];
}

Future<List<AppRelease>> _readFeed(Uri url) async => [
  for (final record in await _readJsonList(url))
    if (record is Map<String, Object?>)
      AppRelease.fromJson(record)
    else
      throw const FormatException('更新记录格式不正确。'),
];

Future<List<Object?>> _readJsonList(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final response = await getUpdateResponse(client, url);
    const timeout = Duration(seconds: 10);
    final body = await utf8.decoder.bind(response).join().timeout(timeout);
    final records = jsonDecode(body);
    if (records is! List) throw const FormatException('更新记录应为列表。');
    return records;
  } finally {
    client.close(force: true);
  }
}

Future<HttpClientResponse> getUpdateResponse(HttpClient client, Uri url) async {
  // GitHub 下载入口会重定向到实际附件。每一跳仍必须是 HTTPS。
  var destination = _httpsUrl(url);
  HttpClientResponse response;
  var redirects = 0;
  const timeout = Duration(seconds: 10);
  while (true) {
    final request = await client.getUrl(destination).timeout(timeout);
    request.followRedirects = false;
    response = await request.close().timeout(timeout);
    if (!response.isRedirect) break;
    final location = response.headers.value(HttpHeaders.locationHeader);
    if (location == null || redirects++ == 4) {
      throw const HttpException('更新渠道的跳转地址不可用。');
    }
    destination = _httpsUrl(destination.resolve(location));
    await response.drain<void>().timeout(timeout);
  }
  if (response.statusCode != HttpStatus.ok) {
    throw const HttpException('发布渠道暂时不可用。');
  }
  return response;
}
