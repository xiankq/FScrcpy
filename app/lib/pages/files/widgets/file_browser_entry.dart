import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/pages/files/widgets/file_drag_source.dart';
import 'package:fscrcpy/pages/files/widgets/file_entry_tiles.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/widgets/drag_select.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 目录项统一处理选择与打开；网格和列表共用同一套准入判断。
class FileBrowserEntry extends StatelessWidget {
  const FileBrowserEntry({
    super.key,
    required this.device,
    required this.entry,
    required this.grid,
    required this.selected,
    required this.selectionActive,
    required this.onSelect,
    required this.onBeginSelect,
    required this.onSelectRange,
    required this.onOpenDirectory,
    required this.onContextMenu,
    this.onFocused,
    this.enabled = true,
  });

  final DeviceSnapshot device;
  final FileCatalogEntry entry;
  final bool grid, selected, selectionActive;
  final bool enabled;
  final ValueChanged<FileCatalogEntry> onSelect, onBeginSelect;

  /// 按住 Shift 点按：从上一个选中的条目连选到这里。
  final ValueChanged<FileCatalogEntry> onSelectRange;

  /// 鼠标右键的菜单，在 [Offset] 处展开。
  final void Function(FileCatalogEntry entry, Offset position) onContextMenu;

  /// 键盘焦点进入这个条目，供方向键连选和删除键使用。
  final ValueChanged<FileCatalogEntry>? onFocused;
  final ValueChanged<String> onOpenDirectory;

  @override
  Widget build(BuildContext context) {
    final folder = entry.isDirectory;
    final manageable = fileCanManage(entry);
    final openable = fileCanOpen(entry);
    final path = (entry.path ?? '');
    void select() {
      if (manageable) onSelect(entry);
    }

    void open() {
      final keyboard = HardwareKeyboard.instance;
      final apple =
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.iOS;
      if (manageable && keyboard.isShiftPressed) {
        onSelectRange(entry);
      } else if (manageable &&
          (apple ? keyboard.isMetaPressed : keyboard.isControlPressed)) {
        select();
      } else if (selectionActive) {
        select();
      } else if (enabled && openable) {
        if (folder) {
          onOpenDirectory(path);
        } else {
          FileDetailsRoute(deviceId: device.id, path: path).push<void>(context);
        }
      }
    }

    final Widget tile;
    if (folder) {
      tile = grid
          ? FolderGridTile(
              folder: entry,
              selected: selected,
              selectionActive: selectionActive,
              onTap: open,
            )
          : FolderListTile(
              folder: entry,
              selected: selected,
              selectionActive: selectionActive,
              onTap: open,
            );
    } else {
      tile = grid
          ? FileGridTile(
              device: device,
              file: entry,
              selected: selected,
              selectionActive: selectionActive,
              onTap: open,
            )
          : FileListTile(
              file: entry,
              selected: selected,
              selectionActive: selectionActive,
              onTap: open,
            );
    }
    return Semantics(
      selected: selectionActive ? selected : null,
      customSemanticsActions: manageable
          ? {
              CustomSemanticsAction(label: context.l10n.filesSelectItem): () =>
                  onBeginSelect(entry),
            }
          : null,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) {
          if (focused) onFocused?.call(entry);
        },
        child: GestureDetector(
          onSecondaryTapUp: (details) =>
              onContextMenu(entry, details.globalPosition),
          child: FileDragSource(
            deviceId: device.id,
            file: entry,
            child: manageable ? DragSelectItem(id: path, child: tile) : tile,
          ),
        ),
      ),
    );
  }
}
