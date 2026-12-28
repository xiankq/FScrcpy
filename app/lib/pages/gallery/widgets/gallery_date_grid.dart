import 'dart:math' as math;

import 'package:flutter/rendering.dart' show SliverGridRegularTileLayout;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/pages/gallery/widgets/gallery_media_tile.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';

/// 日期组头（Ardot F6 2:1429）：`headline` + `text-secondary`，左右 16，上 16、下 8；
/// 缩略图通栏排列。
const _headerPadding = EdgeInsets.fromLTRB(
  DesignTokens.componentPagePadding,
  DesignTokens.spacingLg,
  DesignTokens.componentPagePadding,
  DesignTokens.spacingSm,
);

/// Keep one lazy viewport for both date headings and thumbnail rows.
class GalleryDateGrid extends HookWidget {
  const GalleryDateGrid({
    super.key,
    required this.device,
    required this.entries,
    required this.delegate,
    required this.selected,
    required this.onTap,
    required this.onSelectDay,
    this.onContextMenu,
    this.selectionActive = false,
    this.loading = false,
  });

  final DeviceSnapshot device;
  final List<FileCatalogEntry> entries;
  final SliverGridDelegateWithMaxCrossAxisExtent delegate;
  final Set<String> selected;
  final ValueChanged<FileCatalogEntry> onTap;

  /// 选中或取消日期标题下的整组。
  final void Function(List<FileCatalogEntry> day, bool select) onSelectDay;
  final void Function(FileCatalogEntry entry, Offset position)? onContextMenu;
  final bool selectionActive;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final groups = useMemoized(() {
      final days = <DateTime?, List<FileCatalogEntry>>{};
      for (final file in entries) {
        final seconds = file.modified;
        final day = seconds == null || seconds <= 0
            ? null
            : DateUtils.dateOnly(
                DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
              );
        days.putIfAbsent(day, () => []).add(file);
      }
      return days;
    }, [entries]);
    final year = DateTime.now().year;

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final layout =
            delegate.getLayout(constraints) as SliverGridRegularTileLayout;
        final columns = layout.crossAxisCount;
        if (loading) {
          return SliverToBoxAdapter(
            child: LoadingSkeleton(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _dateHeading(context),
                  for (var row = 0; row < 4; row++)
                    _thumbnailRow(
                      layout,
                      first: row == 0,
                      children: List.filled(
                        columns,
                        const SkeletonBlock(radius: 0),
                      ),
                    ),
                ],
              ),
            ),
          );
        }
        return HookBuilder(
          builder: (context) {
            final rows = useMemoized(
              () => [
                for (final MapEntry(key: date, value: files)
                    in groups.entries) ...[
                  (day: date, start: -1, files: files),
                  for (var start = 0; start < files.length; start += columns)
                    (day: date, start: start, files: files),
                ],
              ],
              [groups, columns],
            );
            return SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final row = rows[index];
                if (row.start < 0) {
                  final day = row.day;
                  final selectable = [
                    for (final file in row.files)
                      if (file.canOpen && file.path?.isNotEmpty == true) file,
                  ];
                  final all =
                      selectable.isNotEmpty &&
                      selectable.every((file) => selected.contains(file.path));
                  return _dateHeading(
                    context,
                    day == null
                        ? context.l10n.galleryDateUnknown
                        : day.year == year
                        ? context.l10n.galleryDate('${day.month}', '${day.day}')
                        : context.l10n.galleryDateWithYear(
                            '${day.year}',
                            '${day.month}',
                            '${day.day}',
                          ),
                    // 浏览时不出按钮；进了选择态，每一天才能整组勾选。
                    !selectionActive || selectable.isEmpty
                        ? null
                        : AppButton(
                            role: AppButtonRole.text,
                            size: AppButtonSize.section,
                            label: day == null
                                ? all
                                      ? context.l10n.galleryDeselectGroup
                                      : context.l10n.gallerySelectGroup
                                : all
                                ? context.l10n.galleryDeselectDay
                                : context.l10n.gallerySelectDay,
                            onPressed: () => onSelectDay(selectable, !all),
                          ),
                  );
                }
                final end = math.min(row.files.length, row.start + columns);
                return _thumbnailRow(
                  layout,
                  first: row.start == 0,
                  children: [
                    for (final file in row.files.getRange(row.start, end))
                      GalleryMediaTile(
                        key: ValueKey(file.path),
                        file: file,
                        device: device,
                        selected: selected.contains(file.path),
                        selectionActive: selectionActive,
                        onTap: () => onTap(file),
                        onContextMenu: onContextMenu == null
                            ? null
                            : (position) => onContextMenu!(file, position),
                      ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _thumbnailRow(
    SliverGridRegularTileLayout layout, {
    required bool first,
    required List<Widget> children,
  }) => Padding(
    padding: EdgeInsets.only(top: first ? 0 : delegate.mainAxisSpacing),
    child: Row(
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) SizedBox(width: delegate.crossAxisSpacing),
          SizedBox.square(dimension: layout.childCrossAxisExtent, child: child),
        ],
      ],
    ),
  );
}

Widget _dateHeading(BuildContext context, [String? label, Widget? action]) {
  final line = Text(
    label ?? '\u00a0',
    style: AppTypography.of(context).sectionTitle
        .copyWith(color: AppColors.of(context).textSecondary),
  );
  return Padding(
    padding: _headerPadding,
    child: label == null
        ? Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [line, const SkeletonLine(fraction: 0.25)],
          )
        : Row(
            children: [
              Expanded(child: Semantics(header: true, child: line)),
              ?action,
            ],
          ),
  );
}
