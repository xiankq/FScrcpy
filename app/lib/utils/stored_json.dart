import 'dart:convert';
import 'dart:isolate';

Future<Object?> decodeStoredJson(List<int> bytes) =>
    parseStoredJson(bytes, (value) => value);

/// 小文件直接解码。大文件沿用 Flutter AssetBundle 的 50 KiB 分界，
/// 避免恢复历史数据时在界面线程展开整份 JSON。
Future<T> parseStoredJson<T>(List<int> bytes, T Function(Object?) parse) async {
  T decode() => parse(jsonDecode(utf8.decode(bytes)));
  return bytes.length < 50 * 1024 ? decode() : Isolate.run(decode);
}
