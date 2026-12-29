import 'package:fscrcpy/core/devices/models/remote_display.dart';

import 'dart:async';
import 'dart:io';

import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/control/models/app_launch_record.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/control/remote_display_settings.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/files/saved_copies.dart';
import 'package:fscrcpy/core/media/video_screenshots.dart';
import 'package:fscrcpy/core/platform/clipboard_image.dart';
import 'package:fscrcpy/widgets/documents/open_prepared_file.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:fscrcpy/core/clipboard/clipboard_focus_notifier.dart';
import 'package:fscrcpy/core/control/control_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/current_device_notifier.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/media/audio_sources_provider.dart';
import 'package:fscrcpy/core/media/media_capabilities_provider.dart';
import 'package:fscrcpy/core/media/video_sessions.dart';
import 'package:fscrcpy/core/recovery/recovery_actions_provider.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/pages/files/file_actions.dart';
import 'package:fscrcpy/widgets/file_drop.dart';
import 'package:fscrcpy/pages/control/remote_session_lifecycle.dart';
import 'package:fscrcpy/pages/control/remote_display_sizing.dart';
import 'package:fscrcpy/pages/control/remote_input_owner.dart';
import 'package:fscrcpy/pages/control/remote_presentation.dart';
import 'package:fscrcpy/pages/control/remote_screen_state.dart';
import 'package:fscrcpy/pages/control/remote_window.dart';
import 'package:fscrcpy/pages/control/widgets/exit_handle.dart';
import 'package:fscrcpy/pages/control/widgets/remote_audio_control.dart';
import 'package:fscrcpy/pages/control/widgets/remote_navigation_bar.dart';
import 'package:fscrcpy/pages/control/widgets/remote_notices.dart';
import 'package:fscrcpy/pages/control/widgets/remote_quality_menu.dart';
import 'package:fscrcpy/pages/control/widgets/remote_recovery_panel.dart';
import 'package:fscrcpy/pages/control/widgets/remote_surface.dart';
import 'package:fscrcpy/pages/control/widgets/remote_tools.dart';
import 'package:fscrcpy/pages/control/widgets/remote_window_toolbar.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/router/mobile_remote_capabilities.dart';
import 'package:fscrcpy/router/models/remote_control_intent.dart';
import 'package:fscrcpy/router/models/remote_launch_intent.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/router/route_observers.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/desktop_window_frame.dart';

import 'package:fscrcpy/widgets/dialogs.dart'
    show confirm, feedback, showFeedback;
import 'package:fscrcpy/widgets/remote_failure.dart';
import 'package:fscrcpy/widgets/remote_views.dart';
import 'package:fscrcpy/styles/locale.dart';

class ControlPage extends ConsumerStatefulWidget {
  const ControlPage({
    super.key,
    required this.device,
    this.destination,
    this.packageName,
    this.existingSession,
    this.requestKeyboard = false,
    this.moveForegroundApp = false,
    this.initialAction,
  });
  final DeviceSnapshot device;
  final DisplayDestination? destination;
  final String? packageName;
  final VideoSessionView? existingSession;
  final bool requestKeyboard;
  final bool moveForegroundApp;
  final RemoteControlIntent? initialAction;
  @override
  ConsumerState<ControlPage> createState() => _ControlPageState();
}

/// 关闭后等这么久仍没有清理结果时，提示用户到「当前活动」核对。
const _closeConfirmation = Duration(seconds: 8);

class _ControlPageState extends ConsumerState<ControlPage>
    with WidgetsBindingObserver, RouteAware {
  bool ime = false;
  final inputFocus = FocusNode();
  final keyboardFocus = FocusNode();
  SessionViewLease? get view => window.view;
  ModalRoute<dynamic>? observedRoute;
  MobileRemoteClient? _mobileWindow;
  StreamSubscription<MobileRemoteRequest>? _mobileRequests;
  RemoteWindowPane? _pane;
  (Size, double)? _desktopScreenGeometry;
  bool? _mobileLandscape;
  Timer? _rotationConfirmation;
  var _windowActive = true;
  var _windowFocused = true;
  RemoteWindowRequest? _request;
  late RemoteControlIntent? _initialAction = widget.initialAction;
  late bool _keyboardRequested = widget.requestKeyboard;
  late final RemoteWindow window;
  RemotePresentation get presentation => window.presentation;
  late final RemoteSessionLifecycle sessionLifecycle;
  late final notices = RemoteNotices(
    presentation: presentation,
    isVisible: () =>
        mounted &&
        acceptsInput &&
        view?.isCurrent == true &&
        ModalRoute.of(context)?.isCurrent != false,
  );
  late final RemoteDisplaySettings displaySettings;
  late final RemoteDisplaySizing displaySizing;
  late final RemoteScreenState screenState;
  bool waking = false;
  bool converting = false;
  Future<void>? newWindowWake;

  Future<void> requestWake() async {
    String? currentConnection() =>
        ref
            .read(deviceListProvider)
            .devices
            .where((device) => device.id == widget.device.id)
            .firstOrNull
            ?.connectionId ??
        widget.device.connectionId;
    if (!_sourcesCurrent) return;
    final connection = currentConnection();
    final wake = ref.read(deviceWakeProvider);
    await wake.wakeDevice(widget.device.id, connectionId: connection);
    if (!_sourcesCurrent || presentation.exiting) return;
    if (connection != currentConnection() ||
        !identical(wake, ref.read(deviceWakeProvider))) {
      throw RequestFailure('stale_connection', l10n.controlWakeStaleConnection);
    }
  }

  Future<void> wakeScreen() async {
    if (!_sourcesCurrent || waking || presentation.exiting) return;
    setState(() => waking = true);
    try {
      await requestWake();
      if (!_sourcesCurrent || presentation.exiting) return;
      // 明确唤醒可以解除启动唤醒失败，但后续通用重试不能自动重放失败请求。
      newWindowWake = Future<void>.value();
      await screenState.refresh();
      if (mounted && presentation.errorCode == 'device_asleep') await start();
    } catch (failure) {
      if (mounted) {
        notices.show(
          remoteFailure(failure, fallback: l10n.controlWakeUnconfirmed),
        );
      }
    } finally {
      if (mounted) setState(() => waking = false);
    }
  }

  Future<void> screenshot() async {
    final owned = view;
    final id = sessionId;
    if (!_sourcesCurrent || owned?.isCurrent != true || id.isEmpty) return;
    try {
      final screenshots = ref.read(videoScreenshotsProvider);
      final result = await screenshots.captureScreenshot(id);
      if (!mounted ||
          !_sourcesCurrent ||
          view != owned ||
          sessionId != id ||
          !identical(screenshots, ref.read(videoScreenshotsProvider))) {
        return;
      }
      await keepScreenshot(result);
    } catch (failure) {
      if (mounted) {
        notices.show(
          remoteFailure(failure, fallback: l10n.controlScreenshotFailed),
        );
      }
    }
  }

  /// 截图立即存好，不打断操作：桌面放进保存目录并复制，手机和平板放进系统相册能看到的位置。
  Future<void> keepScreenshot(VideoScreenshot capture) async {
    final name =
        '${l10n.controlScreenshotFileName(DateFormat('yyyyMMdd-HHmmss').format(DateTime.now()))}.png';
    void review() => unawaited(
      ScreenshotRoute(
        deviceId: widget.device.id,
        $extra: capture,
      ).push<void>(context),
    );
    String? saved;
    var copied = false;
    try {
      if (SavedCopies.direct) {
        saved = await SavedCopies.copyInto(
          capture.localPath,
          await SavedCopies.directory(
            ref.read(preferencesProvider).values.saveDirectory,
          ),
          name,
        );
        copied = await copyImageToClipboard(capture.localPath)
            .onError((_, _) => false);
      } else {
        await SavedCopies.publish(capture.localPath, name, image: true);
      }
    } catch (_) {
      // 存不进系统位置时仍可以在预览页里分享或另选位置。
      if (mounted) review();
      return;
    }
    if (!mounted) return;
    final file = saved;
    notices.show(
      copied ? l10n.controlScreenshotSavedCopied : l10n.controlScreenshotSaved,
      leading: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(DesignTokens.roundedSm),
        child: Image.file(
          File(capture.localPath),
          width: DesignTokens.componentBarButtonSize,
          height: DesignTokens.componentBarButtonSize,
          cacheWidth: DesignTokens.componentBarButtonSize.toInt() * 3,
          fit: BoxFit.cover,
        ),
      ),
      action: (
        label: l10n.controlReviewActivities,
        onPressed: file == null
            ? review
            : () => openLocalFile(
                ref.read(contentCacheControlProvider),
                file,
              ).ignore(),
      ),
    );
  }

  Future<void> convertToIndependent() async {
    if (converting || widget.packageName != null || !canSendInput) return;
    setState(() => converting = true);
    try {
      final package = await window.verifiedForegroundApp(
        canSendInput: () => canSendInput,
      );
      if (!mounted || package == null) return;
      await openRemoteRoute(
        context,
        deviceId: widget.device.id,
        packageName: package,
        moveForegroundApp: true,
      );
    } catch (failure) {
      if (mounted && !presentation.exiting) {
        notices.show(
          remoteFailure(failure, fallback: l10n.controlAppWindowOpenFailed),
        );
      }
    } finally {
      if (mounted) setState(() => converting = false);
    }
  }

  void showKeyboard() {
    if (!canSendInput) return;
    _keyboardRequested = false;
    // 输入框已有焦点时系统不会再次弹出软键盘，需要明确要求。
    final focused = ime && inputFocus.hasFocus;
    setState(() => ime = true);
    requestImeFocus();
    if (focused) {
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
    }
  }

  /// 键盘已经出来时再点一次就收起，回到直接按键。
  void toggleKeyboard() {
    final shown =
        _pane?.desktop != null || MediaQuery.viewInsetsOf(context).bottom > 0;
    if (!ime || !shown) {
      showKeyboard();
      return;
    }
    setState(() => ime = false);
    keyboardFocus.requestFocus();
  }

  bool phoneScreenOff = false;

  /// 只关手机自己的屏幕：画面继续播放，仍可操作。锁定手机见 [lockPhone]。
  Future<void> togglePhoneScreen() async {
    if (!canSendInput) return;
    final off = !phoneScreenOff;
    final binding = presentation.binding;
    await send(ControlAction.screenPower(on: !off), binding: binding);
    if (!mounted || presentation.binding != binding || !canSendInput) return;
    setState(() => phoneScreenOff = off);
    if (off) notices.show(l10n.controlPhoneScreenOffNotice);
  }

  void lockPhone() => pressNavigationKey(223);

  Future<void> chooseQuality(BuildContext anchor) async {
    final patch = await showClarityMenu(
      anchor,
      preferences: ref.read(preferencesProvider).values,
      deviceId: widget.device.id,
    );
    if (patch == null || !_sourcesCurrent) return;
    try {
      await ref
          .read(videoQualityControlProvider)
          .changeVideoQuality(widget.device.id, patch);
    } catch (failure) {
      if (mounted && !presentation.exiting) {
        notices.show(
          remoteFailure(failure, fallback: l10n.controlSettingsSaveFailed),
        );
      }
    }
  }

  bool _clipboardAsking = false;

  /// 第一次在画面里复制或粘贴时问一次是否自动同步；选过之后不再问。
  Future<void> offerClipboardSync() async {
    final device = widget.device.id;
    DevicePreferences? settings() =>
        ref.read(preferencesProvider).values.deviceSettings[device];
    if (_clipboardAsking || settings()?.clipboardSync != null) return;
    _clipboardAsking = true;
    try {
      final enabled = await confirm(
        context,
        (l10n) => l10n.controlClipboardOfferTitle,
        (l10n) => l10n.controlClipboardOfferMessage,
        action: (l10n) => l10n.controlClipboardOfferAccept,
        dismiss: (l10n) => l10n.controlClipboardOfferDecline,
      );
      if (!mounted) return;
      await ref
          .read(preferencesProvider.notifier)
          .updateDevice(device, DevicePreferences(clipboardSync: enabled));
    } catch (failure) {
      if (mounted) {
        notices.show(
          remoteFailure(failure, fallback: l10n.controlSettingsSaveFailed),
        );
      }
    } finally {
      _clipboardAsking = false;
    }
  }

  /// 上次在这台设备上开着声音时，打开画面后接着播放；已有声音时不重复开启。
  Future<void> resumeSoundPreference() async {
    final device = widget.device.id;
    if (ref
            .read(preferencesProvider)
            .values
            .deviceSettings[device]
            ?.audioOnOpen !=
        true) {
      return;
    }
    final provider = audioSourcesProvider(deviceId: device);
    final views = RemoteViewsScope.of(context);
    try {
      final sources = await ref.read(provider.future);
      if (!_sourcesCurrent ||
          presentation.exiting ||
          sources.any(
            (source) => <DeviceAudioStatus>[
              .starting,
              .playing,
              .paused,
            ].contains(source.status),
          )) {
        return;
      }
      await views.startAudio(device);
      if (mounted) ref.invalidate(provider);
    } catch (failure) {
      if (mounted && !presentation.exiting) {
        notices.show(
          remoteFailure(failure, fallback: l10n.commonAudioPlayFailed),
        );
      }
    }
  }

  bool get acceptsInput =>
      _windowFocused &&
      _canPresent &&
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.inactive;

  bool get _canPresent =>
      _windowActive &&
      switch (WidgetsBinding.instance.lifecycleState) {
        null || .resumed || .inactive => true,
        _ => false,
      };
  bool get previewOnly => widget.destination?.preview != null;
  bool get canSendInput => !previewOnly && displaySizing.canSendInput;

  late final RemoteInputOwner inputs;
  TextEditingController get text => inputs.text;
  Future<void> get inputQueue => inputs.idle;
  StreamSubscription<RuntimeEvent>? eventSubscription;
  late final Stream<RuntimeEvent> _events;
  late final VideoSessions _videos;
  late final ClipboardFocusLease _clipboardFocus;
  int _clipboardFocusRevision = 0;
  bool _retired = false;
  bool _hostDetached = false;
  bool get _sourcesCurrent => mounted && window.isCurrent;

  void _checkSources() {
    if (_retired || _sourcesCurrent) return;
    _retired = true;
    sessionLifecycle.retire();
    unawaited(eventSubscription?.cancel());
    eventSubscription = null;
    screenState.dispose();
    displaySizing.dispose();
    unawaited(window.dispose(releaseInputs));
  }

  String get sessionId => presentation.sessionId;
  @override
  void initState() {
    super.initState();
    _events = ref.read(runtimeEventsProvider);
    _mobileWindow = ref.read(mobileRemoteClientProvider);
    if (_mobileWindow?.attachment?.request case final request?) {
      _initialAction = request.action ?? _initialAction;
      if (request.keyboard) _keyboardRequested = true;
    }
    _mobileRequests = _mobileWindow?.requests.listen((request) {
      if (!_sourcesCurrent || presentation.exiting) return;
      if (request.keyboard) _keyboardRequested = true;
      if (request.action != null) {
        _initialAction = request.action;
        presentation.allowInitialAction();
        unawaited(applyPendingInitialAction());
      }
      if (_keyboardRequested) showKeyboard();
    });
    _videos = ref.read(videoSessionsProvider);
    _clipboardFocus = ref
        .read(clipboardFocusProvider.notifier)
        .claim(widget.device.id);
    final control = ref.read(remoteControlProvider);
    final inspection = ref.read(deviceInspectionProvider);
    final apps = ref.read(deviceAppsProvider);
    final displays = ref.read(videoDisplayProvider);
    window = RemoteWindow(
      destination: widget.destination,
      control: control,
      videos: _videos,
      inspection: inspection,
      apps: apps,
      connectionId: () => ref
          .read(deviceListProvider)
          .devices
          .where((device) => device.id == widget.device.id)
          .firstOrNull
          ?.connectionId,
      lockOnClose: () =>
          widget.destination == null &&
          ref
                  .read(preferencesProvider)
                  .values
                  .deviceSettings[widget.device.id]
                  ?.lockOnClose ==
              true,
      current: () =>
          mounted &&
          !_retired &&
          identical(ref.read(runtimeEventsProvider), _events) &&
          identical(ref.read(videoSessionsProvider), _videos) &&
          identical(ref.read(remoteControlProvider), control) &&
          identical(ref.read(deviceInspectionProvider), inspection) &&
          identical(ref.read(deviceAppsProvider), apps) &&
          identical(ref.read(videoDisplayProvider), displays),
      views: RemoteViewsScope.of(context),
      deviceId: widget.device.id,
    );
    inputs = RemoteInputOwner(
      window: window,
      foreground: () => acceptsInput,
      enabled: () => canSendInput,
      onChanged: () {
        if (mounted) setState(() {});
      },
      onUnknownLaunch: detachForUnknownAppLaunch,
      mouseShortcuts: () =>
          ref
              .read(preferencesProvider)
              .values
              .deviceSettings[widget.device.id]
              ?.mouseShortcuts !=
          false,
      onClipboardShortcut: () => unawaited(offerClipboardSync()),
      onZoom: (direction) => _pane?.desktop?.zoom(direction),
    );
    displaySizing = RemoteDisplaySizing(
      window: window,
      displays: displays,
      inputs: inputs,
      foreground: () => acceptsInput,
      onChanged: () {
        if (mounted) setState(() {});
      },
      onFailure: (failure) => notices.show(
        remoteFailure(failure, fallback: l10n.controlRatioUnconfirmed),
      ),
    );
    screenState = RemoteScreenState(
      window: window,
      foreground: () => switch (WidgetsBinding.instance.lifecycleState) {
        null || .resumed || .inactive => true,
        _ => false,
      },
      onChanged: () {
        if (mounted) setState(() {});
      },
    )..start();
    displaySettings = RemoteDisplaySettings(
      ref.read(preferencesProvider).values.deviceSettings[widget.device.id] ??
          const DevicePreferences(),
    );
    displaySizing.pixelFit =
        displaySettings.values.fitWindowPixels == true &&
        (widget.destination?.desktop == true ||
            widget.packageName != null &&
                (displaySettings.mode == 'auto' ||
                    displaySettings.mode == 'original'));
    sessionLifecycle = RemoteSessionLifecycle(
      window: window,
      packageName: widget.packageName,
      existingSession: widget.existingSession,
      foreground: () => _canPresent,
      routeCurrent: () => ModalRoute.of(context)?.isCurrent != false,
      reconciliationPending: () =>
          ref.read(recoveryStateProvider).reconciliationPending,
      reconcile: () => ref.read(reconcileStateProvider)(),
      releaseInputs: releaseInputs,
      onFocusLost: () => updateClipboardFocus(sessionId, false),
      onChanged: () {
        if (mounted) setState(() {});
      },
    );
    inputFocus.addListener(inputFocusChanged);
    WidgetsBinding.instance.addObserver(this);
    eventSubscription = _events.listen(onEvent);
    if (context.getInheritedWidgetOfExactType<RemoteWindowScope>() == null) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    if (ref.read(recoveryStateProvider).reconciliationPending) {
      sessionLifecycle.markStateUnknown(initialSession: widget.existingSession);
    } else {
      unawaited(start());
    }
  }

  Future<void> start({bool recoveringConnection = false}) async {
    final opened = await sessionLifecycle.start(
      recoveringConnection: recoveringConnection,
      prepare: (current) async {
        final auto =
            displaySizing.pixelFit ||
            widget.destination == null && displaySettings.mode == 'auto';
        final viewport = auto ? await displaySizing.initialViewport : Size.zero;
        if (!current()) return null;
        final dimensions = displaySizing.pixelFit
            ? RemoteDisplaySettings.windowPixels(viewport)
            : widget.destination == null
            ? displaySettings.dimensions(viewport)
            : null;
        final preview = widget.destination?.preview;
        if (_sourcesCurrent &&
            widget.destination == null &&
            !recoveringConnection &&
            displaySettings.values.wakeOnConnect != false) {
          // 准备新窗口时消耗唤醒意图，通用重试不重放缺少回执的请求。
          // 点亮失败不阻止打开画面，只在画面上提示原因。
          await (newWindowWake ??= requestWake().catchError((Object failure) {
            if (mounted) {
              notices.show(
                remoteFailure(failure, fallback: l10n.controlWakeUnconfirmed),
              );
            }
          }, test: (failure) => failure is RequestFailure));
        }
        return VideoSessionPlan(
          deviceId: widget.device.id,
          packageName: widget.packageName,
          destination: widget.destination,
          name: widget.destination == null
              ? null
              : preview == null
              ? l10n.controlDesktop
              : '#${preview.id} ${preview.name ?? l10n.controlDisplayList}',
          localIme: displaySettings.values.windowIme == true,
          moveForegroundApp: widget.moveForegroundApp,
          displaySize: dimensions,
          displayAuto: dimensions != null && auto,
        );
      },
    );
    if (opened == null ||
        !_sourcesCurrent ||
        !presentation.acceptsStart(opened.ticket)) {
      return;
    }
    try {
      displaySizing.bind(opened.view);
      if (_keyboardRequested) showKeyboard();
      if (sessionId.isEmpty || opened.view.textureId == null) return;
      notices.consume(opened.view.wake);
      if (widget.destination == null) unawaited(screenState.refresh());
      if (!opened.retained) {
        focusVisibleDevice();
        if (!previewOnly) unawaited(resumeSoundPreference());
      }
      if (opened.retained) {
        await resumeView();
        if (!_sourcesCurrent || !presentation.acceptsStart(opened.ticket)) {
          return;
        }
      }
      if (presentation.covered) await pauseView();
      displaySizing.reconsider();
      await applyPendingInitialAction();
      sessionLifecycle.viewed();
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
        didChangeAppLifecycleState(lifecycle);
      }
    } catch (failure) {
      if (_sourcesCurrent && presentation.acceptsStart(opened.ticket)) {
        setState(
          () => presentation.failOperation(
            (_) => remoteFailure(failure),
            code: remoteFailureCode(failure),
          ),
        );
      }
    }
  }

  Future<void> applyPendingInitialAction() async {
    if (widget.destination != null) return;
    final action = _initialAction;
    if (action == null ||
        !presentation.takeInitialAction(
          foreground: acceptsInput,
          ownerCurrent: view?.isCurrent == true,
        )) {
      return;
    }
    // 副作用提交前先消耗意图，缺少回执意味着结果未知，恢复画面不能自动重放。
    switch (action.tool) {
      case RemoteTool.rotate:
        await rotate();
      case RemoteTool.screen:
        await send(ControlAction.screenPower(on: action.value == 'on'));
      case RemoteTool.text:
        await send(ControlAction.text(action.value as String));
      case RemoteTool.launchApp:
        await send(ControlAction.launchApplication(action.value as String));
      case RemoteTool.key:
        final code = action.value! as int;
        await inputs.tapKey(code);
    }
  }

  void detachForUnknownAppLaunch(AppLaunchRecord record) {
    setState(() => window.detachUnknownLaunch(record, releaseInputs));
  }

  Future<void> closeUnknownAppLaunch() async {
    if (!_sourcesCurrent) return;
    if (!await confirm(
          context,
          (AppLocalizations l10n) => l10n.controlCloseLaunchTitle,
          (AppLocalizations l10n) => l10n.pagesLaunchCloseMessage,
          action: (AppLocalizations l10n) => l10n.controlCloseLaunchRecord,
        ) ||
        !_sourcesCurrent) {
      return;
    }
    late final Future<bool> closing;
    setState(() {
      closing = window.closeAppLaunchRecord(
        resetInitialAction: _initialAction?.tool == RemoteTool.launchApp,
      );
    });
    final closed = await closing;
    if (!_sourcesCurrent) return;
    if (closed) newWindowWake = null;
    setState(() {});
  }

  Future<void> continueOnPhoneScreen() async {
    final package = widget.packageName;
    if (package == null ||
        presentation.appLaunchUnknown ||
        presentation.stateUnverified) {
      return;
    }
    final windows = RemoteWindows.maybeOf(context);
    if (_mobileWindow case final mobile?) {
      final deviceId = widget.device.id;
      final cleanup = window.close(releaseInputs, movingToPhone: true);
      setState(() {});
      // 子窗口随后关闭，结果提示只能留给工作台的「当前活动」核对。
      reportClose(cleanup, null, sessionId: sessionId);
      await settleClose(cleanup);
      await mobile.open((
        deviceId: deviceId,
        sessionId: null,
        packageName: package,
        appName: null,
        onPhoneScreen: true,
        moveForegroundApp: false,
        keyboard: false,
        action: null,
      ));
      await mobile.close(returnToWorkbench: false);
      return;
    }
    if (_pane == null) {
      final cleanup = window.close(releaseInputs, movingToPhone: true);
      setState(() {});
      reportClose(
        cleanup,
        ScaffoldMessenger.maybeOf(context),
        sessionId: sessionId,
      );
      await settleClose(cleanup);
      if (!mounted) return;
      RemoteRoute(
        deviceId: widget.device.id,
        $extra: RemoteLaunchIntent(
          action: RemoteControlIntent.launchApp(package),
        ),
      ).pushReplacement(context);
      return;
    }
    final deviceId = widget.device.id;
    if (!await leave(movingToPhone: true) || windows?.mounted != true) return;
    final workbench = windows?.workbenchContext;
    if (workbench == null || !workbench.mounted) return;
    await openRemoteRoute(
      workbench,
      deviceId: deviceId,
      packageName: package,
      onPhoneScreen: true,
    );
  }

  void onEvent(RuntimeEvent event) {
    if (!_sourcesCurrent) return;
    switch (sessionLifecycle.acceptEvent(event)) {
      case RemoteSessionEvent.connected:
        recoverConnection();
        return;
      case RemoteSessionEvent.disconnected:
        screenState.invalidate();
        recoverConnection();
        return;
      case RemoteSessionEvent.reconciled:
        applyReconciledVisibility();
        return;
      case RemoteSessionEvent.handled:
        return;
      case RemoteSessionEvent.unhandled:
        break;
    }
    final update = window.acceptVideoEvent(event);
    if (update == null) return;
    if (update.releaseInputs) {
      unawaited(releaseInputs(binding: update.previousBinding));
    }
    if (update.changed) setState(() {});
    if (update.geometryChanged) displaySizing.observeGeometry();
    if (update.wake case final wake?) notices.consume(wake);
    focusVisibleDevice();
  }

  void applyReconciledVisibility() {
    final reopen = sessionLifecycle.takeReopenAfterCheck();
    if (presentation.sessionEnded) {
      // 原会话已结束：用户按过「检查连接」就重新打开；手机画面在断线后
      // 连接已恢复时自行重新打开。否则保留「控制会话已结束」和重试入口。
      if (reopen) {
        unawaited(start());
      } else {
        recoverConnection();
      }
      return;
    }
    if (presentation.stateUnverified || presentation.appLaunchUnknown) return;
    if (!presentation.covered && _canPresent && !presentation.lifecyclePaused) {
      unawaited(resumeView());
    } else {
      unawaited(pauseView());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = RemoteWindowScope.of(context);
    _pane = scope?.pane;
    if (_pane case final pane?) {
      final label = deviceName(widget.device);
      if (pane.deviceLabel != label) {
        pane.deviceLabel = label;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) pane.desktop?.setTitle(pane.title);
        });
      }
      pane.close = leave;
    }
    final active = scope?.active ?? RemoteWindows.isVisible(context);
    final focused = scope?.focused ?? active;
    final visibilityChanged = active != _windowActive;
    final focusChanged = focused != _windowFocused;
    _windowActive = active;
    _windowFocused = focused;
    final request = scope?.request;
    final newRequest = request != null && request != _request;
    if (newRequest) {
      _request = request;
      if (request.keyboard) _keyboardRequested = true;
      if (request.action != null) {
        _initialAction = request.action;
        presentation.allowInitialAction();
      }
    }
    final route = ModalRoute.of(context);
    if (route != observedRoute) {
      final observer = _pane?.observer ?? sessionRouteObserver;
      observer.unsubscribe(this);
      observedRoute = route;
      if (route != null) observer.subscribe(this, route);
    }
    if (visibilityChanged || focusChanged || newRequest) {
      presentation.cover(!active || route?.isCurrent == false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_sourcesCurrent ||
            _windowActive != active ||
            _windowFocused != focused ||
            presentation.exiting) {
          return;
        }
        if (visibilityChanged && !active) {
          unawaited(pauseView());
        } else if (visibilityChanged && !presentation.covered) {
          didPopNext();
        } else if (focusChanged && !focused) {
          updateClipboardFocus(sessionId, false);
          inputFocus.unfocus();
          unawaited(releaseInputs());
        } else if (newRequest || focusChanged) {
          focusVisibleDevice();
          displaySizing.reconsider();
          unawaited(applyPendingInitialAction());
        }
        if (_keyboardRequested) showKeyboard();
      });
    }
  }

  @override
  void didPushNext() {
    presentation.cover(true);
    unawaited(pauseView());
  }

  @override
  void didPopNext() {
    if (!_windowActive) return;
    presentation.cover(false);
    notices.flush();
    if (sessionLifecycle.recoveryPending) {
      recoverConnection();
    } else if (_canPresent) {
      unawaited(resumeView());
    }
  }

  void recoverConnection() {
    if (sessionLifecycle.takeConnectionRecovery()) {
      unawaited(start(recoveringConnection: true));
    }
  }

  Future<void> pauseView() async {
    updateClipboardFocus(sessionId, false);
    final operation = window.pause(releaseInputs);
    if (mounted) setState(() {});
    await operation;
    if (mounted) setState(() {});
  }

  void focusVisibleDevice() {
    if (!_sourcesCurrent) {
      updateClipboardFocus(sessionId, false);
      return;
    }
    // 保留页面可能在其他设备可见后才完成启动或恢复，只有当前路由和会话所有者可设置焦点。
    if (!mounted ||
        presentation.exiting ||
        presentation.covered ||
        !acceptsInput ||
        presentation.stateUnverified ||
        presentation.sessionEnded ||
        view?.isCurrent != true ||
        ModalRoute.of(context)?.isCurrent == false) {
      updateClipboardFocus(sessionId, false);
      return;
    }
    if (!keyboardFocus.hasFocus) {
      (ime ? inputFocus : keyboardFocus).requestFocus();
    }
    updateClipboardFocus(
      sessionId,
      keyboardFocus.hasFocus && canSendInput,
      selectDevice: true,
    );
  }

  void updateClipboardFocus(
    String sessionId,
    bool focused, {
    bool selectDevice = false,
  }) {
    final revision = ++_clipboardFocusRevision;
    // 路由覆盖、换源及销毁可发生在构建中；视图先撤输入准入，焦点只发布最新意图。
    scheduleMicrotask(() {
      if (!mounted ||
          focused && _retired ||
          revision != _clipboardFocusRevision) {
        return;
      }
      _clipboardFocus.focus(sessionId, focused);
      if (_mobileWindow case final mobile?) {
        unawaited(mobile.focus(sessionId, focused));
      }
      if (selectDevice && _sourcesCurrent) {
        unawaited(
          ref.read(currentDeviceProvider.notifier).focus(widget.device.id),
        );
      }
    });
  }

  Future<void> resumeView() async {
    final operation = window.resume(
      foreground: _canPresent,
      afterInput: inputQueue,
    );
    focusVisibleDevice();
    setState(() {});
    final outcome = await operation;
    if (!mounted) return;
    setState(() {});
    if (outcome != RemoteResumeResult.ready) return;
    if (_keyboardRequested) showKeyboard();
    focusVisibleDevice();
    notices.flush();
    await applyPendingInitialAction();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached &&
        _pane == null &&
        widget.packageName != null) {
      if (!_hostDetached) {
        _hostDetached = true;
        unawaited(window.close(releaseInputs));
      }
      return;
    }
    if (state != AppLifecycleState.resumed) {
      updateClipboardFocus(sessionId, false);
      unawaited(releaseInputs());
    }
    if (state == AppLifecycleState.inactive || sessionId.isEmpty) return;
    if (state == AppLifecycleState.resumed) {
      notices.flush();
      displaySizing.reconsider();
      if (!presentation.lifecycleVisibility(true)) {
        // 画面可在 inactive 时恢复，输入等窗口重新激活。
        setState(() {});
        focusVisibleDevice();
        if (_keyboardRequested) showKeyboard();
        unawaited(applyPendingInitialAction());
        return;
      }
      if (sessionLifecycle.recoveryPending) {
        recoverConnection();
      } else if (!presentation.covered) {
        unawaited(resumeView());
      }
    } else {
      if (!presentation.lifecycleVisibility(false)) return;
      unawaited(pauseView());
    }
  }

  void requestImeFocus() {
    displaySizing.requestIme(MediaQuery.sizeOf(context));
    inputFocus.requestFocus();
  }

  void inputFocusChanged() {
    if (!inputFocus.hasFocus) {
      inputs.resetTextInput();
      displaySizing.finishIme();
    }
  }

  Future<void> releaseInputs({RemoteBinding? binding}) =>
      inputs.releaseInputs(binding: binding);
  Future<void> send(ControlAction action, {RemoteBinding? binding}) =>
      inputs.send(action, binding: binding);
  Future<void> rotate() async {
    if (!canSendInput) return;
    final binding = presentation.binding;
    final landscape = presentation.imageWidth > presentation.imageHeight;
    await send(const ControlAction.rotate(), binding: binding);
    if (!mounted || presentation.binding != binding || !canSendInput) return;
    _rotationConfirmation?.cancel();
    _rotationConfirmation = Timer(const Duration(seconds: 2), () {
      if (mounted &&
          presentation.binding == binding &&
          canSendInput &&
          landscape == (presentation.imageWidth > presentation.imageHeight)) {
        feedback(context, context.l10n.controlRotationUnchanged);
      }
    });
  }

  KeyEventResult key(FocusNode node, KeyEvent event) =>
      inputs.key(event, ime: ime && inputFocus.hasFocus);

  /// 首次能操作时提前说明返回的对象。加载期间不消耗这次提示。
  bool _backHintScheduled = false;
  void explainBackGesture() {
    if (_backHintScheduled ||
        _pane?.desktop != null ||
        ref.read(preferencesProvider).values.backGestureExplained) {
      return;
    }
    _backHintScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _backHintScheduled = false;
      if (!canSendInput ||
          !keyboardFocus.hasFocus ||
          ref.read(preferencesProvider).values.backGestureExplained) {
        return;
      }
      notices.show(l10n.controlBackGestureNotice);
      unawaited(
        ref
            .read(preferencesProvider.notifier)
            .update(PreferenceChanges(backGestureExplained: true)),
      );
    });
  }

  void pressNavigationKey(int code) {
    if (!canSendInput) return;
    unawaited(send(ControlAction.key(code, action: .down)));
    unawaited(send(ControlAction.key(code, action: .up)));
  }

  /// 在 [feedback] 上反馈关闭结果：熄屏或停止失败、[_closeConfirmation] 内没有结果。
  /// 提示等 [left] 完成后再显示，此时画面已经关掉。
  void reportClose(
    Future<RemoteWindowClose> cleanup,
    ScaffoldMessengerState? feedback, {
    required String sessionId,
    Future<void>? left,
    GoRouter? workbench,
  }) {
    // 关闭结果没确认时直接带用户去看，不让人自己找「当前活动」。
    final review = workbench == null
        ? null
        : (
            label: l10n.controlReviewActivities,
            onPressed: () => unawaited(
              workbench.push<void>(
                DeviceActivitiesRoute(deviceId: widget.device.id).location,
              ),
            ),
          );
    void show(String message, {bool unconfirmed = false}) {
      if (feedback?.mounted != true) return;
      showFeedback(feedback!, message, action: unconfirmed ? review : null);
    }

    unawaited(
      cleanup
          .timeout(_closeConfirmation)
          .then(
            (result) async {
              await left;
              if (result.lockFailure case final failure?) {
                show(
                  remoteFailure(
                    failure,
                    fallback: l10n.controlSleepUnconfirmed,
                  ),
                );
              }
              if (result.closeFailure case final failure?) {
                show(
                  remoteFailure(
                    failure,
                    fallback: l10n.controlWindowCloseUnconfirmed,
                  ),
                  unconfirmed: true,
                );
              }
              final receipt = result.receipt;
              final keepActive = receipt?.wakeCleanup;
              if (receipt?.sessionId == sessionId &&
                  keepActive != null &&
                  !keepActive.cleanupConfirmed) {
                show(l10n.controlWindowClosedCheckAutoSleep);
              }
            },
            // 关闭结果自带失败，这里只会是超时：断线后停止会话可能一直没有回执。
            onError: (Object _) async {
              await left;
              show(l10n.controlWindowCloseUnconfirmed, unconfirmed: true);
            },
          ),
    );
  }

  /// 等关闭结果最多 [_closeConfirmation]。移回手机屏幕希望应用先离开独立窗口，
  /// 但清理失败或迟迟没有结果时也必须继续，结果由 [reportClose] 提示。
  Future<void> settleClose(Future<RemoteWindowClose> cleanup) =>
      cleanup.then<void>((_) {}).timeout(_closeConfirmation, onTimeout: () {});

  /// 关闭这个画面。关闭和移回手机屏幕都必须对用户生效：清理（释放输入、熄屏、
  /// 停止会话）在后台继续，断线后它可能迟迟不结束，不能让窗口停在原地。
  Future<bool> leave({bool movingToPhone = false}) async {
    if (presentation.exiting) return false;
    displaySizing.cancel();
    final pane = _pane;
    final windows = pane == null ? null : RemoteWindows.maybeOf(context);
    final feedback =
        windows?.workbenchMessenger ?? ScaffoldMessenger.maybeOf(context);
    final left = Completer<void>();
    final cleanup = window.close(releaseInputs, movingToPhone: movingToPhone);
    setState(() {});
    final workbench =
        windows?.workbenchContext ?? (pane == null ? context : null);
    reportClose(
      cleanup,
      feedback,
      sessionId: sessionId,
      left: left.future,
      workbench: workbench == null ? null : GoRouter.maybeOf(workbench),
    );
    await WidgetsBinding.instance.endOfFrame;
    if (movingToPhone) await settleClose(cleanup);
    if (_mobileWindow case final mobile?) {
      left.complete();
      await mobile.close();
      return true;
    }
    if (pane != null && windows != null) {
      if (windows.mounted) windows.remove(pane);
    } else if (mounted) {
      closePage<void>(context);
    }
    await WidgetsBinding.instance.endOfFrame;
    left.complete();
    return true;
  }

  @override
  void dispose() {
    _retired = true;
    _rotationConfirmation?.cancel();
    _pane?.close = null;
    _clipboardFocusRevision++;
    sessionLifecycle.dispose();
    notices.dispose();
    scheduleMicrotask(_clipboardFocus.dispose);
    displaySizing.dispose();
    screenState.dispose();
    final release = window.dispose(releaseInputs);
    inputs.dispose(afterInput: release);
    (_pane?.observer ?? sessionRouteObserver).unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    eventSubscription?.cancel();
    unawaited(_mobileRequests?.cancel());
    inputFocus.removeListener(inputFocusChanged);
    inputFocus.dispose();
    keyboardFocus.dispose();
    if (_pane == null) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    if (_mobileLandscape != null) {
      unawaited(SystemChrome.setPreferredOrientations(const []));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final windows = RemoteWindows.maybeOf(context);
    final mobile = _mobileWindow;
    final switchWindows = mobile != null
        ? () => showMobileRemoteSwitcher(context, mobile)
        : _pane != null && windows != null
        ? () => windows.showSwitcher(context)
        : null;
    ref.listen(runtimeEventsProvider, (_, _) => _checkSources());
    ref.listen(videoSessionsProvider, (_, _) => _checkSources());
    ref.listen(remoteControlProvider, (_, _) => _checkSources());
    ref.listen(deviceInspectionProvider, (_, _) => _checkSources());
    ref.listen(deviceAppsProvider, (_, _) => _checkSources());
    ref.listen(videoDisplayProvider, (_, _) => _checkSources());
    // 使用路由原始边距，Scaffold 内容区的临时缩小不能重新定义远端尺寸。
    displaySizing.observeInsets(
      keyboardVisible: MediaQuery.viewInsetsOf(context).bottom > 0,
      windowSize: MediaQuery.sizeOf(context),
    );
    final valid =
        presentation.session?.textureId != null &&
        presentation.imageWidth > 0 &&
        presentation.imageHeight > 0;
    final loadingBackdrop =
        presentation.awaitingFirstFrame || presentation.connecting;
    final recovery = RemoteRecoveryPanel(
      presentation: presentation,
      independent: widget.packageName != null,
      waitingForFirstFrame: presentation.awaitingFirstFrame,
      deviceLabel: deviceName(widget.device),
      onReturn: () => unawaited(leave()),
      onManageActivities: () =>
          DeviceActivitiesRoute(deviceId: widget.device.id).push<void>(context),
      onContinueOnPhoneScreen: continueOnPhoneScreen,
      onCloseUnknownAppLaunch: closeUnknownAppLaunch,
      onRetry: _retired
          ? null
          : presentation.qualityRetryable
          ? () =>
                DeviceManagementRoute(deviceId: widget.device.id)
                    .push<void>(context)
          : presentation.appLaunchUnknown
          ? sessionLifecycle.checkAppLaunch
          // 待核验时先核验再接续；原会话已结束时直接重新打开。
          : start,
    );
    // 应用消息可跨路由显示；远控使用独立消息区域，防止本机页面的结果遮住手机画面。
    final currentDevice = ref.watch(
      deviceListProvider.select(
        (state) => state.devices
            .where((device) => device.id == widget.device.id)
            .firstOrNull,
      ),
    );
    final unverified = ref.watch(
      recoveryStateProvider.select((state) => state.reconciliationPending),
    );
    final scale = displaySizing.pixelFit
        ? MediaQuery.devicePixelRatioOf(context)
        : 1.0;
    final showNavigationBar =
        widget.destination == null &&
        ref.watch(
          preferencesProvider.select(
            (state) =>
                state
                    .values
                    .deviceSettings[widget.device.id]
                    ?.showNavigationBar !=
                false,
          ),
        );
    final desktop = _pane?.desktop;
    final platform = Theme.of(context).platform;
    final display = View.of(context).display;
    final phone = (display.size / display.devicePixelRatio).shortestSide < 600;
    if (desktop == null &&
        phone &&
        (platform == TargetPlatform.android ||
            platform == TargetPlatform.iOS) &&
        !presentation.covered &&
        !loadingBackdrop &&
        valid &&
        presentation.imageGeometryReady) {
      final landscape = presentation.imageWidth > presentation.imageHeight;
      if (_mobileLandscape != landscape) {
        _mobileLandscape = landscape;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _mobileLandscape != landscape) return;
          unawaited(
            SystemChrome.setPreferredOrientations(
              landscape
                  ? const [
                      DeviceOrientation.landscapeLeft,
                      DeviceOrientation.landscapeRight,
                    ]
                  : const [DeviceOrientation.portraitUp],
            ),
          );
        });
      }
    }
    if (desktop != null &&
        !loadingBackdrop &&
        valid &&
        !ime &&
        presentation.imageGeometryReady) {
      final size = Size(presentation.imageWidth, presentation.imageHeight);
      final navigationHeight = showNavigationBar
          ? DesignTokens.componentRemoteNavigationHeight
          : 0.0;
      final geometry = (size, navigationHeight);
      if (_desktopScreenGeometry != geometry) {
        _desktopScreenGeometry = geometry;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pane?.desktop == desktop) {
            desktop.updateScreenGeometry(size, navigationHeight);
          }
        });
      }
    }
    if (!loadingBackdrop && canSendInput) explainBackGesture();
    final pane = _pane;
    final tools = RemoteTools(
      onWorkbench: mobile != null
          ? mobile.workbench
          : pane != null && windows != null
          ? () => windows.returnToWorkbench(pane)
          : null,
      onExit: leave,
      deviceLabel: deviceName(currentDevice ?? widget.device),
      connectionLabel: unverified || currentDevice == null
          ? context.l10n.controlConnectionUnverified
          : deviceStatusText(currentDevice),
      independent: widget.packageName != null,
      phoneScreenOff: phoneScreenOff,
      keyboardActive: ime,
      onSwitchWindow: switchWindows,
      onMoveToPhone: widget.packageName != null && canSendInput
          ? continueOnPhoneScreen
          : null,
      onScreenOff: widget.destination == null && canSendInput
          ? () => unawaited(togglePhoneScreen())
          : null,
      onLock: widget.destination == null && canSendInput ? lockPhone : null,
      onConvert:
          widget.destination == null &&
              canSendInput &&
              !converting &&
              (int.tryParse(widget.device.apiLevel?.toString() ?? '') ?? 29) >=
                  29
          ? convertToIndependent
          : null,
      onScreenshot: valid && view?.isCurrent == true ? screenshot : null,
      onKeyboard: canSendInput ? toggleKeyboard : null,
      onRotate: canSendInput ? () => unawaited(rotate()) : null,
      readOnly: previewOnly,
      onRefresh: canSendInput
          ? () {
              displaySizing.reconsider(retry: true);
              unawaited(
                send(
                  const ControlAction.refreshVideo(),
                  binding: presentation.binding,
                ),
              );
            }
          : null,
      onQuality: widget.destination == null && valid ? chooseQuality : null,
    );
    // 画面在 `viewport` 上时系统栏用亮色图形（媒体上的白色状态栏与 Home 指示条）；
    // 首帧等待回到 `page` 底，沿用主题的系统栏样式。
    final systemOverlay = loadingBackdrop
        ? Theme.of(context).appBarTheme.systemOverlayStyle
        : SystemUiOverlayStyle.light.copyWith(
            statusBarColor: DesignTokens.componentRemoteViewportBackgroundColor
                .withAlpha(0),
            systemNavigationBarColor:
                DesignTokens.componentRemoteViewportBackgroundColor,
          );
    final messenger = ScaffoldMessenger(
      key: notices.messengerKey,
      child: PopScope(
        canPop: presentation.exiting,
        onPopInvokedWithResult: (popped, _) {
          if (popped) return;
          if (loadingBackdrop) {
            unawaited(leave());
          } else if (canSendInput) {
            pressNavigationKey(4);
          }
        },
        child: Focus(
          autofocus: true,
          focusNode: keyboardFocus,
          onKeyEvent: key,
          onFocusChange: (focused) {
            updateClipboardFocus(
              sessionId,
              focused && canSendInput && !presentation.covered,
            );
            if (!focused) unawaited(releaseInputs());
          },
          child: Scaffold(
            backgroundColor:
                DesignTokens.componentRemoteViewportBackgroundColor,
            resizeToAvoidBottomInset: true,
            bottomNavigationBar: showNavigationBar && !loadingBackdrop
                ? RemoteNavigationBar(
                    enabled: canSendInput,
                    onBack: () => pressNavigationKey(4),
                    onHome: () => pressNavigationKey(3),
                    onRecent: () => pressNavigationKey(187),
                  )
                : null,
            // 视频占满可绘制视口，叠加控件自行扣除安全区与系统手势边距。
            body: FileDropRegion(
              label: context.l10n.filesDropToDownloads(
                deviceName(currentDevice ?? widget.device),
              ),
              onDrop: !previewOnly && valid && currentDevice != null
                  ? (paths) =>
                        unawaited(sendPaths(context, ref, currentDevice, paths))
                  : null,
              child: DesktopStage(
                child: RemoteStage(
                  presentation: presentation,
                  inputs: inputs,
                  onViewport: (size) =>
                      displaySizing.observeViewport(size * scale),
                  deviceLabel: deviceName(widget.device),
                  independent: widget.packageName != null,
                  recovery: recovery,
                  ime: ime,
                  sensitive: false,
                  inputFocus: inputFocus,
                  needsWake:
                      widget.destination == null &&
                      (screenState.screenOn == false ||
                          screenState.screenLocked == true ||
                          (screenState.screenOn == null &&
                              screenState.screenLocked == null &&
                              presentation.errorCode == 'device_asleep')),
                  screenOff:
                      widget.destination == null &&
                      (screenState.screenOn == false ||
                          screenState.screenOn == null &&
                              presentation.errorCode == 'device_asleep'),
                  onWake: widget.destination != null || waking
                      ? null
                      : wakeScreen,
                  onClose: presentation.exiting ? null : leave,
                  onSwitchWindow: switchWindows,
                  controls: desktop == null
                      ? ExitHandle(
                          key: const ValueKey('remote-exit-handle'),
                          tools: tools,
                          soundControl: previewOnly
                              ? null
                              : RemoteAudioControl(deviceId: widget.device.id),
                        )
                      : RemoteWindowToolbar(
                          tools: tools,
                          onTop: desktop.onTop,
                          onToggleOnTop: () =>
                              desktop.setOnTop(!desktop.onTop.value),
                          soundControl: previewOnly
                              ? null
                              : RemoteAudioControl(
                                  deviceId: widget.device.id,
                                  compact: true,
                                ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return systemOverlay == null
        ? messenger
        : AnnotatedRegion<SystemUiOverlayStyle>(
            value: systemOverlay,
            child: messenger,
          );
  }
}
