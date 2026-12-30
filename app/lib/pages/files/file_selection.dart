import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/widgets/file_browser.dart';

/// 选择锚点和焦点只属于当前目录，文件身份仍由页面在提交前核对。
FileSelection useFileSelection(String directory) {
  final selected = useState<Map<String, FileCatalogEntry>>({});
  final selecting = useState(false);
  final menu = useMemoized(liquid.GlassMenuController.new);
  final entries = useFocusNode(
    debugLabel: 'file-entries',
    canRequestFocus: false,
    skipTraversal: true,
  );
  return useMemoized(
    () => FileSelection._(selected, selecting, menu, entries),
    [directory],
  );
}

final class FileSelection {
  FileSelection._(
    this.selected,
    this.selecting,
    this.selectionMenu,
    this.entriesFocus,
  );
  final ValueNotifier<Map<String, FileCatalogEntry>> selected;
  final ValueNotifier<bool> selecting;
  final liquid.GlassMenuController selectionMenu;
  final FocusNode entriesFocus;
  String? _anchor, focused;

  void begin(FileCatalogEntry entry) {
    if (!fileCanManage(entry)) return;
    selecting.value = true;
    final path = entry.path!;
    _anchor = path;
    selected.value = {...selected.value, path: selected.value[path] ?? entry};
  }

  void drag(Iterable<String> paths, List<FileCatalogEntry> visible) {
    final entries = {for (final entry in visible) entry.path!: entry};
    selecting.value = true;
    _anchor = paths.lastOrNull;
    selected.value = {
      for (final path in paths) path: ?(selected.value[path] ?? entries[path]),
    };
  }

  void toggleEntry(FileCatalogEntry entry) {
    if (!fileCanManage(entry)) return;
    final entryPath = (entry.path ?? '');
    selecting.value = true;
    _anchor = entryPath;
    final next = Map.of(selected.value);
    if (next.containsKey(entryPath)) {
      next.remove(entryPath);
    } else {
      next[entryPath] = entry;
    }
    selected.value = next;
  }

  void exitSelection() {
    if (selectionMenu.isOpen) {
      selectionMenu.close();
      return;
    }
    _anchor = null;
    selected.value = {};
    selecting.value = false;
  }

  void selectRange(FileCatalogEntry entry, List<FileCatalogEntry> visible) {
    final paths = [for (final item in visible) item.path!];
    final end = paths.indexOf(entry.path ?? '');
    if (end < 0) return;
    final start = paths.indexOf(_anchor ?? '');
    final from = start < 0 ? end : start;
    selecting.value = true;
    _anchor = paths[from];
    selected.value = {
      for (final item in visible.sublist(
        math.min(from, end),
        math.max(from, end) + 1,
      ))
        item.path!: item,
    };
  }

  void selectAll(List<FileCatalogEntry> visible) {
    if (visible.isEmpty) return;
    selecting.value = true;
    selected.value = {for (final entry in visible) entry.path!: entry};
  }

  Widget shortcuts({
    required List<FileCatalogEntry> visible,
    required bool Function() ownsView,
    required void Function(List<FileCatalogEntry>) onDelete,
    required Widget child,
  }) {
    FileCatalogEntry? focusedEntry() =>
        visible.where((entry) => entry.path == focused).firstOrNull;

    void deleteByKeyboard() {
      final targets = selected.value.isNotEmpty
          ? selected.value.values.toList()
          : [?focusedEntry()];
      onDelete(targets);
    }

    /// Shift 加方向键：焦点照常移动，经过的条目连着选上。
    void extendSelection(TraversalDirection direction) {
      if (focusedEntry() case final current? when !selecting.value) {
        _anchor = current.path;
      }
      FocusManager.instance.primaryFocus?.focusInDirection(direction);
      // 焦点在本轮微任务里才真正移过去。
      scheduleMicrotask(() {
        if (!ownsView()) return;
        if (focusedEntry() case final entry?) selectRange(entry, visible);
      });
    }

    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (selecting.value) exitSelection();
        },
        SingleActivator(
          LogicalKeyboardKey.keyA,
          meta: apple,
          control: !apple,
        ): () =>
            selectAll(visible),
        const SingleActivator(LogicalKeyboardKey.delete): deleteByKeyboard,
        if (apple)
          const SingleActivator(LogicalKeyboardKey.backspace, meta: true):
              deleteByKeyboard,
        for (final (key, direction) in const [
          (LogicalKeyboardKey.arrowUp, TraversalDirection.up),
          (LogicalKeyboardKey.arrowDown, TraversalDirection.down),
          (LogicalKeyboardKey.arrowLeft, TraversalDirection.left),
          (LogicalKeyboardKey.arrowRight, TraversalDirection.right),
        ])
          SingleActivator(key, shift: true): () => extendSelection(direction),
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          // 还没有条目拿到焦点时，方向键先落到第一项，之后由系统按方向移动。
          if (event is KeyDownEvent &&
              node.hasPrimaryFocus &&
              (event.logicalKey == LogicalKeyboardKey.arrowDown ||
                  event.logicalKey == LogicalKeyboardKey.arrowRight)) {
            final entries = [
              for (final item in entriesFocus.descendants)
                if (item.canRequestFocus && !item.skipTraversal) item,
            ];
            if (entries.isEmpty) return KeyEventResult.ignored;
            entries.reduce((a, b) {
              final order = a.rect.top.compareTo(b.rect.top);
              return (order == 0 ? a.rect.left <= b.rect.left : order < 0)
                  ? a
                  : b;
            }).requestFocus();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: child,
      ),
    );
  }
}
