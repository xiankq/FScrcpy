import 'dart:io';

import 'package:flutter/services.dart';

/// Real fonts for the audit. flutter_test otherwise draws every glyph with the
/// square "FlutterTest" font, which makes width measurements meaningless.
///
/// Latin/Cyrillic/Greek come from one primary family, CJK from per-script
/// fallback families, mirroring how Android resolves `sans-serif` (Roboto)
/// plus Noto CJK. CJK glyphs are full-width in every CJK font, so the exact
/// face matters little; Latin width does matter, so the primary face is
/// selectable with `LAYOUT_AUDIT_FONT=sf|roboto|/path/to/font.ttf`.
final class AuditFonts {
  AuditFonts._(this.primaryName, this.loaded, this.missing);

  static const primaryFamily = 'AuditSans';
  static const scFamily = 'AuditCjkSc';
  static const jaFamily = 'AuditCjkJa';
  static const koFamily = 'AuditCjkKo';
  static const lastResortFamily = 'AuditLastResort';

  /// Human readable description of the primary face.
  final String primaryName;

  /// family -> files actually loaded.
  final Map<String, List<String>> loaded;

  /// Font files that were looked for but not found.
  final List<String> missing;

  bool get usable => loaded.containsKey(primaryFamily);

  /// Fallback order for the theme, CJK script of the locale first.
  List<String> fallbackFor(String languageCode) {
    final order = switch (languageCode) {
      'ja' => [jaFamily, scFamily, koFamily],
      'ko' => [koFamily, scFamily, jaFamily],
      _ => [scFamily, jaFamily, koFamily],
    };
    return [
      for (final family in [...order, lastResortFamily])
        if (loaded.containsKey(family)) family,
    ];
  }

  static Future<AuditFonts> load() async {
    final loaded = <String, List<String>>{};
    final missing = <String>[];
    final choice = Platform.environment['LAYOUT_AUDIT_FONT']?.trim() ?? '';
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? _flutterRootFromTester();
    final roboto = [
      for (final weight in ['Light', 'Regular', 'Medium', 'Bold', 'Black'])
        '$flutterRoot/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf',
    ];
    const sf = ['/System/Library/Fonts/SFNS.ttf'];

    Future<bool> family(String name, List<String> paths) async {
      final present = <String>[];
      for (final path in paths) {
        if (File(path).existsSync()) {
          present.add(path);
        } else {
          missing.add(path);
        }
      }
      if (present.isEmpty) return false;
      final loader = FontLoader(name);
      for (final path in present) {
        loader.addFont(File(path).readAsBytes().then(ByteData.sublistView));
      }
      await loader.load();
      loaded[name] = present;
      return true;
    }

    var primaryName = '';
    switch (choice) {
      case '' || 'sf':
        // SF Pro is the widest common UI face (macOS/iOS); fall back to
        // Roboto, which ships with every Flutter SDK, elsewhere.
        if (await family(primaryFamily, sf)) {
          primaryName = 'SF Pro (SFNS.ttf, variable)';
        } else if (choice == '' && await family(primaryFamily, roboto)) {
          primaryName = 'Roboto (Flutter material_fonts)';
        }
      case 'roboto':
        if (await family(primaryFamily, roboto)) {
          primaryName = 'Roboto (Flutter material_fonts)';
        }
      default:
        if (await family(primaryFamily, [choice])) primaryName = choice;
    }
    // The macOS theme names the system font directly, so desktop sizes need the
    // same face registered under that name.
    await family('.AppleSystemUIFont', loaded[primaryFamily] ?? const []);
    await family(scFamily, [
      '/System/Library/Fonts/Hiragino Sans GB.ttc',
      '/System/Library/Fonts/STHeiti Medium.ttc',
    ]);
    await family(jaFamily, [
      '/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc',
      '/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc',
    ]);
    await family(koFamily, ['/System/Library/Fonts/AppleSDGothicNeo.ttc']);
    await family(lastResortFamily, ['/Library/Fonts/Arial Unicode.ttf']);
    return AuditFonts._(primaryName, loaded, missing);
  }

  static String _flutterRootFromTester() {
    // .../flutter/bin/cache/artifacts/engine/<platform>/flutter_tester
    final parts = Platform.resolvedExecutable.split(Platform.pathSeparator);
    final cache = parts.lastIndexOf('cache');
    if (cache < 2) return '';
    return parts.sublist(0, cache - 1).join(Platform.pathSeparator);
  }
}
