import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/platform/app_release.dart';

void main() {
  final entry = Uri.parse('https://github.com/project/app/releases/latest');
  final asset = Uri.parse('https://release-assets.githubusercontent.com/feed');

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
