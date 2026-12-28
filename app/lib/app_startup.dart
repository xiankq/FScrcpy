import 'dart:async';

import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/app.dart';
import 'package:fscrcpy/bootstrap/app_bootstrap.dart';
import 'package:fscrcpy/core/notifications/local_notification_sink.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink_provider.dart';
import 'package:fscrcpy/widgets/app_session_scope.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/styles/locale.dart';

class AppStartup extends StatefulWidget {
  const AppStartup({
    super.key,
    required this.initialLocation,
    required this.loadSession,
    this.desktopWindow = false,
    this.mobileWindow = false,
    this.initializeGlass = GlassMaterial.initialize,
  });

  final String initialLocation;
  final bool desktopWindow;
  final bool mobileWindow;
  final Future<AppBootstrap> Function() loadSession;
  final Future<void> Function() initializeGlass;

  @override
  State<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<AppStartup> {
  final _appKey = GlobalKey();
  late final _notifications = LocalNotificationSink();
  AppBootstrap? _session;
  AppText? _failure;
  bool _updateRequired = false;
  bool _loading = false;
  bool _glassReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_prepareGlass());
      unawaited(_loadSession());
    });
  }

  Future<void> _prepareGlass() async {
    try {
      await widget.initializeGlass();
      if (mounted) setState(() => _glassReady = true);
    } catch (error) {
      debugPrint('Liquid glass initialization failed: $error');
    }
  }

  Future<void> _loadSession() async {
    if (_loading) return;
    _loading = true;
    if (_failure != null) setState(() => _failure = null);
    try {
      final session = await widget.loadSession();
      if (!mounted) {
        await session.dispose();
        return;
      }
      setState(() => _session = session);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _updateRequired = requiresStorageUpdate(error);
        _failure = failureText(
          error,
          fallback: AppText(
            'sysAppDataReadFailed',
            (l10n) => l10n.sysAppDataReadFailed,
          ),
        );
      });
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return GlassMaterial.wrap(
      child: AppSessionScope(
        ready: session != null,
        failure: _failure,
        updateRequired: _failure != null && _updateRequired,
        onRetry: _loadSession,
        child: ProviderScope(
          // Riverpod overrides are fixed per scope. Reparent the existing app
          // so the navigator and any selected tab survive session attachment.
          key: ObjectKey(session),
          overrides: session == null
              ? const []
              : [
                  ...session.overrides,
                  systemNotificationSinkProvider.overrideWithValue(
                    _notifications,
                  ),
                ],
          child: ConnectApp(
            key: _appKey,
            initialLocation: widget.initialLocation,
            glassReady: _glassReady,
            desktopWindow: widget.desktopWindow,
            mobileWindow: widget.mobileWindow,
          ),
        ),
      ),
    );
  }
}
