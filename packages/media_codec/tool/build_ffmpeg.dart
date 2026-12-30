import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math';

import 'package:args/args.dart';
import 'package:collection/collection.dart';
import 'package:path/path.dart' as p;

import 'sources.dart';

const macosDeploymentTarget = '10.15';
const iosDeploymentTarget = '13.0';

String unix(String path) => path.replaceAll('\\', '/');
String mesonValue(String value) => "'${unix(value).replaceAll("'", "\\'")}'";
String capture(
  String cmd,
  List<String> args, {
  String? cwd,
  Encoding encoding = systemEncoding,
}) {
  final result = Process.runSync(
    cmd,
    args,
    workingDirectory: cwd,
    stdoutEncoding: encoding,
  );
  if (result.exitCode != 0) {
    throw ProcessException(
      cmd,
      args,
      result.stderr.toString(),
      result.exitCode,
    );
  }
  return (result.stdout as String).trim();
}

final hostArm = {
  Abi.macosArm64,
  Abi.linuxArm64,
  Abi.windowsArm64,
}.contains(Abi.current());

String defaultPrefix(String platform, String arch, String sdk) => p.join(
  cacheRoot,
  'ffmpeg',
  '${sdk == "iphonesimulator" ? "ios-simulator" : platform}-$arch',
);

Json configuration(
  String platform,
  String arch,
  String sdk, {
  String ndk = '',
  int api = 24,
}) {
  final lock = sourceLock('ffmpeg');
  final identity = <String, dynamic>{
    ...lock,
    'patches': verifiedPatches(lock),
    'dependencies': {
      'dav1d': sourceLock('dav1d'),
      if (platform == 'linux')
        'nv-codec-headers': sourceLock('nv-codec-headers'),
    },
    'platform': platform,
    'arch': arch,
    'sdk': sdk,
    'api': platform == 'android' ? api : null,
  };
  final dav1d = [
    "--default-library=static",
    "--buildtype=release",
    "-Db_staticpic=true",
    "-Db_ndebug=true",
    "-Denable_tools=false",
    "-Denable_tests=false",
    "-Denable_examples=false",
    "-Denable_docs=false",
  ];
  final options = [
    "--disable-everything",
    "--disable-autodetect",
    "--pkg-config=pkg-config",
    "--pkg-config-flags=--static",
    "--disable-programs",
    "--disable-doc",
    "--disable-debug",
    "--disable-network",
    "--disable-avformat",
    "--disable-avdevice",
    "--disable-avfilter",
    "--disable-swresample",
    "--enable-avcodec",
    "--enable-avutil",
    "--enable-swscale",
    "--enable-static",
    "--disable-shared",
    "--enable-pic",
    "--enable-decoder=h264,hevc,av1,vp8,vp9,libdav1d",
    "--enable-libdav1d",
    "--enable-parser=h264,hevc,av1,vp8,vp9",
    "--enable-bsf=h264_mp4toannexb,hevc_mp4toannexb,extract_extradata",
    "--disable-gpl",
    "--disable-nonfree",
    "--disable-version3",
    "--enable-optimizations",
  ];
  final family = {'x64': 'x86_64', 'arm64': 'aarch64', 'arm': 'arm'}[arch]!;
  final binaries = <String, String>{};
  final flags = <String>[];
  switch (platform) {
    case 'linux':
      if (arch != (hostArm ? 'arm64' : 'x64')) {
        throw UnsupportedError('Build Linux natively');
      }
      options.addAll([
        "--enable-vaapi",
        "--enable-libdrm",
        "--enable-ffnvcodec",
        "--enable-cuda",
        "--enable-nvdec",
        "--enable-hwaccel=h264_vaapi,hevc_vaapi,av1_vaapi,vp8_vaapi,vp9_vaapi",
        "--enable-hwaccel=h264_nvdec,hevc_nvdec,av1_nvdec,vp8_nvdec,vp9_nvdec",
      ]);
    case 'windows':
      dav1d.add('-Db_vscrt=md');
      final triple = arch == 'arm' ? 'armv7' : family;
      identity['dav1dCompiler'] = 'clang-cl --target=$triple-pc-windows-msvc';
      options.addAll([
        '--toolchain=msvc',
        '--target-os=win32',
        '--extra-cflags=-MD',
        '--arch=$family',
        '--enable-d3d11va',
        // FFmpeg 通过 va 启用共享对象，通过 va2 提供硬件设备上下文。
        '--enable-hwaccel=h264_d3d11va,h264_d3d11va2,hevc_d3d11va,hevc_d3d11va2,av1_d3d11va,av1_d3d11va2,vp9_d3d11va,vp9_d3d11va2',
        if (arch != 'x64') '--as=clang --target=$triple-pc-windows-msvc',
      ]);
    case 'android':
      if (ndk.isEmpty || !Directory(ndk).existsSync()) {
        throw ArgumentError('Pass --ndk pointing to an installed Android NDK');
      }
      final host = {
        'linux': 'linux',
        'macos': 'darwin',
        'windows': 'windows',
      }[Platform.operatingSystem]!;
      final tools = p.join(
        ndk,
        'toolchains/llvm/prebuilt',
        '$host-x86_64',
        'bin',
      );
      final triple = arch == 'arm'
          ? 'armv7a-linux-androideabi'
          : '$family-linux-android';
      final suffix = Platform.isWindows ? '.cmd' : '';
      binaries.addAll({
        'c': p.join(tools, '$triple$api-clang$suffix'),
        'ar': p.join(tools, 'llvm-ar'),
        'strip': p.join(tools, 'llvm-strip'),
      });
      options.addAll([
        '--target-os=android',
        '--enable-cross-compile',
        '--arch=$family',
        '--cc=${binaries["c"]}',
        '--cxx=${p.join(tools, "$triple$api-clang++$suffix")}',
        '--ar=${binaries["ar"]}',
        '--ranlib=${p.join(tools, "llvm-ranlib")}',
        '--strip=${binaries["strip"]}',
        '--enable-jni',
        '--enable-mediacodec',
        '--enable-decoder=h264_mediacodec,hevc_mediacodec,av1_mediacodec,vp8_mediacodec,vp9_mediacodec',
      ]);
    case 'ios' || 'macos':
      String xcrun(String platform, [String? tool]) => capture('xcrun', [
        '--sdk',
        platform,
        if (tool == null) '--show-sdk-path' else ...['--find', tool],
      ]);
      final apple = arch == 'arm64' ? 'arm64' : 'x86_64';
      final minimum = platform == 'macos'
          ? macosDeploymentTarget
          : iosDeploymentTarget;
      final target =
          '$apple-apple-$platform$minimum${sdk == "iphonesimulator" ? "-simulator" : ""}';
      if (arch == 'x64') {
        // NASM 不读取 Clang 的 -target。用 NASMENV 为 dav1d 和 FFmpeg 声明相同的 Mach-O 平台。
        final system = platform == 'macos' ? 'macos' : 'iossimulator';
        identity['nasmEnv'] =
            '|--pragma|macho build_version $system,${minimum.replaceAll(".", ",")}';
      }
      final sysroot = xcrun(sdk);
      binaries.addAll({
        for (final name in ['c', 'ar', 'strip'])
          name: xcrun(sdk, name == 'c' ? 'clang' : name),
      });
      flags.addAll(['-target', target, '-isysroot', sysroot]);
      // 代码生成器在宿主运行，不能继承 iOS 模拟器的目标 SDK。
      final hostFlags =
          '-target ${hostArm ? "arm64" : "x86_64"}-apple-macos11.0 -isysroot ${xcrun("macosx")}';
      options.addAll([
        '--host-cc=${xcrun("macosx", "clang")}',
        '--host-cflags=$hostFlags',
        '--host-ldflags=$hostFlags',
        '--target-os=darwin',
        '--enable-cross-compile',
        '--arch=$apple',
        '--cc=${binaries["c"]}',
        '--sysroot=$sysroot',
        '--extra-cflags=-target $target',
        '--extra-ldflags=-target $target',
        '--enable-videotoolbox',
        '--enable-hwaccel=h264_videotoolbox,hevc_videotoolbox,av1_videotoolbox,vp9_videotoolbox',
      ]);
  }
  identity['options'] = options;
  identity['dav1dOptions'] = dav1d;
  if (binaries.isNotEmpty) {
    final args = flags.map(mesonValue).join(', ');
    identity['dav1dCrossFile'] = [
      '[binaries]',
      for (final e in binaries.entries) '${e.key} = ${mesonValue(e.value)}',
      '[host_machine]',
      "system = '${platform == 'android' ? 'android' : 'darwin'}'",
      "cpu_family = '$family'",
      "cpu = '$family'",
      "endian = 'little'",
      '[properties]',
      'needs_exe_wrapper = true',
      '[built-in options]',
      'c_args = [$args]',
      'c_link_args = [$args]',
      '',
    ].join('\n');
  }
  return identity;
}

bool installed(String prefix, Json identity) {
  final receipt = p.join(prefix, 'media-codec-build.json');
  if (!File(receipt).existsSync() ||
      !const DeepCollectionEquality().equals(readJson(receipt), identity)) {
    return false;
  }
  return [
    for (final lib in ['avcodec', 'avutil', 'swscale', 'dav1d'])
      identity['platform'] == 'windows' ? 'lib/$lib.lib' : 'lib/lib$lib.a',
    'include/libavcodec/avcodec.h',
    'include/libswscale/swscale.h',
    'include/libavutil/avutil.h',
    for (final name in mediaNotices(identity)) 'share/media_codec/$name',
  ].every((name) {
    final file = File(p.join(prefix, name));
    return file.existsSync() && file.lengthSync() > 0;
  });
}

Map<String, String> windowsEnvironment(String arch, Directory work) {
  if (!Platform.isWindows) {
    throw UnsupportedError('Windows builds require MSVC');
  }
  final env = Map.of(Platform.environment);
  if (env.containsKey('WINDOWSSDKDIR') &&
      Process.runSync('where.exe', ['cl.exe']).exitCode == 0) {
    return env;
  }
  final finder = p.join(
    env['PROGRAMFILES(X86)'] ?? r'C:\Program Files (x86)',
    r'Microsoft Visual Studio\Installer\vswhere.exe',
  );
  final native = arch == 'arm64' && hostArm;
  final vs = capture(finder, [
    '-latest',
    '-products',
    '*',
    '-requires',
    'Microsoft.VisualStudio.Component.VC.Tools.${native ? "ARM64" : "x86.x64"}',
    '-property',
    'installationPath',
  ]);
  final vcvars = p.join(vs, r'VC\Auxiliary\Build\vcvarsall.bat');
  if (!File(vcvars).existsSync()) {
    throw StateError('Install Visual Studio C++ build tools');
  }
  final target = arch == 'x64' || native ? arch : 'x64_$arch';
  final script = File(p.join(work.path, 'msvc.cmd'))
    ..writeAsStringSync(
      '@echo off\r\ncall "$vcvars" $target >nul || exit /b 1\r\nset\r\n',
    );
  final output = Process.runSync(
    env['COMSPEC'] ?? 'cmd.exe',
    ['/d', '/u', '/c', p.basename(script.path)],
    workingDirectory: work.path,
    stdoutEncoding: null,
    stderrEncoding: null,
  );
  if (output.exitCode != 0) {
    throw StateError('Cannot initialize MSVC for $arch');
  }
  final bytes = output.stdout as List<int>;
  final text = String.fromCharCodes([
    for (var i = 0; i + 1 < bytes.length; i += 2) bytes[i] + 256 * bytes[i + 1],
  ]);
  for (final line in const LineSplitter().convert(text)) {
    final split = line.indexOf('=');
    if (split > 0) {
      env[line.substring(0, split).toUpperCase()] = line.substring(split + 1);
    }
  }
  if (!env.containsKey('WINDOWSSDKDIR')) {
    throw StateError('Install the Windows SDK');
  }
  return env;
}

Future<void> build(String prefix, Json identity, int jobs) async {
  if (installed(prefix, identity)) return;
  final platform = identity['platform'] as String;
  final arch = identity['arch'] as String;
  final windows = platform == 'windows';
  final dependencies = identity['dependencies'] as Json;
  final archives = <String, File>{
    for (final e in {'FFmpeg': sourceLock('ffmpeg'), ...dependencies}.entries)
      e.key: await verifiedArchive(e.key, e.value as Json),
  };
  final work = Directory.systemTemp.createTempSync('media_codec_');
  try {
    final env = windows
        ? windowsEnvironment(arch, work)
        : Map.of(Platform.environment);
    // Xcode 同时导出多个 SDK 的部署目标，导致 Meson 的宿主编译器探测失败。
    // Apple 交叉编译所需 SDK 和工具已由 configuration 显式指定。
    if (platform == 'ios' || platform == 'macos') {
      env.removeWhere(
        (key, _) =>
            !const {'PATH', 'HOME', 'TMPDIR', 'DEVELOPER_DIR'}.contains(key),
      );
      if (identity['nasmEnv'] case final String options) {
        env['NASMENV'] = options;
      }
    }
    final log = File('$prefix.log')..writeAsStringSync('');
    stderr.writeln(
      'Building FFmpeg and dav1d for $platform/$arch. Log: ${log.path}',
    );
    Future<void> run(List<String> args, {String? cwd}) async {
      final stream = log.openWrite(mode: FileMode.append);
      try {
        stream.writeln(jsonEncode(args));
        final proc = await Process.start(
          args.first,
          args.skip(1).toList(),
          workingDirectory: cwd ?? work.path,
          environment: env,
          includeParentEnvironment: false,
        );
        await proc.stdin.close();
        await Future.wait([
          proc.stdout.forEach(stream.add),
          proc.stderr.forEach(stream.add),
        ]);
        final status = await proc.exitCode;
        if (status != 0) {
          throw ProcessException(
            args.first,
            args.skip(1).toList(),
            'See ${log.path}',
            status,
          );
        }
      } finally {
        await stream.close();
      }
    }

    // 只缓存校验过的归档。源码展开和补丁应用都在这次构建的临时目录中完成。
    for (final entry in archives.entries) {
      final dir = Directory(p.join(work.path, entry.key))..createSync();
      await run([
        'tar',
        '-xzf',
        entry.value.path,
        '--strip-components=1',
        '-C',
        dir.path,
      ]);
    }
    final source = p.join(work.path, 'FFmpeg');
    for (final patch in (identity['patches'] as List).cast<Json>()) {
      final path = p.join(thirdParty, patch['file'] as String);
      await run(['git', 'apply', '--check', path], cwd: source);
      await run(['git', 'apply', path], cwd: source);
    }
    final install = Directory(prefix);
    final replace = install.existsSync() && install.listSync().isNotEmpty;
    if (replace &&
        !File(p.join(prefix, 'media-codec-build.json')).existsSync() &&
        !p.isWithin(p.join(cacheRoot, 'ffmpeg'), prefix)) {
      throw StateError('Refusing to replace unrelated files in $prefix');
    }
    var make = 'make';
    var bash = 'bash';
    if (windows) {
      final bin =
          env['MEDIA_CODEC_MSYS2_BIN'] ??
          p.dirname(
            capture('where.exe', ['make.exe']).split('\n').first.trim(),
          );
      if (!File(p.join(bin, 'msys-2.0.dll')).existsSync()) {
        throw StateError('Install MSYS2 make');
      }
      make = p.join(bin, 'make.exe');
      bash = p.join(bin, 'bash.exe');
      env['CC'] = identity['dav1dCompiler'] as String;
    }
    final cross = identity['dav1dCrossFile'] as String?;
    if (cross != null) {
      File(p.join(work.path, 'cross.ini')).writeAsStringSync(cross);
    }
    await run(['pkg-config', '--version']);
    await run([
      'meson',
      'setup',
      'build',
      'dav1d',
      '--prefix=$prefix',
      '--libdir=lib',
      ...(identity['dav1dOptions'] as List).cast<String>(),
      if (cross != null) ...['--cross-file', 'cross.ini'],
    ]);
    await run(['meson', 'compile', '-C', 'build', '-j', '$jobs']);
    if (replace) install.deleteSync(recursive: true);
    await run(['meson', 'install', '-C', 'build', '--no-rebuild']);
    if (windows) {
      File(p.join(prefix, 'lib/libdav1d.a'))
          .copySync(p.join(prefix, 'lib/dav1d.lib'));
    }
    final nv = Directory(
      p.join(work.path, 'nv-codec-headers/include/ffnvcodec'),
    );
    if (nv.existsSync()) {
      await run([
        make,
        'install',
        'PREFIX=$prefix',
      ], cwd: p.join(work.path, 'nv-codec-headers'));
    }
    final pc = unix(p.join(prefix, 'lib/pkgconfig'));
    if (platform == 'linux') {
      // Linux 还需要发行版的 libva 和 libdrm。
      env['PKG_CONFIG_PATH'] = [pc, ?env['PKG_CONFIG_PATH']].join(':');
    } else {
      // 交叉编译只能使用目标前缀内的元数据。
      env.remove('PKG_CONFIG_PATH');
      env.remove('PKG_CONFIG_SYSROOT_DIR');
      // MSYS2 的 pkg-config 把盘符后的冒号当作搜索路径分隔符。
      env['PKG_CONFIG_LIBDIR'] = windows
          ? capture(p.join(p.dirname(bash), 'cygpath.exe'), ['-u', pc])
          : pc;
    }
    final output = Directory(p.join(work.path, 'build-ffmpeg'))..createSync();
    await run([
      bash,
      unix(p.join(source, 'configure')),
      '--prefix=${unix(prefix)}',
      ...(identity['options'] as List).cast<String>(),
    ], cwd: output.path);
    await run([make, '-j$jobs'], cwd: output.path);
    await run([make, 'install'], cwd: output.path);
    final notices = Directory(p.join(prefix, 'share/media_codec'))
      ..createSync(recursive: true);
    void copy(String from, String to) {
      final target = File(p.join(notices.path, to));
      target.parent.createSync(recursive: true);
      File(from).copySync(target.path);
    }

    for (final name in ['COPYING.LGPLv2.1', 'LICENSE.md']) {
      copy(p.join(source, name), name);
    }
    copy(p.join(work.path, 'dav1d/COPYING'), 'dav1d-COPYING');
    if (nv.existsSync()) {
      final headers =
          nv
              .listSync()
              .whereType<File>()
              .where((file) => file.path.endsWith('.h'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      final copyright = headers.map((file) {
        final text = file.readAsStringSync();
        final end = text.indexOf('*/');
        if (end < 0) throw FormatException('Missing copyright in ${file.path}');
        return '${p.basename(file.path)}\n${text.substring(0, end + 2)}';
      });
      File(p.join(notices.path, 'nv-codec-headers-COPYING'))
          .writeAsStringSync('${copyright.join("\n\n")}\n');
    }
    for (final name in ['ffmpeg', ...dependencies.keys]) {
      copy(p.join(thirdParty, '$name.lock.json'), '$name-source.json');
    }
    for (final patch in (identity['patches'] as List).cast<Json>()) {
      final name = patch['file'] as String;
      copy(p.join(thirdParty, name), name);
    }
    copy(p.join(output.path, 'config.h'), 'ffmpeg-config.h');
    copy(p.join(output.path, 'config_components.h'), 'ffmpeg-components.h');
    File(p.join(prefix, 'media-codec-build.json')).writeAsStringSync(
      '${const JsonEncoder.withIndent("  ").convert(identity)}\n',
    );
  } finally {
    work.deleteSync(recursive: true);
  }
}

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'platform',
      allowed: ['macos', 'ios', 'android', 'linux', 'windows'],
    )
    ..addOption('arch', allowed: ['x64', 'arm64', 'arm'])
    ..addOption('api', defaultsTo: '24')
    ..addOption('sdk')
    ..addOption(
      'ndk',
      defaultsTo: Platform.environment['ANDROID_NDK_HOME'] ?? '',
    )
    ..addOption('prefix')
    ..addOption('verify-prefix')
    ..addOption('jobs', defaultsTo: '${min(6, Platform.numberOfProcessors)}')
    ..addFlag('help', abbr: 'h', negatable: false);
  final args = parser.parse(arguments);
  if (args.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }
  final platform = args.option('platform') ?? Platform.operatingSystem;
  final arch =
      args.option('arch') ??
      (args.option('platform') == null && hostArm ? 'arm64' : 'x64');
  final sdks = switch (platform) {
    'macos' => ['macosx'],
    'ios' => ['iphoneos', 'iphonesimulator'],
    _ => [''],
  };
  final sdk = args.option('sdk') ?? sdks.first;
  final jobs = int.parse(args.option('jobs')!);
  final external = args.option('verify-prefix');
  if (args.rest.isNotEmpty ||
      jobs < 1 ||
      !sdks.contains(sdk) ||
      sdk.isNotEmpty && arch == 'arm' ||
      sdk == 'iphoneos' && arch != 'arm64' ||
      external != null && args.option('prefix') != null) {
    throw ArgumentError('Invalid build options\n${parser.usage}');
  }
  final prefix = await prepare(
    platform,
    arch,
    sdk,
    api: int.parse(args.option('api')!),
    ndk: args.option('ndk')!,
    destination: args.option('prefix'),
    external: external,
    jobs: jobs,
  );
  stdout.writeln(unix(prefix));
}

Future<String> prepare(
  String platform,
  String arch,
  String sdk, {
  String? external,
  String? destination,
  int? jobs,
  int api = 24,
  String ndk = '',
}) async {
  final prefix = p.normalize(
    p.absolute(external ?? destination ?? defaultPrefix(platform, arch, sdk)),
  );
  final config = configuration(platform, arch, sdk, api: api, ndk: ndk);
  if (external != null) {
    if (!installed(prefix, config)) {
      throw StateError(
        'Incompatible or incomplete pinned FFmpeg installation: $prefix',
      );
    }
  } else {
    await withLock(
      prefix,
      () => build(prefix, config, jobs ?? min(6, Platform.numberOfProcessors)),
    );
  }
  return prefix;
}
