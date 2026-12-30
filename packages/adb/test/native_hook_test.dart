import 'dart:convert';
import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

import '../../../scripts/src/cargo.dart';
import '../../../scripts/src/native_bridge.dart';

Future<void> checkBridgeInputs() async {
  final root = Platform.script.resolve('../../../');
  final metadata = await cargoMetadata(Directory.fromUri(root), 'Cargo.toml');
  final supervisor = root.resolve(
    'target/debug/build/adb/out/interop-adb-supervisor',
  );
  for (final name in ['adb', 'scrcpy']) {
    final crates = [
      'adb',
      'adb/api',
      if (name == 'scrcpy') ...['scrcpy', 'scrcpy/api'],
      '$name/bridge',
    ];
    final inputs = bridgeInputs(metadata, [
      for (final crate in crates) root.resolve('rust/$crate/src/lib.rs'),
      root.resolve('rust/adb/api/build.rs'),
      root.resolve('rust/adb/api/supervisor/main.rs'),
      root.resolve('rust/adb/api/supervisor/protocol.rs'),
      supervisor,
    ]);
    final missing = {
      'Cargo.toml',
      'Cargo.lock',
      'rust-toolchain.toml',
      for (final crate in crates) 'rust/$crate/Cargo.toml',
      'rust/adb/api/build.rs',
      'rust/adb/api/supervisor/main.rs',
      'rust/adb/api/supervisor/protocol.rs',
    }.where((file) => !inputs.contains(root.resolve(file)));
    if (missing.isNotEmpty || inputs.contains(supervisor)) {
      throw StateError(
        '$name hook missing $missing or tracking the generated supervisor',
      );
    }
    if (name == 'adb' &&
        inputs.contains(root.resolve('rust/scrcpy/Cargo.toml'))) {
      throw StateError('The standalone ADB hook depends on scrcpy');
    }
  }
}

Future<void> main() async {
  await checkBridgeInputs();
  final work = await Directory.systemTemp.createTemp('adb-hook-test-');
  try {
    final package = Platform.script.resolve('../');
    final recordedUses = work.uri.resolve('recorded_uses.json');
    await File.fromUri(recordedUses).writeAsString('{}');
    final buildInput = BuildInputBuilder()
      ..config.setupBuild(linkingEnabled: true);
    final linkInput = LinkInputBuilder()
      ..setupLink(
        assets: [],
        assetsFromLinking: [],
        recordedUsesFile: recordedUses,
      );

    for (final (name, input) in [('build', buildInput), ('link', linkInput)]) {
      final output = work.uri.resolve('$name-output.json');
      input
        ..setupShared(
          packageName: 'adb',
          packageRoot: package,
          outputFile: output,
          outputDirectoryShared: work.uri,
        )
        ..addExtension(
          CodeAssetExtension(
            targetArchitecture: Architecture.x64,
            targetOS: OS.linux,
            linkModePreference: LinkModePreference.dynamic,
          ),
        );

      final config = File.fromUri(work.uri.resolve('$name-input.json'));
      await config.writeAsString(jsonEncode(input.json));
      final result = await Process.run(
        Platform.resolvedExecutable,
        [
          package.resolve('hook/$name.dart').toFilePath(),
          '--config',
          config.path,
        ],
        environment: {'RUSTUP_TOOLCHAIN': 'missing-adb-hook-test-toolchain'},
      );
      if (result.exitCode != 0) {
        throw StateError(
          'ADB $name hook attempted to build an unused library.',
        );
      }
      final json = jsonDecode(
        await File.fromUri(output).readAsString(),
      ) as Map<String, Object?>;
      final assets = json['assets'] as List<Object?>?;
      final linkAssets = json['assets_for_linking'] as Map<String, Object?>?;
      if (assets?.isNotEmpty == true || linkAssets?.isNotEmpty == true) {
        throw StateError('ADB $name hook emitted an unused library.');
      }
    }
  } finally {
    await work.delete(recursive: true);
  }
}
