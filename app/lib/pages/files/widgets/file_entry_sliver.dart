import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/grouped_list_segment.dart';
import 'package:fscrcpy/widgets/list_row.dart';

/// 宫格项之间的间距（Ardot F1 2:1321 目录宫格：行列间距 8）。
const _gridGap = DesignTokens.spacingSm;

/// 宫格项的最小宽度：手机参考宽度 370 排四列（Ardot 宫格缩略项 37:2067 宽 86）。
const _minimumGridTile = 80.0;
const _wideGridTile = 112.0;

class FileEntrySliver extends StatelessWidget {
  const FileEntrySliver({
    super.key,
    required this.entries,
    required this.viewMode,
    required this.builder,
  });

  final List<FileCatalogEntry> entries;
  final FileViewMode viewMode;
  final Widget Function(FileCatalogEntry entry, bool grid) builder;

  @override
  Widget build(BuildContext context) {
    if (viewMode == FileViewMode.list) {
      final indices = {
        for (final (index, entry) in entries.indexed)
          if (entry.path case final path?) ValueKey(path): index,
      };
      return SliverList.builder(
        itemCount: entries.length,
        findChildIndexCallback: (key) => indices[key],
        itemBuilder: (context, index) {
          final row = builder(entries[index], false);
          return GroupedListSegment.at(
            key: row.key,
            index: index,
            count: entries.length,
            separatorIndent: tileRowSeparatorIndent,
            child: row,
          );
        },
      );
    }
    return SliverLayoutBuilder(
      builder: (context, constraints) => _grid(
        // 外层已扣掉页边距，补回来和骨架用同一个口径。
        fileGridColumnCount(
          context,
          constraints.crossAxisExtent + DesignTokens.componentPagePadding * 2,
        ),
      ),
    );
  }

  Widget _grid(int columns) {
    final rowCount = (entries.length + columns - 1) ~/ columns;
    return SliverList.builder(
      itemCount: rowCount,
      itemBuilder: (context, rowIndex) {
        final start = rowIndex * columns;
        final end = (start + columns).clamp(0, entries.length);
        return Padding(
          padding: EdgeInsets.only(
            bottom: rowIndex == rowCount - 1 ? 0 : _gridGap,
          ),
          child: Row(
            key: ValueKey(('file-grid-row', rowIndex)),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var column = 0; column < columns; column++) ...[
                if (column > 0) const SizedBox(width: _gridGap),
                Expanded(
                  child: start + column < end
                      ? builder(entries[start + column], true)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// 文字放大时减少列数，让日期、扩展名和文件尾号仍能被识别。
int fileGridColumnCount(BuildContext context, double paneWidth) {
  final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
  final available = (paneWidth - DesignTokens.componentPagePadding * 2).clamp(
    1.0,
    double.infinity,
  );
  return math.max(
    1,
    ((available + _gridGap) / (_gridTileWidth(available) * scale + _gridGap))
        .floor(),
  );
}

/// 宽窗格里缩略也跟着放大一些，不排成一墙小图标。
double _gridTileWidth(double available) =>
    available < DesignTokens.componentPageMaxWidth
    ? _minimumGridTile
    : _wideGridTile;
