import 'package:fscrcpy/core/platform/bundled_server_files.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

/// 核验受控 Android 产物，并还原到应用私有运行目录。
class BundledServers {
  BundledServers({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  static const _prefix = 'assets/servers/';
  static const _ids = {
    'scrcpy',
    'companion',
    'arm64-v8a',
    'armeabi-v7a',
    'x86_64',
    'x86',
  };

  Future<BundledServerFiles> prepare(Directory dataDirectory) async {
    final manifest = _manifest(
      jsonDecode(
        await _bundle.loadString('${_prefix}manifest.json', cache: false),
      ),
    );
    final directory = Directory('${dataDirectory.path}/bundled_servers');
    final type = await FileSystemEntity.type(
      directory.path,
      followLinks: false,
    );
    if (type != FileSystemEntityType.notFound &&
        type != FileSystemEntityType.directory) {
      throw const FormatException(
        'Bundled server directory is not a directory',
      );
    }
    // 各产物独立核验。只有缓存缺失或内容不符时，才向引擎请求压缩包。
    final artifacts = <String, Uint8List>{};
    final replacements = <String, Uint8List>{};
    await Future.wait(
      manifest.map((artifact) async {
        final id = artifact.id;
        final file = File('${directory.path}/$id');
        final cached = await artifact.readVerified(file);
        if (cached != null) {
          artifacts[id] = cached;
          return;
        }
        final data = await _bundle.load('$_prefix$id.zlib');
        final bytes = await artifact.unpack(data);
        replacements[id] = bytes;
        artifacts[id] = bytes;
      }),
    );
    // 发布任何替换前先核验全部必需负载。
    if (replacements.isNotEmpty) {
      await directory.create(recursive: true);
      final staging = await directory.createTemp('.install-');
      try {
        final files = await Future.wait(
          replacements.entries.map(
            (entry) =>
                File('${staging.path}/${entry.key}')
                    .writeAsBytes(entry.value, flush: true),
          ),
        );
        for (final file in files) {
          await file.rename('${directory.path}/${file.uri.pathSegments.last}');
        }
      } finally {
        await staging.delete(recursive: true);
      }
    }
    // 调用方使用本次核验的字节，不再按路径重新读取可能已变化的缓存。
    return BundledServerFiles(artifacts);
  }

  List<_Artifact> _manifest(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['version'] is! int ||
        value['version'] != 1 ||
        value['artifacts'] is! List) {
      throw const FormatException('Invalid bundled server manifest');
    }
    final artifacts = <_Artifact>[];
    final seen = <String>{};
    for (final item in value['artifacts'] as List) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid bundled server artifact');
      }
      final id = item['id'];
      final size = item['size'];
      final hash = item['sha256'];
      if (id is! String ||
          !_ids.contains(id) ||
          !seen.add(id) ||
          item['file'] != '$id.zlib' ||
          size is! int ||
          size <= 0 ||
          size > 16 * 1024 * 1024 ||
          hash is! String ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(hash)) {
        throw const FormatException('Invalid bundled server artifact fields');
      }
      artifacts.add(_Artifact(id, size, hash));
    }
    if (seen.length != _ids.length) {
      throw const FormatException('Missing bundled server artifacts');
    }
    return artifacts;
  }
}

class _BoundedBytes implements Sink<List<int>> {
  _BoundedBytes(this.limit);

  final int limit;
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> data) {
    if (bytes.length + data.length > limit) {
      throw const FormatException('Bundled server exceeds its declared size');
    }
    bytes.add(data);
  }

  @override
  void close() {}
}

class _Artifact {
  const _Artifact(this.id, this.size, this.hash);

  final String id;
  final int size;
  final String hash;

  bool matches(List<int> bytes) =>
      bytes.length == size && sha256.convert(bytes).toString() == hash;

  Future<Uint8List> unpack(ByteData data) => Isolate.run(() {
    final output = _BoundedBytes(size);
    final decoder = ZLibDecoder().startChunkedConversion(output);
    decoder.add(Uint8List.sublistView(data));
    decoder.close();
    final bytes = output.bytes.takeBytes();
    if (!matches(bytes)) {
      throw FormatException('Bundled server size or SHA-256 mismatch: $id');
    }
    return bytes;
  });

  Future<Uint8List?> readVerified(File file) async {
    final type = await FileSystemEntity.type(file.path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return null;
    if (type != FileSystemEntityType.file) {
      throw FormatException('Invalid cached bundled server: $id');
    }
    return Isolate.run(() async {
      if (await file.length() != size) return null;
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in file.openRead()) {
        if (bytes.length + chunk.length > size) return null;
        bytes.add(chunk);
      }
      final contents = bytes.takeBytes();
      return matches(contents) ? contents : null;
    });
  }
}
