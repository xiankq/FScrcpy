import 'dart:convert';

import 'package:fscrcpy/core/devices/models/remote_display.dart';

/// 只解析 scrcpy 5.2 的清单段。名称可能含逗号和引号，不能按逗号分列。
List<RemoteDisplay> parseRemoteDisplays(String output) {
  final lines = const LineSplitter().convert(output);
  final header = lines.indexWhere(
    (line) => line.trim().endsWith('List of displays:'),
  );
  if (header < 0) throw const FormatException('Missing display list');
  final row = RegExp(r'^--display-id=(\d+)\s+\((.*)\)$');
  final description = RegExp(
    r'^(\d+)x(\d+)(?: (\d+)dpi)?(?:, ([a-z]+))?(?:, "(.*)")?$',
  );
  final result = <RemoteDisplay>[];
  final ids = <int>{};
  for (final raw in lines.skip(header + 1)) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line == '(none)' && result.isEmpty) return const [];
    final match = row.firstMatch(line);
    final id = int.tryParse(match?[1] ?? '');
    if (match == null || id == null || id > 0x7fffffff || !ids.add(id)) {
      throw const FormatException('Invalid display identity');
    }
    final fields = description.firstMatch(match[2]!);
    int? number(int index) => int.tryParse(fields?[index] ?? '');
    final width = number(1), height = number(2);
    if (match[2] != 'display info unavailable' &&
        (width == null || height == null || width <= 0 || height <= 0)) {
      throw const FormatException('Invalid display description');
    }
    result.add((
      id: id,
      width: width,
      height: height,
      density: number(3),
      type: fields?[4],
      name: fields?[5],
    ));
  }
  if (result.isEmpty) throw const FormatException('Incomplete display list');
  return List.unmodifiable(result);
}
