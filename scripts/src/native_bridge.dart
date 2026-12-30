import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:flutter_rust_bridge_hooks/flutter_rust_bridge_hooks.dart';

import 'cargo.dart';

/// ADB 和 scrcpy 都通过 FRB 加载动态库。两者在同一个 Cargo 工作区
/// 编译，但只登记这次真正链接的本地 crate，避免 ADB 随 scrcpy 重编。
Future<void> buildNativeBridge(
  BuildInput input,
  HookOutputBuilder output,
) async {
  final root = input.packageRoot.resolve('../../');
  final rust = BuildOutputBuilder();
  final metadata = await cargoMetadata(Directory.fromUri(root), 'Cargo.toml');
  await FlutterRustBridgeNativeAssetsBuilder(
    cratePath: '../../rust/${input.packageName}/bridge',
    assetName: 'src/native/generated/frb_generated.io.dart',
    extraCargoBuildArgs: const ['--locked'],
    extraCargoEnvironmentVariables: {
      'CARGO_TARGET_DIR': metadata['target_directory'] as String,
    },
  ).run(input: input, output: rust);
  final built = rust.build();
  switch (output) {
    case BuildOutputBuilder():
      output.assets.code.addAll(built.assets.code);
    case LinkOutputBuilder():
      output.assets.code.addAll(built.assets.code);
  }
  output.dependencies.addAll(bridgeInputs(metadata, built.dependencies));
}

/// 用 Cargo 返回的目标入口匹配本次编译的 dep-info，清单位置由 Cargo 提供。
Set<Uri> bridgeInputs(
  Map<String, dynamic> metadata,
  Iterable<Uri> dependencies,
) {
  final root = Directory(metadata['workspace_root'] as String).uri;
  final inputs = {
    root.resolve('Cargo.toml'),
    root.resolve('Cargo.lock'),
    root.resolve('rust-toolchain.toml'),
    // Cargo dep-info 已列出 build.rs 声明的源码，排除嵌入库中的生成物。
    for (final file in dependencies)
      if (!file.path.endsWith('/out/interop-adb-supervisor')) file,
  };
  for (final package
      in (metadata['packages'] as List).cast<Map<String, dynamic>>()) {
    final targets = (package['targets'] as List).cast<Map<String, dynamic>>();
    if (targets.any(
      (t) => inputs.contains(Uri.file(t['src_path'] as String)),
    )) {
      inputs.add(Uri.file(package['manifest_path'] as String));
    }
  }
  return inputs;
}
