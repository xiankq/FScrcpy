import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/app_startup.dart';
import 'package:fscrcpy/bootstrap/app_bootstrap.dart';
import 'package:fscrcpy/core/diagnostics/app_diagnostics.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log.dart'
    show DiagnosticLog;
import 'package:fscrcpy/core/diagnostics/models/diagnostic_record.dart';
import 'package:fscrcpy/router/desktop_remote_window.dart';
import 'package:fscrcpy/core/platform/platform_window_host.dart';
import 'package:fscrcpy/core/platform/window_launch_route.dart';
import 'package:fscrcpy/router/mobile_remote_app.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';

void main([List<String> args = const []]) {
  enableDesktopRemoteWindows();
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final initialRoute = binding.platformDispatcher.defaultRouteName;
  if (decodeIndependentWindowLaunchRoute(initialRoute) case final windowId?) {
    // This engine borrows the workbench's session capabilities.
    // ignore: riverpod_lint/missing_provider_scope
    runApp(MobileRemoteApp(windowId: windowId));
    return;
  }
  // desktop_multi_window 在三端都以 multi_window、窗口 ID、参数启动子引擎。
  // 子引擎不能接管主会话，主窗口也无需等一次平台通道往返才开始绘制。
  if (args.firstOrNull == 'multi_window' ||
      Uri.tryParse(initialRoute)?.path == independentWindowPath) {
    // This message has no application session or provider dependencies.
    // ignore: riverpod_lint/missing_provider_scope
    runApp(
      MaterialApp(
        localeListResolutionCallback: resolveAppLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(body: Center(child: Text(l10n.sysContinueInMainWindow))),
      ),
    );
    return;
  }
  // AppStartup mounts the Riverpod scope and attaches session overrides after the first frame.
  // ignore: riverpod_lint/missing_provider_scope
  runApp(
    AppStartup(
      initialLocation: '/devices',
      desktopWindow: Platform.isMacOS || Platform.isWindows || Platform.isLinux,
      mobileWindow: PlatformWindowHost.supportsMobileWindows,
      initializeGlass: () async {
        await binding.waitUntilFirstFrameRasterized;
        await GlassMaterial.initialize();
      },
      loadSession: () async {
        await binding.waitUntilFirstFrameRasterized;
        return _loadSession();
      },
    ),
  );
}

Future<AppBootstrap> _loadSession() async {
  DiagnosticLog? diagnostics;
  try {
    final directory = await getApplicationSupportDirectory();
    diagnostics = await appDiagnostics(directory);
    diagnostics.record(DiagnosticArea.app, 'bootstrap.started');
    final session = await bootstrapApp(
      diagnostics: diagnostics,
      createSession: () => AppBootstrap.initialize(
        dataDirectory: directory.path,
        diagnostics: diagnostics,
      ),
    );
    diagnostics.record(DiagnosticArea.app, 'bootstrap.ready');
    return session;
  } catch (error) {
    diagnostics?.record(
      DiagnosticArea.app,
      'bootstrap.failed',
      level: LogLevel.error,
      fields: {'errorType': error.runtimeType.toString()},
    );
    await diagnostics?.flush();
    rethrow;
  }
}
