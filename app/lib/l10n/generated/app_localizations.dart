// GENERATED CODE - DO NOT MODIFY BY HAND
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_th.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('ru'),
    Locale('th'),
    Locale('vi'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @collapseSidebar.
  ///
  /// In zh, this message translates to:
  /// **'收起侧边栏'**
  String get collapseSidebar;

  /// No description provided for @expandSidebar.
  ///
  /// In zh, this message translates to:
  /// **'展开侧边栏'**
  String get expandSidebar;

  /// 应用名称
  ///
  /// In zh, this message translates to:
  /// **'FScrcpy'**
  String get appName;

  /// No description provided for @languageTitle.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get languageSystem;

  /// No description provided for @controlDisplayList.
  ///
  /// In zh, this message translates to:
  /// **'显示器与预览'**
  String get controlDisplayList;

  /// No description provided for @controlDisplayUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法确认显示器，请重新选择'**
  String get controlDisplayUnavailable;

  /// No description provided for @controlPreviewOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅可预览外接屏和无线屏'**
  String get controlPreviewOnly;

  /// No description provided for @controlDesktop.
  ///
  /// In zh, this message translates to:
  /// **'手机桌面（实验性）'**
  String get controlDesktop;

  /// No description provided for @controlDesktopRequires.
  ///
  /// In zh, this message translates to:
  /// **'手机桌面需要 Android 17 或更高版本'**
  String get controlDesktopRequires;

  /// No description provided for @controlReopenWindow.
  ///
  /// In zh, this message translates to:
  /// **'重新打开窗口后生效'**
  String get controlReopenWindow;

  /// No description provided for @controlWindowPixels.
  ///
  /// In zh, this message translates to:
  /// **'适配窗口像素'**
  String get controlWindowPixels;

  /// No description provided for @controlWindowIme.
  ///
  /// In zh, this message translates to:
  /// **'手机输入法'**
  String get controlWindowIme;

  /// No description provided for @controlAudioRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试声音'**
  String get controlAudioRetry;

  /// No description provided for @controlVideoRetry.
  ///
  /// In zh, this message translates to:
  /// **'刷新画面'**
  String get controlVideoRetry;

  /// No description provided for @controlStreamInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'画面传输中断，请检查连接。'**
  String get controlStreamInterrupted;

  /// No description provided for @controlIndependentViews.
  ///
  /// In zh, this message translates to:
  /// **'独立窗口'**
  String get controlIndependentViews;

  /// No description provided for @commonActionFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作未完成。请稍后重试。'**
  String get commonActionFailed;

  /// No description provided for @commonSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get commonSave;

  /// No description provided for @commonCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get commonConfirm;

  /// No description provided for @commonDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get commonDone;

  /// No description provided for @commonClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get commonClose;

  /// No description provided for @commonRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get commonRetry;

  /// No description provided for @commonBack.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get commonBack;

  /// No description provided for @commonGotIt.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get commonGotIt;

  /// No description provided for @commonLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取'**
  String get commonLoading;

  /// No description provided for @commonLoadingContent.
  ///
  /// In zh, this message translates to:
  /// **'正在加载'**
  String get commonLoadingContent;

  /// No description provided for @commonSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get commonSearch;

  /// No description provided for @commonClear.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get commonClear;

  /// No description provided for @commonClearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清除搜索'**
  String get commonClearSearch;

  /// No description provided for @commonCloseSearch.
  ///
  /// In zh, this message translates to:
  /// **'关闭搜索'**
  String get commonCloseSearch;

  /// No description provided for @commonEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时没有内容'**
  String get commonEmptyTitle;

  /// No description provided for @commonTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'请稍后重试。'**
  String get commonTryAgainLater;

  /// No description provided for @commonRecheck.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get commonRecheck;

  /// No description provided for @commonRecoveryCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认手机的连接状态，正在自动重试。也可以立即重新检查。'**
  String get commonRecoveryCheckFailed;

  /// No description provided for @commonRecoveryChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检查手机的连接状态，请稍候。'**
  String get commonRecoveryChecking;

  /// No description provided for @commonMinimize.
  ///
  /// In zh, this message translates to:
  /// **'最小化'**
  String get commonMinimize;

  /// No description provided for @commonRestore.
  ///
  /// In zh, this message translates to:
  /// **'还原'**
  String get commonRestore;

  /// No description provided for @commonMaximize.
  ///
  /// In zh, this message translates to:
  /// **'最大化'**
  String get commonMaximize;

  /// No description provided for @commonNavDevices.
  ///
  /// In zh, this message translates to:
  /// **'设备'**
  String get commonNavDevices;

  /// No description provided for @commonNavTransfers.
  ///
  /// In zh, this message translates to:
  /// **'传输'**
  String get commonNavTransfers;

  /// No description provided for @commonNavSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get commonNavSettings;

  /// No description provided for @commonNotificationExpired.
  ///
  /// In zh, this message translates to:
  /// **'这条提醒已失效'**
  String get commonNotificationExpired;

  /// No description provided for @commonIncomingCallFallback.
  ///
  /// In zh, this message translates to:
  /// **'当前来电'**
  String get commonIncomingCallFallback;

  /// No description provided for @commonIncomingCallBanner.
  ///
  /// In zh, this message translates to:
  /// **'{device} · {caller}\n声音仍在手机'**
  String commonIncomingCallBanner(String device, String caller);

  /// No description provided for @commonViewCall.
  ///
  /// In zh, this message translates to:
  /// **'查看电话'**
  String get commonViewCall;

  /// No description provided for @commonAudioStopUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认手机声音是否已停止。请先检查声音状态。'**
  String get commonAudioStopUnconfirmed;

  /// No description provided for @commonAudioPlayFailed.
  ///
  /// In zh, this message translates to:
  /// **'手机声音无法播放。请检查手机连接后重试。'**
  String get commonAudioPlayFailed;

  /// No description provided for @commonViewReleased.
  ///
  /// In zh, this message translates to:
  /// **'画面所有者已释放。'**
  String get commonViewReleased;

  /// No description provided for @commonInternalStorage.
  ///
  /// In zh, this message translates to:
  /// **'内部存储'**
  String get commonInternalStorage;

  /// No description provided for @commonDeviceRoot.
  ///
  /// In zh, this message translates to:
  /// **'设备根目录'**
  String get commonDeviceRoot;

  /// No description provided for @commonDeviceFiles.
  ///
  /// In zh, this message translates to:
  /// **'设备文件'**
  String get commonDeviceFiles;

  /// No description provided for @commonInternalStorageRoot.
  ///
  /// In zh, this message translates to:
  /// **'内部存储根目录'**
  String get commonInternalStorageRoot;

  /// No description provided for @commonFileUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法打开这个文件。请在手机上确认文件是否仍可访问。'**
  String get commonFileUnavailable;

  /// No description provided for @commonRemoteActionFailed.
  ///
  /// In zh, this message translates to:
  /// **'手机屏幕操作未完成。请检查手机连接后重试。'**
  String get commonRemoteActionFailed;

  /// No description provided for @commonRemoteUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前平台尚未提供实时画面，请在手机上继续处理。'**
  String get commonRemoteUnsupported;

  /// No description provided for @commonAndroidDevice.
  ///
  /// In zh, this message translates to:
  /// **'Android 设备'**
  String get commonAndroidDevice;

  /// No description provided for @commonStatusWaitingReconnect.
  ///
  /// In zh, this message translates to:
  /// **'等待重连'**
  String get commonStatusWaitingReconnect;

  /// No description provided for @commonStatusOffline.
  ///
  /// In zh, this message translates to:
  /// **'已断开'**
  String get commonStatusOffline;

  /// No description provided for @commonStatusConnected.
  ///
  /// In zh, this message translates to:
  /// **'已连接'**
  String get commonStatusConnected;

  /// No description provided for @commonStatusChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检查'**
  String get commonStatusChecking;

  /// No description provided for @commonStatusConnecting.
  ///
  /// In zh, this message translates to:
  /// **'正在连接'**
  String get commonStatusConnecting;

  /// No description provided for @commonStatusReconnecting.
  ///
  /// In zh, this message translates to:
  /// **'正在恢复连接'**
  String get commonStatusReconnecting;

  /// No description provided for @commonStatusPaired.
  ///
  /// In zh, this message translates to:
  /// **'已配对，尚未连接'**
  String get commonStatusPaired;

  /// No description provided for @commonStatusNeedsRepair.
  ///
  /// In zh, this message translates to:
  /// **'需要重新配对'**
  String get commonStatusNeedsRepair;

  /// No description provided for @commonStatusNeedsAllowOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'需要在手机上重新允许'**
  String get commonStatusNeedsAllowOnPhone;

  /// No description provided for @commonStatusUnchecked.
  ///
  /// In zh, this message translates to:
  /// **'尚未检查'**
  String get commonStatusUnchecked;

  /// No description provided for @commonStatusFailed.
  ///
  /// In zh, this message translates to:
  /// **'失败'**
  String get commonStatusFailed;

  /// No description provided for @commonStatusAuthorizing.
  ///
  /// In zh, this message translates to:
  /// **'请在手机上点「允许」'**
  String get commonStatusAuthorizing;

  /// No description provided for @commonStatusNeedsReauthorize.
  ///
  /// In zh, this message translates to:
  /// **'需要重新授权'**
  String get commonStatusNeedsReauthorize;

  /// No description provided for @commonStatusAvailable.
  ///
  /// In zh, this message translates to:
  /// **'可用'**
  String get commonStatusAvailable;

  /// No description provided for @commonStatusLimited.
  ///
  /// In zh, this message translates to:
  /// **'受限'**
  String get commonStatusLimited;

  /// No description provided for @commonStatusUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'不可用'**
  String get commonStatusUnavailable;

  /// No description provided for @commonStatusNeedsSetup.
  ///
  /// In zh, this message translates to:
  /// **'需要设置'**
  String get commonStatusNeedsSetup;

  /// No description provided for @commonStatusCompleted.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get commonStatusCompleted;

  /// No description provided for @commonStatusCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get commonStatusCancelled;

  /// No description provided for @commonStatusRunning.
  ///
  /// In zh, this message translates to:
  /// **'传输中'**
  String get commonStatusRunning;

  /// No description provided for @commonStatusPending.
  ///
  /// In zh, this message translates to:
  /// **'等待中'**
  String get commonStatusPending;

  /// No description provided for @commonStatusQueued.
  ///
  /// In zh, this message translates to:
  /// **'等待传输'**
  String get commonStatusQueued;

  /// No description provided for @commonStatusFinalizing.
  ///
  /// In zh, this message translates to:
  /// **'正在校验并保存'**
  String get commonStatusFinalizing;

  /// No description provided for @commonStatusInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'已中断'**
  String get commonStatusInterrupted;

  /// No description provided for @commonStatusSkipped.
  ///
  /// In zh, this message translates to:
  /// **'已跳过'**
  String get commonStatusSkipped;

  /// No description provided for @commonStatusReady.
  ///
  /// In zh, this message translates to:
  /// **'画面可用'**
  String get commonStatusReady;

  /// No description provided for @commonStatusActive.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get commonStatusActive;

  /// No description provided for @commonStatusRinging.
  ///
  /// In zh, this message translates to:
  /// **'来电响铃'**
  String get commonStatusRinging;

  /// No description provided for @commonStatusDialing.
  ///
  /// In zh, this message translates to:
  /// **'正在拨号'**
  String get commonStatusDialing;

  /// No description provided for @commonStatusHolding.
  ///
  /// In zh, this message translates to:
  /// **'已保持通话'**
  String get commonStatusHolding;

  /// No description provided for @commonStatusEnded.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get commonStatusEnded;

  /// No description provided for @commonStatusStarting.
  ///
  /// In zh, this message translates to:
  /// **'正在启动'**
  String get commonStatusStarting;

  /// No description provided for @commonStatusPlaying.
  ///
  /// In zh, this message translates to:
  /// **'正在播放'**
  String get commonStatusPlaying;

  /// No description provided for @commonStatusStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止'**
  String get commonStatusStopped;

  /// No description provided for @commonStatusPaused.
  ///
  /// In zh, this message translates to:
  /// **'已暂停'**
  String get commonStatusPaused;

  /// No description provided for @commonStatusConflict.
  ///
  /// In zh, this message translates to:
  /// **'等待处理同名文件'**
  String get commonStatusConflict;

  /// No description provided for @commonStatusPartial.
  ///
  /// In zh, this message translates to:
  /// **'部分完成'**
  String get commonStatusPartial;

  /// No description provided for @commonStatusPartialFailure.
  ///
  /// In zh, this message translates to:
  /// **'部分传输失败'**
  String get commonStatusPartialFailure;

  /// No description provided for @commonStatusCompletedWithSkips.
  ///
  /// In zh, this message translates to:
  /// **'部分内容已跳过'**
  String get commonStatusCompletedWithSkips;

  /// No description provided for @commonStatusUnverified.
  ///
  /// In zh, this message translates to:
  /// **'状态待核验'**
  String get commonStatusUnverified;

  /// No description provided for @commonBatteryCharging.
  ///
  /// In zh, this message translates to:
  /// **'正在充电'**
  String get commonBatteryCharging;

  /// No description provided for @commonBatteryDischarging.
  ///
  /// In zh, this message translates to:
  /// **'正在放电'**
  String get commonBatteryDischarging;

  /// No description provided for @commonBatteryNotCharging.
  ///
  /// In zh, this message translates to:
  /// **'已接电源，未充电'**
  String get commonBatteryNotCharging;

  /// No description provided for @commonBatteryFull.
  ///
  /// In zh, this message translates to:
  /// **'已充满'**
  String get commonBatteryFull;

  /// No description provided for @commonControlledDevice.
  ///
  /// In zh, this message translates to:
  /// **'手机'**
  String get commonControlledDevice;

  /// No description provided for @commonThisDevice.
  ///
  /// In zh, this message translates to:
  /// **'本机'**
  String get commonThisDevice;

  /// No description provided for @commonLocalCache.
  ///
  /// In zh, this message translates to:
  /// **'本机暂存'**
  String get commonLocalCache;

  /// No description provided for @commonTransferListPush.
  ///
  /// In zh, this message translates to:
  /// **'本机 → {device}'**
  String commonTransferListPush(String device);

  /// No description provided for @commonTransferListPull.
  ///
  /// In zh, this message translates to:
  /// **'{device} → 本机'**
  String commonTransferListPull(String device);

  /// No description provided for @commonTransferDetailPush.
  ///
  /// In zh, this message translates to:
  /// **'发送 · 本机 → {device}'**
  String commonTransferDetailPush(String device);

  /// No description provided for @commonTransferDetailPullCache.
  ///
  /// In zh, this message translates to:
  /// **'接收 · {device} → 本机暂存'**
  String commonTransferDetailPullCache(String device);

  /// No description provided for @commonTransferDetailPull.
  ///
  /// In zh, this message translates to:
  /// **'接收 · {device} → 本机'**
  String commonTransferDetailPull(String device);

  /// No description provided for @commonTransferUnknownResult.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认哪些文件已传完。请先查看目标位置，再决定是否重试。'**
  String get commonTransferUnknownResult;

  /// No description provided for @commonTransferPausedHint.
  ///
  /// In zh, this message translates to:
  /// **'传输已暂停。检查手机连接后，可以继续传输。'**
  String get commonTransferPausedHint;

  /// No description provided for @commonTransferInterruptedHint.
  ///
  /// In zh, this message translates to:
  /// **'传输已中断，已完成的部分会保留。请查看详情后再继续。'**
  String get commonTransferInterruptedHint;

  /// No description provided for @commonTransferPartialHint.
  ///
  /// In zh, this message translates to:
  /// **'只传完了部分文件。请在详情中查看哪些文件未完成。'**
  String get commonTransferPartialHint;

  /// No description provided for @commonTransferFailedHint.
  ///
  /// In zh, this message translates to:
  /// **'传输未能完成。请检查手机连接和目标位置后再试。'**
  String get commonTransferFailedHint;

  /// No description provided for @commonTransferResultPending.
  ///
  /// In zh, this message translates to:
  /// **'结果待确认'**
  String get commonTransferResultPending;

  /// No description provided for @commonTransferFailed.
  ///
  /// In zh, this message translates to:
  /// **'传输失败'**
  String get commonTransferFailed;

  /// No description provided for @commonTransferInterruptedKept.
  ///
  /// In zh, this message translates to:
  /// **'已中断，已完成部分保留'**
  String get commonTransferInterruptedKept;

  /// No description provided for @commonTransferAwaitingReconnect.
  ///
  /// In zh, this message translates to:
  /// **'已中断，重连后自动继续'**
  String get commonTransferAwaitingReconnect;

  /// No description provided for @commonTransferStoppedKept.
  ///
  /// In zh, this message translates to:
  /// **'已停止，已完成部分保留'**
  String get commonTransferStoppedKept;

  /// No description provided for @commonTransferCompletedSize.
  ///
  /// In zh, this message translates to:
  /// **'已完成 · {size}'**
  String commonTransferCompletedSize(String size);

  /// No description provided for @commonTransferCompletedSkipped.
  ///
  /// In zh, this message translates to:
  /// **'已完成 · 部分内容已跳过'**
  String get commonTransferCompletedSkipped;

  /// No description provided for @commonTransferCompletedSkippedSize.
  ///
  /// In zh, this message translates to:
  /// **'已完成 · 部分内容已跳过 · {size}'**
  String commonTransferCompletedSkippedSize(String size);

  /// No description provided for @commonTransferPartialCheck.
  ///
  /// In zh, this message translates to:
  /// **'部分完成，请查看每项结果'**
  String get commonTransferPartialCheck;

  /// No description provided for @commonTransferPartialProgress.
  ///
  /// In zh, this message translates to:
  /// **'部分完成 · {progress}'**
  String commonTransferPartialProgress(String progress);

  /// No description provided for @commonTransferPartialFailureCheck.
  ///
  /// In zh, this message translates to:
  /// **'部分传输失败，请查看每项结果'**
  String get commonTransferPartialFailureCheck;

  /// No description provided for @commonTransferPartialFailureProgress.
  ///
  /// In zh, this message translates to:
  /// **'部分传输失败 · {progress}'**
  String commonTransferPartialFailureProgress(String progress);

  /// No description provided for @commonCacheStatusFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法查看哪些文件可以清理。请检查本机存储空间后再试。'**
  String get commonCacheStatusFailed;

  /// No description provided for @commonCacheNothingToClean.
  ///
  /// In zh, this message translates to:
  /// **'目前没有可清理的临时文件。正在使用的文件会保留。'**
  String get commonCacheNothingToClean;

  /// No description provided for @commonCacheCleanTitle.
  ///
  /// In zh, this message translates to:
  /// **'清理可回收暂存？'**
  String get commonCacheCleanTitle;

  /// No description provided for @commonCacheCleanMessage.
  ///
  /// In zh, this message translates to:
  /// **'会清理本机已用完的临时文件。正在使用的文件和手机上的原文件会保留。'**
  String get commonCacheCleanMessage;

  /// No description provided for @commonCacheCleanConfirm.
  ///
  /// In zh, this message translates to:
  /// **'清理暂存'**
  String get commonCacheCleanConfirm;

  /// No description provided for @commonCacheFreed.
  ///
  /// In zh, this message translates to:
  /// **'已释放 {size}。你可以重试，或减少选择的文件数。'**
  String commonCacheFreed(String size);

  /// No description provided for @commonCacheCleanFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法清理临时文件。请关闭正在使用的文件后再试。'**
  String get commonCacheCleanFailed;

  /// No description provided for @commonCacheCleaning.
  ///
  /// In zh, this message translates to:
  /// **'正在清理…'**
  String get commonCacheCleaning;

  /// No description provided for @commonCacheCleanAction.
  ///
  /// In zh, this message translates to:
  /// **'清理可回收暂存'**
  String get commonCacheCleanAction;

  /// No description provided for @commonQuitTransfersTitle.
  ///
  /// In zh, this message translates to:
  /// **'还有 {count} 项在传输，要退出吗？'**
  String commonQuitTransfersTitle(int count);

  /// No description provided for @commonQuitTransfersMessage.
  ///
  /// In zh, this message translates to:
  /// **'退出后传输会停下，下次打开可以接着传。'**
  String get commonQuitTransfersMessage;

  /// No description provided for @commonQuitAnyway.
  ///
  /// In zh, this message translates to:
  /// **'退出'**
  String get commonQuitAnyway;

  /// No description provided for @commonCacheRaiseLimit.
  ///
  /// In zh, this message translates to:
  /// **'提高到 {size}'**
  String commonCacheRaiseLimit(String size);

  /// No description provided for @commonCacheLimitRaised.
  ///
  /// In zh, this message translates to:
  /// **'暂存上限已改为 {size}'**
  String commonCacheLimitRaised(String size);

  /// No description provided for @commonCacheLimitFailed.
  ///
  /// In zh, this message translates to:
  /// **'没能修改暂存上限。请再试一次。'**
  String get commonCacheLimitFailed;

  /// No description provided for @commonCacheReduceSelection.
  ///
  /// In zh, this message translates to:
  /// **'返回减少选择'**
  String get commonCacheReduceSelection;

  /// No description provided for @commonCachePrepareFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时打不开这个文件'**
  String get commonCachePrepareFailedTitle;

  /// No description provided for @commonCachePrepareFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法准备临时文件。请检查本机存储空间。'**
  String get commonCachePrepareFailed;

  /// No description provided for @commonHandleOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'在手机上处理'**
  String get commonHandleOnPhone;

  /// No description provided for @controlWakeStaleConnection.
  ///
  /// In zh, this message translates to:
  /// **'手机刚重新连接过，请再点一次点亮。'**
  String get controlWakeStaleConnection;

  /// No description provided for @controlWakeUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认屏幕是否已点亮。请先查看手机。'**
  String get controlWakeUnconfirmed;

  /// No description provided for @controlScreenshotFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法截图。请等手机画面恢复后再试。'**
  String get controlScreenshotFailed;

  /// No description provided for @controlAppWindowOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'应用没能在窗口里打开。可以改在手机屏幕上用。'**
  String get controlAppWindowOpenFailed;

  /// No description provided for @controlRatioUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认屏幕比例是否已更新。请先查看手机画面。'**
  String get controlRatioUnconfirmed;

  /// No description provided for @controlCloseLaunchTitle.
  ///
  /// In zh, this message translates to:
  /// **'结束这次尝试？'**
  String get controlCloseLaunchTitle;

  /// No description provided for @controlSleepUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认手机是否已熄屏。请先查看手机。'**
  String get controlSleepUnconfirmed;

  /// No description provided for @controlWindowCloseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'画面可能还开着。'**
  String get controlWindowCloseUnconfirmed;

  /// No description provided for @controlWindowClosedCheckAutoSleep.
  ///
  /// In zh, this message translates to:
  /// **'窗口已关闭。请在手机上检查自动熄屏是否已恢复。'**
  String get controlWindowClosedCheckAutoSleep;

  /// No description provided for @controlConnectionUnverified.
  ///
  /// In zh, this message translates to:
  /// **'正在确认连接'**
  String get controlConnectionUnverified;

  /// No description provided for @controlPhoneScreenClosed.
  ///
  /// In zh, this message translates to:
  /// **'手机画面已停止。点「检查连接」重新打开。'**
  String get controlPhoneScreenClosed;

  /// No description provided for @controlPhoneScreenDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'手机画面已断开。手机重新连上后会自动恢复。'**
  String get controlPhoneScreenDisconnected;

  /// No description provided for @controlSessionNotThisWindow.
  ///
  /// In zh, this message translates to:
  /// **'这个画面属于另一个窗口，请重新打开。'**
  String get controlSessionNotThisWindow;

  /// No description provided for @controlIntentNotThisWindow.
  ///
  /// In zh, this message translates to:
  /// **'打开意图不属于当前控制窗口。'**
  String get controlIntentNotThisWindow;

  /// No description provided for @controlReceiptNotThisWindow.
  ///
  /// In zh, this message translates to:
  /// **'这个画面已经失效，请重新打开。'**
  String get controlReceiptNotThisWindow;

  /// No description provided for @controlConnectionNotConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'尚未确认当前设备连接。'**
  String get controlConnectionNotConfirmed;

  /// No description provided for @controlForegroundUnknown.
  ///
  /// In zh, this message translates to:
  /// **'无法确认手机当前前台应用。'**
  String get controlForegroundUnknown;

  /// No description provided for @controlForegroundNoTask.
  ///
  /// In zh, this message translates to:
  /// **'当前前台内容没有可接续的应用任务。'**
  String get controlForegroundNoTask;

  /// No description provided for @controlForegroundChanged.
  ///
  /// In zh, this message translates to:
  /// **'手机前台应用已变化，请重试。'**
  String get controlForegroundChanged;

  /// No description provided for @controlRendererNotReady.
  ///
  /// In zh, this message translates to:
  /// **'尚未确认恢复后的画面，请重新检查。'**
  String get controlRendererNotReady;

  /// No description provided for @controlScreenPresenceUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认手机画面是否还在。请检查连接。'**
  String get controlScreenPresenceUnconfirmed;

  /// No description provided for @controlPhoneScreenOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开手机画面。请检查手机连接后重试。'**
  String get controlPhoneScreenOpenFailed;

  /// No description provided for @controlAppOpenUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认应用是否已打开。请先查看手机屏幕。'**
  String get controlAppOpenUnconfirmed;

  /// No description provided for @controlLaunchRecordClosed.
  ///
  /// In zh, this message translates to:
  /// **'这次尝试已结束。需要时可以重新打开。'**
  String get controlLaunchRecordClosed;

  /// No description provided for @controlRecheckingActivity.
  ///
  /// In zh, this message translates to:
  /// **'正在重新连上手机，连好后就能继续操作。'**
  String get controlRecheckingActivity;

  /// No description provided for @controlRestoreFailed.
  ///
  /// In zh, this message translates to:
  /// **'原来的画面打不开了，请重新打开。'**
  String get controlRestoreFailed;

  /// No description provided for @controlDisplaySettingsFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法更改画面设置。请在「画面与控制」中重试。'**
  String get controlDisplaySettingsFailed;

  /// No description provided for @controlSourceChanged.
  ///
  /// In zh, this message translates to:
  /// **'画面来源已变化，请关闭本页后重新打开。'**
  String get controlSourceChanged;

  /// No description provided for @controlInputBusy.
  ///
  /// In zh, this message translates to:
  /// **'操作太快了。请稍等片刻再试。'**
  String get controlInputBusy;

  /// No description provided for @controlKeepAwakeUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认手机是否会保持亮屏。请先查看手机。'**
  String get controlKeepAwakeUnconfirmed;

  /// No description provided for @controlClarity320.
  ///
  /// In zh, this message translates to:
  /// **'320P（流畅）'**
  String get controlClarity320;

  /// No description provided for @controlClarity720.
  ///
  /// In zh, this message translates to:
  /// **'720P（均衡）'**
  String get controlClarity720;

  /// No description provided for @controlClarity1080.
  ///
  /// In zh, this message translates to:
  /// **'1080P（清晰）'**
  String get controlClarity1080;

  /// No description provided for @controlClarity1920.
  ///
  /// In zh, this message translates to:
  /// **'1920P（超清）'**
  String get controlClarity1920;

  /// No description provided for @controlOriginalQuality.
  ///
  /// In zh, this message translates to:
  /// **'原画'**
  String get controlOriginalQuality;

  /// No description provided for @controlVideoFormat.
  ///
  /// In zh, this message translates to:
  /// **'视频格式'**
  String get controlVideoFormat;

  /// No description provided for @controlVideoEncoder.
  ///
  /// In zh, this message translates to:
  /// **'视频编码器'**
  String get controlVideoEncoder;

  /// No description provided for @controlVideoDecoder.
  ///
  /// In zh, this message translates to:
  /// **'视频解码'**
  String get controlVideoDecoder;

  /// No description provided for @controlAutomaticDecoder.
  ///
  /// In zh, this message translates to:
  /// **'自动（硬件优先）'**
  String get controlAutomaticDecoder;

  /// No description provided for @controlSoftwareDecoder.
  ///
  /// In zh, this message translates to:
  /// **'软件解码'**
  String get controlSoftwareDecoder;

  /// No description provided for @controlReopenAffectedWindows.
  ///
  /// In zh, this message translates to:
  /// **'请关闭受影响的画面后重新打开。'**
  String get controlReopenAffectedWindows;

  /// No description provided for @controlCodecUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认手机支持哪些画面格式。'**
  String get controlCodecUnknown;

  /// No description provided for @controlCodecNoEncoder.
  ///
  /// In zh, this message translates to:
  /// **'手机无法使用当前的画面格式，画面可能打不开。'**
  String get controlCodecNoEncoder;

  /// No description provided for @controlCodecNoDecoder.
  ///
  /// In zh, this message translates to:
  /// **'本机无法播放当前的画面格式，画面可能打不开。'**
  String get controlCodecNoDecoder;

  /// No description provided for @controlCodecUnverified.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认本机能否播放当前的画面格式。'**
  String get controlCodecUnverified;

  /// No description provided for @controlSettingsPartiallyApplied.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存，{count} 个画面未能应用。'**
  String controlSettingsPartiallyApplied(int count);

  /// No description provided for @controlSettingsSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法保存画面设置。请稍后重试。'**
  String get controlSettingsSaveFailed;

  /// No description provided for @controlSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'画面与控制'**
  String get controlSettingsTitle;

  /// No description provided for @controlPictureQuality.
  ///
  /// In zh, this message translates to:
  /// **'画质'**
  String get controlPictureQuality;

  /// No description provided for @controlSettingsWindowFailed.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存。{name}的画面设置未能更新，请关闭该窗口后重新打开。'**
  String controlSettingsWindowFailed(String name);

  /// No description provided for @controlClarity.
  ///
  /// In zh, this message translates to:
  /// **'清晰度'**
  String get controlClarity;

  /// No description provided for @controlAdvancedQuality.
  ///
  /// In zh, this message translates to:
  /// **'高级'**
  String get controlAdvancedQuality;

  /// No description provided for @controlFrameRateLimit.
  ///
  /// In zh, this message translates to:
  /// **'帧率上限'**
  String get controlFrameRateLimit;

  /// No description provided for @controlActiveScreens.
  ///
  /// In zh, this message translates to:
  /// **'正在使用的画面'**
  String get controlActiveScreens;

  /// No description provided for @controlShowNavigationKeys.
  ///
  /// In zh, this message translates to:
  /// **'显示导航键'**
  String get controlShowNavigationKeys;

  /// No description provided for @controlMouseShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'鼠标右键返回，中键回主屏幕'**
  String get controlMouseShortcuts;

  /// No description provided for @controlWakeOnStart.
  ///
  /// In zh, this message translates to:
  /// **'新画面启动时点亮屏幕'**
  String get controlWakeOnStart;

  /// No description provided for @controlSleepOnLastClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭最后画面时熄屏'**
  String get controlSleepOnLastClose;

  /// No description provided for @controlStayAwake.
  ///
  /// In zh, this message translates to:
  /// **'保持手机唤醒'**
  String get controlStayAwake;

  /// No description provided for @controlScreenLayout.
  ///
  /// In zh, this message translates to:
  /// **'屏幕布局'**
  String get controlScreenLayout;

  /// No description provided for @controlAspectRatio.
  ///
  /// In zh, this message translates to:
  /// **'屏幕比例'**
  String get controlAspectRatio;

  /// No description provided for @controlRatioOriginal.
  ///
  /// In zh, this message translates to:
  /// **'原始比例'**
  String get controlRatioOriginal;

  /// No description provided for @controlRatioAutomatic.
  ///
  /// In zh, this message translates to:
  /// **'自动适应可用空间'**
  String get controlRatioAutomatic;

  /// No description provided for @controlRatioCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get controlRatioCustom;

  /// No description provided for @controlRatioCustomTitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义屏幕比例'**
  String get controlRatioCustomTitle;

  /// No description provided for @controlRatioCustomLabel.
  ///
  /// In zh, this message translates to:
  /// **'宽:高，例如 9:16，范围 1:5 至 5:1'**
  String get controlRatioCustomLabel;

  /// No description provided for @controlRatioInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的宽:高，比例范围为 1:5 至 5:1。'**
  String get controlRatioInvalid;

  /// No description provided for @controlRatioSaved.
  ///
  /// In zh, this message translates to:
  /// **'屏幕比例已保存，用于新建画面。'**
  String get controlRatioSaved;

  /// No description provided for @controlRatioSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法更改屏幕比例。请检查手机连接后重试。'**
  String get controlRatioSaveFailed;

  /// No description provided for @controlScreenshotSaveTitle.
  ///
  /// In zh, this message translates to:
  /// **'保存截图到系统位置'**
  String get controlScreenshotSaveTitle;

  /// No description provided for @controlScreenshotLastFrame.
  ///
  /// In zh, this message translates to:
  /// **'最后画面'**
  String get controlScreenshotLastFrame;

  /// No description provided for @controlScreenshotCurrentFrame.
  ///
  /// In zh, this message translates to:
  /// **'当前视频帧'**
  String get controlScreenshotCurrentFrame;

  /// No description provided for @controlScreenshot.
  ///
  /// In zh, this message translates to:
  /// **'截图'**
  String get controlScreenshot;

  /// No description provided for @controlScreenshotFileName.
  ///
  /// In zh, this message translates to:
  /// **'截图-{id}'**
  String controlScreenshotFileName(String id);

  /// No description provided for @controlScreenshotUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这张截图已不可用。请返回手机画面重新截图。'**
  String get controlScreenshotUnavailable;

  /// No description provided for @controlScreenshotPausedSemantics.
  ///
  /// In zh, this message translates to:
  /// **'暂停前最后接收到的画面截图'**
  String get controlScreenshotPausedSemantics;

  /// No description provided for @controlScreenshotCurrentSemantics.
  ///
  /// In zh, this message translates to:
  /// **'当前接收到的视频帧截图'**
  String get controlScreenshotCurrentSemantics;

  /// No description provided for @controlScreenshotThumbnailFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法显示缩略图，仍可尝试保存原始截图。'**
  String get controlScreenshotThumbnailFailed;

  /// No description provided for @controlScreenshotPixels.
  ///
  /// In zh, this message translates to:
  /// **'{width} × {height} 像素'**
  String controlScreenshotPixels(int width, int height);

  /// No description provided for @controlScreenshotCached.
  ///
  /// In zh, this message translates to:
  /// **'截图已保存到本机。需要发给别人时可以直接分享。'**
  String get controlScreenshotCached;

  /// No description provided for @controlScreenshotPausedNote.
  ///
  /// In zh, this message translates to:
  /// **'这是暂停前最后接收到的画面，并非手机当前实时画面。'**
  String get controlScreenshotPausedNote;

  /// No description provided for @controlScreenshotScaledNote.
  ///
  /// In zh, this message translates to:
  /// **'受画面尺寸限制，截图已按比例缩小。'**
  String get controlScreenshotScaledNote;

  /// No description provided for @controlScreenshotSave.
  ///
  /// In zh, this message translates to:
  /// **'保存到系统位置'**
  String get controlScreenshotSave;

  /// No description provided for @controlScreenshotSaved.
  ///
  /// In zh, this message translates to:
  /// **'截图已保存'**
  String get controlScreenshotSaved;

  /// No description provided for @controlScreenshotSavedCopied.
  ///
  /// In zh, this message translates to:
  /// **'截图已保存并复制'**
  String get controlScreenshotSavedCopied;

  /// No description provided for @controlPhone.
  ///
  /// In zh, this message translates to:
  /// **'手机'**
  String get controlPhone;

  /// No description provided for @controlAppWindowOpenFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'应用没能在窗口里打开'**
  String get controlAppWindowOpenFailedTitle;

  /// No description provided for @controlPhoneScreenOpenFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'无法打开手机屏幕'**
  String get controlPhoneScreenOpenFailedTitle;

  /// No description provided for @controlSessionEnded.
  ///
  /// In zh, this message translates to:
  /// **'画面已关闭'**
  String get controlSessionEnded;

  /// No description provided for @controlAdjustIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'画面调整未完成'**
  String get controlAdjustIncomplete;

  /// No description provided for @controlPaused.
  ///
  /// In zh, this message translates to:
  /// **'已暂停'**
  String get controlPaused;

  /// No description provided for @controlScreenOpenFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'无法打开画面'**
  String get controlScreenOpenFailedTitle;

  /// No description provided for @controlRecheck.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get controlRecheck;

  /// No description provided for @controlReadOnlyCheck.
  ///
  /// In zh, this message translates to:
  /// **'检查画面状态'**
  String get controlReadOnlyCheck;

  /// No description provided for @controlReopen.
  ///
  /// In zh, this message translates to:
  /// **'重新打开'**
  String get controlReopen;

  /// No description provided for @controlCheckConnection.
  ///
  /// In zh, this message translates to:
  /// **'检查连接'**
  String get controlCheckConnection;

  /// No description provided for @controlManageActivities.
  ///
  /// In zh, this message translates to:
  /// **'查看正在进行的'**
  String get controlManageActivities;

  /// No description provided for @controlMoveToPhoneScreen.
  ///
  /// In zh, this message translates to:
  /// **'放回手机'**
  String get controlMoveToPhoneScreen;

  /// No description provided for @controlCloseLaunchRecord.
  ///
  /// In zh, this message translates to:
  /// **'结束这次尝试'**
  String get controlCloseLaunchRecord;

  /// No description provided for @controlResumesAfterReconnect.
  ///
  /// In zh, this message translates to:
  /// **'连接恢复后，手机画面会继续显示。'**
  String get controlResumesAfterReconnect;

  /// No description provided for @controlStepConnected.
  ///
  /// In zh, this message translates to:
  /// **'已连接 {device}'**
  String controlStepConnected(String device);

  /// No description provided for @controlStepServiceStarted.
  ///
  /// In zh, this message translates to:
  /// **'手机已准备好画面'**
  String get controlStepServiceStarted;

  /// No description provided for @controlStepServiceFailed.
  ///
  /// In zh, this message translates to:
  /// **'手机没能准备好画面'**
  String get controlStepServiceFailed;

  /// No description provided for @controlStepServiceStarting.
  ///
  /// In zh, this message translates to:
  /// **'手机正在准备画面…'**
  String get controlStepServiceStarting;

  /// No description provided for @controlStepFirstFrame.
  ///
  /// In zh, this message translates to:
  /// **'显示画面'**
  String get controlStepFirstFrame;

  /// No description provided for @controlStepFirstFrameFailed.
  ///
  /// In zh, this message translates to:
  /// **'没有收到画面'**
  String get controlStepFirstFrameFailed;

  /// No description provided for @controlStepFirstFrameReceiving.
  ///
  /// In zh, this message translates to:
  /// **'正在等待画面…'**
  String get controlStepFirstFrameReceiving;

  /// No description provided for @controlNavHome.
  ///
  /// In zh, this message translates to:
  /// **'主屏幕'**
  String get controlNavHome;

  /// No description provided for @controlNavRecents.
  ///
  /// In zh, this message translates to:
  /// **'最近任务'**
  String get controlNavRecents;

  /// No description provided for @controlAudioRecheck.
  ///
  /// In zh, this message translates to:
  /// **'重新检查声音'**
  String get controlAudioRecheck;

  /// No description provided for @controlAudioRetryCleanup.
  ///
  /// In zh, this message translates to:
  /// **'再关一次声音'**
  String get controlAudioRetryCleanup;

  /// No description provided for @controlAudioResume.
  ///
  /// In zh, this message translates to:
  /// **'恢复设备声音'**
  String get controlAudioResume;

  /// No description provided for @controlAudioPlay.
  ///
  /// In zh, this message translates to:
  /// **'播放设备声音'**
  String get controlAudioPlay;

  /// No description provided for @controlAudioMute.
  ///
  /// In zh, this message translates to:
  /// **'静音设备声音'**
  String get controlAudioMute;

  /// No description provided for @controlAudioConnectionUnverified.
  ///
  /// In zh, this message translates to:
  /// **'正在重新连接，声音已暂停'**
  String get controlAudioConnectionUnverified;

  /// No description provided for @controlAudioRequiresAndroid11.
  ///
  /// In zh, this message translates to:
  /// **'设备声音需要 Android 11 或更新版本'**
  String get controlAudioRequiresAndroid11;

  /// No description provided for @controlAudioReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取手机声音状态。请检查连接后重试。'**
  String get controlAudioReadFailed;

  /// No description provided for @controlAudioPreviousNotEnded.
  ///
  /// In zh, this message translates to:
  /// **'上一次播放还没有完全结束。请先停止手机声音，再重新播放。'**
  String get controlAudioPreviousNotEnded;

  /// No description provided for @controlAudioChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检查声音'**
  String get controlAudioChecking;

  /// No description provided for @controlAudioMutedLocally.
  ///
  /// In zh, this message translates to:
  /// **'本机已静音，手机采集状态不受影响'**
  String get controlAudioMutedLocally;

  /// No description provided for @controlAudioPendingResume.
  ///
  /// In zh, this message translates to:
  /// **'设备声音待恢复'**
  String get controlAudioPendingResume;

  /// No description provided for @controlAudioPlaying.
  ///
  /// In zh, this message translates to:
  /// **'正在播放设备声音'**
  String get controlAudioPlaying;

  /// No description provided for @controlAudioNotPlaying.
  ///
  /// In zh, this message translates to:
  /// **'手机声音尚未播放。'**
  String get controlAudioNotPlaying;

  /// No description provided for @controlAudioLabel.
  ///
  /// In zh, this message translates to:
  /// **'设备声音'**
  String get controlAudioLabel;

  /// No description provided for @controlAudioDescription.
  ///
  /// In zh, this message translates to:
  /// **'{action}。{status}'**
  String controlAudioDescription(String action, String status);

  /// No description provided for @controlAudioChangeFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法更改手机声音设置。请检查手机连接后重试。'**
  String get controlAudioChangeFailed;

  /// No description provided for @controlCancelWaiting.
  ///
  /// In zh, this message translates to:
  /// **'关闭等待'**
  String get controlCancelWaiting;

  /// No description provided for @controlSwitchWindow.
  ///
  /// In zh, this message translates to:
  /// **'切换窗口'**
  String get controlSwitchWindow;

  /// No description provided for @controlOpenFailedStage.
  ///
  /// In zh, this message translates to:
  /// **'无法打开'**
  String get controlOpenFailedStage;

  /// No description provided for @controlOpeningAppWindow.
  ///
  /// In zh, this message translates to:
  /// **'正在打开应用窗口'**
  String get controlOpeningAppWindow;

  /// No description provided for @controlOpeningPhoneScreen.
  ///
  /// In zh, this message translates to:
  /// **'正在打开手机屏幕'**
  String get controlOpeningPhoneScreen;

  /// No description provided for @controlAdjustingScreen.
  ///
  /// In zh, this message translates to:
  /// **'正在调整画面…'**
  String get controlAdjustingScreen;

  /// No description provided for @controlWakeScreen.
  ///
  /// In zh, this message translates to:
  /// **'点亮屏幕'**
  String get controlWakeScreen;

  /// No description provided for @controlDevicePhoneScreen.
  ///
  /// In zh, this message translates to:
  /// **'{device} · 手机屏幕'**
  String controlDevicePhoneScreen(String device);

  /// No description provided for @controlExpandTools.
  ///
  /// In zh, this message translates to:
  /// **'展开画面工具，{device}，{connection}'**
  String controlExpandTools(String device, String connection);

  /// No description provided for @controlToolsLabel.
  ///
  /// In zh, this message translates to:
  /// **'画面工具，{mode}'**
  String controlToolsLabel(String mode);

  /// No description provided for @controlModeAppWindow.
  ///
  /// In zh, this message translates to:
  /// **'应用窗口'**
  String get controlModeAppWindow;

  /// No description provided for @controlModeFullScreen.
  ///
  /// In zh, this message translates to:
  /// **'整机画面'**
  String get controlModeFullScreen;

  /// No description provided for @controlSleep.
  ///
  /// In zh, this message translates to:
  /// **'锁定手机'**
  String get controlSleep;

  /// No description provided for @controlPhoneScreenOff.
  ///
  /// In zh, this message translates to:
  /// **'仅关手机屏幕'**
  String get controlPhoneScreenOff;

  /// No description provided for @controlPhoneScreenOn.
  ///
  /// In zh, this message translates to:
  /// **'点亮手机屏幕'**
  String get controlPhoneScreenOn;

  /// No description provided for @controlPhoneScreenOffNotice.
  ///
  /// In zh, this message translates to:
  /// **'手机屏幕已关闭，这里照常操作。按手机电源键可以随时点亮。'**
  String get controlPhoneScreenOffNotice;

  /// No description provided for @controlBackGestureNotice.
  ///
  /// In zh, this message translates to:
  /// **'返回会操作对方的手机。点侧边把手可返回工作台或结束画面。'**
  String get controlBackGestureNotice;

  /// No description provided for @controlConvertToAppWindow.
  ///
  /// In zh, this message translates to:
  /// **'弹出为窗口'**
  String get controlConvertToAppWindow;

  /// No description provided for @controlKeyboard.
  ///
  /// In zh, this message translates to:
  /// **'键盘'**
  String get controlKeyboard;

  /// No description provided for @controlInputMethod.
  ///
  /// In zh, this message translates to:
  /// **'用输入法打字'**
  String get controlInputMethod;

  /// No description provided for @controlPinWindow.
  ///
  /// In zh, this message translates to:
  /// **'窗口置顶'**
  String get controlPinWindow;

  /// No description provided for @controlUnpinWindow.
  ///
  /// In zh, this message translates to:
  /// **'取消置顶'**
  String get controlUnpinWindow;

  /// No description provided for @controlClipboardOfferTitle.
  ///
  /// In zh, this message translates to:
  /// **'自动同步剪贴板？'**
  String get controlClipboardOfferTitle;

  /// No description provided for @controlClipboardOfferMessage.
  ///
  /// In zh, this message translates to:
  /// **'开启后，操作画面时在两边复制的文字会自动互通，包括密码。之后可以在设备管理里更改。'**
  String get controlClipboardOfferMessage;

  /// No description provided for @controlClipboardOfferAccept.
  ///
  /// In zh, this message translates to:
  /// **'自动同步'**
  String get controlClipboardOfferAccept;

  /// No description provided for @controlClipboardOfferDecline.
  ///
  /// In zh, this message translates to:
  /// **'不同步'**
  String get controlClipboardOfferDecline;

  /// No description provided for @controlReviewActivities.
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get controlReviewActivities;

  /// No description provided for @controlRotate.
  ///
  /// In zh, this message translates to:
  /// **'旋转'**
  String get controlRotate;

  /// No description provided for @controlRotationUnchanged.
  ///
  /// In zh, this message translates to:
  /// **'手机画面方向暂无变化，当前应用可能限制了旋转。'**
  String get controlRotationUnchanged;

  /// No description provided for @controlCloseScreen.
  ///
  /// In zh, this message translates to:
  /// **'结束此画面'**
  String get controlCloseScreen;

  /// No description provided for @controlCollapseTools.
  ///
  /// In zh, this message translates to:
  /// **'收起画面工具'**
  String get controlCollapseTools;

  /// No description provided for @routerDevice.
  ///
  /// In zh, this message translates to:
  /// **'设备'**
  String get routerDevice;

  /// No description provided for @routerRemoteWindows.
  ///
  /// In zh, this message translates to:
  /// **'远控窗口'**
  String get routerRemoteWindows;

  /// No description provided for @routerPhoneScreen.
  ///
  /// In zh, this message translates to:
  /// **'手机屏幕'**
  String get routerPhoneScreen;

  /// No description provided for @routerBackToWorkbench.
  ///
  /// In zh, this message translates to:
  /// **'返回工作台'**
  String get routerBackToWorkbench;

  /// No description provided for @routerShowCurrentOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅显示当前画面'**
  String get routerShowCurrentOnly;

  /// No description provided for @routerLoadingDevice.
  ///
  /// In zh, this message translates to:
  /// **'正在读取设备'**
  String get routerLoadingDevice;

  /// No description provided for @routerPairWithCurrent.
  ///
  /// In zh, this message translates to:
  /// **'与当前画面并排'**
  String get routerPairWithCurrent;

  /// No description provided for @routerLocationUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这个位置无法打开，请从设备列表重新选择功能。'**
  String get routerLocationUnavailable;

  /// No description provided for @routerRemoteRestoreFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法恢复手机画面。请回到设备工作台，点「打开手机屏幕」。'**
  String get routerRemoteRestoreFailed;

  /// No description provided for @routerSessionUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这次打开的画面已不可用。请回到设备工作台重新打开。'**
  String get routerSessionUnavailable;

  /// No description provided for @routerContentNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到这项内容'**
  String get routerContentNotFound;

  /// No description provided for @routerScreenshotExpired.
  ///
  /// In zh, this message translates to:
  /// **'本次截图信息已失效，请返回手机画面重新截图。'**
  String get routerScreenshotExpired;

  /// No description provided for @routerNothingToSave.
  ///
  /// In zh, this message translates to:
  /// **'没有可保存的文件。请先在「传输」中查看结果。'**
  String get routerNothingToSave;

  /// No description provided for @routerSessionGone.
  ///
  /// In zh, this message translates to:
  /// **'这个画面已经关闭，请重新打开。'**
  String get routerSessionGone;

  /// No description provided for @routerWindowLostScreen.
  ///
  /// In zh, this message translates to:
  /// **'这个控制窗口已失去原画面，请回工作台重新打开。'**
  String get routerWindowLostScreen;

  /// No description provided for @routerPageOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开此页面。请返回上一页后重试。'**
  String get routerPageOpenFailed;

  /// No description provided for @routerMissingDevice.
  ///
  /// In zh, this message translates to:
  /// **'没有指定设备，请从设备列表重新打开。'**
  String get routerMissingDevice;

  /// No description provided for @routerDeviceRemoved.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已移除或无法读取，请返回设备列表重新选择。'**
  String get routerDeviceRemoved;

  /// No description provided for @routerTransferMissing.
  ///
  /// In zh, this message translates to:
  /// **'传输记录已不存在，请在传输中心重新选择。'**
  String get routerTransferMissing;

  /// No description provided for @routerSessionEnded.
  ///
  /// In zh, this message translates to:
  /// **'这个画面已经关闭，请重新打开。'**
  String get routerSessionEnded;

  /// No description provided for @routerInvalidPath.
  ///
  /// In zh, this message translates to:
  /// **'文件位置无效，请从文件目录重新打开。'**
  String get routerInvalidPath;

  /// No description provided for @routerFileUnverifiable.
  ///
  /// In zh, this message translates to:
  /// **'文件所属设备或目录无法核验，请返回目录刷新。'**
  String get routerFileUnverifiable;

  /// No description provided for @routerFileMissing.
  ///
  /// In zh, this message translates to:
  /// **'文件已移动、移除或无法读取，请返回目录刷新。'**
  String get routerFileMissing;

  /// No description provided for @routerShareMissing.
  ///
  /// In zh, this message translates to:
  /// **'这次分享已处理或不在本机队列中，请重新从系统分享。'**
  String get routerShareMissing;

  /// No description provided for @routerSourceChanged.
  ///
  /// In zh, this message translates to:
  /// **'资源来源已变化，请重新核验此页面。'**
  String get routerSourceChanged;

  /// No description provided for @controlOpeningSemantics.
  ///
  /// In zh, this message translates to:
  /// **'{device}，{stage}'**
  String controlOpeningSemantics(String device, String stage);

  /// No description provided for @controlCurrentClarity.
  ///
  /// In zh, this message translates to:
  /// **'当前 · {quality}'**
  String controlCurrentClarity(String quality);

  /// No description provided for @coreFilesExecutorClosed.
  ///
  /// In zh, this message translates to:
  /// **'文件执行器已经关闭准入。'**
  String get coreFilesExecutorClosed;

  /// No description provided for @coreFilesConnectionRevoked.
  ///
  /// In zh, this message translates to:
  /// **'原连接已撤销文件执行准入。'**
  String get coreFilesConnectionRevoked;

  /// No description provided for @coreFilesStagingReleaseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'未取得原暂存句柄的完整释放回执。'**
  String get coreFilesStagingReleaseUnconfirmed;

  /// No description provided for @coreFilesMetadataMissing.
  ///
  /// In zh, this message translates to:
  /// **'未取得文件元数据。'**
  String get coreFilesMetadataMissing;

  /// No description provided for @coreFilesDirectoryOverLimit.
  ///
  /// In zh, this message translates to:
  /// **'目录结果超过请求上限。'**
  String get coreFilesDirectoryOverLimit;

  /// No description provided for @coreFilesStagingHandleOpen.
  ///
  /// In zh, this message translates to:
  /// **'此暂存路径仍有未释放的描述符。'**
  String get coreFilesStagingHandleOpen;

  /// No description provided for @coreFilesSourceSnapshotMismatch.
  ///
  /// In zh, this message translates to:
  /// **'源文件与选择快照不同或无法按原精度核验。'**
  String get coreFilesSourceSnapshotMismatch;

  /// No description provided for @coreFilesTransferByteReceiptMissing.
  ///
  /// In zh, this message translates to:
  /// **'传输结束但缺少最终字节回执。'**
  String get coreFilesTransferByteReceiptMissing;

  /// No description provided for @coreFilesTransferHandleMissing.
  ///
  /// In zh, this message translates to:
  /// **'传输完成但缺少精确暂存句柄。'**
  String get coreFilesTransferHandleMissing;

  /// No description provided for @coreFilesSourceSnapshotMissing.
  ///
  /// In zh, this message translates to:
  /// **'未取得源文件快照。'**
  String get coreFilesSourceSnapshotMissing;

  /// No description provided for @coreFilesLocalPathNotAbsolute.
  ///
  /// In zh, this message translates to:
  /// **'本机路径必须为绝对路径。'**
  String get coreFilesLocalPathNotAbsolute;

  /// No description provided for @coreFilesMkdirConflict.
  ///
  /// In zh, this message translates to:
  /// **'创建目录时出现同名目标。'**
  String get coreFilesMkdirConflict;

  /// No description provided for @coreFilesUnsupportedChange.
  ///
  /// In zh, this message translates to:
  /// **'不支持的文件变更。'**
  String get coreFilesUnsupportedChange;

  /// No description provided for @coreFilesStagingHandleExpired.
  ///
  /// In zh, this message translates to:
  /// **'暂存句柄已失效，不能重新按路径打开。'**
  String get coreFilesStagingHandleExpired;

  /// No description provided for @coreFilesReceiptMissingCheckTarget.
  ///
  /// In zh, this message translates to:
  /// **'没有取得文件操作回执，请核对目标。'**
  String get coreFilesReceiptMissingCheckTarget;

  /// No description provided for @coreFilesChangesSequential.
  ///
  /// In zh, this message translates to:
  /// **'同一批文件变更必须逐项执行。'**
  String get coreFilesChangesSequential;

  /// No description provided for @coreFilesSelectionIdentityMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少所选文件的身份，请重新选择。'**
  String get coreFilesSelectionIdentityMissing;

  /// No description provided for @coreFilesChangeReceiptMissing.
  ///
  /// In zh, this message translates to:
  /// **'未取得变更回执，请核对目标，不会自动重放。'**
  String get coreFilesChangeReceiptMissing;

  /// No description provided for @coreFilesChangeCleanupUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'文件变更资源尚未确认释放：{error}'**
  String coreFilesChangeCleanupUnconfirmed(Object error);

  /// No description provided for @coreFilesExecutionStopped.
  ///
  /// In zh, this message translates to:
  /// **'文件执行已停止。'**
  String get coreFilesExecutionStopped;

  /// No description provided for @coreFilesExecutionNotExited.
  ///
  /// In zh, this message translates to:
  /// **'文件执行尚未实际退出：{error}'**
  String coreFilesExecutionNotExited(Object error);

  /// No description provided for @coreFilesPreviewReadStopped.
  ///
  /// In zh, this message translates to:
  /// **'预览读取已停止。'**
  String get coreFilesPreviewReadStopped;

  /// No description provided for @coreDocumentLastSaveUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取上次保存结果。请先查看保存位置。'**
  String get coreDocumentLastSaveUnreadable;

  /// No description provided for @coreDocumentSaveUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认文件是否已保存。请先查看保存位置。'**
  String get coreDocumentSaveUnconfirmed;

  /// No description provided for @coreDocumentPreviousSelectionInUse.
  ///
  /// In zh, this message translates to:
  /// **'上次选择的文件仍在使用。请稍后再试。'**
  String get coreDocumentPreviousSelectionInUse;

  /// No description provided for @coreDocumentImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法导入所选内容。请重新选择文件。'**
  String get coreDocumentImportFailed;

  /// No description provided for @coreDocumentCancelUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认是否已取消。请先检查操作结果。'**
  String get coreDocumentCancelUnconfirmed;

  /// No description provided for @coreFilesTaskCancelled.
  ///
  /// In zh, this message translates to:
  /// **'文件任务已取消。'**
  String get coreFilesTaskCancelled;

  /// No description provided for @coreCatalogClosed.
  ///
  /// In zh, this message translates to:
  /// **'文件浏览已关闭。'**
  String get coreCatalogClosed;

  /// No description provided for @coreCatalogInvalidPaging.
  ///
  /// In zh, this message translates to:
  /// **'分页或排序参数无效。'**
  String get coreCatalogInvalidPaging;

  /// No description provided for @coreCatalogSearchQueryRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入最多256字节的文件名或选择文件类型。'**
  String get coreCatalogSearchQueryRequired;

  /// No description provided for @coreCatalogSearchLimit.
  ///
  /// In zh, this message translates to:
  /// **'搜索或扫描数量已达到上限。'**
  String get coreCatalogSearchLimit;

  /// No description provided for @coreCatalogSearchIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'搜索标识无效。'**
  String get coreCatalogSearchIdInvalid;

  /// No description provided for @coreCatalogSearchScopeMismatch.
  ///
  /// In zh, this message translates to:
  /// **'搜索属于另一个目录范围。'**
  String get coreCatalogSearchScopeMismatch;

  /// No description provided for @coreCatalogSearchRootNotFolder.
  ///
  /// In zh, this message translates to:
  /// **'搜索根路径不是目录。'**
  String get coreCatalogSearchRootNotFolder;

  /// No description provided for @coreCatalogFolderOverLimit.
  ///
  /// In zh, this message translates to:
  /// **'目录超过4096项。'**
  String get coreCatalogFolderOverLimit;

  /// No description provided for @coreCatalogInvalidFileName.
  ///
  /// In zh, this message translates to:
  /// **'文件名不能表示为有效文字。'**
  String get coreCatalogInvalidFileName;

  /// No description provided for @coreCatalogDepthLimit.
  ///
  /// In zh, this message translates to:
  /// **'已达到32层目录深度。'**
  String get coreCatalogDepthLimit;

  /// No description provided for @coreCatalogSearchExpired.
  ///
  /// In zh, this message translates to:
  /// **'搜索记录已过期。'**
  String get coreCatalogSearchExpired;

  /// No description provided for @coreCatalogSearchDeviceMismatch.
  ///
  /// In zh, this message translates to:
  /// **'搜索属于另一台设备。'**
  String get coreCatalogSearchDeviceMismatch;

  /// No description provided for @coreCatalogInvalidPage.
  ///
  /// In zh, this message translates to:
  /// **'分页参数无效。'**
  String get coreCatalogInvalidPage;

  /// No description provided for @coreDeliveryRecordInvalid.
  ///
  /// In zh, this message translates to:
  /// **'保存记录格式或内容无效，原文件保留。'**
  String get coreDeliveryRecordInvalid;

  /// No description provided for @coreDeliveryLocalOriginal.
  ///
  /// In zh, this message translates to:
  /// **'本机原件'**
  String get coreDeliveryLocalOriginal;

  /// No description provided for @coreDeliveryPhoneOriginal.
  ///
  /// In zh, this message translates to:
  /// **'取回的手机原件'**
  String get coreDeliveryPhoneOriginal;

  /// No description provided for @coreDeliverySystemSaveRunning.
  ///
  /// In zh, this message translates to:
  /// **'系统保存仍在执行'**
  String get coreDeliverySystemSaveRunning;

  /// No description provided for @coreDeliverySystemSaveUnchecked.
  ///
  /// In zh, this message translates to:
  /// **'系统保存结果待核对，原件继续保留'**
  String get coreDeliverySystemSaveUnchecked;

  /// No description provided for @coreDeliveryRecordNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到本次保存记录。'**
  String get coreDeliveryRecordNotFound;

  /// No description provided for @coreDeliveryReceiptMismatch.
  ///
  /// In zh, this message translates to:
  /// **'保存回执不属于当前操作。'**
  String get coreDeliveryReceiptMismatch;

  /// No description provided for @coreDeliveryAlreadyFinished.
  ///
  /// In zh, this message translates to:
  /// **'已有保存终态，请核对目标内容。'**
  String get coreDeliveryAlreadyFinished;

  /// No description provided for @coreDeliveryBusy.
  ///
  /// In zh, this message translates to:
  /// **'此内容正在保存，请等待结果。'**
  String get coreDeliveryBusy;

  /// No description provided for @coreDeliveryAlreadySaved.
  ///
  /// In zh, this message translates to:
  /// **'此内容已经保存。'**
  String get coreDeliveryAlreadySaved;

  /// No description provided for @coreDeliveryReviewRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先核对上次目标，再明确重新保存。'**
  String get coreDeliveryReviewRequired;

  /// No description provided for @coreDeliveryOperationReused.
  ///
  /// In zh, this message translates to:
  /// **'重新保存需要新的操作标识。'**
  String get coreDeliveryOperationReused;

  /// No description provided for @coreDeliveryCapacity.
  ///
  /// In zh, this message translates to:
  /// **'保存记录已满，请保留当前缓存。'**
  String get coreDeliveryCapacity;

  /// No description provided for @coreDeliveryRecordOverCapacity.
  ///
  /// In zh, this message translates to:
  /// **'保存记录超出容量，原文件保留。'**
  String get coreDeliveryRecordOverCapacity;

  /// No description provided for @coreDeliveryFieldInvalid.
  ///
  /// In zh, this message translates to:
  /// **'缺少或无效的保存字段：{field}'**
  String coreDeliveryFieldInvalid(String field);

  /// No description provided for @coreDeliveryKindInvalid.
  ///
  /// In zh, this message translates to:
  /// **'保存类型无效。'**
  String get coreDeliveryKindInvalid;

  /// No description provided for @coreDeliveryStatusInvalid.
  ///
  /// In zh, this message translates to:
  /// **'保存结果状态无效。'**
  String get coreDeliveryStatusInvalid;

  /// No description provided for @coreDeliveryNameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'保存结果名称无效。'**
  String get coreDeliveryNameInvalid;

  /// No description provided for @coreDeliveryCountInvalid.
  ///
  /// In zh, this message translates to:
  /// **'保存结果计数无效。'**
  String get coreDeliveryCountInvalid;

  /// No description provided for @coreDeliveryErrorFieldInvalid.
  ///
  /// In zh, this message translates to:
  /// **'保存错误字段无效。'**
  String get coreDeliveryErrorFieldInvalid;

  /// No description provided for @coreDeliveryResultNotObject.
  ///
  /// In zh, this message translates to:
  /// **'保存结果必须是对象。'**
  String get coreDeliveryResultNotObject;

  /// No description provided for @coreDeliveryFlagInvalid.
  ///
  /// In zh, this message translates to:
  /// **'保存结果标记无效。'**
  String get coreDeliveryFlagInvalid;

  /// No description provided for @coreDeliveryErrorsInvalid.
  ///
  /// In zh, this message translates to:
  /// **'保存错误明细无效。'**
  String get coreDeliveryErrorsInvalid;

  /// No description provided for @coreDeliveryErrorNotObject.
  ///
  /// In zh, this message translates to:
  /// **'保存错误明细必须是对象。'**
  String get coreDeliveryErrorNotObject;

  /// No description provided for @coreDeliveryDesktopOriginalsOnly.
  ///
  /// In zh, this message translates to:
  /// **'此桌面入口仅支持保存本机原件。'**
  String get coreDeliveryDesktopOriginalsOnly;

  /// No description provided for @coreDeliveryDesktopNoImportSource.
  ///
  /// In zh, this message translates to:
  /// **'此桌面入口没有托管的导入来源。'**
  String get coreDeliveryDesktopNoImportSource;

  /// No description provided for @coreDeliveryDesktopBusy.
  ///
  /// In zh, this message translates to:
  /// **'上次桌面保存尚未结束或未确认清理。'**
  String get coreDeliveryDesktopBusy;

  /// No description provided for @coreDeliveryOriginalInvalid.
  ///
  /// In zh, this message translates to:
  /// **'原件类型或名称无效。'**
  String get coreDeliveryOriginalInvalid;

  /// No description provided for @coreDeliveryNoLocalLocation.
  ///
  /// In zh, this message translates to:
  /// **'系统没有返回本机保存位置。'**
  String get coreDeliveryNoLocalLocation;

  /// No description provided for @coreSaveLocationUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'找不到系统的「下载」文件夹。请选一个保存位置。'**
  String get coreSaveLocationUnavailable;

  /// No description provided for @coreRevealFailed.
  ///
  /// In zh, this message translates to:
  /// **'没能打开文件所在的文件夹。'**
  String get coreRevealFailed;

  /// No description provided for @coreDeliveryLocationInsideOriginal.
  ///
  /// In zh, this message translates to:
  /// **'保存位置不能位于本机原件内部。'**
  String get coreDeliveryLocationInsideOriginal;

  /// No description provided for @coreDeliveryOriginalKindChanged.
  ///
  /// In zh, this message translates to:
  /// **'原件类型已变化，未写入目标。'**
  String get coreDeliveryOriginalKindChanged;

  /// No description provided for @coreDeliveryDesktopCopyCloseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'桌面复制资源尚未确认关闭：{error}'**
  String coreDeliveryDesktopCopyCloseUnconfirmed(Object error);

  /// No description provided for @coreDeliverySaveCancelledKept.
  ///
  /// In zh, this message translates to:
  /// **'已取消保存，已有内容保留。'**
  String get coreDeliverySaveCancelledKept;

  /// No description provided for @coreDocumentConflictUnresolved.
  ///
  /// In zh, this message translates to:
  /// **'未确认同名项目处理方式。'**
  String get coreDocumentConflictUnresolved;

  /// No description provided for @coreDeliveryTreeLimit.
  ///
  /// In zh, this message translates to:
  /// **'原件超过目录、深度或路径上限，请分批处理。'**
  String get coreDeliveryTreeLimit;

  /// No description provided for @coreDeliveryUnsafeName.
  ///
  /// In zh, this message translates to:
  /// **'目录包含无法安全交付的名称。'**
  String get coreDeliveryUnsafeName;

  /// No description provided for @coreDeliveryByteLimit.
  ///
  /// In zh, this message translates to:
  /// **'原件超过本次系统保存上限，请分批处理。'**
  String get coreDeliveryByteLimit;

  /// No description provided for @coreDeliveryStorageFull.
  ///
  /// In zh, this message translates to:
  /// **'所选位置可用空间不足或无法核验，未写入文件。'**
  String get coreDeliveryStorageFull;

  /// No description provided for @coreDeliverySymlinksNotSaved.
  ///
  /// In zh, this message translates to:
  /// **'符号链接及特殊文件不会保存。'**
  String get coreDeliverySymlinksNotSaved;

  /// No description provided for @coreDeliveryOriginalChangedDuringCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制期间原件发生变化，请核对已保存内容。'**
  String get coreDeliveryOriginalChangedDuringCopy;

  /// No description provided for @coreDeliveryInvalidAbsoluteLocation.
  ///
  /// In zh, this message translates to:
  /// **'请选择有效的绝对文件位置。'**
  String get coreDeliveryInvalidAbsoluteLocation;

  /// No description provided for @coreDeliveryDesktopCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消本次桌面保存。'**
  String get coreDeliveryDesktopCancelled;

  /// No description provided for @coreFilesDirectoryOwnerUnverified.
  ///
  /// In zh, this message translates to:
  /// **'目录结果归属无法核验，请重新检查。'**
  String get coreFilesDirectoryOwnerUnverified;

  /// No description provided for @coreDocumentCacheRootNotFolder.
  ///
  /// In zh, this message translates to:
  /// **'文档暂存根不是普通目录。'**
  String get coreDocumentCacheRootNotFolder;

  /// No description provided for @coreDocumentCacheLegacyOverBudget.
  ///
  /// In zh, this message translates to:
  /// **'旧文档暂存超过核验预算。'**
  String get coreDocumentCacheLegacyOverBudget;

  /// No description provided for @coreDocumentCacheFullKept.
  ///
  /// In zh, this message translates to:
  /// **'文档暂存已满，已有来源保留。'**
  String get coreDocumentCacheFullKept;

  /// No description provided for @coreDocumentCacheFull.
  ///
  /// In zh, this message translates to:
  /// **'文档暂存已满。'**
  String get coreDocumentCacheFull;

  /// No description provided for @coreDocumentSourceIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'文档来源标识无效。'**
  String get coreDocumentSourceIdInvalid;

  /// No description provided for @coreDocumentCacheNoContent.
  ///
  /// In zh, this message translates to:
  /// **'未产生文档暂存内容。'**
  String get coreDocumentCacheNoContent;

  /// No description provided for @coreDocumentCacheOverTotal.
  ///
  /// In zh, this message translates to:
  /// **'文档暂存超过总容量，未发布来源保留待收尾。'**
  String get coreDocumentCacheOverTotal;

  /// No description provided for @coreDocumentSourceUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'文档来源尚未完成或已归还。'**
  String get coreDocumentSourceUnavailable;

  /// No description provided for @coreDocumentSourceOwnerMixed.
  ///
  /// In zh, this message translates to:
  /// **'请分别提交不同归属的暂存来源。'**
  String get coreDocumentSourceOwnerMixed;

  /// No description provided for @coreDocumentServiceClosing.
  ///
  /// In zh, this message translates to:
  /// **'文档服务正在关闭。'**
  String get coreDocumentServiceClosing;

  /// No description provided for @coreDocumentPlatformTakeoverPending.
  ///
  /// In zh, this message translates to:
  /// **'平台文档资源尚未完成接管。'**
  String get coreDocumentPlatformTakeoverPending;

  /// No description provided for @coreDocumentSystemSaveUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'此平台尚不支持系统位置保存。'**
  String get coreDocumentSystemSaveUnsupported;

  /// No description provided for @coreDocumentRecoveryUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'文档平台接管尚未确认，请重试恢复；不会继续读取缓存。'**
  String get coreDocumentRecoveryUnconfirmed;

  /// No description provided for @coreDocumentPlatformGenerationInvalid.
  ///
  /// In zh, this message translates to:
  /// **'文档平台代次无效。'**
  String get coreDocumentPlatformGenerationInvalid;

  /// No description provided for @coreDocumentPlatformGenerationUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'文档平台尚未确认新代次。'**
  String get coreDocumentPlatformGenerationUnconfirmed;

  /// No description provided for @coreDocumentNoLocalStaging.
  ///
  /// In zh, this message translates to:
  /// **'系统没有提供本机暂存位置。'**
  String get coreDocumentNoLocalStaging;

  /// No description provided for @coreDocumentResourceNameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'文档资源名称无效。'**
  String get coreDocumentResourceNameInvalid;

  /// No description provided for @coreDocumentScreenshotsLocationInvalid.
  ///
  /// In zh, this message translates to:
  /// **'截图库位置无效。'**
  String get coreDocumentScreenshotsLocationInvalid;

  /// No description provided for @coreDocumentNameUnsafe.
  ///
  /// In zh, this message translates to:
  /// **'文档名称包含不安全的路径字符。'**
  String get coreDocumentNameUnsafe;

  /// No description provided for @coreDocumentPageClosed.
  ///
  /// In zh, this message translates to:
  /// **'页面已关闭。'**
  String get coreDocumentPageClosed;

  /// No description provided for @coreDocumentBusy.
  ///
  /// In zh, this message translates to:
  /// **'已有文件选择或复制正在进行，请先完成或取消。'**
  String get coreDocumentBusy;

  /// No description provided for @coreDocumentOperationIdReused.
  ///
  /// In zh, this message translates to:
  /// **'请使用新的文件操作标识。'**
  String get coreDocumentOperationIdReused;

  /// No description provided for @coreDocumentPlatformNotTakenOver.
  ///
  /// In zh, this message translates to:
  /// **'文档平台尚未接管。'**
  String get coreDocumentPlatformNotTakenOver;

  /// No description provided for @coreDocumentSourceKindMismatch.
  ///
  /// In zh, this message translates to:
  /// **'源类型与所选保存方式不一致。'**
  String get coreDocumentSourceKindMismatch;

  /// No description provided for @coreDocumentNoLocation.
  ///
  /// In zh, this message translates to:
  /// **'系统没有返回文档位置。'**
  String get coreDocumentNoLocation;

  /// No description provided for @coreDocumentNoReadable.
  ///
  /// In zh, this message translates to:
  /// **'系统没有返回可读取的文档。'**
  String get coreDocumentNoReadable;

  /// No description provided for @coreDocumentSelectionLimit.
  ///
  /// In zh, this message translates to:
  /// **'最多选择 1000 个文件，请分批导入。'**
  String get coreDocumentSelectionLimit;

  /// No description provided for @coreDocumentChooseReadableFolder.
  ///
  /// In zh, this message translates to:
  /// **'请选择可读取的普通文档目录。'**
  String get coreDocumentChooseReadableFolder;

  /// No description provided for @coreDocumentSelectedFiles.
  ///
  /// In zh, this message translates to:
  /// **'所选文件'**
  String get coreDocumentSelectedFiles;

  /// No description provided for @coreDocumentPickerReturnedFolder.
  ///
  /// In zh, this message translates to:
  /// **'文件选择器返回了目录，请使用发送本机文件夹。'**
  String get coreDocumentPickerReturnedFolder;

  /// No description provided for @coreDocumentSelectedFileNumber.
  ///
  /// In zh, this message translates to:
  /// **'所选文件 {number}'**
  String coreDocumentSelectedFileNumber(int number);

  /// No description provided for @coreDocumentProviderCannotCreate.
  ///
  /// In zh, this message translates to:
  /// **'所选提供方目录没有新建能力；本机暂存已保留。'**
  String get coreDocumentProviderCannotCreate;

  /// No description provided for @coreDocumentProviderTimeout.
  ///
  /// In zh, this message translates to:
  /// **'系统文档提供方未及时响应；请核对已完成内容。'**
  String get coreDocumentProviderTimeout;

  /// No description provided for @coreDocumentPlatformReleaseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'平台文档资源未确认释放。'**
  String get coreDocumentPlatformReleaseUnconfirmed;

  /// No description provided for @coreDocumentOperationReleaseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'文档操作尚未确认释放，请重试关闭；不会重新复制。'**
  String get coreDocumentOperationReleaseUnconfirmed;

  /// No description provided for @coreDocumentPlatformCancelUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'平台文档取消未确认。'**
  String get coreDocumentPlatformCancelUnconfirmed;

  /// No description provided for @coreDocumentProviderTreeLimit.
  ///
  /// In zh, this message translates to:
  /// **'提供方目录超过项目上限，请分批处理。'**
  String get coreDocumentProviderTreeLimit;

  /// No description provided for @coreDocumentProviderLoading.
  ///
  /// In zh, this message translates to:
  /// **'文档提供方尚未完成目录加载，请稍后重新选择。'**
  String get coreDocumentProviderLoading;

  /// No description provided for @coreDocumentProviderPagingIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'提供方没有完成目录分页。'**
  String get coreDocumentProviderPagingIncomplete;

  /// No description provided for @coreDocumentStreamReleased.
  ///
  /// In zh, this message translates to:
  /// **'系统文档流已释放，无法确认本次完成。'**
  String get coreDocumentStreamReleased;

  /// No description provided for @coreDocumentStreamCloseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'系统文档流关闭未确认，请核对已完成内容；不会自动重试。'**
  String get coreDocumentStreamCloseUnconfirmed;

  /// No description provided for @coreDocumentProviderCycle.
  ///
  /// In zh, this message translates to:
  /// **'提供方重复返回同一文档，未继续递归。'**
  String get coreDocumentProviderCycle;

  /// No description provided for @coreDocumentVirtualSkipped.
  ///
  /// In zh, this message translates to:
  /// **'虚拟文档未自动转换或下载。'**
  String get coreDocumentVirtualSkipped;

  /// No description provided for @coreDocumentProviderDuplicateName.
  ///
  /// In zh, this message translates to:
  /// **'提供方返回同名项目，未合并或覆盖。'**
  String get coreDocumentProviderDuplicateName;

  /// No description provided for @coreDocumentFolderChangedDuringCopy.
  ///
  /// In zh, this message translates to:
  /// **'目录在复制期间发生变化；快照未完整确认。'**
  String get coreDocumentFolderChangedDuringCopy;

  /// No description provided for @coreDocumentLocalStagingFull.
  ///
  /// In zh, this message translates to:
  /// **'本机暂存空间不足，未下载此文件。'**
  String get coreDocumentLocalStagingFull;

  /// No description provided for @coreDocumentSourceChangedDuringCopy.
  ///
  /// In zh, this message translates to:
  /// **'源文件在复制期间发生变化；未提交暂存文件。'**
  String get coreDocumentSourceChangedDuringCopy;

  /// No description provided for @coreDocumentSaveCancelledKept.
  ///
  /// In zh, this message translates to:
  /// **'已取消保存；已完成内容保留。'**
  String get coreDocumentSaveCancelledKept;

  /// No description provided for @coreDocumentTargetCreateChanged.
  ///
  /// In zh, this message translates to:
  /// **'目标目录的新建能力已变化。'**
  String get coreDocumentTargetCreateChanged;

  /// No description provided for @coreDocumentCreateUncertain.
  ///
  /// In zh, this message translates to:
  /// **'文档创建结果尚不确定，请核对目标目录；不会自动重试。'**
  String get coreDocumentCreateUncertain;

  /// No description provided for @coreDocumentProviderReturnedExisting.
  ///
  /// In zh, this message translates to:
  /// **'提供方返回已有文档、不同类型或修改了名称；未写入内容，请核对空项目。'**
  String get coreDocumentProviderReturnedExisting;

  /// No description provided for @coreDocumentCreateNameRace.
  ///
  /// In zh, this message translates to:
  /// **'创建期间出现同名竞争；未写入内容，请核对空项目。'**
  String get coreDocumentCreateNameRace;

  /// No description provided for @coreDocumentSourceReplacedAfterScan.
  ///
  /// In zh, this message translates to:
  /// **'源项目在遍历后被替换，未读取替换内容。'**
  String get coreDocumentSourceReplacedAfterScan;

  /// No description provided for @coreDocumentSourceFolderChangedBeforeScan.
  ///
  /// In zh, this message translates to:
  /// **'源目录在遍历前发生变化。'**
  String get coreDocumentSourceFolderChangedBeforeScan;

  /// No description provided for @coreDocumentUnknownName.
  ///
  /// In zh, this message translates to:
  /// **'未知名称'**
  String get coreDocumentUnknownName;

  /// No description provided for @coreDocumentSourceItemChanged.
  ///
  /// In zh, this message translates to:
  /// **'源项目在目录快照后发生变化。'**
  String get coreDocumentSourceItemChanged;

  /// No description provided for @coreDocumentSymlinksNotFollowed.
  ///
  /// In zh, this message translates to:
  /// **'符号链接和特殊文件不会自动跟随。'**
  String get coreDocumentSymlinksNotFollowed;

  /// No description provided for @coreDocumentSourceFolderChangedDuringSave.
  ///
  /// In zh, this message translates to:
  /// **'源目录在保存期间发生变化，已保存项目保留。'**
  String get coreDocumentSourceFolderChangedDuringSave;

  /// No description provided for @coreDocumentSourceKindChanged.
  ///
  /// In zh, this message translates to:
  /// **'源文件类型已变化，未跟随符号链接。'**
  String get coreDocumentSourceKindChanged;

  /// No description provided for @coreDocumentTargetNotEmpty.
  ///
  /// In zh, this message translates to:
  /// **'目标不是刚创建的空文档，未覆盖已有内容。'**
  String get coreDocumentTargetNotEmpty;

  /// No description provided for @coreDocumentProviderNoWrite.
  ///
  /// In zh, this message translates to:
  /// **'提供方没有声明写入能力；本机暂存已保留。'**
  String get coreDocumentProviderNoWrite;

  /// No description provided for @coreDocumentSourceChangedDuringSave.
  ///
  /// In zh, this message translates to:
  /// **'源文件在保存期间变化，目标可能包含部分内容。'**
  String get coreDocumentSourceChangedDuringSave;

  /// No description provided for @coreDocumentLengthMismatch.
  ///
  /// In zh, this message translates to:
  /// **'提供方返回保存长度不一致，请核对目标；本机暂存已保留。'**
  String get coreDocumentLengthMismatch;

  /// No description provided for @coreDocumentOperationCancelled.
  ///
  /// In zh, this message translates to:
  /// **'操作已取消。'**
  String get coreDocumentOperationCancelled;

  /// No description provided for @coreDocumentCopyTimeout.
  ///
  /// In zh, this message translates to:
  /// **'系统文档复制超过十分钟；已完成内容保留，请分批处理。'**
  String get coreDocumentCopyTimeout;

  /// No description provided for @coreDocumentTreeLimit.
  ///
  /// In zh, this message translates to:
  /// **'目录超过项目上限，请分批处理。'**
  String get coreDocumentTreeLimit;

  /// No description provided for @coreDocumentTreeDepthLimit.
  ///
  /// In zh, this message translates to:
  /// **'目录超过项目、深度或路径上限，请分批处理。'**
  String get coreDocumentTreeDepthLimit;

  /// No description provided for @coreFileOpsCleanupUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'文件执行资源尚未确认释放：{cause}'**
  String coreFileOpsCleanupUnconfirmed(String cause);

  /// No description provided for @coreExportStopped.
  ///
  /// In zh, this message translates to:
  /// **'系统保存已停止。'**
  String get coreExportStopped;

  /// No description provided for @coreExportOperationReused.
  ///
  /// In zh, this message translates to:
  /// **'请使用新的系统保存操作标识。'**
  String get coreExportOperationReused;

  /// No description provided for @coreExportReceiptMissing.
  ///
  /// In zh, this message translates to:
  /// **'系统保存结果尚未可靠记录，请重新核验。'**
  String get coreExportReceiptMissing;

  /// No description provided for @coreMutationSelectionIdentityMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少所选文件的身份，请重新选择。'**
  String get coreMutationSelectionIdentityMissing;

  /// No description provided for @coreMutationClosed.
  ///
  /// In zh, this message translates to:
  /// **'文件变更已关闭。'**
  String get coreMutationClosed;

  /// No description provided for @coreMutationPreviousUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'此设备的旧变更尚未确认释放。'**
  String get coreMutationPreviousUnreleased;

  /// No description provided for @coreMutationExecutorUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'执行器不能固定文件变更所属的连接。'**
  String get coreMutationExecutorUnsupported;

  /// No description provided for @coreMutationSelectionCount.
  ///
  /// In zh, this message translates to:
  /// **'文件选择必须为1至1000项。'**
  String get coreMutationSelectionCount;

  /// No description provided for @coreMutationResultNotReplayable.
  ///
  /// In zh, this message translates to:
  /// **'文件变更结果不能重放，资源尚未确认释放：{error}'**
  String coreMutationResultNotReplayable(Object error);

  /// No description provided for @coreMutationStillCleaning.
  ///
  /// In zh, this message translates to:
  /// **'文件变更仍在清理，请重试停止：{error}'**
  String coreMutationStillCleaning(Object error);

  /// No description provided for @coreShareHostUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'此宿主不支持接收系统分享。'**
  String get coreShareHostUnsupported;

  /// No description provided for @coreFileOpsConnectionClosed.
  ///
  /// In zh, this message translates to:
  /// **'连接界面已关闭。'**
  String get coreFileOpsConnectionClosed;

  /// No description provided for @coreFileOpsDeviceRequired.
  ///
  /// In zh, this message translates to:
  /// **'请指定设备。'**
  String get coreFileOpsDeviceRequired;

  /// No description provided for @coreTransferRequired.
  ///
  /// In zh, this message translates to:
  /// **'请指定传输任务。'**
  String get coreTransferRequired;

  /// No description provided for @coreFileOpsStateVerifying.
  ///
  /// In zh, this message translates to:
  /// **'正在重新核验设备状态，完成后再操作。'**
  String get coreFileOpsStateVerifying;

  /// No description provided for @coreFileOpsInvalidName.
  ///
  /// In zh, this message translates to:
  /// **'名称无效。'**
  String get coreFileOpsInvalidName;

  /// No description provided for @coreFileOpsInvalidDevicePath.
  ///
  /// In zh, this message translates to:
  /// **'设备路径无效。'**
  String get coreFileOpsInvalidDevicePath;

  /// No description provided for @coreShareSourceOwnerNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'来源所有者尚未配置。'**
  String get coreShareSourceOwnerNotConfigured;

  /// No description provided for @coreFileOpsClosed.
  ///
  /// In zh, this message translates to:
  /// **'文件能力已关闭。'**
  String get coreFileOpsClosed;

  /// No description provided for @coreFileOpsSearchOwnerUnverified.
  ///
  /// In zh, this message translates to:
  /// **'搜索归属无法核验，请重新搜索。'**
  String get coreFileOpsSearchOwnerUnverified;

  /// No description provided for @coreFileOpsSearchStartFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法开始搜索。请检查手机连接后重试。'**
  String get coreFileOpsSearchStartFailed;

  /// No description provided for @coreFileOpsSearchResultOwnerUnverified.
  ///
  /// In zh, this message translates to:
  /// **'搜索结果归属无法核验，未显示其他范围的内容。'**
  String get coreFileOpsSearchResultOwnerUnverified;

  /// No description provided for @coreFileOpsSearchContinueFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法继续搜索。请检查手机连接后再试。'**
  String get coreFileOpsSearchContinueFailed;

  /// No description provided for @coreFileOpsSearchStopUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认搜索是否已停止。请先刷新结果。'**
  String get coreFileOpsSearchStopUnconfirmed;

  /// No description provided for @coreFileOpsAwaitingLocation.
  ///
  /// In zh, this message translates to:
  /// **'此任务仍在等待位置选择。'**
  String get coreFileOpsAwaitingLocation;

  /// No description provided for @coreShareStagingRootInvalid.
  ///
  /// In zh, this message translates to:
  /// **'暂存根名称无效。'**
  String get coreShareStagingRootInvalid;

  /// No description provided for @coreShareFolderIsLinkOrFile.
  ///
  /// In zh, this message translates to:
  /// **'分享目录不能是链接或文件。'**
  String get coreShareFolderIsLinkOrFile;

  /// No description provided for @coreShareFolderRedirected.
  ///
  /// In zh, this message translates to:
  /// **'分享目录跳转到了其他位置。'**
  String get coreShareFolderRedirected;

  /// No description provided for @coreShareOwnerReplaced.
  ///
  /// In zh, this message translates to:
  /// **'分享所有者已被后继接管。'**
  String get coreShareOwnerReplaced;

  /// No description provided for @coreShareIdInvalidOrExists.
  ///
  /// In zh, this message translates to:
  /// **'分享标识无效或已存在。'**
  String get coreShareIdInvalidOrExists;

  /// No description provided for @coreShareStagingBusy.
  ///
  /// In zh, this message translates to:
  /// **'分享暂存已满或有待核对来源；已有任务不会被删除。'**
  String get coreShareStagingBusy;

  /// No description provided for @coreShareTextTooLong.
  ///
  /// In zh, this message translates to:
  /// **'分享文字或类型过长。'**
  String get coreShareTextTooLong;

  /// No description provided for @coreShareFolderOccupied.
  ///
  /// In zh, this message translates to:
  /// **'分享标识的目录已被其他内容占用。'**
  String get coreShareFolderOccupied;

  /// No description provided for @coreShareImportEnded.
  ///
  /// In zh, this message translates to:
  /// **'分享导入已结束。'**
  String get coreShareImportEnded;

  /// No description provided for @coreShareTooManyFiles.
  ///
  /// In zh, this message translates to:
  /// **'分享文件数超限。'**
  String get coreShareTooManyFiles;

  /// No description provided for @coreShareFileRecordInvalid.
  ///
  /// In zh, this message translates to:
  /// **'分享文件记录无效。'**
  String get coreShareFileRecordInvalid;

  /// No description provided for @coreShareFileReplaced.
  ///
  /// In zh, this message translates to:
  /// **'分享文件已被替换或大小不符。'**
  String get coreShareFileReplaced;

  /// No description provided for @coreShareExceedsStaging.
  ///
  /// In zh, this message translates to:
  /// **'分享内容超过暂存容量。'**
  String get coreShareExceedsStaging;

  /// No description provided for @coreShareStillCopying.
  ///
  /// In zh, this message translates to:
  /// **'分享仍在复制；必须先等待原生 scope 排空。'**
  String get coreShareStillCopying;

  /// No description provided for @coreShareImportIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'分享文件尚未完成导入。'**
  String get coreShareImportIncomplete;

  /// No description provided for @coreShareLeasesFull.
  ///
  /// In zh, this message translates to:
  /// **'分享租约已满。'**
  String get coreShareLeasesFull;

  /// No description provided for @coreShareBatchIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'发布批次标识无效。'**
  String get coreShareBatchIdInvalid;

  /// No description provided for @coreSharePushOnly.
  ///
  /// In zh, this message translates to:
  /// **'分享来源只能发送到设备。'**
  String get coreSharePushOnly;

  /// No description provided for @coreShareSubmitAll.
  ///
  /// In zh, this message translates to:
  /// **'请完整提交本次分享文件。'**
  String get coreShareSubmitAll;

  /// No description provided for @coreShareSubmissionMismatch.
  ///
  /// In zh, this message translates to:
  /// **'本次分享已经使用其他传输参数。'**
  String get coreShareSubmissionMismatch;

  /// No description provided for @coreShareSubmissionPending.
  ///
  /// In zh, this message translates to:
  /// **'分享已有任务或提交结果待核对，不会重复发布。'**
  String get coreShareSubmissionPending;

  /// No description provided for @coreShareSubmissionPendingNoReset.
  ///
  /// In zh, this message translates to:
  /// **'已有提交仍待核对，不能重置。'**
  String get coreShareSubmissionPendingNoReset;

  /// No description provided for @coreShareLeaseMissing.
  ///
  /// In zh, this message translates to:
  /// **'分享租约不存在。'**
  String get coreShareLeaseMissing;

  /// No description provided for @coreShareReceiptMismatch.
  ///
  /// In zh, this message translates to:
  /// **'分享任务回执与绑定不一致。'**
  String get coreShareReceiptMismatch;

  /// No description provided for @coreShareImportInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'上次分享导入已中断，请重新分享。'**
  String get coreShareImportInterrupted;

  /// No description provided for @coreShareSourceGone.
  ///
  /// In zh, this message translates to:
  /// **'分享来源已不存在。'**
  String get coreShareSourceGone;

  /// No description provided for @coreShareLimitsInvalid.
  ///
  /// In zh, this message translates to:
  /// **'分享容量配置无效。'**
  String get coreShareLimitsInvalid;

  /// No description provided for @coreShareTakeoverUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'分享资源接管尚未确认，请重试；不会继续读取或清理来源。'**
  String get coreShareTakeoverUnconfirmed;

  /// No description provided for @coreShareStagingUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'系统未提供可信分享暂存位置。'**
  String get coreShareStagingUnavailable;

  /// No description provided for @coreShareGenerationUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'分享平台尚未确认新代次。'**
  String get coreShareGenerationUnconfirmed;

  /// No description provided for @coreShareServiceClosed.
  ///
  /// In zh, this message translates to:
  /// **'分享来源服务已关闭。'**
  String get coreShareServiceClosed;

  /// No description provided for @coreShareIntakeStopped.
  ///
  /// In zh, this message translates to:
  /// **'分享导入已停止准入。'**
  String get coreShareIntakeStopped;

  /// No description provided for @coreShareImportCancelled.
  ///
  /// In zh, this message translates to:
  /// **'分享导入已取消。'**
  String get coreShareImportCancelled;

  /// No description provided for @coreSharePlatformUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'分享平台尚未确认本次操作，请重试。'**
  String get coreSharePlatformUnconfirmed;

  /// No description provided for @coreShareQueueInvalid.
  ///
  /// In zh, this message translates to:
  /// **'分享队列格式无效。'**
  String get coreShareQueueInvalid;

  /// No description provided for @coreShareStopping.
  ///
  /// In zh, this message translates to:
  /// **'此分享正在停止或移除。'**
  String get coreShareStopping;

  /// No description provided for @coreShareQueueFull.
  ///
  /// In zh, this message translates to:
  /// **'分享导入队列已满，请稍后重试。'**
  String get coreShareQueueFull;

  /// No description provided for @coreShareSourceLimit.
  ///
  /// In zh, this message translates to:
  /// **'一次最多分享32个来源。'**
  String get coreShareSourceLimit;

  /// No description provided for @coreShareDescriptorInvalid.
  ///
  /// In zh, this message translates to:
  /// **'系统来源描述符无效。'**
  String get coreShareDescriptorInvalid;

  /// No description provided for @coreShareStagingSpaceLow.
  ///
  /// In zh, this message translates to:
  /// **'无法确认暂存目录剩余空间，或剩余空间不足。'**
  String get coreShareStagingSpaceLow;

  /// No description provided for @coreShareImportTimeout.
  ///
  /// In zh, this message translates to:
  /// **'分享导入超时。'**
  String get coreShareImportTimeout;

  /// No description provided for @coreShareOpenCancelUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'分享打开尚未确认取消。'**
  String get coreShareOpenCancelUnconfirmed;

  /// No description provided for @coreShareDescriptorUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'分享原始描述符尚未确认释放。'**
  String get coreShareDescriptorUnreleased;

  /// No description provided for @coreShareHandoffUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'分享交接回执尚未确认。'**
  String get coreShareHandoffUnconfirmed;

  /// No description provided for @coreShareIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'分享标识无效。'**
  String get coreShareIdInvalid;

  /// No description provided for @coreShareBeingStopped.
  ///
  /// In zh, this message translates to:
  /// **'此分享正在停止。'**
  String get coreShareBeingStopped;

  /// No description provided for @coreShareQueuedCancelled.
  ///
  /// In zh, this message translates to:
  /// **'排队分享已取消。'**
  String get coreShareQueuedCancelled;

  /// No description provided for @coreShareDefaultFileName.
  ///
  /// In zh, this message translates to:
  /// **'共享文件'**
  String get coreShareDefaultFileName;

  /// No description provided for @coreShareStorageCommitUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'分享存储提交未确认；请排空任务并重新打开，当前所有者禁止继续写入。'**
  String get coreShareStorageCommitUnconfirmed;

  /// No description provided for @coreShareStorageCleanupUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'分享存储提交或清理未确认；原始来源保留，禁止继续写入。'**
  String get coreShareStorageCleanupUnconfirmed;

  /// No description provided for @coreShareRootReplaced.
  ///
  /// In zh, this message translates to:
  /// **'分享根目录已被替换为链接或其他类型。'**
  String get coreShareRootReplaced;

  /// No description provided for @coreShareLeaseFolderIsLink.
  ///
  /// In zh, this message translates to:
  /// **'分享租约目录不能是链接。'**
  String get coreShareLeaseFolderIsLink;

  /// No description provided for @coreShareSourceFolderReplaced.
  ///
  /// In zh, this message translates to:
  /// **'分享来源目录已被替换。'**
  String get coreShareSourceFolderReplaced;

  /// No description provided for @coreShareStagingTreeLimit.
  ///
  /// In zh, this message translates to:
  /// **'暂存目录超过核验预算，已有来源保留。'**
  String get coreShareStagingTreeLimit;

  /// No description provided for @coreShareStagingFull.
  ///
  /// In zh, this message translates to:
  /// **'暂存已达到总容量，已有来源保留。'**
  String get coreShareStagingFull;

  /// No description provided for @coreShareStagingUnverifiable.
  ///
  /// In zh, this message translates to:
  /// **'暂存包含链接或无法核验的来源。'**
  String get coreShareStagingUnverifiable;

  /// No description provided for @coreShareStagingPathNotAbsolute.
  ///
  /// In zh, this message translates to:
  /// **'暂存来源必须为绝对路径。'**
  String get coreShareStagingPathNotAbsolute;

  /// No description provided for @coreTransferLogTailIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'任务日志尾部不完整，原文件保留。'**
  String get coreTransferLogTailIncomplete;

  /// No description provided for @coreTransferLogSequenceInvalid.
  ///
  /// In zh, this message translates to:
  /// **'任务日志序号或版本无效。'**
  String get coreTransferLogSequenceInvalid;

  /// No description provided for @coreTransferIdentityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'任务身份或尝试代际无效。'**
  String get coreTransferIdentityInvalid;

  /// No description provided for @coreTransferLegacyVersionUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'旧任务存储版本不受支持。'**
  String get coreTransferLegacyVersionUnsupported;

  /// No description provided for @coreTransferLegacyIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'旧任务身份无效或重复。'**
  String get coreTransferLegacyIdInvalid;

  /// No description provided for @coreTransferLegacyCheckpointMissing.
  ///
  /// In zh, this message translates to:
  /// **'旧任务日志缺少检查点或尾部不完整。'**
  String get coreTransferLegacyCheckpointMissing;

  /// No description provided for @coreTransferLegacyLogGap.
  ///
  /// In zh, this message translates to:
  /// **'旧任务日志不连续。'**
  String get coreTransferLegacyLogGap;

  /// No description provided for @coreTransferLegacyLogMissing.
  ///
  /// In zh, this message translates to:
  /// **'旧任务日志缺少记录。'**
  String get coreTransferLegacyLogMissing;

  /// No description provided for @coreTransferLegacyIdMismatch.
  ///
  /// In zh, this message translates to:
  /// **'旧任务日志身份不一致。'**
  String get coreTransferLegacyIdMismatch;

  /// No description provided for @coreTransferLegacyOverridesNewer.
  ///
  /// In zh, this message translates to:
  /// **'旧代际覆盖较新的任务记录。'**
  String get coreTransferLegacyOverridesNewer;

  /// No description provided for @coreTransferRecordUnrecoverable.
  ///
  /// In zh, this message translates to:
  /// **'任务记录无法恢复：{error}'**
  String coreTransferRecordUnrecoverable(Object error);

  /// No description provided for @coreTransferLogWriteFailed.
  ///
  /// In zh, this message translates to:
  /// **'日志写入曾失败，禁止继续执行文件任务。'**
  String get coreTransferLogWriteFailed;

  /// No description provided for @coreShareLeaseExecutorNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'分享来源租约执行器尚未配置。'**
  String get coreShareLeaseExecutorNotConfigured;

  /// No description provided for @coreTransferCacheLeasesPending.
  ///
  /// In zh, this message translates to:
  /// **'尚有未确认缓存租约，不能卸除缓存所有者。'**
  String get coreTransferCacheLeasesPending;

  /// No description provided for @coreTransferReceiptMissing.
  ///
  /// In zh, this message translates to:
  /// **'上次提交或取消未取得回执，请核对目标；不会自动重试。'**
  String get coreTransferReceiptMissing;

  /// No description provided for @coreTransferRuntimeClosed.
  ///
  /// In zh, this message translates to:
  /// **'文件运行时已关闭。'**
  String get coreTransferRuntimeClosed;

  /// No description provided for @coreTransferPreviousStopping.
  ///
  /// In zh, this message translates to:
  /// **'此设备的旧传输正在停止或等待清理。'**
  String get coreTransferPreviousStopping;

  /// No description provided for @coreTransferNotFound.
  ///
  /// In zh, this message translates to:
  /// **'传输任务不存在。'**
  String get coreTransferNotFound;

  /// No description provided for @coreTransferCleanupReceiptUnknown.
  ///
  /// In zh, this message translates to:
  /// **'上次执行的清理回执未知；当前所有者没有原句柄，不能确认取消成功。'**
  String get coreTransferCleanupReceiptUnknown;

  /// No description provided for @coreTransferResourcesUnreleasedDetail.
  ///
  /// In zh, this message translates to:
  /// **'原传输资源尚未确认释放：{failure}'**
  String coreTransferResourcesUnreleasedDetail(String failure);

  /// No description provided for @coreTransferFirstBatchBudgetUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'首次批次预算尚未确认释放：{error}'**
  String coreTransferFirstBatchBudgetUnreleased(Object error);

  /// No description provided for @coreTransferBatchBusy.
  ///
  /// In zh, this message translates to:
  /// **'此批次正在变更或清理，请等待其完成。'**
  String get coreTransferBatchBusy;

  /// No description provided for @coreTransferBatchBudgetUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'批次准入预算尚未确认释放：{error}'**
  String coreTransferBatchBudgetUnreleased(Object error);

  /// No description provided for @coreTransferBatchNotFound.
  ///
  /// In zh, this message translates to:
  /// **'批任务不存在。'**
  String get coreTransferBatchNotFound;

  /// No description provided for @coreTransferPullResultPending.
  ///
  /// In zh, this message translates to:
  /// **'原件取回结果待核对'**
  String get coreTransferPullResultPending;

  /// No description provided for @coreTransferInUse.
  ///
  /// In zh, this message translates to:
  /// **'预览、传输或准备仍在使用'**
  String get coreTransferInUse;

  /// No description provided for @coreTransferSelectionInvalid.
  ///
  /// In zh, this message translates to:
  /// **'传输选择或冲突策略无效。'**
  String get coreTransferSelectionInvalid;

  /// No description provided for @coreTransferPrivateCacheNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'私有缓存执行器尚未配置。'**
  String get coreTransferPrivateCacheNotConfigured;

  /// No description provided for @coreTransferPublishNeedsNewBatch.
  ///
  /// In zh, this message translates to:
  /// **'发布必须使用尚未创建的独立批次。'**
  String get coreTransferPublishNeedsNewBatch;

  /// No description provided for @coreTransferTreeLimit.
  ///
  /// In zh, this message translates to:
  /// **'选择超过10000项、64层或16MiB路径上限。'**
  String get coreTransferTreeLimit;

  /// No description provided for @coreTransferDuplicateDestination.
  ///
  /// In zh, this message translates to:
  /// **'任务不能重复写入同一目标。'**
  String get coreTransferDuplicateDestination;

  /// No description provided for @coreTransferSourceNotAbsolute.
  ///
  /// In zh, this message translates to:
  /// **'源必须为本机绝对路径。'**
  String get coreTransferSourceNotAbsolute;

  /// No description provided for @coreTransferDestinationNotAbsolute.
  ///
  /// In zh, this message translates to:
  /// **'目标必须为本机绝对路径。'**
  String get coreTransferDestinationNotAbsolute;

  /// No description provided for @coreTransferFolderTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'选中目录超过条目上限。'**
  String get coreTransferFolderTooLarge;

  /// No description provided for @coreTransferUnsafeFileName.
  ///
  /// In zh, this message translates to:
  /// **'目录包含无法安全表示的文件名。'**
  String get coreTransferUnsafeFileName;

  /// No description provided for @coreTransferCancelled.
  ///
  /// In zh, this message translates to:
  /// **'文件任务已取消。'**
  String get coreTransferCancelled;

  /// No description provided for @coreTransferDeviceDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'手机连接断开，传输已中断。重新连上后会自动继续。'**
  String get coreTransferDeviceDisconnected;

  /// No description provided for @coreTransferResourcesUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'文件执行资源尚未确认释放。'**
  String get coreTransferResourcesUnreleased;

  /// No description provided for @coreTransferSourceIdentityMissing.
  ///
  /// In zh, this message translates to:
  /// **'原来源身份缺失，需重新选择。'**
  String get coreTransferSourceIdentityMissing;

  /// No description provided for @coreTransferSourceChanged.
  ///
  /// In zh, this message translates to:
  /// **'源文件与选择时不同，需重新选择。'**
  String get coreTransferSourceChanged;

  /// No description provided for @coreTransferDestinationParentChanged.
  ///
  /// In zh, this message translates to:
  /// **'目标父目录已变化，不能沿链接或特殊文件写入。'**
  String get coreTransferDestinationParentChanged;

  /// No description provided for @coreTransferConflictAsk.
  ///
  /// In zh, this message translates to:
  /// **'目标存在，请选择冲突处理方式。'**
  String get coreTransferConflictAsk;

  /// No description provided for @coreTransferCantReplace.
  ///
  /// In zh, this message translates to:
  /// **'不能替换目录、链接或特殊文件。'**
  String get coreTransferCantReplace;

  /// No description provided for @coreTransferNoFreeName.
  ///
  /// In zh, this message translates to:
  /// **'无法找到空闲目标名称。'**
  String get coreTransferNoFreeName;

  /// No description provided for @coreTransferCleanupFailed.
  ///
  /// In zh, this message translates to:
  /// **'清理失败：{error}'**
  String coreTransferCleanupFailed(Object error);

  /// No description provided for @coreTransferExecutionAndCleanupFailed.
  ///
  /// In zh, this message translates to:
  /// **'执行失败：{failure}；清理失败：{error}'**
  String coreTransferExecutionAndCleanupFailed(String failure, Object error);

  /// No description provided for @coreTransferRestartUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'原传输资源尚未确认释放，不能重放任务。'**
  String get coreTransferRestartUnreleased;

  /// No description provided for @coreTransferRestartUnsafe.
  ///
  /// In zh, this message translates to:
  /// **'此任务不能安全重试，请核对结果或重新选择。'**
  String get coreTransferRestartUnsafe;

  /// No description provided for @coreTransferRemoveUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'原传输资源尚未确认释放，不能移除任务。'**
  String get coreTransferRemoveUnreleased;

  /// No description provided for @coreTransferStopBatchFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先停止整批任务。'**
  String get coreTransferStopBatchFirst;

  /// No description provided for @coreTransferHoldPrivateCacheOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅可持有取回到私有缓存的传输。'**
  String get coreTransferHoldPrivateCacheOnly;

  /// No description provided for @coreTransferCacheCleared.
  ///
  /// In zh, this message translates to:
  /// **'缓存已清理。'**
  String get coreTransferCacheCleared;

  /// No description provided for @coreFileOpsDocumentServiceClosing.
  ///
  /// In zh, this message translates to:
  /// **'文档服务正在关闭。'**
  String get coreFileOpsDocumentServiceClosing;

  /// No description provided for @coreFileOpsSystemDocumentUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'此平台尚不支持此系统文档操作，请使用系统文件分享并在接收应用核对。'**
  String get coreFileOpsSystemDocumentUnsupported;

  /// No description provided for @coreTransferReceiptWrongTask.
  ///
  /// In zh, this message translates to:
  /// **'传输回执不属于当前任务。'**
  String get coreTransferReceiptWrongTask;

  /// No description provided for @coreFileOpsSelectionReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取所选位置。'**
  String get coreFileOpsSelectionReadFailed;

  /// No description provided for @coreTransferPlanPathsRequired.
  ///
  /// In zh, this message translates to:
  /// **'传输来源和目标必须为路径。'**
  String get coreTransferPlanPathsRequired;

  /// No description provided for @coreSharePlatformNoticeInvalid.
  ///
  /// In zh, this message translates to:
  /// **'平台分享通知格式无效。'**
  String get coreSharePlatformNoticeInvalid;

  /// No description provided for @coreFileOpsProviderDocumentInvalid.
  ///
  /// In zh, this message translates to:
  /// **'系统文档提供方返回了无效的文档数据，未将其视为空目录。'**
  String get coreFileOpsProviderDocumentInvalid;

  /// No description provided for @coreAudioOutputOwnerMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少声音输出所有者。'**
  String get coreAudioOutputOwnerMissing;

  /// No description provided for @coreAudioIdentityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'声音身份无效。'**
  String get coreAudioIdentityInvalid;

  /// No description provided for @coreAudioOutputWrongDevice.
  ///
  /// In zh, this message translates to:
  /// **'声音输出不属于这台设备。'**
  String get coreAudioOutputWrongDevice;

  /// No description provided for @coreAudioPreviousOutputNotReleased.
  ///
  /// In zh, this message translates to:
  /// **'原声音输出尚未确认释放，请先重试停止。'**
  String get coreAudioPreviousOutputNotReleased;

  /// No description provided for @coreAudioOutputLimitReached.
  ///
  /// In zh, this message translates to:
  /// **'声音输出数量已达上限。'**
  String get coreAudioOutputLimitReached;

  /// No description provided for @coreAudioInputNotNativeSource.
  ///
  /// In zh, this message translates to:
  /// **'声音输入不是有效的原生数据源。'**
  String get coreAudioInputNotNativeSource;

  /// No description provided for @coreAudioPlayerInputFailed.
  ///
  /// In zh, this message translates to:
  /// **'声音播放器报告媒体输入失败。'**
  String get coreAudioPlayerInputFailed;

  /// No description provided for @coreAudioPlayerEventsInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'声音播放器事件连接已中断。'**
  String get coreAudioPlayerEventsInterrupted;

  /// No description provided for @coreAudioPlayerFormatUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'播放器没有返回所需的 48kHz 双声道 PCM。'**
  String get coreAudioPlayerFormatUnsupported;

  /// No description provided for @coreAudioInputClosedBeforeConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'声音输入已结束，尚未完成播放确认。'**
  String get coreAudioInputClosedBeforeConfirmed;

  /// No description provided for @coreAudioUpdatesTooFrequent.
  ///
  /// In zh, this message translates to:
  /// **'声音状态更新过于频繁，请稍后再试。'**
  String get coreAudioUpdatesTooFrequent;

  /// No description provided for @coreAudioVolumeOutOfRange.
  ///
  /// In zh, this message translates to:
  /// **'音量必须在 0 到 1 之间。'**
  String get coreAudioVolumeOutOfRange;

  /// No description provided for @coreAudioBackgroundNotConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'系统尚未确认媒体后台运行资格。'**
  String get coreAudioBackgroundNotConfirmed;

  /// No description provided for @coreAudioFocusNotGranted.
  ///
  /// In zh, this message translates to:
  /// **'系统没有确认新的声音焦点，尚未开始播放。'**
  String get coreAudioFocusNotGranted;

  /// No description provided for @coreAudioFocusLeaseNotReleased.
  ///
  /// In zh, this message translates to:
  /// **'声音焦点租约尚未确认释放，请重试关闭。'**
  String get coreAudioFocusLeaseNotReleased;

  /// No description provided for @coreAudioFocusRequestPending.
  ///
  /// In zh, this message translates to:
  /// **'原声音焦点申请尚未结束，请重试关闭。'**
  String get coreAudioFocusRequestPending;

  /// No description provided for @coreAudioBackgroundRequestPending.
  ///
  /// In zh, this message translates to:
  /// **'原后台声音请求尚未确认结束，请重试关闭。'**
  String get coreAudioBackgroundRequestPending;

  /// No description provided for @coreAudioForegroundServiceNotConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'系统尚未确认媒体前台服务，声音不会在后台播放。'**
  String get coreAudioForegroundServiceNotConfirmed;

  /// No description provided for @coreAudioOutputNotReleased.
  ///
  /// In zh, this message translates to:
  /// **'声音输出尚未确认释放，请重试关闭。'**
  String get coreAudioOutputNotReleased;

  /// No description provided for @coreAudioOutputEnded.
  ///
  /// In zh, this message translates to:
  /// **'声音输出已结束。'**
  String get coreAudioOutputEnded;

  /// No description provided for @coreAudioPlaybackNotVerified.
  ///
  /// In zh, this message translates to:
  /// **'尚未取得完整的真实声音播放证据。'**
  String get coreAudioPlaybackNotVerified;

  /// No description provided for @coreAudioOutputNotConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'声音输出尚未完成确认。'**
  String get coreAudioOutputNotConfirmed;

  /// No description provided for @coreAudioOperationEnded.
  ///
  /// In zh, this message translates to:
  /// **'此声音操作已结束。'**
  String get coreAudioOperationEnded;

  /// No description provided for @coreAudioNativeSourceMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少有效的原生声音源。'**
  String get coreAudioNativeSourceMissing;

  /// No description provided for @coreAudioDeviceIdMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少有效的设备标识。'**
  String get coreAudioDeviceIdMissing;

  /// No description provided for @coreAudioVolumeOrMuteInvalid.
  ///
  /// In zh, this message translates to:
  /// **'音量或静音状态无效。'**
  String get coreAudioVolumeOrMuteInvalid;

  /// No description provided for @coreAudioCaptureNotReady.
  ///
  /// In zh, this message translates to:
  /// **'设备音频捕获尚未就绪。'**
  String get coreAudioCaptureNotReady;

  /// No description provided for @coreAudioPlayerStateNotConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'播放器尚未确认实际声音状态。'**
  String get coreAudioPlayerStateNotConfirmed;

  /// No description provided for @coreAudioRequiresAndroid11.
  ///
  /// In zh, this message translates to:
  /// **'设备声音采集需要 Android 11 或更新版本。'**
  String get coreAudioRequiresAndroid11;

  /// No description provided for @coreAudioConnectionReplaced.
  ///
  /// In zh, this message translates to:
  /// **'设备连接已替换，请先排空旧音源。'**
  String get coreAudioConnectionReplaced;

  /// No description provided for @coreAudioSourceConnecting.
  ///
  /// In zh, this message translates to:
  /// **'这台设备的音源正在连接。'**
  String get coreAudioSourceConnecting;

  /// No description provided for @coreAudioCaptureEventsEnded.
  ///
  /// In zh, this message translates to:
  /// **'声音捕获事件连接已结束。'**
  String get coreAudioCaptureEventsEnded;

  /// No description provided for @coreAudioCaptureNoPcm.
  ///
  /// In zh, this message translates to:
  /// **'音频捕获尚未返回实际 PCM 来源。'**
  String get coreAudioCaptureNoPcm;

  /// No description provided for @coreAudioDeviceSourceEnded.
  ///
  /// In zh, this message translates to:
  /// **'此设备音源已结束。'**
  String get coreAudioDeviceSourceEnded;

  /// No description provided for @coreAudioGenerationInvalid.
  ///
  /// In zh, this message translates to:
  /// **'声音输出代次无效。'**
  String get coreAudioGenerationInvalid;

  /// No description provided for @coreAudioSourceOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'音源所有者已关闭。'**
  String get coreAudioSourceOwnerClosed;

  /// No description provided for @coreAudioPlayerNotReady.
  ///
  /// In zh, this message translates to:
  /// **'音频播放器尚未就绪。'**
  String get coreAudioPlayerNotReady;

  /// No description provided for @coreAudioNativeSourceInvalid.
  ///
  /// In zh, this message translates to:
  /// **'原生音频来源格式或地址无效。'**
  String get coreAudioNativeSourceInvalid;

  /// No description provided for @coreAudioNativeOutputNotConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'原生音频输出尚未确认实际播放数据。'**
  String get coreAudioNativeOutputNotConfirmed;

  /// No description provided for @coreAudioSessionRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先打开这台设备的远控画面或应用窗口。'**
  String get coreAudioSessionRequired;

  /// No description provided for @coreAudioSourceRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先连接这台设备的音源。'**
  String get coreAudioSourceRequired;

  /// No description provided for @coreAudioSourceReconnected.
  ///
  /// In zh, this message translates to:
  /// **'设备音源已重新连接。'**
  String get coreAudioSourceReconnected;

  /// No description provided for @coreMediaConnectionViewClosed.
  ///
  /// In zh, this message translates to:
  /// **'连接界面已关闭。'**
  String get coreMediaConnectionViewClosed;

  /// No description provided for @coreMediaScreenIdentityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'画面身份无效。'**
  String get coreMediaScreenIdentityInvalid;

  /// No description provided for @coreMediaStateVerifying.
  ///
  /// In zh, this message translates to:
  /// **'正在重新核验设备状态，完成后再操作。'**
  String get coreMediaStateVerifying;

  /// No description provided for @coreMediaAudioSourceIdentityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'声音来源身份无效。'**
  String get coreMediaAudioSourceIdentityInvalid;

  /// No description provided for @coreMediaRecoveryEnded.
  ///
  /// In zh, this message translates to:
  /// **'状态恢复已结束。'**
  String get coreMediaRecoveryEnded;

  /// No description provided for @coreVideoDecoderUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'本机尚未提供 {codec} 解码器，请选择其他视频编码。'**
  String coreVideoDecoderUnavailable(String codec);

  /// No description provided for @coreMediaOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'媒体所有者已关闭。'**
  String get coreMediaOwnerClosed;

  /// No description provided for @coreVideoSessionEndedUnexpectedly.
  ///
  /// In zh, this message translates to:
  /// **'画面意外断开了，请重新打开。'**
  String get coreVideoSessionEndedUnexpectedly;

  /// No description provided for @coreVideoOpenStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止本次打开，不会重新启动画面。'**
  String get coreVideoOpenStopped;

  /// No description provided for @coreAudioStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止本次声音，不会重新启动。'**
  String get coreAudioStopped;

  /// No description provided for @coreVideoStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止本次画面，不会重新启动。'**
  String get coreVideoStopped;

  /// No description provided for @coreMediaStartNotFinished.
  ///
  /// In zh, this message translates to:
  /// **'原媒体启动尚未确认结束，请重试关闭。'**
  String get coreMediaStartNotFinished;

  /// No description provided for @coreAudioSystemOperationIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'系统声音操作未完成。'**
  String get coreAudioSystemOperationIncomplete;

  /// No description provided for @coreVideoOutputSessionMismatch.
  ///
  /// In zh, this message translates to:
  /// **'视频输出与现有会话不一致。'**
  String get coreVideoOutputSessionMismatch;

  /// No description provided for @coreVideoOutputLimitReached.
  ///
  /// In zh, this message translates to:
  /// **'视频输出数量已达上限。'**
  String get coreVideoOutputLimitReached;

  /// No description provided for @coreVideoInputCodecMismatch.
  ///
  /// In zh, this message translates to:
  /// **'媒体输入类型或实际编码与视频输出不一致。'**
  String get coreVideoInputCodecMismatch;

  /// No description provided for @coreVideoInputEnded.
  ///
  /// In zh, this message translates to:
  /// **'视频输入已结束。'**
  String get coreVideoInputEnded;

  /// No description provided for @coreVideoPlayerEventsInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'视频播放器事件连接已中断或数据无效。'**
  String get coreVideoPlayerEventsInterrupted;

  /// No description provided for @coreVideoPlayerInvalidTexture.
  ///
  /// In zh, this message translates to:
  /// **'播放器返回无效的视频尺寸或纹理。'**
  String get coreVideoPlayerInvalidTexture;

  /// No description provided for @coreVideoInputWrongDevice.
  ///
  /// In zh, this message translates to:
  /// **'新视频输入不属于当前设备。'**
  String get coreVideoInputWrongDevice;

  /// No description provided for @coreVideoInputExpired.
  ///
  /// In zh, this message translates to:
  /// **'新视频输入归属已经过期。'**
  String get coreVideoInputExpired;

  /// No description provided for @coreVideoReconfigurePending.
  ///
  /// In zh, this message translates to:
  /// **'请等待当前重配置，或提供更新的画面版本。'**
  String get coreVideoReconfigurePending;

  /// No description provided for @coreVideoUpdatesTooFrequent.
  ///
  /// In zh, this message translates to:
  /// **'视频状态操作过于频繁，请稍后再试。'**
  String get coreVideoUpdatesTooFrequent;

  /// No description provided for @coreVideoAdjusting.
  ///
  /// In zh, this message translates to:
  /// **'画面正在连续调整，请稍后重试。'**
  String get coreVideoAdjusting;

  /// No description provided for @coreVideoReadingFrame.
  ///
  /// In zh, this message translates to:
  /// **'正在读取当前画面，请稍后再试。'**
  String get coreVideoReadingFrame;

  /// No description provided for @coreVideoNoFrame.
  ///
  /// In zh, this message translates to:
  /// **'当前没有可保存的画面。'**
  String get coreVideoNoFrame;

  /// No description provided for @coreVideoScreenshotFolderNotReady.
  ///
  /// In zh, this message translates to:
  /// **'截图目录尚未准备好。'**
  String get coreVideoScreenshotFolderNotReady;

  /// No description provided for @coreVideoFrameReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'未能读取实际视频帧。'**
  String get coreVideoFrameReadFailed;

  /// No description provided for @coreVideoCodecVerified.
  ///
  /// In zh, this message translates to:
  /// **'本进程已取得该编码的实际解码帧。'**
  String get coreVideoCodecVerified;

  /// No description provided for @coreVideoCodecUnverified.
  ///
  /// In zh, this message translates to:
  /// **'需打开实际视频流后确认本机解码能力。'**
  String get coreVideoCodecUnverified;

  /// No description provided for @coreVideoOutputNotReleased.
  ///
  /// In zh, this message translates to:
  /// **'视频输出尚未确认释放，请沿原所有者重试。'**
  String get coreVideoOutputNotReleased;

  /// No description provided for @coreVideoPrepareTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'视频准备超过时限，已有画面保持不变。'**
  String get coreVideoPrepareTimedOut;

  /// No description provided for @coreVideoOutputInitFailed.
  ///
  /// In zh, this message translates to:
  /// **'本机视频输出未能初始化或完成操作。'**
  String get coreVideoOutputInitFailed;

  /// No description provided for @coreVideoOutputTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'视频输出未在时限内确认。'**
  String get coreVideoOutputTimedOut;

  /// No description provided for @coreVideoOutputFailed.
  ///
  /// In zh, this message translates to:
  /// **'视频输出未能完成，请检查实际媒体输入。'**
  String get coreVideoOutputFailed;

  /// No description provided for @coreVideoOutputEnded.
  ///
  /// In zh, this message translates to:
  /// **'该视频输出已结束。'**
  String get coreVideoOutputEnded;

  /// No description provided for @coreVideoOperationEnded.
  ///
  /// In zh, this message translates to:
  /// **'此视频操作已结束，不会恢复旧画面。'**
  String get coreVideoOperationEnded;

  /// No description provided for @coreVideoSourceIdentityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'视频源身份无效。'**
  String get coreVideoSourceIdentityInvalid;

  /// No description provided for @coreVideoVersionInvalid.
  ///
  /// In zh, this message translates to:
  /// **'视频版本无效。'**
  String get coreVideoVersionInvalid;

  /// No description provided for @coreVideoNativeSourceMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少有效的原生视频源。'**
  String get coreVideoNativeSourceMissing;

  /// No description provided for @coreVideoCodecUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知视频编码。'**
  String get coreVideoCodecUnknown;

  /// No description provided for @coreVideoScreenshotEncodeFailed.
  ///
  /// In zh, this message translates to:
  /// **'截图编码未完成。'**
  String get coreVideoScreenshotEncodeFailed;

  /// No description provided for @coreVideoSessionMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少控制会话。'**
  String get coreVideoSessionMissing;

  /// No description provided for @coreVideoOpenScreenFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先打开这台设备的实时画面。'**
  String get coreVideoOpenScreenFirst;

  /// No description provided for @coreVideoSessionAmbiguous.
  ///
  /// In zh, this message translates to:
  /// **'这台设备有多个控制会话，请选择具体画面。'**
  String get coreVideoSessionAmbiguous;

  /// No description provided for @coreVideoDeviceIdMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少设备标识。'**
  String get coreVideoDeviceIdMissing;

  /// No description provided for @coreVideoOpenCancelled.
  ///
  /// In zh, this message translates to:
  /// **'本次画面打开已取消。'**
  String get coreVideoOpenCancelled;

  /// No description provided for @coreVideoSettingsCancelled.
  ///
  /// In zh, this message translates to:
  /// **'设备画面设置已取消。'**
  String get coreVideoSettingsCancelled;

  /// No description provided for @coreVideoSettingsSavedConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存，设备连接已变化，当前画面未重建。'**
  String get coreVideoSettingsSavedConnectionChanged;

  /// No description provided for @coreVideoCurrentScreen.
  ///
  /// In zh, this message translates to:
  /// **'当前画面'**
  String get coreVideoCurrentScreen;

  /// No description provided for @coreVideoSettingsSavedUnverified.
  ///
  /// In zh, this message translates to:
  /// **'画面设置已保存，当前画面状态未能核实，请重试应用。'**
  String get coreVideoSettingsSavedUnverified;

  /// No description provided for @coreVideoRebuildWrongScreen.
  ///
  /// In zh, this message translates to:
  /// **'重建回执不属于当前设备画面。'**
  String get coreVideoRebuildWrongScreen;

  /// No description provided for @coreVideoSettingsSaved.
  ///
  /// In zh, this message translates to:
  /// **'画面设置已保存。'**
  String get coreVideoSettingsSaved;

  /// No description provided for @coreVideoSettingsApplied.
  ///
  /// In zh, this message translates to:
  /// **'当前画面与后续画面已使用此设置。'**
  String get coreVideoSettingsApplied;

  /// No description provided for @coreVideoSettingsPartlyApplied.
  ///
  /// In zh, this message translates to:
  /// **'画面设置已保存，部分当前画面尚未应用。'**
  String get coreVideoSettingsPartlyApplied;

  /// No description provided for @coreVideoRemoteInputEnded.
  ///
  /// In zh, this message translates to:
  /// **'远端视频输入已结束。'**
  String get coreVideoRemoteInputEnded;

  /// No description provided for @coreVideoRecoveryFailed.
  ///
  /// In zh, this message translates to:
  /// **'画面恢复失败，请重新打开：{error}'**
  String coreVideoRecoveryFailed(Object error);

  /// No description provided for @coreVideoAppLaunchUncertain.
  ///
  /// In zh, this message translates to:
  /// **'应用可能已在手机上打开，请先核对本次记录。'**
  String get coreVideoAppLaunchUncertain;

  /// No description provided for @coreVideoWindowClosed.
  ///
  /// In zh, this message translates to:
  /// **'远控窗口已经关闭。'**
  String get coreVideoWindowClosed;

  /// No description provided for @coreCompanionAdmissionStopped.
  ///
  /// In zh, this message translates to:
  /// **'互联服务已停止准入。'**
  String get coreCompanionAdmissionStopped;

  /// No description provided for @coreCompanionStartupTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'互联服务启动超时。'**
  String get coreCompanionStartupTimedOut;

  /// No description provided for @coreCompanionStartupOutputTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'启动输出超过限制。'**
  String get coreCompanionStartupOutputTooLarge;

  /// No description provided for @coreCompanionStartupIdMissing.
  ///
  /// In zh, this message translates to:
  /// **'启动标识缺失。'**
  String get coreCompanionStartupIdMissing;

  /// No description provided for @coreCompanionNoStartupReceipt.
  ///
  /// In zh, this message translates to:
  /// **'互联服务未返回启动回执。'**
  String get coreCompanionNoStartupReceipt;

  /// No description provided for @coreCompanionUploadIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'互联服务上传不完整。'**
  String get coreCompanionUploadIncomplete;

  /// No description provided for @coreCompanionUploadCloseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'上传会话关闭未确认：{error}'**
  String coreCompanionUploadCloseUnconfirmed(Object error);

  /// No description provided for @coreCompanionProcessEnded.
  ///
  /// In zh, this message translates to:
  /// **'服务进程已结束。'**
  String get coreCompanionProcessEnded;

  /// No description provided for @coreCompanionDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'互联服务已断开。'**
  String get coreCompanionDisconnected;

  /// No description provided for @coreCompanionProtocolMismatch.
  ///
  /// In zh, this message translates to:
  /// **'互联服务协议或 shell 身份不匹配。'**
  String get coreCompanionProtocolMismatch;

  /// No description provided for @coreCompanionErrorReceiptInvalid.
  ///
  /// In zh, this message translates to:
  /// **'互联服务错误回执无效。'**
  String get coreCompanionErrorReceiptInvalid;

  /// No description provided for @coreCompanionResultReceiptMissing.
  ///
  /// In zh, this message translates to:
  /// **'互联服务结果回执缺失。'**
  String get coreCompanionResultReceiptMissing;

  /// No description provided for @coreCompanionEventsTooSlow.
  ///
  /// In zh, this message translates to:
  /// **'互联服务事件消费过慢，需要重新核验。'**
  String get coreCompanionEventsTooSlow;

  /// No description provided for @coreCompanionMessageTypeInvalid.
  ///
  /// In zh, this message translates to:
  /// **'互联服务消息类型无效。'**
  String get coreCompanionMessageTypeInvalid;

  /// No description provided for @coreCompanionNotStarted.
  ///
  /// In zh, this message translates to:
  /// **'互联服务尚未启动。'**
  String get coreCompanionNotStarted;

  /// No description provided for @coreCompanionTooManyRequests.
  ///
  /// In zh, this message translates to:
  /// **'互联服务在途请求已达上限。'**
  String get coreCompanionTooManyRequests;

  /// No description provided for @coreCompanionRequestTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'互联服务请求超过限制。'**
  String get coreCompanionRequestTooLarge;

  /// No description provided for @coreCompanionWriteIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'互联服务写入未完成。'**
  String get coreCompanionWriteIncomplete;

  /// No description provided for @coreCompanionActionResultUnknown.
  ///
  /// In zh, this message translates to:
  /// **'动作已发出，结果未确认，不会自动重试。'**
  String get coreCompanionActionResultUnknown;

  /// No description provided for @coreCompanionRequestIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'互联服务请求未完成：{code}。'**
  String coreCompanionRequestIncomplete(String code);

  /// No description provided for @coreCompanionStartupClosed.
  ///
  /// In zh, this message translates to:
  /// **'互联服务启动已被关闭。'**
  String get coreCompanionStartupClosed;

  /// No description provided for @coreCompanionChildNotExited.
  ///
  /// In zh, this message translates to:
  /// **'互联服务子进程尚未确认退出。'**
  String get coreCompanionChildNotExited;

  /// No description provided for @coreCompanionMediaChildNotExited.
  ///
  /// In zh, this message translates to:
  /// **'媒体子进程未确认退出，保留原认证通道供重试：{error}'**
  String coreCompanionMediaChildNotExited(Object error);

  /// No description provided for @coreCompanionProcessIdentityMissing.
  ///
  /// In zh, this message translates to:
  /// **'未收到精确进程身份，不能确认远端退出。'**
  String get coreCompanionProcessIdentityMissing;

  /// No description provided for @coreCompanionDeploymentNotRemoved.
  ///
  /// In zh, this message translates to:
  /// **'部署路径未确认删除。'**
  String get coreCompanionDeploymentNotRemoved;

  /// No description provided for @coreCompanionPhoneTasksNotExited.
  ///
  /// In zh, this message translates to:
  /// **'尚未确认手机上的后台服务或媒体任务已退出，请检查设备连接后重试。'**
  String get coreCompanionPhoneTasksNotExited;

  /// No description provided for @coreCompanionMessageTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'互联服务消息超过限制。'**
  String get coreCompanionMessageTooLarge;

  /// No description provided for @coreCompanionMessageTruncated.
  ///
  /// In zh, this message translates to:
  /// **'互联服务消息在帧结束前中断。'**
  String get coreCompanionMessageTruncated;

  /// No description provided for @coreCompanionInvalidJson.
  ///
  /// In zh, this message translates to:
  /// **'互联服务返回了无效 JSON 对象。'**
  String get coreCompanionInvalidJson;

  /// No description provided for @coreCompanionRemoteCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'远端检查失败：{exitCode}。'**
  String coreCompanionRemoteCheckFailed(Object exitCode);

  /// No description provided for @coreCompanionRemoteCheckOutputTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'远端检查输出超过限制。'**
  String get coreCompanionRemoteCheckOutputTooLarge;

  /// No description provided for @coreCompanionIdentityUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'原互联服务身份未能确认，未继续清理。'**
  String get coreCompanionIdentityUnconfirmed;

  /// No description provided for @coreCompanionExitUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'尚未确认原互联服务退出。'**
  String get coreCompanionExitUnconfirmed;

  /// No description provided for @coreCompanionFilesNotRemoved.
  ///
  /// In zh, this message translates to:
  /// **'互联服务部署文件尚未确认删除。'**
  String get coreCompanionFilesNotRemoved;

  /// No description provided for @coreCompanionRecoveryPathConflict.
  ///
  /// In zh, this message translates to:
  /// **'原互联服务部署路径的恢复身份冲突。'**
  String get coreCompanionRecoveryPathConflict;

  /// No description provided for @coreCompanionRecoverySerialMismatch.
  ///
  /// In zh, this message translates to:
  /// **'候选设备序列号与原互联服务恢复身份不符。'**
  String get coreCompanionRecoverySerialMismatch;

  /// No description provided for @coreCompanionRecoveryLockNotFile.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复锁不是普通文件。'**
  String get coreCompanionRecoveryLockNotFile;

  /// No description provided for @coreCompanionRecoveryIoUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复记录读写未确认，保留原清理责任。'**
  String get coreCompanionRecoveryIoUnconfirmed;

  /// No description provided for @coreCompanionRecoveryRecordNotFile.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复记录不是普通文件，原路径已保留。'**
  String get coreCompanionRecoveryRecordNotFile;

  /// No description provided for @coreCompanionRecoveryRecordTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复记录超过容量。'**
  String get coreCompanionRecoveryRecordTooLarge;

  /// No description provided for @coreCompanionRecoveryRecordVersionInvalid.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复记录格式或版本无效，原文件已保留。'**
  String get coreCompanionRecoveryRecordVersionInvalid;

  /// No description provided for @coreCompanionRecoveryTooManyEntries.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复条目超过容量。'**
  String get coreCompanionRecoveryTooManyEntries;

  /// No description provided for @coreCompanionRecoveryEntryInvalid.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复条目格式无效，原文件已保留。'**
  String get coreCompanionRecoveryEntryInvalid;

  /// No description provided for @coreCompanionRecoveryIdentityFormatInvalid.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复部署身份格式无效。'**
  String get coreCompanionRecoveryIdentityFormatInvalid;

  /// No description provided for @coreCompanionRecoveryDuplicatePath.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复部署路径重复。'**
  String get coreCompanionRecoveryDuplicatePath;

  /// No description provided for @coreCompanionRecoveryRecordCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复记录损坏，原文件已保留。'**
  String get coreCompanionRecoveryRecordCorrupt;

  /// No description provided for @coreCompanionRecoveryIdentityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复部署身份无效，原文件已保留。'**
  String get coreCompanionRecoveryIdentityInvalid;

  /// No description provided for @coreCompanionRecoveryDeviceIdentityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'互联服务恢复设备身份无效。'**
  String get coreCompanionRecoveryDeviceIdentityInvalid;

  /// No description provided for @coreCompanionNoConnection.
  ///
  /// In zh, this message translates to:
  /// **'这台设备当前没有可用连接。'**
  String get coreCompanionNoConnection;

  /// No description provided for @coreCompanionConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'互联服务所属连接已变化。'**
  String get coreCompanionConnectionChanged;

  /// No description provided for @coreCompanionCleanupIdentityMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少原设备身份，不能移交互联服务清理。'**
  String get coreCompanionCleanupIdentityMissing;

  /// No description provided for @coreCompanionConnectionAdmissionStopped.
  ///
  /// In zh, this message translates to:
  /// **'设备连接已停止准入。'**
  String get coreCompanionConnectionAdmissionStopped;

  /// No description provided for @coreCompanionNotEstablished.
  ///
  /// In zh, this message translates to:
  /// **'当前连接尚未建立互联服务。'**
  String get coreCompanionNotEstablished;

  /// No description provided for @coreCompanionDeviceConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'设备连接已变化。'**
  String get coreCompanionDeviceConnectionChanged;

  /// No description provided for @coreCompanionEnded.
  ///
  /// In zh, this message translates to:
  /// **'互联服务已结束。'**
  String get coreCompanionEnded;

  /// No description provided for @coreCompanionDeployCleanupFailed.
  ///
  /// In zh, this message translates to:
  /// **'部署失败且精确资源尚未关闭：{cleanup}'**
  String coreCompanionDeployCleanupFailed(Object cleanup);

  /// No description provided for @coreCompanionFailed.
  ///
  /// In zh, this message translates to:
  /// **'被控互联服务失败。'**
  String get coreCompanionFailed;

  /// No description provided for @coreCompanionMediaDeploymentUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'原媒体任务的精确部署已不可访问，无法确认远端任务退出。'**
  String get coreCompanionMediaDeploymentUnreachable;

  /// No description provided for @coreCompanionReceiptNotObject.
  ///
  /// In zh, this message translates to:
  /// **'互联回执不是对象。'**
  String get coreCompanionReceiptNotObject;

  /// No description provided for @coreCompanionOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'互联服务所有者已关闭。'**
  String get coreCompanionOwnerClosed;

  /// No description provided for @coreCacheConfigUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'无法确认媒体缓存配置是否已提交，请恢复存储后重新打开缓存。'**
  String get coreCacheConfigUnconfirmed;

  /// No description provided for @coreCacheOwnershipCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'媒体缓存所有权记录损坏。'**
  String get coreCacheOwnershipCorrupt;

  /// No description provided for @coreCacheConfigNotFile.
  ///
  /// In zh, this message translates to:
  /// **'缓存配置不是普通文件。'**
  String get coreCacheConfigNotFile;

  /// No description provided for @coreCacheOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'应用缓存所有者已关闭。'**
  String get coreCacheOwnerClosed;

  /// No description provided for @coreCacheDirectoryLocked.
  ///
  /// In zh, this message translates to:
  /// **'已登记的原件缓存目录不能被另一目录替换。'**
  String get coreCacheDirectoryLocked;

  /// No description provided for @coreCacheKeepRegisteredOnly.
  ///
  /// In zh, this message translates to:
  /// **'只能保留已登记媒体缓存中的内容。'**
  String get coreCacheKeepRegisteredOnly;

  /// No description provided for @coreCacheEvicted.
  ///
  /// In zh, this message translates to:
  /// **'此媒体缓存已经清理，请重新取回。'**
  String get coreCacheEvicted;

  /// No description provided for @coreCacheKeepFileOrFolderOnly.
  ///
  /// In zh, this message translates to:
  /// **'只能保留普通文件或目录。'**
  String get coreCacheKeepFileOrFolderOnly;

  /// No description provided for @coreCacheKeepPathCount.
  ///
  /// In zh, this message translates to:
  /// **'缓存保留路径必须为 1 至 2000 项。'**
  String get coreCacheKeepPathCount;

  /// No description provided for @coreCacheLeaseLimit.
  ///
  /// In zh, this message translates to:
  /// **'缓存租约达到上限。'**
  String get coreCacheLeaseLimit;

  /// No description provided for @coreCacheTargetOutside.
  ///
  /// In zh, this message translates to:
  /// **'目标不属于已登记缓存目录。'**
  String get coreCacheTargetOutside;

  /// No description provided for @coreCacheTargetBusy.
  ///
  /// In zh, this message translates to:
  /// **'目标缓存正被其他操作使用，请使用新的取回位置。'**
  String get coreCacheTargetBusy;

  /// No description provided for @coreCacheBudgetOverlap.
  ///
  /// In zh, this message translates to:
  /// **'写入预算不能重复覆盖同一路径或其子树。'**
  String get coreCacheBudgetOverlap;

  /// No description provided for @coreCacheLeaseIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'缓存租约标识必须为 UUID。'**
  String get coreCacheLeaseIdInvalid;

  /// No description provided for @coreCacheBudgetPositive.
  ///
  /// In zh, this message translates to:
  /// **'缓存预算必须为正整数。'**
  String get coreCacheBudgetPositive;

  /// No description provided for @coreCacheOutgoingOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅可登记应用缓存中的 outgoing 目录，不能登记应用根目录。'**
  String get coreCacheOutgoingOnly;

  /// No description provided for @coreCacheKeepPathOutside.
  ///
  /// In zh, this message translates to:
  /// **'保留路径不属于受管缓存目录。'**
  String get coreCacheKeepPathOutside;

  /// No description provided for @coreCacheSourceUnverified.
  ///
  /// In zh, this message translates to:
  /// **'来源暂不可核验'**
  String get coreCacheSourceUnverified;

  /// No description provided for @coreCacheSharedInUse.
  ///
  /// In zh, this message translates to:
  /// **'接收文件的应用可能还在使用，暂时保留该文件'**
  String get coreCacheSharedInUse;

  /// No description provided for @coreCacheInUse.
  ///
  /// In zh, this message translates to:
  /// **'预览、传输或准备仍在使用'**
  String get coreCacheInUse;

  /// No description provided for @coreCacheShareNoReceipt.
  ///
  /// In zh, this message translates to:
  /// **'系统分享尚无可靠的读取完成回执，已分享的缓存会继续保留。'**
  String get coreCacheShareNoReceipt;

  /// No description provided for @coreCacheShareRecordsFull.
  ///
  /// In zh, this message translates to:
  /// **'媒体分享保留记录已满，请先保留当前原件。'**
  String get coreCacheShareRecordsFull;

  /// No description provided for @coreCachePathAbsolute.
  ///
  /// In zh, this message translates to:
  /// **'缓存路径必须是不含相对分量的绝对路径。'**
  String get coreCachePathAbsolute;

  /// No description provided for @coreCachePathNoLinks.
  ///
  /// In zh, this message translates to:
  /// **'缓存路径不能经过符号链接或普通文件。'**
  String get coreCachePathNoLinks;

  /// No description provided for @coreCacheBytesNonNegative.
  ///
  /// In zh, this message translates to:
  /// **'缓存字节数必须为非负整数。'**
  String get coreCacheBytesNonNegative;

  /// No description provided for @coreCacheOwnershipTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'媒体缓存所有权记录过大。'**
  String get coreCacheOwnershipTooLarge;

  /// No description provided for @coreContentLeft.
  ///
  /// In zh, this message translates to:
  /// **'已离开本次内容。'**
  String get coreContentLeft;

  /// No description provided for @coreContentDeviceIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备标识无效。'**
  String get coreContentDeviceIdInvalid;

  /// No description provided for @coreContentCacheOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'媒体缓存所有者已关闭。'**
  String get coreContentCacheOwnerClosed;

  /// No description provided for @coreThumbnailSizeRange.
  ///
  /// In zh, this message translates to:
  /// **'缩略图尺寸必须在 64–512 之间。'**
  String get coreThumbnailSizeRange;

  /// No description provided for @coreContentRequestLimit.
  ///
  /// In zh, this message translates to:
  /// **'这台设备正在处理的媒体请求已达到上限。'**
  String get coreContentRequestLimit;

  /// No description provided for @coreContentOperationEnded.
  ///
  /// In zh, this message translates to:
  /// **'此媒体操作已结束或取消，请使用新的操作标识。'**
  String get coreContentOperationEnded;

  /// No description provided for @coreContentOperationIdLimit.
  ///
  /// In zh, this message translates to:
  /// **'媒体操作标识已达到本次附着上限。'**
  String get coreContentOperationIdLimit;

  /// No description provided for @coreContentPreviewUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'文件执行器不支持精确预览生命周期。'**
  String get coreContentPreviewUnsupported;

  /// No description provided for @coreContentPreviewNotFile.
  ///
  /// In zh, this message translates to:
  /// **'预览源必须是普通文件。'**
  String get coreContentPreviewNotFile;

  /// No description provided for @coreContentPreviewChanged.
  ///
  /// In zh, this message translates to:
  /// **'预览源文件发生变化，请重新打开。'**
  String get coreContentPreviewChanged;

  /// No description provided for @coreContentPreviewBytesMismatch.
  ///
  /// In zh, this message translates to:
  /// **'预览传输字节数不一致。'**
  String get coreContentPreviewBytesMismatch;

  /// No description provided for @coreContentPreviewTypeUnknown.
  ///
  /// In zh, this message translates to:
  /// **'此路径的媒体类型尚未识别，不能自动下载原内容作为缩略图。'**
  String get coreContentPreviewTypeUnknown;

  /// No description provided for @coreThumbnailSourceChanged.
  ///
  /// In zh, this message translates to:
  /// **'生成期间媒体源或缩略图类型发生变化。'**
  String get coreThumbnailSourceChanged;

  /// No description provided for @coreThumbnailSourceChangedRetry.
  ///
  /// In zh, this message translates to:
  /// **'媒体源已经变化，请重新获取缩略图。'**
  String get coreThumbnailSourceChangedRetry;

  /// No description provided for @coreContentMetadataLimit.
  ///
  /// In zh, this message translates to:
  /// **'媒体缓存元数据超过上限。'**
  String get coreContentMetadataLimit;

  /// No description provided for @coreContentOperationIdUuid.
  ///
  /// In zh, this message translates to:
  /// **'媒体操作标识必须是 UUID。'**
  String get coreContentOperationIdUuid;

  /// No description provided for @coreContentRequestTimeout.
  ///
  /// In zh, this message translates to:
  /// **'媒体请求超过有界等待时间。'**
  String get coreContentRequestTimeout;

  /// No description provided for @coreThumbnailJobsClosed.
  ///
  /// In zh, this message translates to:
  /// **'媒体任务所有者已关闭。'**
  String get coreThumbnailJobsClosed;

  /// No description provided for @coreThumbnailJobInvalid.
  ///
  /// In zh, this message translates to:
  /// **'媒体类型或尺寸无效。'**
  String get coreThumbnailJobInvalid;

  /// No description provided for @coreThumbnailJobEnded.
  ///
  /// In zh, this message translates to:
  /// **'媒体操作已结束或取消，请使用新的标识。'**
  String get coreThumbnailJobEnded;

  /// No description provided for @coreThumbnailJobLimit.
  ///
  /// In zh, this message translates to:
  /// **'这台设备正在处理的媒体任务已达到上限。'**
  String get coreThumbnailJobLimit;

  /// No description provided for @coreThumbnailJobAdmissionStopped.
  ///
  /// In zh, this message translates to:
  /// **'原连接已停止媒体任务准入。'**
  String get coreThumbnailJobAdmissionStopped;

  /// No description provided for @coreThumbnailJobTimeout.
  ///
  /// In zh, this message translates to:
  /// **'媒体任务超过有界等待期限。'**
  String get coreThumbnailJobTimeout;

  /// No description provided for @coreThumbnailJobCancelled.
  ///
  /// In zh, this message translates to:
  /// **'媒体任务已取消，不再发布本次结果。'**
  String get coreThumbnailJobCancelled;

  /// No description provided for @coreThumbnailJobConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'媒体任务所属连接已变化。'**
  String get coreThumbnailJobConnectionChanged;

  /// No description provided for @coreThumbnailRemoteExitUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'远端媒体进程尚未确认退出。'**
  String get coreThumbnailRemoteExitUnconfirmed;

  /// No description provided for @coreThumbnailStopUnverified.
  ///
  /// In zh, this message translates to:
  /// **'媒体任务的远端退出或原请求收尾尚未核验，请重试停止。'**
  String get coreThumbnailStopUnverified;

  /// No description provided for @coreThumbnailJobStopped.
  ///
  /// In zh, this message translates to:
  /// **'媒体任务已停止，不再发布结果。'**
  String get coreThumbnailJobStopped;

  /// No description provided for @coreThumbnailJobDeviceInvalid.
  ///
  /// In zh, this message translates to:
  /// **'媒体任务设备标识无效。'**
  String get coreThumbnailJobDeviceInvalid;

  /// No description provided for @coreThumbnailQueueFull.
  ///
  /// In zh, this message translates to:
  /// **'缩略图等待队列已满，请稍后重试。'**
  String get coreThumbnailQueueFull;

  /// No description provided for @coreThumbnailRequestCancelled.
  ///
  /// In zh, this message translates to:
  /// **'缩略图请求已取消。'**
  String get coreThumbnailRequestCancelled;

  /// No description provided for @coreCacheKeepPathInvalid.
  ///
  /// In zh, this message translates to:
  /// **'媒体缓存保留路径无效。'**
  String get coreCacheKeepPathInvalid;

  /// No description provided for @coreCacheBytesOverCapacity.
  ///
  /// In zh, this message translates to:
  /// **'缓存字节数超过容量。'**
  String get coreCacheBytesOverCapacity;

  /// No description provided for @coreThumbnailTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'缩略图数据超过大小限制。'**
  String get coreThumbnailTooLarge;

  /// No description provided for @coreThumbnailSizeOutOfRange.
  ///
  /// In zh, this message translates to:
  /// **'缩略图尺寸超过请求范围。'**
  String get coreThumbnailSizeOutOfRange;

  /// No description provided for @coreThumbnailDataMissing.
  ///
  /// In zh, this message translates to:
  /// **'缩略图数据缺失或超过大小限制。'**
  String get coreThumbnailDataMissing;

  /// No description provided for @coreThumbnailEncodingInvalid.
  ///
  /// In zh, this message translates to:
  /// **'缩略图编码无效。'**
  String get coreThumbnailEncodingInvalid;

  /// No description provided for @coreThumbnailMismatch.
  ///
  /// In zh, this message translates to:
  /// **'缩略图摘要、大小或尺寸不一致。'**
  String get coreThumbnailMismatch;

  /// No description provided for @coreThumbnailJpegInvalid.
  ///
  /// In zh, this message translates to:
  /// **'缩略图 JPEG 结构或尺寸无效。'**
  String get coreThumbnailJpegInvalid;

  /// No description provided for @coreThumbnailSourceMetadataInvalid.
  ///
  /// In zh, this message translates to:
  /// **'缩略图源元数据无效。'**
  String get coreThumbnailSourceMetadataInvalid;

  /// No description provided for @coreThumbnailSourceTimeInvalid.
  ///
  /// In zh, this message translates to:
  /// **'缩略图源时间精度无效。'**
  String get coreThumbnailSourceTimeInvalid;

  /// No description provided for @coreGalleryReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取手机相册。请检查手机连接后重试。'**
  String get coreGalleryReadFailed;

  /// No description provided for @coreGalleryDataAfterEnd.
  ///
  /// In zh, this message translates to:
  /// **'设备命令在终态后继续返回数据。'**
  String get coreGalleryDataAfterEnd;

  /// No description provided for @coreGalleryReadInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'读取相册在完成前中断。'**
  String get coreGalleryReadInterrupted;

  /// No description provided for @coreGalleryNoMedia.
  ///
  /// In zh, this message translates to:
  /// **'手机媒体库没有返回照片和视频。'**
  String get coreGalleryNoMedia;

  /// No description provided for @coreActivitiesAndroidDevice.
  ///
  /// In zh, this message translates to:
  /// **'Android 设备'**
  String get coreActivitiesAndroidDevice;

  /// No description provided for @coreActivitiesConnection.
  ///
  /// In zh, this message translates to:
  /// **'设备连接'**
  String get coreActivitiesConnection;

  /// No description provided for @coreActivitiesConnectionStopImpact.
  ///
  /// In zh, this message translates to:
  /// **'断开这台手机，关掉它的画面和传输。其他手机不受影响。'**
  String get coreActivitiesConnectionStopImpact;

  /// No description provided for @coreActivitiesSessionStopImpact.
  ///
  /// In zh, this message translates to:
  /// **'只关掉这个画面，应用会留在手机上。'**
  String get coreActivitiesSessionStopImpact;

  /// No description provided for @coreActivitiesObservation.
  ///
  /// In zh, this message translates to:
  /// **'通知和来电'**
  String get coreActivitiesObservation;

  /// No description provided for @coreActivitiesObservationStopImpact.
  ///
  /// In zh, this message translates to:
  /// **'不再接收这台手机的通知和来电。'**
  String get coreActivitiesObservationStopImpact;

  /// No description provided for @coreActivitiesAudio.
  ///
  /// In zh, this message translates to:
  /// **'设备声音'**
  String get coreActivitiesAudio;

  /// No description provided for @coreActivitiesAudioStopImpact.
  ///
  /// In zh, this message translates to:
  /// **'仅停止这台设备的这一代音源；设备连接及其他活动保持运行。'**
  String get coreActivitiesAudioStopImpact;

  /// No description provided for @coreActivitiesTransferStopImpact.
  ///
  /// In zh, this message translates to:
  /// **'仅取消这一项传输；已完成的文件不回滚。'**
  String get coreActivitiesTransferStopImpact;

  /// No description provided for @coreActivitiesBusy.
  ///
  /// In zh, this message translates to:
  /// **'应用状态持续变化，尚未取得完整活动列表，请重试。'**
  String get coreActivitiesBusy;

  /// No description provided for @coreActivitiesAudioSourceRequired.
  ///
  /// In zh, this message translates to:
  /// **'请指定这一代音源。'**
  String get coreActivitiesAudioSourceRequired;

  /// No description provided for @coreActivitiesAudioSourceEnded.
  ///
  /// In zh, this message translates to:
  /// **'这代音源已结束。'**
  String get coreActivitiesAudioSourceEnded;

  /// No description provided for @coreActivitiesAppClosed.
  ///
  /// In zh, this message translates to:
  /// **'应用已关闭。'**
  String get coreActivitiesAppClosed;

  /// No description provided for @coreActivitiesInvalidTarget.
  ///
  /// In zh, this message translates to:
  /// **'活动身份无效。'**
  String get coreActivitiesInvalidTarget;

  /// No description provided for @coreClipboardVerifyingPaused.
  ///
  /// In zh, this message translates to:
  /// **'正在核验设备状态，剪贴板同步已暂停。'**
  String get coreClipboardVerifyingPaused;

  /// No description provided for @coreClipboardWriteUnverified.
  ///
  /// In zh, this message translates to:
  /// **'本机剪贴板写入尚未核验一致，已暂停自动同步；请核对系统粘贴权限后重试。'**
  String get coreClipboardWriteUnverified;

  /// No description provided for @coreClipboardPhoneLocked.
  ///
  /// In zh, this message translates to:
  /// **'设备已锁定，请在原手机上解锁后重新核对。'**
  String get coreClipboardPhoneLocked;

  /// No description provided for @coreClipboardPhoneDenied.
  ///
  /// In zh, this message translates to:
  /// **'设备系统暂不允许访问剪贴板，请在原手机上处理。'**
  String get coreClipboardPhoneDenied;

  /// No description provided for @coreClipboardNotText.
  ///
  /// In zh, this message translates to:
  /// **'设备当前是非文字剪贴板，未自动同步。'**
  String get coreClipboardNotText;

  /// No description provided for @coreClipboardLocalDenied.
  ///
  /// In zh, this message translates to:
  /// **'本机系统暂不允许访问剪贴板。'**
  String get coreClipboardLocalDenied;

  /// No description provided for @coreClipboardLocalUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取本机文字剪贴板，自动同步已暂停。'**
  String get coreClipboardLocalUnreadable;

  /// No description provided for @coreClipboardCheckTimeout.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板核对超时，请主动确认两端内容。'**
  String get coreClipboardCheckTimeout;

  /// No description provided for @coreClipboardSyncIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板同步未完成，请主动核对两端内容。'**
  String get coreClipboardSyncIncomplete;

  /// No description provided for @coreRecoverySnapshotBusy.
  ///
  /// In zh, this message translates to:
  /// **'应用状态持续变化，尚未取得完整快照，请重试。'**
  String get coreRecoverySnapshotBusy;

  /// No description provided for @coreRecoveryClosed.
  ///
  /// In zh, this message translates to:
  /// **'状态恢复所有者已关闭。'**
  String get coreRecoveryClosed;

  /// No description provided for @coreRecoveryVerifying.
  ///
  /// In zh, this message translates to:
  /// **'正在重新连上手机，连好后会自动继续。'**
  String get coreRecoveryVerifying;

  /// No description provided for @coreRecoveryEnded.
  ///
  /// In zh, this message translates to:
  /// **'状态恢复已结束。'**
  String get coreRecoveryEnded;

  /// No description provided for @coreRecoverySnapshotStale.
  ///
  /// In zh, this message translates to:
  /// **'状态快照版本已过期。'**
  String get coreRecoverySnapshotStale;

  /// No description provided for @coreRecoveryBusy.
  ///
  /// In zh, this message translates to:
  /// **'状态持续变化，尚未完成核验，请重试。'**
  String get coreRecoveryBusy;

  /// No description provided for @coreRecoverySnapshotNoVersion.
  ///
  /// In zh, this message translates to:
  /// **'状态快照缺少有效版本。'**
  String get coreRecoverySnapshotNoVersion;

  /// No description provided for @coreRecoverySnapshotMediaInvalid.
  ///
  /// In zh, this message translates to:
  /// **'状态快照包含无效或重复的媒体标识。'**
  String get coreRecoverySnapshotMediaInvalid;

  /// No description provided for @coreLifecycleConnectionViewClosed.
  ///
  /// In zh, this message translates to:
  /// **'连接界面已关闭。'**
  String get coreLifecycleConnectionViewClosed;

  /// No description provided for @coreQueryClosed.
  ///
  /// In zh, this message translates to:
  /// **'查询已关闭。'**
  String get coreQueryClosed;

  /// No description provided for @coreCacheSpaceUnknown.
  ///
  /// In zh, this message translates to:
  /// **'需要 {size}，当前无法核验本机可用空间，请检查存储后重试。'**
  String coreCacheSpaceUnknown(String size);

  /// No description provided for @coreCacheBudgetExceeded.
  ///
  /// In zh, this message translates to:
  /// **'需要 {size}，当前可用 {available}。{advice}受保护原件会继续保留。'**
  String coreCacheBudgetExceeded(String size, String available, String advice);

  /// No description provided for @coreCacheBudgetReclaimable.
  ///
  /// In zh, this message translates to:
  /// **'可清理 {size} 的可回收暂存，或减少选择后重试。'**
  String coreCacheBudgetReclaimable(String size);

  /// No description provided for @coreCacheBudgetNothingReclaimable.
  ///
  /// In zh, this message translates to:
  /// **'当前没有可清理项目；可减少选择、在原手机打开，或使用已有的其他传输方式。'**
  String get coreCacheBudgetNothingReclaimable;

  /// No description provided for @coreCacheSpaceChanged.
  ///
  /// In zh, this message translates to:
  /// **'需要 {size}，当前可用 {available}。暂存空间已变化，请减少选择或在手机上打开。'**
  String coreCacheSpaceChanged(String size, String available);

  /// No description provided for @coreContentReleaseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'媒体执行或缓存保护尚未确认释放：{error}'**
  String coreContentReleaseUnconfirmed(Object error);

  /// No description provided for @sysAppAdbBinaryMismatch.
  ///
  /// In zh, this message translates to:
  /// **'应用正在使用另一套 ADB 执行产物初始化。'**
  String get sysAppAdbBinaryMismatch;

  /// No description provided for @sysAppAlreadyInitialized.
  ///
  /// In zh, this message translates to:
  /// **'此引擎已有应用会话，请复用现有实例。'**
  String get sysAppAlreadyInitialized;

  /// No description provided for @sysAppConnectionPolicyMismatch.
  ///
  /// In zh, this message translates to:
  /// **'应用正在使用另一套连接策略，请重新启动应用。'**
  String get sysAppConnectionPolicyMismatch;

  /// No description provided for @sysAppDataReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取应用数据。请重试。'**
  String get sysAppDataReadFailed;

  /// No description provided for @sysAppRuntimeDirectoryMismatch.
  ///
  /// In zh, this message translates to:
  /// **'应用正在使用另一个私有目录，请重新启动应用。'**
  String get sysAppRuntimeDirectoryMismatch;

  /// No description provided for @sysBackgroundActionIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'系统后台操作未完成。'**
  String get sysBackgroundActionIncomplete;

  /// No description provided for @sysBackgroundAndroidReasonFailure.
  ///
  /// In zh, this message translates to:
  /// **'系统暂时不允许应用在后台保持连接。'**
  String get sysBackgroundAndroidReasonFailure;

  /// No description provided for @sysBackgroundAndroidReasonOff.
  ///
  /// In zh, this message translates to:
  /// **'后台保持已关闭。离开应用后，连接可能中断。'**
  String get sysBackgroundAndroidReasonOff;

  /// No description provided for @sysBackgroundAndroidReasonRequested.
  ///
  /// In zh, this message translates to:
  /// **'正在等待系统允许应用在后台保持连接。'**
  String get sysBackgroundAndroidReasonRequested;

  /// No description provided for @sysBackgroundAndroidReasonRunning.
  ///
  /// In zh, this message translates to:
  /// **'后台连接已开启。省电设置或网络变化可能中断连接。'**
  String get sysBackgroundAndroidReasonRunning;

  /// No description provided for @sysBackgroundAndroidReasonRunningBattery.
  ///
  /// In zh, this message translates to:
  /// **'后台连接已开启，但电池使用受限制，系统可能在后台结束它。'**
  String get sysBackgroundAndroidReasonRunningBattery;

  /// No description provided for @sysBackgroundAndroidReasonSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统结束了后台连接，回到 FScrcpy 时会重新开启。'**
  String get sysBackgroundAndroidReasonSystem;

  /// No description provided for @sysBackgroundAndroidReasonSystemBattery.
  ///
  /// In zh, this message translates to:
  /// **'系统已停止后台连接。回到 FScrcpy 后会重连。电池设置可能会再次限制后台运行。'**
  String get sysBackgroundAndroidReasonSystemBattery;

  /// No description provided for @sysBackgroundAndroidReasonUser.
  ///
  /// In zh, this message translates to:
  /// **'你在系统通知里停止了设备活动。'**
  String get sysBackgroundAndroidReasonUser;

  /// No description provided for @sysBackgroundAndroidTitleIdle.
  ///
  /// In zh, this message translates to:
  /// **'后台保持尚未启动'**
  String get sysBackgroundAndroidTitleIdle;

  /// No description provided for @sysBackgroundAndroidTitleRestricted.
  ///
  /// In zh, this message translates to:
  /// **'后台保持受系统限制'**
  String get sysBackgroundAndroidTitleRestricted;

  /// No description provided for @sysBackgroundAndroidTitleRunning.
  ///
  /// In zh, this message translates to:
  /// **'设备活动正在保持'**
  String get sysBackgroundAndroidTitleRunning;

  /// No description provided for @sysBackgroundAndroidTitleStarting.
  ///
  /// In zh, this message translates to:
  /// **'正在启动设备活动后台'**
  String get sysBackgroundAndroidTitleStarting;

  /// No description provided for @sysBackgroundAndroidTitleStopped.
  ///
  /// In zh, this message translates to:
  /// **'设备活动后台已停止'**
  String get sysBackgroundAndroidTitleStopped;

  /// No description provided for @sysBackgroundDefaultReason.
  ///
  /// In zh, this message translates to:
  /// **'尚未确认本机后台能力。请保持 App 在前台，并核对活动的实际状态。'**
  String get sysBackgroundDefaultReason;

  /// No description provided for @sysBackgroundDefaultTitle.
  ///
  /// In zh, this message translates to:
  /// **'系统后台条件'**
  String get sysBackgroundDefaultTitle;

  /// No description provided for @sysBackgroundDesktopTitle.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗口后继续运行'**
  String get sysBackgroundDesktopTitle;

  /// No description provided for @sysBackgroundIosReason.
  ///
  /// In zh, this message translates to:
  /// **'离开应用后，连接、传输和提醒可能暂停。请回到应用查看进度。'**
  String get sysBackgroundIosReason;

  /// No description provided for @sysBackgroundIosTitle.
  ///
  /// In zh, this message translates to:
  /// **'iOS 后台限制'**
  String get sysBackgroundIosTitle;

  /// No description provided for @sysBackgroundLinuxReason.
  ///
  /// In zh, this message translates to:
  /// **'关闭主窗口后，FScrcpy 留在系统托盘继续保持连接和传输。从托盘菜单选「退出 FScrcpy」才会结束。看不到托盘图标时，再次打开 FScrcpy 即可回到主窗口；系统缺少 AppIndicator 组件时，关闭主窗口会直接退出。'**
  String get sysBackgroundLinuxReason;

  /// No description provided for @sysBackgroundMacosReason.
  ///
  /// In zh, this message translates to:
  /// **'关闭主窗口后，FScrcpy 留在菜单栏继续保持连接和传输。从菜单栏选「退出 FScrcpy」或按 ⌘Q 才会结束。电脑睡眠时连接可能暂停。'**
  String get sysBackgroundMacosReason;

  /// No description provided for @sysBackgroundStatusInvalid.
  ///
  /// In zh, this message translates to:
  /// **'未能核验系统后台状态。'**
  String get sysBackgroundStatusInvalid;

  /// No description provided for @sysBackgroundStatusInvalidRetry.
  ///
  /// In zh, this message translates to:
  /// **'未能核验系统后台状态，请重新检查。'**
  String get sysBackgroundStatusInvalidRetry;

  /// No description provided for @sysBackgroundUnknownReason.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认后台能否保持连接。请让应用留在前台。'**
  String get sysBackgroundUnknownReason;

  /// No description provided for @sysBackgroundUnknownTitle.
  ///
  /// In zh, this message translates to:
  /// **'后台运行状态未知'**
  String get sysBackgroundUnknownTitle;

  /// No description provided for @sysBackgroundWindowsReason.
  ///
  /// In zh, this message translates to:
  /// **'关闭主窗口后，FScrcpy 留在任务栏通知区域继续保持连接和传输。从托盘图标菜单选「退出 FScrcpy」才会结束。电脑睡眠时连接可能暂停。'**
  String get sysBackgroundWindowsReason;

  /// No description provided for @sysContinueInMainWindow.
  ///
  /// In zh, this message translates to:
  /// **'请在主窗口的「远控窗口」中继续。'**
  String get sysContinueInMainWindow;

  /// No description provided for @sysControlActionRevoked.
  ///
  /// In zh, this message translates to:
  /// **'控制执行已撤销，远端动作结果需要核对。'**
  String get sysControlActionRevoked;

  /// No description provided for @sysControlAmbiguousWindow.
  ///
  /// In zh, this message translates to:
  /// **'请指定要操作的控制窗口。'**
  String get sysControlAmbiguousWindow;

  /// No description provided for @sysControlAppOpenCapacity.
  ///
  /// In zh, this message translates to:
  /// **'应用打开记录已满，请先核对并关闭待处理记录。'**
  String get sysControlAppOpenCapacity;

  /// No description provided for @sysControlAppOpenClosed.
  ///
  /// In zh, this message translates to:
  /// **'这次打开已关闭或需要核对，不接受迟到结果。'**
  String get sysControlAppOpenClosed;

  /// No description provided for @sysControlAppOpenHandled.
  ///
  /// In zh, this message translates to:
  /// **'这次打开意图已经处理。'**
  String get sysControlAppOpenHandled;

  /// No description provided for @sysControlAppOpenMayBeSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'不确定应用有没有打开。请看一眼手机，没打开就再点一次。'**
  String get sysControlAppOpenMayBeSubmitted;

  /// No description provided for @sysControlAppOpenNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到这次应用打开记录。'**
  String get sysControlAppOpenNotFound;

  /// No description provided for @sysControlAppOpenOwnerReplaced.
  ///
  /// In zh, this message translates to:
  /// **'应用打开记录已被后继接管。'**
  String get sysControlAppOpenOwnerReplaced;

  /// No description provided for @sysControlAppOpenPending.
  ///
  /// In zh, this message translates to:
  /// **'不确定应用有没有打开。请看一眼手机，没打开就再点一次。'**
  String get sysControlAppOpenPending;

  /// No description provided for @sysControlAppOpenRevoked.
  ///
  /// In zh, this message translates to:
  /// **'这次应用打开已撤销。'**
  String get sysControlAppOpenRevoked;

  /// No description provided for @sysControlAppOpenRevokedAlready.
  ///
  /// In zh, this message translates to:
  /// **'这次应用打开已经撤销。'**
  String get sysControlAppOpenRevokedAlready;

  /// No description provided for @sysControlAppOpenSaveUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'应用打开记录未能确认保存，请重新打开核验。'**
  String get sysControlAppOpenSaveUnconfirmed;

  /// No description provided for @sysControlAppOpenStorageInvalid.
  ///
  /// In zh, this message translates to:
  /// **'应用打开记录内容或版本无效，原文件已保留。'**
  String get sysControlAppOpenStorageInvalid;

  /// No description provided for @sysControlAppOpenStorageUnknown.
  ///
  /// In zh, this message translates to:
  /// **'应用打开记录提交结果未知，请重新打开核验，不要重放打开请求。'**
  String get sysControlAppOpenStorageUnknown;

  /// No description provided for @sysControlAppOpenUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'没有收到应用打开消息的写入确认。'**
  String get sysControlAppOpenUnconfirmed;

  /// No description provided for @sysControlAppOpenWriteUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'没有收到打开消息的实际写入确认。'**
  String get sysControlAppOpenWriteUnconfirmed;

  /// No description provided for @sysControlAppOpenWrongDevice.
  ///
  /// In zh, this message translates to:
  /// **'应用打开记录不属于所选设备。'**
  String get sysControlAppOpenWrongDevice;

  /// No description provided for @sysControlAppTaskChanged.
  ///
  /// In zh, this message translates to:
  /// **'原应用任务已变化，不会重新打开应用。'**
  String get sysControlAppTaskChanged;

  /// No description provided for @sysControlCaptureClosed.
  ///
  /// In zh, this message translates to:
  /// **'控制捕获能力已关闭。'**
  String get sysControlCaptureClosed;

  /// No description provided for @sysControlCaptureClosingUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'原捕获已撤销准入，关闭结果尚需核对，不能恢复为可用窗口。'**
  String get sysControlCaptureClosingUnconfirmed;

  /// No description provided for @sysControlCaptureRevoked.
  ///
  /// In zh, this message translates to:
  /// **'这次捕获操作已撤销，仍需核对远端结果。'**
  String get sysControlCaptureRevoked;

  /// No description provided for @sysControlCaptureSlotsFull.
  ///
  /// In zh, this message translates to:
  /// **'没有可用于捕获替换的资源名额。'**
  String get sysControlCaptureSlotsFull;

  /// No description provided for @sysControlClipboardConnectionStopped.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板所属连接已停止。'**
  String get sysControlClipboardConnectionStopped;

  /// No description provided for @sysControlClipboardMismatch.
  ///
  /// In zh, this message translates to:
  /// **'设备剪贴板读回内容不一致，请主动核对。'**
  String get sysControlClipboardMismatch;

  /// No description provided for @sysControlClipboardPaused.
  ///
  /// In zh, this message translates to:
  /// **'画面已失焦或自动剪贴板已暂停。'**
  String get sysControlClipboardPaused;

  /// No description provided for @sysControlClipboardScreenChanged.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板所属画面已停止或更换。'**
  String get sysControlClipboardScreenChanged;

  /// No description provided for @sysControlClipboardUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'设备尚未确认收到剪贴板写入。'**
  String get sysControlClipboardUnconfirmed;

  /// No description provided for @sysControlConnectionReplacedQuery.
  ///
  /// In zh, this message translates to:
  /// **'设备连接已更换，本次查询结果已失效。'**
  String get sysControlConnectionReplacedQuery;

  /// No description provided for @sysControlConnectionReplacedWindow.
  ///
  /// In zh, this message translates to:
  /// **'设备连接已更换，本次控制窗口不能继续操作。'**
  String get sysControlConnectionReplacedWindow;

  /// No description provided for @sysControlConnectionUiClosed.
  ///
  /// In zh, this message translates to:
  /// **'连接界面已关闭。'**
  String get sysControlConnectionUiClosed;

  /// No description provided for @sysControlDecoderUnverified.
  ///
  /// In zh, this message translates to:
  /// **'尚未核验本机解码能力。'**
  String get sysControlDecoderUnverified;

  /// No description provided for @sysControlDisplayBusy.
  ///
  /// In zh, this message translates to:
  /// **'显示调整或画质切换尚未结束。'**
  String get sysControlDisplayBusy;

  /// No description provided for @sysControlDisplayChangeIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'没有收到本次显示修改的完整确认：{detail}'**
  String sysControlDisplayChangeIncomplete(Object detail);

  /// No description provided for @sysControlDisplayChangeTimeout.
  ///
  /// In zh, this message translates to:
  /// **'显示修改确认超时，仍保留原租约供停止核验。'**
  String get sysControlDisplayChangeTimeout;

  /// No description provided for @sysControlDisplayCommandIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'显示命令尚无完整终态：{detail}'**
  String sysControlDisplayCommandIncomplete(Object detail);

  /// No description provided for @sysControlDisplayCommandNotReleased.
  ///
  /// In zh, this message translates to:
  /// **'断开连接的显示命令尚未释放：{error}'**
  String sysControlDisplayCommandNotReleased(Object error);

  /// No description provided for @sysControlDisplayDetachDrainOnly.
  ///
  /// In zh, this message translates to:
  /// **'已断开连接仅允许排空本机显示流。'**
  String get sysControlDisplayDetachDrainOnly;

  /// No description provided for @sysControlDisplayIdAmbiguous.
  ///
  /// In zh, this message translates to:
  /// **'捕获日志中的显示身份不唯一。'**
  String get sysControlDisplayIdAmbiguous;

  /// No description provided for @sysControlDisplayIdUnverified.
  ///
  /// In zh, this message translates to:
  /// **'未能从当前捕获日志核实独立显示。'**
  String get sysControlDisplayIdUnverified;

  /// No description provided for @sysControlDisplayLeaseCaptureOpen.
  ///
  /// In zh, this message translates to:
  /// **'捕获尚未实际关闭，不能释放显示租约。'**
  String get sysControlDisplayLeaseCaptureOpen;

  /// No description provided for @sysControlDisplayLeaseDrainOnly.
  ///
  /// In zh, this message translates to:
  /// **'显示租约仅允许排空本机资源。'**
  String get sysControlDisplayLeaseDrainOnly;

  /// No description provided for @sysControlDisplayLeaseNotStarted.
  ///
  /// In zh, this message translates to:
  /// **'显示租约未启动或已经撤销。'**
  String get sysControlDisplayLeaseNotStarted;

  /// No description provided for @sysControlDisplayLeaseReleasePending.
  ///
  /// In zh, this message translates to:
  /// **'显示已恢复，远端租约记录尚未确认释放。'**
  String get sysControlDisplayLeaseReleasePending;

  /// No description provided for @sysControlDisplayLeaseRevoked.
  ///
  /// In zh, this message translates to:
  /// **'显示租约已撤销新修改。'**
  String get sysControlDisplayLeaseRevoked;

  /// No description provided for @sysControlDisplayLeaseStartedOrRevoked.
  ///
  /// In zh, this message translates to:
  /// **'显示租约已经启动或撤销。'**
  String get sysControlDisplayLeaseStartedOrRevoked;

  /// No description provided for @sysControlDisplayMetricsUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法核实手机屏幕尺寸和密度，未更改独立窗口。'**
  String get sysControlDisplayMetricsUnavailable;

  /// No description provided for @sysControlDisplayMonitorMissing.
  ///
  /// In zh, this message translates to:
  /// **'显示监督流尚未交付。'**
  String get sysControlDisplayMonitorMissing;

  /// No description provided for @sysControlDisplayOverrideRestorePending.
  ///
  /// In zh, this message translates to:
  /// **'原物理覆盖恢复尚未确认。'**
  String get sysControlDisplayOverrideRestorePending;

  /// No description provided for @sysControlDisplayReceiptOwnerConflict.
  ///
  /// In zh, this message translates to:
  /// **'发现回执与已知 owner 冲突。'**
  String get sysControlDisplayReceiptOwnerConflict;

  /// No description provided for @sysControlDisplayReceiptOwnerInvalid.
  ///
  /// In zh, this message translates to:
  /// **'发现回执的 owner 格式错误。'**
  String get sysControlDisplayReceiptOwnerInvalid;

  /// No description provided for @sysControlDisplayReceiptOwnerReplace.
  ///
  /// In zh, this message translates to:
  /// **'发现回执试图替换原恢复责任。'**
  String get sysControlDisplayReceiptOwnerReplace;

  /// No description provided for @sysControlDisplayRestoreConnectionOpen.
  ///
  /// In zh, this message translates to:
  /// **'连接尚未确认关闭，不能延期远端显示恢复。'**
  String get sysControlDisplayRestoreConnectionOpen;

  /// No description provided for @sysControlDisplayRestoreUnsettled.
  ///
  /// In zh, this message translates to:
  /// **'物理显示恢复尚未结清：{error}'**
  String sysControlDisplayRestoreUnsettled(Object error);

  /// No description provided for @sysControlDisplaySizeRange.
  ///
  /// In zh, this message translates to:
  /// **'手机显示宽高必须在 320 到 4096 像素之间。'**
  String get sysControlDisplaySizeRange;

  /// No description provided for @sysControlDisplayUnverified.
  ///
  /// In zh, this message translates to:
  /// **'独立显示身份尚未核实。'**
  String get sysControlDisplayUnverified;

  /// No description provided for @sysControlEncoderUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'设备没有枚举到所选格式与编码器组合，现有窗口保持运行。'**
  String get sysControlEncoderUnavailable;

  /// No description provided for @sysControlInputConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'输入所属的设备连接已改变。'**
  String get sysControlInputConnectionChanged;

  /// No description provided for @sysControlInputQueueUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'旧输入队列尚未确认写出。'**
  String get sysControlInputQueueUnconfirmed;

  /// No description provided for @sysControlInputSizeMismatch.
  ///
  /// In zh, this message translates to:
  /// **'输入尺寸与当前精确捕获不一致。'**
  String get sysControlInputSizeMismatch;

  /// No description provided for @sysControlInvalidDeviceId.
  ///
  /// In zh, this message translates to:
  /// **'设备标识无效。'**
  String get sysControlInvalidDeviceId;

  /// No description provided for @sysControlInvalidEncoderName.
  ///
  /// In zh, this message translates to:
  /// **'视频编码器名称无效。'**
  String get sysControlInvalidEncoderName;

  /// No description provided for @sysControlInvalidPackage.
  ///
  /// In zh, this message translates to:
  /// **'应用包名无效。'**
  String get sysControlInvalidPackage;

  /// No description provided for @sysControlInvalidPressure.
  ///
  /// In zh, this message translates to:
  /// **'触控压力无效。'**
  String get sysControlInvalidPressure;

  /// No description provided for @sysControlInvalidQualityPreset.
  ///
  /// In zh, this message translates to:
  /// **'画质预设无效。'**
  String get sysControlInvalidQualityPreset;

  /// No description provided for @sysControlInvalidScroll.
  ///
  /// In zh, this message translates to:
  /// **'滚动距离无效。'**
  String get sysControlInvalidScroll;

  /// No description provided for @sysControlInvalidTarget.
  ///
  /// In zh, this message translates to:
  /// **'控制目标无效。'**
  String get sysControlInvalidTarget;

  /// No description provided for @sysControlKeepAwakeEnded.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒所需的窗口或连接已结束。'**
  String get sysControlKeepAwakeEnded;

  /// No description provided for @sysControlKeepAwakeEventsEnded.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒事件连接已结束。'**
  String get sysControlKeepAwakeEventsEnded;

  /// No description provided for @sysControlKeepAwakeOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒所有者已关闭。'**
  String get sysControlKeepAwakeOwnerClosed;

  /// No description provided for @sysControlKeepAwakePartial.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存，部分保持唤醒服务尚未应用。'**
  String get sysControlKeepAwakePartial;

  /// No description provided for @sysControlKeepAwakeRejected.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒控制通道未接纳。'**
  String get sysControlKeepAwakeRejected;

  /// No description provided for @sysControlKeepAwakeServiceEnded.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒控制服务已结束。'**
  String get sysControlKeepAwakeServiceEnded;

  /// No description provided for @sysControlKeepAwakeStopRetry.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒服务尚未确认停止，请重试。'**
  String get sysControlKeepAwakeStopRetry;

  /// No description provided for @sysControlKeepAwakeStopUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒服务尚未确认停止。'**
  String get sysControlKeepAwakeStopUnconfirmed;

  /// No description provided for @sysControlKeepAwakeTimeout.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒控制通道未及时就绪。'**
  String get sysControlKeepAwakeTimeout;

  /// No description provided for @sysControlMediaNotReady.
  ///
  /// In zh, this message translates to:
  /// **'捕获没有交付真实首关键帧与精确媒体源。'**
  String get sysControlMediaNotReady;

  /// No description provided for @sysControlMissingCaptureGeneration.
  ///
  /// In zh, this message translates to:
  /// **'缺少捕获代际。'**
  String get sysControlMissingCaptureGeneration;

  /// No description provided for @sysControlMissingCaptureIdentity.
  ///
  /// In zh, this message translates to:
  /// **'缺少精确的视频捕获身份。'**
  String get sysControlMissingCaptureIdentity;

  /// No description provided for @sysControlMissingPackageName.
  ///
  /// In zh, this message translates to:
  /// **'缺少有效的 packageName。'**
  String get sysControlMissingPackageName;

  /// No description provided for @sysControlMissingValidValue.
  ///
  /// In zh, this message translates to:
  /// **'缺少有效的 {key}。'**
  String sysControlMissingValidValue(Object key);

  /// No description provided for @sysControlNoConnection.
  ///
  /// In zh, this message translates to:
  /// **'这台设备当前没有可用连接。'**
  String get sysControlNoConnection;

  /// No description provided for @sysControlPhoneScreen.
  ///
  /// In zh, this message translates to:
  /// **'手机屏幕'**
  String get sysControlPhoneScreen;

  /// No description provided for @sysControlPhysicalDisplayHeld.
  ///
  /// In zh, this message translates to:
  /// **'此手机的物理显示仍由另一个窗口持有，请先确认原窗口停止。'**
  String get sysControlPhysicalDisplayHeld;

  /// No description provided for @sysControlPhysicalSizeRestorePending.
  ///
  /// In zh, this message translates to:
  /// **'物理尺寸恢复尚未确认，保留原租约供重试。'**
  String get sysControlPhysicalSizeRestorePending;

  /// No description provided for @sysControlPhysicalSizeUnverified.
  ///
  /// In zh, this message translates to:
  /// **'物理尺寸尚未确认，不能继续调整。'**
  String get sysControlPhysicalSizeUnverified;

  /// No description provided for @sysControlQualityBusy.
  ///
  /// In zh, this message translates to:
  /// **'请先等待上一代画面完成绑定。'**
  String get sysControlQualityBusy;

  /// No description provided for @sysControlQualityCleanupPending.
  ///
  /// In zh, this message translates to:
  /// **'上一次画质候选尚未确认释放，请先重试停止。'**
  String get sysControlQualityCleanupPending;

  /// No description provided for @sysControlQualityOutOfRange.
  ///
  /// In zh, this message translates to:
  /// **'画质参数超出有效范围。'**
  String get sysControlQualityOutOfRange;

  /// No description provided for @sysControlQualityOutputFailed.
  ///
  /// In zh, this message translates to:
  /// **'新画面的本机输出未能完成，请重试画质设置。'**
  String get sysControlQualityOutputFailed;

  /// No description provided for @sysControlQualityQueueTimeout.
  ///
  /// In zh, this message translates to:
  /// **'画质重建排队超时，现有窗口保持运行。'**
  String get sysControlQualityQueueTimeout;

  /// No description provided for @sysControlQualityRebuilding.
  ///
  /// In zh, this message translates to:
  /// **'画质正在重建，暂不接纳旧画面的输入。'**
  String get sysControlQualityRebuilding;

  /// No description provided for @sysControlQualitySwitchUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'画质切换收尾或任务恢复尚未确认，请先重试停止。'**
  String get sysControlQualitySwitchUnconfirmed;

  /// No description provided for @sysControlQualityTargetNotReady.
  ///
  /// In zh, this message translates to:
  /// **'画质重建的目标捕获尚未就绪。'**
  String get sysControlQualityTargetNotReady;

  /// No description provided for @sysControlQueryRevoked.
  ///
  /// In zh, this message translates to:
  /// **'本次能力查询已撤销。'**
  String get sysControlQueryRevoked;

  /// No description provided for @sysControlRatioAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动适应'**
  String get sysControlRatioAuto;

  /// No description provided for @sysControlRatioOriginal.
  ///
  /// In zh, this message translates to:
  /// **'原始比例'**
  String get sysControlRatioOriginal;

  /// No description provided for @sysControlReceiptMissingOrTimeout.
  ///
  /// In zh, this message translates to:
  /// **'回执缺失或等待超时'**
  String get sysControlReceiptMissingOrTimeout;

  /// No description provided for @sysControlRendererNotReady.
  ///
  /// In zh, this message translates to:
  /// **'画面尚未完成绑定。'**
  String get sysControlRendererNotReady;

  /// No description provided for @sysControlSameAppOnly.
  ///
  /// In zh, this message translates to:
  /// **'只能在原独立窗口中打开同一个应用。'**
  String get sysControlSameAppOnly;

  /// No description provided for @sysControlScreenRebuilt.
  ///
  /// In zh, this message translates to:
  /// **'画面已重建，已取消旧画面的请求。'**
  String get sysControlScreenRebuilt;

  /// No description provided for @sysControlShellFailed.
  ///
  /// In zh, this message translates to:
  /// **'系统报告设备命令执行失败。'**
  String get sysControlShellFailed;

  /// No description provided for @sysControlShellInvalidUtf8.
  ///
  /// In zh, this message translates to:
  /// **'设备命令返回了无效 UTF-8。'**
  String get sysControlShellInvalidUtf8;

  /// No description provided for @sysControlShellNoExitCode.
  ///
  /// In zh, this message translates to:
  /// **'设备没有提供退出码，无法确认命令成功。'**
  String get sysControlShellNoExitCode;

  /// No description provided for @sysControlStaleFrameReceipt.
  ///
  /// In zh, this message translates to:
  /// **'旧渲染器的帧回执已失效。'**
  String get sysControlStaleFrameReceipt;

  /// No description provided for @sysControlStaleRenderer.
  ///
  /// In zh, this message translates to:
  /// **'旧渲染器不能覆盖新绑定。'**
  String get sysControlStaleRenderer;

  /// No description provided for @sysControlStateVerifying.
  ///
  /// In zh, this message translates to:
  /// **'正在重新核验设备状态，完成后再操作。'**
  String get sysControlStateVerifying;

  /// No description provided for @sysControlSupervisorEnded.
  ///
  /// In zh, this message translates to:
  /// **'监督器已结束'**
  String get sysControlSupervisorEnded;

  /// No description provided for @sysControlTaskMoveFailed.
  ///
  /// In zh, this message translates to:
  /// **'系统未确认原应用任务迁移。'**
  String get sysControlTaskMoveFailed;

  /// No description provided for @sysControlTaskUnverified.
  ///
  /// In zh, this message translates to:
  /// **'无法唯一核实独立窗口的现有任务，未重新启动应用。'**
  String get sysControlTaskUnverified;

  /// No description provided for @sysControlTextInvalid.
  ///
  /// In zh, this message translates to:
  /// **'文本超过限制或包含无效字符。'**
  String get sysControlTextInvalid;

  /// No description provided for @sysControlUnicodePasteUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'这台设备不支持剪贴板粘贴 Unicode 文本。'**
  String get sysControlUnicodePasteUnsupported;

  /// No description provided for @sysControlValueOutOfRange.
  ///
  /// In zh, this message translates to:
  /// **'{key} 超出有效范围。'**
  String sysControlValueOutOfRange(Object key);

  /// No description provided for @sysControlVideoCaptureNotReady.
  ///
  /// In zh, this message translates to:
  /// **'窗口尚未交付精确视频捕获。'**
  String get sysControlVideoCaptureNotReady;

  /// No description provided for @sysControlVideoInputReplaced.
  ///
  /// In zh, this message translates to:
  /// **'视频输入已被替换。'**
  String get sysControlVideoInputReplaced;

  /// No description provided for @sysControlVideoSourceMissing.
  ///
  /// In zh, this message translates to:
  /// **'捕获没有交付精确视频源。'**
  String get sysControlVideoSourceMissing;

  /// No description provided for @sysControlVirtualDisplayInvalid.
  ///
  /// In zh, this message translates to:
  /// **'独立显示尺寸或编码器上限无效。'**
  String get sysControlVirtualDisplayInvalid;

  /// No description provided for @sysControlWindowAndroidUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'这台设备的 Android 版本不支持该窗口。'**
  String get sysControlWindowAndroidUnsupported;

  /// No description provided for @sysControlWindowIdInUse.
  ///
  /// In zh, this message translates to:
  /// **'窗口身份已用于另一次操作。'**
  String get sysControlWindowIdInUse;

  /// No description provided for @sysControlWindowLimit.
  ///
  /// In zh, this message translates to:
  /// **'控制窗口数量已达上限。'**
  String get sysControlWindowLimit;

  /// No description provided for @sysControlWindowNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到这个控制窗口。'**
  String get sysControlWindowNotFound;

  /// No description provided for @sysControlWindowOperationCanceled.
  ///
  /// In zh, this message translates to:
  /// **'这次窗口操作已取消或超时。'**
  String get sysControlWindowOperationCanceled;

  /// No description provided for @sysControlWindowOrRecordNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到这个控制窗口或待核对记录。'**
  String get sysControlWindowOrRecordNotFound;

  /// No description provided for @sysControlWindowOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'控制窗口所有者已关闭。'**
  String get sysControlWindowOwnerClosed;

  /// No description provided for @sysControlWindowStartCleanup.
  ///
  /// In zh, this message translates to:
  /// **'窗口启动失败，精确捕获尚未确认释放，请重试停止。'**
  String get sysControlWindowStartCleanup;

  /// No description provided for @sysControlWindowStopped.
  ///
  /// In zh, this message translates to:
  /// **'控制窗口已停止。'**
  String get sysControlWindowStopped;

  /// No description provided for @sysDeviceAddressChanged.
  ///
  /// In zh, this message translates to:
  /// **'目标设备网络地址已变化，请重新选择。'**
  String get sysDeviceAddressChanged;

  /// No description provided for @sysDeviceAddressInvalid.
  ///
  /// In zh, this message translates to:
  /// **'地址格式不对，请对照手机上显示的地址'**
  String get sysDeviceAddressInvalid;

  /// No description provided for @sysDeviceAddressNoScheme.
  ///
  /// In zh, this message translates to:
  /// **'地址和端口请分开填写，地址无需带 http://'**
  String get sysDeviceAddressNoScheme;

  /// No description provided for @sysDeviceAddressOctetRange.
  ///
  /// In zh, this message translates to:
  /// **'地址里的每组数字应在 0 到 255 之间'**
  String get sysDeviceAddressOctetRange;

  /// No description provided for @sysDeviceAddressRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入手机上显示的地址'**
  String get sysDeviceAddressRequired;

  /// No description provided for @sysDeviceAppClosed.
  ///
  /// In zh, this message translates to:
  /// **'应用已关闭。'**
  String get sysDeviceAppClosed;

  /// No description provided for @sysDeviceAppTargetRequired.
  ///
  /// In zh, this message translates to:
  /// **'请指定有效的应用包名与用户。'**
  String get sysDeviceAppTargetRequired;

  /// No description provided for @sysDeviceAppTaskUserMissing.
  ///
  /// In zh, this message translates to:
  /// **'应用任务缺少当前用户的有效身份。'**
  String get sysDeviceAppTaskUserMissing;

  /// No description provided for @sysDeviceAppsProbeNotConnected.
  ///
  /// In zh, this message translates to:
  /// **'设备尚未连接，无法探测应用能力。'**
  String get sysDeviceAppsProbeNotConnected;

  /// No description provided for @sysDeviceAppsReadHint.
  ///
  /// In zh, this message translates to:
  /// **'已读取设备包列表；独立应用窗口要求 Android 10+，具体启动仍按系统与应用条件判断。'**
  String get sysDeviceAppsReadHint;

  /// No description provided for @sysDeviceAppsReadStale.
  ///
  /// In zh, this message translates to:
  /// **'设备连接已改变，旧应用读取不再适用。'**
  String get sysDeviceAppsReadStale;

  /// No description provided for @sysDeviceAppsUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取手机上的应用。请解锁手机后重试。'**
  String get sysDeviceAppsUnreadable;

  /// No description provided for @sysDeviceAttemptIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'连接尝试标识无效。'**
  String get sysDeviceAttemptIdInvalid;

  /// No description provided for @sysDeviceAudioCheckHint.
  ///
  /// In zh, this message translates to:
  /// **'请打开手机画面，开启手机声音后检查能否播放。'**
  String get sysDeviceAudioCheckHint;

  /// No description provided for @sysDeviceAudioPlaying.
  ///
  /// In zh, this message translates to:
  /// **'该设备当前已有实际主控播放器；捕获仍受应用内容权限约束。'**
  String get sysDeviceAudioPlaying;

  /// No description provided for @sysDeviceAudioRequiresAndroid11.
  ///
  /// In zh, this message translates to:
  /// **'声音转发要求 Android 11或更新版本。'**
  String get sysDeviceAudioRequiresAndroid11;

  /// No description provided for @sysDeviceBackgroundHint.
  ///
  /// In zh, this message translates to:
  /// **'后台保持由主控系统权限、电量策略与当前活动决定。'**
  String get sysDeviceBackgroundHint;

  /// No description provided for @sysDeviceCallScreenUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'手机尚未确认接受打开系统通话界面的请求。'**
  String get sysDeviceCallScreenUnconfirmed;

  /// No description provided for @sysDeviceCallsAggregateOnly.
  ///
  /// In zh, this message translates to:
  /// **'当前只能同步系统聚合通话状态；具体通话的安全定位尚未完成，请在手机原电话应用接听或挂断。'**
  String get sysDeviceCallsAggregateOnly;

  /// No description provided for @sysDeviceCapabilityClosed.
  ///
  /// In zh, this message translates to:
  /// **'设备能力已关闭。'**
  String get sysDeviceCapabilityClosed;

  /// No description provided for @sysDeviceCheckStale.
  ///
  /// In zh, this message translates to:
  /// **'检查期间设备连接、地址或授权身份已改变，请重新检查。'**
  String get sysDeviceCheckStale;

  /// No description provided for @sysDeviceCommandDataAfterEnd.
  ///
  /// In zh, this message translates to:
  /// **'设备命令在终态后继续返回数据。'**
  String get sysDeviceCommandDataAfterEnd;

  /// No description provided for @sysDeviceCommandNoFinalState.
  ///
  /// In zh, this message translates to:
  /// **'设备命令没有返回完整终态。'**
  String get sysDeviceCommandNoFinalState;

  /// No description provided for @sysDeviceCommandOutputLimit.
  ///
  /// In zh, this message translates to:
  /// **'设备命令输出超过本次限额。'**
  String get sysDeviceCommandOutputLimit;

  /// No description provided for @sysDeviceCompanionDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'互联服务连接已失效。'**
  String get sysDeviceCompanionDisconnected;

  /// No description provided for @sysDeviceConnectFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先连接手机。'**
  String get sysDeviceConnectFirst;

  /// No description provided for @sysDeviceConnectFlowCleanupPending.
  ///
  /// In zh, this message translates to:
  /// **'连接流程的资源尚未确认释放：{error}'**
  String sysDeviceConnectFlowCleanupPending(Object error);

  /// No description provided for @sysDeviceConnectFlowExpired.
  ///
  /// In zh, this message translates to:
  /// **'本次连接流程已到期。'**
  String get sysDeviceConnectFlowExpired;

  /// No description provided for @sysDeviceConnectFlowStopped.
  ///
  /// In zh, this message translates to:
  /// **'本次连接流程已停止。'**
  String get sysDeviceConnectFlowStopped;

  /// No description provided for @sysDeviceConnectionArgsInvalid.
  ///
  /// In zh, this message translates to:
  /// **'连接参数无效。'**
  String get sysDeviceConnectionArgsInvalid;

  /// No description provided for @sysDeviceConnectionCoordinatorReleased.
  ///
  /// In zh, this message translates to:
  /// **'连接协调器已释放。'**
  String get sysDeviceConnectionCoordinatorReleased;

  /// No description provided for @sysDeviceConnectionExpired.
  ///
  /// In zh, this message translates to:
  /// **'本次连接已失效。'**
  String get sysDeviceConnectionExpired;

  /// No description provided for @sysDeviceConnectionIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备连接标识无效。'**
  String get sysDeviceConnectionIdInvalid;

  /// No description provided for @sysDeviceConnectionIdentityPending.
  ///
  /// In zh, this message translates to:
  /// **'当前连接的技术身份尚未取得。'**
  String get sysDeviceConnectionIdentityPending;

  /// No description provided for @sysDeviceConnectionOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'连接所有者已关闭。'**
  String get sysDeviceConnectionOwnerClosed;

  /// No description provided for @sysDeviceConnectionReplaced.
  ///
  /// In zh, this message translates to:
  /// **'实际设备连接已关闭或替换。'**
  String get sysDeviceConnectionReplaced;

  /// No description provided for @sysDeviceConnectionReplacedReread.
  ///
  /// In zh, this message translates to:
  /// **'连接已替换或关闭，请重新读取设备数据。'**
  String get sysDeviceConnectionReplacedReread;

  /// No description provided for @sysDeviceConnectionUiClosed.
  ///
  /// In zh, this message translates to:
  /// **'连接界面已关闭。'**
  String get sysDeviceConnectionUiClosed;

  /// No description provided for @sysDeviceConnectionUnverifiable.
  ///
  /// In zh, this message translates to:
  /// **'无法核验当前设备连接。'**
  String get sysDeviceConnectionUnverifiable;

  /// No description provided for @sysDeviceDataNotUtf8.
  ///
  /// In zh, this message translates to:
  /// **'设备数据不是有效的 UTF-8。'**
  String get sysDeviceDataNotUtf8;

  /// No description provided for @sysDeviceDataReadCancelled.
  ///
  /// In zh, this message translates to:
  /// **'本次设备数据读取已取消。'**
  String get sysDeviceDataReadCancelled;

  /// No description provided for @sysDeviceDefaultName.
  ///
  /// In zh, this message translates to:
  /// **'Android 设备'**
  String get sysDeviceDefaultName;

  /// No description provided for @sysDeviceDiscoveryCacheLimit.
  ///
  /// In zh, this message translates to:
  /// **'有效发现缓存超过端点上限。'**
  String get sysDeviceDiscoveryCacheLimit;

  /// No description provided for @sysDeviceDiscoveryCancelled.
  ///
  /// In zh, this message translates to:
  /// **'本次发现已取消。'**
  String get sysDeviceDiscoveryCancelled;

  /// No description provided for @sysDeviceDiscoveryChanged.
  ///
  /// In zh, this message translates to:
  /// **'发现端点已变化，请重新核验。'**
  String get sysDeviceDiscoveryChanged;

  /// No description provided for @sysDeviceDiscoveryCleanupPending.
  ///
  /// In zh, this message translates to:
  /// **'发现资源尚未确认释放：{error}'**
  String sysDeviceDiscoveryCleanupPending(Object error);

  /// No description provided for @sysDeviceDiscoveryEnded.
  ///
  /// In zh, this message translates to:
  /// **'本次发现已结束或被后继取代。'**
  String get sysDeviceDiscoveryEnded;

  /// No description provided for @sysDeviceDiscoveryEndpointLimit.
  ///
  /// In zh, this message translates to:
  /// **'发现端点超过本次查询上限。'**
  String get sysDeviceDiscoveryEndpointLimit;

  /// No description provided for @sysDeviceDiscoveryOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开多播发现：{error}'**
  String sysDeviceDiscoveryOpenFailed(Object error);

  /// No description provided for @sysDeviceDiscoveryOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'发现所有者已关闭。'**
  String get sysDeviceDiscoveryOwnerClosed;

  /// No description provided for @sysDeviceDiscoveryResponseLimit.
  ///
  /// In zh, this message translates to:
  /// **'发现响应超过本次查询上限。'**
  String get sysDeviceDiscoveryResponseLimit;

  /// No description provided for @sysDeviceDiscoveryServiceLimit.
  ///
  /// In zh, this message translates to:
  /// **'发现服务超过本次查询上限。'**
  String get sysDeviceDiscoveryServiceLimit;

  /// No description provided for @sysDeviceDiscoveryStartTimeout.
  ///
  /// In zh, this message translates to:
  /// **'多播发现启动超时。'**
  String get sysDeviceDiscoveryStartTimeout;

  /// No description provided for @sysDeviceDiscoverySuperseded.
  ///
  /// In zh, this message translates to:
  /// **'已被后继发现请求取代。'**
  String get sysDeviceDiscoverySuperseded;

  /// No description provided for @sysDeviceDiscoveryTargetLimit.
  ///
  /// In zh, this message translates to:
  /// **'服务目标数量超过上限。'**
  String get sysDeviceDiscoveryTargetLimit;

  /// No description provided for @sysDeviceEnableWirelessDebugging.
  ///
  /// In zh, this message translates to:
  /// **'请在被控设备开启无线调试并完成配对。'**
  String get sysDeviceEnableWirelessDebugging;

  /// No description provided for @sysDeviceExitReceiptInvalidBytes.
  ///
  /// In zh, this message translates to:
  /// **'设备退出回执包含无效字节。'**
  String get sysDeviceExitReceiptInvalidBytes;

  /// No description provided for @sysDeviceFileServiceVerified.
  ///
  /// In zh, this message translates to:
  /// **'已通过当前连接验证文件服务；受 Android 文件权限限制。'**
  String get sysDeviceFileServiceVerified;

  /// No description provided for @sysDeviceFilesUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取手机文件。请检查手机连接和文件访问权限。'**
  String get sysDeviceFilesUnreadable;

  /// No description provided for @sysDeviceForegroundUnknown.
  ///
  /// In zh, this message translates to:
  /// **'无法确定当前手机画面中的应用。'**
  String get sysDeviceForegroundUnknown;

  /// No description provided for @sysDeviceIconInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备图标编码无效。'**
  String get sysDeviceIconInvalid;

  /// No description provided for @sysDeviceIconMismatch.
  ///
  /// In zh, this message translates to:
  /// **'设备图标不属于已核验的应用与用户。'**
  String get sysDeviceIconMismatch;

  /// No description provided for @sysDeviceIdFactoryInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备标识工厂返回了无效或重复标识。'**
  String get sysDeviceIdFactoryInvalid;

  /// No description provided for @sysDeviceIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备标识无效。'**
  String get sysDeviceIdInvalid;

  /// No description provided for @sysDeviceIdMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少设备标识。'**
  String get sysDeviceIdMissing;

  /// No description provided for @sysDeviceIdentityFingerprintInvalid.
  ///
  /// In zh, this message translates to:
  /// **'授权身份指纹无效。'**
  String get sysDeviceIdentityFingerprintInvalid;

  /// No description provided for @sysDeviceIdentityMetadataCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'设备身份元数据损坏。'**
  String get sysDeviceIdentityMetadataCorrupt;

  /// No description provided for @sysDeviceImportEnded.
  ///
  /// In zh, this message translates to:
  /// **'本次设备导入已结束。'**
  String get sysDeviceImportEnded;

  /// No description provided for @sysDeviceImportHistoryFull.
  ///
  /// In zh, this message translates to:
  /// **'导入记录已达到本机容量，无法安全追加新文件。'**
  String get sysDeviceImportHistoryFull;

  /// No description provided for @sysDeviceImportLedgerInvalid.
  ///
  /// In zh, this message translates to:
  /// **'导入账本无效，原文件已保留。'**
  String get sysDeviceImportLedgerInvalid;

  /// No description provided for @sysDeviceImportLedgerMissing.
  ///
  /// In zh, this message translates to:
  /// **'导入账本缺失，原文件已保留。'**
  String get sysDeviceImportLedgerMissing;

  /// No description provided for @sysDeviceListCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'设备列表损坏，原文件已保留。'**
  String get sysDeviceListCorrupt;

  /// No description provided for @sysDeviceListReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取设备列表。请刷新后重试。'**
  String get sysDeviceListReadFailed;

  /// No description provided for @sysDeviceLiveStatePaused.
  ///
  /// In zh, this message translates to:
  /// **'实时状态待核验，动作已暂停。'**
  String get sysDeviceLiveStatePaused;

  /// No description provided for @sysDeviceLiveStatusUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前没有可核验的实时状态，请在对应功能页检查。'**
  String get sysDeviceLiveStatusUnavailable;

  /// No description provided for @sysDeviceLiveStatusVerified.
  ///
  /// In zh, this message translates to:
  /// **'当前连接已核验此功能的实时状态。'**
  String get sysDeviceLiveStatusVerified;

  /// No description provided for @sysDeviceLocalRecordGone.
  ///
  /// In zh, this message translates to:
  /// **'这台设备的本机记录已不存在。'**
  String get sysDeviceLocalRecordGone;

  /// No description provided for @sysDeviceMdnsUnavailableHint.
  ///
  /// In zh, this message translates to:
  /// **'mDNS 不可用时仍可手动填写可达的连接地址。'**
  String get sysDeviceMdnsUnavailableHint;

  /// No description provided for @sysDeviceMirrorRequiresLollipop.
  ///
  /// In zh, this message translates to:
  /// **'整机远控需要 Android 5.0 或更新版本。'**
  String get sysDeviceMirrorRequiresLollipop;

  /// No description provided for @sysDeviceNetworkPermissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'主控网络权限未允许，请先检查系统权限；手填地址不能绕过权限。'**
  String get sysDeviceNetworkPermissionDenied;

  /// No description provided for @sysDeviceNetworkStatesIndependent.
  ///
  /// In zh, this message translates to:
  /// **'网络可达、已配对与设备连接是独立状态。'**
  String get sysDeviceNetworkStatesIndependent;

  /// No description provided for @sysDeviceNoConnection.
  ///
  /// In zh, this message translates to:
  /// **'这台设备当前没有可用连接。'**
  String get sysDeviceNoConnection;

  /// No description provided for @sysDeviceNotConnectedOrVersionUnknown.
  ///
  /// In zh, this message translates to:
  /// **'设备未连接或 Android 版本尚未读取。'**
  String get sysDeviceNotConnectedOrVersionUnknown;

  /// No description provided for @sysDeviceNotificationsPartial.
  ///
  /// In zh, this message translates to:
  /// **'部分通知未同步，请进入手机查看。'**
  String get sysDeviceNotificationsPartial;

  /// No description provided for @sysDeviceObservationConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'连接已变化，实时内容等待重新核验。'**
  String get sysDeviceObservationConnectionChanged;

  /// No description provided for @sysDeviceObservationConnectionStopped.
  ///
  /// In zh, this message translates to:
  /// **'连接已停止，实时观察内容已失效。'**
  String get sysDeviceObservationConnectionStopped;

  /// No description provided for @sysDeviceObservationFieldInvalid.
  ///
  /// In zh, this message translates to:
  /// **'观察分区字段类型无效。'**
  String get sysDeviceObservationFieldInvalid;

  /// No description provided for @sysDeviceObservationIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'实时观察未完成。'**
  String get sysDeviceObservationIncomplete;

  /// No description provided for @sysDeviceObservationIntentReplaced.
  ///
  /// In zh, this message translates to:
  /// **'此观察意图已被替换。'**
  String get sysDeviceObservationIntentReplaced;

  /// No description provided for @sysDeviceObservationNotStarted.
  ///
  /// In zh, this message translates to:
  /// **'尚未建立当前连接的实时观察。'**
  String get sysDeviceObservationNotStarted;

  /// No description provided for @sysDeviceObservationOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'观察所有者已关闭。'**
  String get sysDeviceObservationOwnerClosed;

  /// No description provided for @sysDeviceObservationReceiptStale.
  ///
  /// In zh, this message translates to:
  /// **'观察回执所属连接或意图已变化。'**
  String get sysDeviceObservationReceiptStale;

  /// No description provided for @sysDeviceObservationRechecking.
  ///
  /// In zh, this message translates to:
  /// **'正在重新核验实时观察。'**
  String get sysDeviceObservationRechecking;

  /// No description provided for @sysDeviceObservationRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先核验此设备的实时观察。'**
  String get sysDeviceObservationRequired;

  /// No description provided for @sysDeviceObservationSectionInvalid.
  ///
  /// In zh, this message translates to:
  /// **'观察分区不是有效的实时快照。'**
  String get sysDeviceObservationSectionInvalid;

  /// No description provided for @sysDeviceObservationSnapshotNoSections.
  ///
  /// In zh, this message translates to:
  /// **'观察快照缺少分区。'**
  String get sysDeviceObservationSnapshotNoSections;

  /// No description provided for @sysDeviceObservationStale.
  ///
  /// In zh, this message translates to:
  /// **'实时观察连接已失效，等待重新核验。'**
  String get sysDeviceObservationStale;

  /// No description provided for @sysDeviceObservationStarting.
  ///
  /// In zh, this message translates to:
  /// **'正在建立实时观察。'**
  String get sysDeviceObservationStarting;

  /// No description provided for @sysDeviceObservationStopUnknown.
  ///
  /// In zh, this message translates to:
  /// **'尚未确认观察监听已停止。'**
  String get sysDeviceObservationStopUnknown;

  /// No description provided for @sysDeviceObservationStopped.
  ///
  /// In zh, this message translates to:
  /// **'已主动停止通知与来电观察。'**
  String get sysDeviceObservationStopped;

  /// No description provided for @sysDeviceObservationSwitchUnknown.
  ///
  /// In zh, this message translates to:
  /// **'尚未确认远端观察监听完成切换。'**
  String get sysDeviceObservationSwitchUnknown;

  /// No description provided for @sysDeviceObservationTargetStale.
  ///
  /// In zh, this message translates to:
  /// **'观察对象已失效，未交付旧回执。'**
  String get sysDeviceObservationTargetStale;

  /// No description provided for @sysDeviceOldConnectionNotReleased.
  ///
  /// In zh, this message translates to:
  /// **'旧连接尚未确认释放，请先重试断开。'**
  String get sysDeviceOldConnectionNotReleased;

  /// No description provided for @sysDeviceOpenScreenToCheck.
  ///
  /// In zh, this message translates to:
  /// **'打开手机屏幕后可检查画面和操作是否可用。'**
  String get sysDeviceOpenScreenToCheck;

  /// No description provided for @sysDeviceOperationCancelled.
  ///
  /// In zh, this message translates to:
  /// **'本次设备操作已取消。'**
  String get sysDeviceOperationCancelled;

  /// No description provided for @sysDeviceOrConnectionIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备或连接标识无效。'**
  String get sysDeviceOrConnectionIdInvalid;

  /// No description provided for @sysDevicePairedHint.
  ///
  /// In zh, this message translates to:
  /// **'已配对；当前连接状态单独判断。'**
  String get sysDevicePairedHint;

  /// No description provided for @sysDevicePairingCodeSixDigits.
  ///
  /// In zh, this message translates to:
  /// **'请输入六位配对码。'**
  String get sysDevicePairingCodeSixDigits;

  /// No description provided for @sysDevicePairingPortDiffers.
  ///
  /// In zh, this message translates to:
  /// **'配对端口与连接端口不同。'**
  String get sysDevicePairingPortDiffers;

  /// No description provided for @sysDevicePairingServiceInvalid.
  ///
  /// In zh, this message translates to:
  /// **'配对服务名无效。'**
  String get sysDevicePairingServiceInvalid;

  /// No description provided for @sysDevicePhoneAppUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'手机尚未确认接受打开电话应用的请求。'**
  String get sysDevicePhoneAppUnconfirmed;

  /// No description provided for @sysDevicePhoneEntryClosed.
  ///
  /// In zh, this message translates to:
  /// **'电话入口所属能力已关闭。'**
  String get sysDevicePhoneEntryClosed;

  /// No description provided for @sysDevicePortMustBeInRange.
  ///
  /// In zh, this message translates to:
  /// **'端口必须为 1 到 65535。'**
  String get sysDevicePortMustBeInRange;

  /// No description provided for @sysDevicePortRange.
  ///
  /// In zh, this message translates to:
  /// **'端口范围 1–65535'**
  String get sysDevicePortRange;

  /// No description provided for @sysDevicePortRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入端口号'**
  String get sysDevicePortRequired;

  /// No description provided for @sysDevicePropsIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'设备属性回执不完整或边界无效。'**
  String get sysDevicePropsIncomplete;

  /// No description provided for @sysDevicePropsInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备属性包含无效或过长内容。'**
  String get sysDevicePropsInvalid;

  /// No description provided for @sysDeviceQueryInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'设备查询在完成前中断。'**
  String get sysDeviceQueryInterrupted;

  /// No description provided for @sysDeviceQueryUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'目标设备未能提供此项数据。'**
  String get sysDeviceQueryUnavailable;

  /// No description provided for @sysDeviceRecordCountExceeded.
  ///
  /// In zh, this message translates to:
  /// **'设备记录数量超过容量。'**
  String get sysDeviceRecordCountExceeded;

  /// No description provided for @sysDeviceRecordDeleted.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已删除。'**
  String get sysDeviceRecordDeleted;

  /// No description provided for @sysDeviceRecordGone.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已不存在。'**
  String get sysDeviceRecordGone;

  /// No description provided for @sysDeviceRecordIdInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录标识无效。'**
  String get sysDeviceRecordIdInvalid;

  /// No description provided for @sysDeviceRecordIdsInconsistent.
  ///
  /// In zh, this message translates to:
  /// **'设备标识重复或身份绑定指向未知记录。'**
  String get sysDeviceRecordIdsInconsistent;

  /// No description provided for @sysDeviceRecordsCapacityExceeded.
  ///
  /// In zh, this message translates to:
  /// **'新增记录后会超过设备容量，请先整理本机记录。'**
  String get sysDeviceRecordsCapacityExceeded;

  /// No description provided for @sysDeviceRecordsCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'设备记录损坏，原文件已保留。'**
  String get sysDeviceRecordsCorrupt;

  /// No description provided for @sysDeviceRecordsFileMissing.
  ///
  /// In zh, this message translates to:
  /// **'设备记录文件已消失，请核对本机存储。'**
  String get sysDeviceRecordsFileMissing;

  /// No description provided for @sysDeviceRecordsTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'设备记录超过容量。'**
  String get sysDeviceRecordsTooLarge;

  /// No description provided for @sysDeviceRecordsVersionInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录版本无效，原文件已保留。'**
  String get sysDeviceRecordsVersionInvalid;

  /// No description provided for @sysDeviceRecordsVersionNewer.
  ///
  /// In zh, this message translates to:
  /// **'设备记录版本较新，请更新应用。'**
  String get sysDeviceRecordsVersionNewer;

  /// No description provided for @sysDeviceRunningAppsUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前设备未提供有效的后台应用列表。'**
  String get sysDeviceRunningAppsUnavailable;

  /// No description provided for @sysDeviceSerialMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少原设备实际序列号，不能转换连接。'**
  String get sysDeviceSerialMissing;

  /// No description provided for @sysDeviceShellUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'手机已连接，但无法执行调试命令。请解锁手机后重新检查。'**
  String get sysDeviceShellUnavailable;

  /// No description provided for @sysDeviceShellVerified.
  ///
  /// In zh, this message translates to:
  /// **'已通过当前设备授权连接验证 shell。'**
  String get sysDeviceShellVerified;

  /// No description provided for @sysDeviceSnapshotGenerationStale.
  ///
  /// In zh, this message translates to:
  /// **'实时快照代次已失效。'**
  String get sysDeviceSnapshotGenerationStale;

  /// No description provided for @sysDeviceSpecifyDevice.
  ///
  /// In zh, this message translates to:
  /// **'请指定设备。'**
  String get sysDeviceSpecifyDevice;

  /// No description provided for @sysDeviceSpecifyNotification.
  ///
  /// In zh, this message translates to:
  /// **'请指定当前通知。'**
  String get sysDeviceSpecifyNotification;

  /// No description provided for @sysDeviceStateVerifying.
  ///
  /// In zh, this message translates to:
  /// **'正在重新连上手机，连好后会自动继续。'**
  String get sysDeviceStateVerifying;

  /// No description provided for @sysDeviceStatusUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取状态。请打开对应页面检查。'**
  String get sysDeviceStatusUnreadable;

  /// No description provided for @sysDeviceStatusUpdateFailed.
  ///
  /// In zh, this message translates to:
  /// **'设备状态暂时无法更新。请刷新列表。'**
  String get sysDeviceStatusUpdateFailed;

  /// No description provided for @sysDeviceTargetChangedRefetch.
  ///
  /// In zh, this message translates to:
  /// **'目标设备连接已变化，请重新获取地址。'**
  String get sysDeviceTargetChangedRefetch;

  /// No description provided for @sysDeviceTargetConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'目标连接已变化。'**
  String get sysDeviceTargetConnectionChanged;

  /// No description provided for @sysDeviceTcpListenTimeout.
  ///
  /// In zh, this message translates to:
  /// **'IP 监听已开启，但目标尚未连接，请核对地址和端口。'**
  String get sysDeviceTcpListenTimeout;

  /// No description provided for @sysDeviceTcpTimeout.
  ///
  /// In zh, this message translates to:
  /// **'TCP 连接超时。'**
  String get sysDeviceTcpTimeout;

  /// No description provided for @sysDeviceTextChannelHint.
  ///
  /// In zh, this message translates to:
  /// **'scrcpy 文本通道按获焦画面、实际读回与本机前台权限判断。'**
  String get sysDeviceTextChannelHint;

  /// No description provided for @sysDeviceTextChannelRequiresLollipop.
  ///
  /// In zh, this message translates to:
  /// **'互联文本通道需要 Android 5.0 或更新版本。'**
  String get sysDeviceTextChannelRequiresLollipop;

  /// No description provided for @sysDeviceTransferOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'设备迁移所有者已关闭。'**
  String get sysDeviceTransferOwnerClosed;

  /// No description provided for @sysDeviceUpdateCantChangeId.
  ///
  /// In zh, this message translates to:
  /// **'更新不能改变设备标识。'**
  String get sysDeviceUpdateCantChangeId;

  /// No description provided for @sysDeviceUsbDescriptorUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前主控不支持 Android USB 授权描述符。'**
  String get sysDeviceUsbDescriptorUnsupported;

  /// No description provided for @sysDeviceUsbEnumUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前平台没有 USB 传输枚举能力。'**
  String get sysDeviceUsbEnumUnsupported;

  /// No description provided for @sysDeviceUsbIdentityReadOnly.
  ///
  /// In zh, this message translates to:
  /// **'此 USB 设备已有记录，请在原记录中管理其授权身份。'**
  String get sysDeviceUsbIdentityReadOnly;

  /// No description provided for @sysDeviceUsbSelectionRequired.
  ///
  /// In zh, this message translates to:
  /// **'多条记录匹配 USB 序列号，请明确选择原设备。'**
  String get sysDeviceUsbSelectionRequired;

  /// No description provided for @sysDeviceUsbSerialInvalid.
  ///
  /// In zh, this message translates to:
  /// **'USB 候选序列号无效。'**
  String get sysDeviceUsbSerialInvalid;

  /// No description provided for @sysDeviceUsbTcpHint.
  ///
  /// In zh, this message translates to:
  /// **'设备 Android 版本低于 11，可使用授权 USB 开启 IP 连接。'**
  String get sysDeviceUsbTcpHint;

  /// No description provided for @sysDeviceVideoSessionActive.
  ///
  /// In zh, this message translates to:
  /// **'当前设备已有实际视频控制会话。'**
  String get sysDeviceVideoSessionActive;

  /// No description provided for @sysDeviceWakeCancelled.
  ///
  /// In zh, this message translates to:
  /// **'本次唤醒已取消。'**
  String get sysDeviceWakeCancelled;

  /// No description provided for @sysDeviceWakeCancelledNoReplay.
  ///
  /// In zh, this message translates to:
  /// **'本次唤醒已取消，不能自动重放。'**
  String get sysDeviceWakeCancelledNoReplay;

  /// No description provided for @sysDeviceWakeCleanupPending.
  ///
  /// In zh, this message translates to:
  /// **'上次唤醒资源尚未确认释放，请先重试断开，不能重复发送。'**
  String get sysDeviceWakeCleanupPending;

  /// No description provided for @sysDeviceWakeConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'唤醒请求所属连接已变化，请核对当前画面。'**
  String get sysDeviceWakeConnectionChanged;

  /// No description provided for @sysDeviceWakeExitIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'唤醒退出回执不完整。'**
  String get sysDeviceWakeExitIncomplete;

  /// No description provided for @sysDeviceWakeLegacyNoEof.
  ///
  /// In zh, this message translates to:
  /// **'旧式唤醒通道没有返回完整 EOF，不能确认命令完成。'**
  String get sysDeviceWakeLegacyNoEof;

  /// No description provided for @sysDeviceWakeLegacyNoExit.
  ///
  /// In zh, this message translates to:
  /// **'旧式唤醒缺少本次完整退出回执，不能自动重放。'**
  String get sysDeviceWakeLegacyNoExit;

  /// No description provided for @sysDeviceWakeNoExitCode.
  ///
  /// In zh, this message translates to:
  /// **'设备未提供退出码，不能确认唤醒命令完成。'**
  String get sysDeviceWakeNoExitCode;

  /// No description provided for @sysDeviceWakeNoExitReceipt.
  ///
  /// In zh, this message translates to:
  /// **'唤醒命令缺少退出回执。'**
  String get sysDeviceWakeNoExitReceipt;

  /// No description provided for @sysDeviceWakeNoFinalState.
  ///
  /// In zh, this message translates to:
  /// **'唤醒命令未返回明确终态，不能自动重放。'**
  String get sysDeviceWakeNoFinalState;

  /// No description provided for @sysDeviceWakeOutputLimit.
  ///
  /// In zh, this message translates to:
  /// **'唤醒命令输出超过限额，结果尚未确认。'**
  String get sysDeviceWakeOutputLimit;

  /// No description provided for @sysDeviceWakeReceiptInvalid.
  ///
  /// In zh, this message translates to:
  /// **'唤醒命令返回了无效回执。'**
  String get sysDeviceWakeReceiptInvalid;

  /// No description provided for @sysDeviceWakeRejected.
  ///
  /// In zh, this message translates to:
  /// **'设备拒绝执行唤醒命令。'**
  String get sysDeviceWakeRejected;

  /// No description provided for @sysDeviceWakeResourcesPending.
  ///
  /// In zh, this message translates to:
  /// **'唤醒操作资源尚未确认释放，请重试清理。'**
  String get sysDeviceWakeResourcesPending;

  /// No description provided for @sysDeviceWakeStopped.
  ///
  /// In zh, this message translates to:
  /// **'设备唤醒已停止。'**
  String get sysDeviceWakeStopped;

  /// No description provided for @sysDeviceWirelessPairingUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认手机是否支持无线配对。请在手机设置中查看。'**
  String get sysDeviceWirelessPairingUnknown;

  /// No description provided for @sysDeviceWirelessSetupFailed.
  ///
  /// In zh, this message translates to:
  /// **'设备未确认在指定端口开启 IP 连接。'**
  String get sysDeviceWirelessSetupFailed;

  /// No description provided for @sysErrorActivityStartRejected.
  ///
  /// In zh, this message translates to:
  /// **'手机没有打开这个界面。请解锁手机后再试，或在手机画面里直接打开。'**
  String get sysErrorActivityStartRejected;

  /// No description provided for @sysErrorAdbServerUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'电脑上的 ADB 服务没有启动成功。FScrcpy 会在下次连接时自动重试；如果一直失败，请检查安全软件是否拦截了 adb，或重启电脑后再试。'**
  String get sysErrorAdbServerUnavailable;

  /// No description provided for @sysErrorAtomicSaveUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这个位置存不进文件。请换一个文件夹再试。'**
  String get sysErrorAtomicSaveUnavailable;

  /// No description provided for @sysErrorAudioFocusDenied.
  ///
  /// In zh, this message translates to:
  /// **'声音目前无法播放。请先暂停本机正在播放的媒体。'**
  String get sysErrorAudioFocusDenied;

  /// No description provided for @sysErrorAuthorizationRequired.
  ///
  /// In zh, this message translates to:
  /// **'请解锁手机并允许 USB 或无线调试，然后重试。'**
  String get sysErrorAuthorizationRequired;

  /// No description provided for @sysErrorCacheFull.
  ///
  /// In zh, this message translates to:
  /// **'临时文件空间不足。请前往设置清理媒体暂存后再试。'**
  String get sysErrorCacheFull;

  /// No description provided for @sysErrorCacheUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'临时文件已不可用。请从手机重新取回。'**
  String get sysErrorCacheUnavailable;

  /// No description provided for @sysErrorCleanupUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'上一次操作还没有完全结束。请先检查当前状态。'**
  String get sysErrorCleanupUnconfirmed;

  /// No description provided for @sysErrorClipboardLocked.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取剪贴板。解锁设备后再试。'**
  String get sysErrorClipboardLocked;

  /// No description provided for @sysErrorClipboardNotText.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板里没有可发送的文字。'**
  String get sysErrorClipboardNotText;

  /// No description provided for @sysErrorConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'手机连接已变化。请确认当前连接的手机后再试。'**
  String get sysErrorConnectionChanged;

  /// No description provided for @sysErrorDesktopAdbMissing.
  ///
  /// In zh, this message translates to:
  /// **'FScrcpy 内置的 ADB 文件缺失。请重新安装 FScrcpy，或重新解压完整的便携包。'**
  String get sysErrorDesktopAdbMissing;

  /// No description provided for @sysErrorDevicePermissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'手机系统拒绝了这项操作。请解锁手机后再试，或在手机画面里直接操作。'**
  String get sysErrorDevicePermissionDenied;

  /// No description provided for @sysErrorExpired.
  ///
  /// In zh, this message translates to:
  /// **'这次请求已过期。请重新开始。'**
  String get sysErrorExpired;

  /// No description provided for @sysErrorHostPermissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'本机系统没有允许 FScrcpy 这样做。请在系统弹窗或系统设置里允许后再试。'**
  String get sysErrorHostPermissionDenied;

  /// No description provided for @sysErrorIdentityResultInvalid.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认密钥是否已更新。请重新打开此页检查。'**
  String get sysErrorIdentityResultInvalid;

  /// No description provided for @sysErrorInvalidFilename.
  ///
  /// In zh, this message translates to:
  /// **'无法识别这个文件名。请在手机上重命名后刷新。'**
  String get sysErrorInvalidFilename;

  /// No description provided for @sysErrorInvalidPairingCode.
  ///
  /// In zh, this message translates to:
  /// **'请输入手机上显示的 6 位配对码。'**
  String get sysErrorInvalidPairingCode;

  /// No description provided for @sysErrorInvalidPort.
  ///
  /// In zh, this message translates to:
  /// **'请输入 1 到 65535 之间的端口号。'**
  String get sysErrorInvalidPort;

  /// No description provided for @sysErrorMetadataFileTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'设备记录文件太大。请选择不超过 1 MB 的文件。'**
  String get sysErrorMetadataFileTooLarge;

  /// No description provided for @sysErrorMissingDirectory.
  ///
  /// In zh, this message translates to:
  /// **'无法确认接收文件的文件夹。请重新选择。'**
  String get sysErrorMissingDirectory;

  /// No description provided for @sysErrorNameConflict.
  ///
  /// In zh, this message translates to:
  /// **'这里已有同名文件或文件夹。请换个名称或位置。'**
  String get sysErrorNameConflict;

  /// No description provided for @sysErrorNotAFile.
  ///
  /// In zh, this message translates to:
  /// **'这个位置不是文件。请选择一个文件。'**
  String get sysErrorNotAFile;

  /// No description provided for @sysErrorNotAFolder.
  ///
  /// In zh, this message translates to:
  /// **'这个位置不是文件夹。请选择其他位置。'**
  String get sysErrorNotAFolder;

  /// No description provided for @sysErrorNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到所选内容。请刷新列表后重新选择。'**
  String get sysErrorNotFound;

  /// No description provided for @sysErrorPermissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'没有权限访问这个位置。请换一个位置后再试。'**
  String get sysErrorPermissionDenied;

  /// No description provided for @sysErrorPhoneAppUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'手机上没有可以打开的电话应用。请在手机画面里处理。'**
  String get sysErrorPhoneAppUnavailable;

  /// No description provided for @sysErrorPhoneDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'手机连接已断开。重新连接后再试。'**
  String get sysErrorPhoneDisconnected;

  /// No description provided for @sysErrorResultUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认操作是否完成。请先检查结果，再决定是否重试。'**
  String get sysErrorResultUnknown;

  /// No description provided for @sysErrorSelectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'所选内容已变化。请刷新列表后重新选择。'**
  String get sysErrorSelectionChanged;

  /// No description provided for @sysErrorSelfDevice.
  ///
  /// In zh, this message translates to:
  /// **'这台手机就是正在运行 FScrcpy 的手机，不能连接自己。请连接另一部手机。'**
  String get sysErrorSelfDevice;

  /// No description provided for @sysErrorShareEmptySelection.
  ///
  /// In zh, this message translates to:
  /// **'请选择要发送的文件或文字。'**
  String get sysErrorShareEmptySelection;

  /// No description provided for @sysErrorShareEnded.
  ///
  /// In zh, this message translates to:
  /// **'这次分享已结束。请回原应用重新分享。'**
  String get sysErrorShareEnded;

  /// No description provided for @sysErrorShareImporting.
  ///
  /// In zh, this message translates to:
  /// **'正在读取分享内容，请稍候。'**
  String get sysErrorShareImporting;

  /// No description provided for @sysErrorStorageFull.
  ///
  /// In zh, this message translates to:
  /// **'本机存储空间不足。腾出空间后再试。'**
  String get sysErrorStorageFull;

  /// No description provided for @sysErrorStorageVersion.
  ///
  /// In zh, this message translates to:
  /// **'本机数据由较新版本写入，原文件已保留。请从原安装渠道更新 FScrcpy。'**
  String get sysErrorStorageVersion;

  /// No description provided for @sysErrorUsbUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'本机无法通过 USB 添加手机。请选择其他连接方式。'**
  String get sysErrorUsbUnsupported;

  /// No description provided for @sysErrorWrongPhone.
  ///
  /// In zh, this message translates to:
  /// **'连接到了另一台手机。请检查连接的是哪台手机。'**
  String get sysErrorWrongPhone;

  /// No description provided for @sysIdentityAlreadyBound.
  ///
  /// In zh, this message translates to:
  /// **'设备已经绑定专属身份。'**
  String get sysIdentityAlreadyBound;

  /// No description provided for @sysIdentityBindingUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'专属身份绑定尚未完整确认，请重新打开核对，不要重复提交。'**
  String get sysIdentityBindingUnconfirmed;

  /// No description provided for @sysIdentityBusy.
  ///
  /// In zh, this message translates to:
  /// **'授权身份正在核对或清理，请稍后重新连接。'**
  String get sysIdentityBusy;

  /// No description provided for @sysIdentityCandidateCancelled.
  ///
  /// In zh, this message translates to:
  /// **'此次身份候选已取消，不能继续发布。'**
  String get sysIdentityCandidateCancelled;

  /// No description provided for @sysIdentityCandidateChanged.
  ///
  /// In zh, this message translates to:
  /// **'专属身份候选已改变。'**
  String get sysIdentityCandidateChanged;

  /// No description provided for @sysIdentityCandidateEnded.
  ///
  /// In zh, this message translates to:
  /// **'专属身份候选已经结束。'**
  String get sysIdentityCandidateEnded;

  /// No description provided for @sysIdentityCandidateMaterialChanged.
  ///
  /// In zh, this message translates to:
  /// **'专属候选材料已经改变。'**
  String get sysIdentityCandidateMaterialChanged;

  /// No description provided for @sysIdentityChangePending.
  ///
  /// In zh, this message translates to:
  /// **'上次身份变更尚待核对或清理。'**
  String get sysIdentityChangePending;

  /// No description provided for @sysIdentityChangedAfterPublish.
  ///
  /// In zh, this message translates to:
  /// **'发布后身份文件又被改变，需要重新核对。'**
  String get sysIdentityChangedAfterPublish;

  /// No description provided for @sysIdentityChangedConnectionStopped.
  ///
  /// In zh, this message translates to:
  /// **'授权身份已改变，此次连接不能继续。'**
  String get sysIdentityChangedConnectionStopped;

  /// No description provided for @sysIdentityChangedWhileReading.
  ///
  /// In zh, this message translates to:
  /// **'读取期间授权身份已改变。'**
  String get sysIdentityChangedWhileReading;

  /// No description provided for @sysIdentityCommitUnknown.
  ///
  /// In zh, this message translates to:
  /// **'授权身份提交结果未知，请重新打开并核对，不要重复提交。'**
  String get sysIdentityCommitUnknown;

  /// No description provided for @sysIdentityDeviceRecordGone.
  ///
  /// In zh, this message translates to:
  /// **'这台设备的本机记录已不存在。'**
  String get sysIdentityDeviceRecordGone;

  /// No description provided for @sysIdentityEncryptedKey.
  ///
  /// In zh, this message translates to:
  /// **'不支持加密私钥，请使用未加密的 PEM 私钥'**
  String get sysIdentityEncryptedKey;

  /// No description provided for @sysIdentityEnterPem.
  ///
  /// In zh, this message translates to:
  /// **'请输入 PEM 私钥'**
  String get sysIdentityEnterPem;

  /// No description provided for @sysIdentityFileChanged.
  ///
  /// In zh, this message translates to:
  /// **'授权身份文件已改变，请重新核验。'**
  String get sysIdentityFileChanged;

  /// No description provided for @sysIdentityFileMismatch.
  ///
  /// In zh, this message translates to:
  /// **'身份文件与未完成事务不一致，已阻止连接；请核对本机存储。'**
  String get sysIdentityFileMismatch;

  /// No description provided for @sysIdentityInvalidDeviceId.
  ///
  /// In zh, this message translates to:
  /// **'设备标识无效。'**
  String get sysIdentityInvalidDeviceId;

  /// No description provided for @sysIdentityInvalidKey.
  ///
  /// In zh, this message translates to:
  /// **'私钥须为 RSA-2048、指数 65537 的有效 PEM。'**
  String get sysIdentityInvalidKey;

  /// No description provided for @sysIdentityKeyFileChanged.
  ///
  /// In zh, this message translates to:
  /// **'私钥文件已改变，未完成绑定。'**
  String get sysIdentityKeyFileChanged;

  /// No description provided for @sysIdentityKeyFileCommitUnknown.
  ///
  /// In zh, this message translates to:
  /// **'私钥文件提交结果未知，请核对后继续。'**
  String get sysIdentityKeyFileCommitUnknown;

  /// No description provided for @sysIdentityKeyFileTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'私钥文件不能超过 32 KiB。'**
  String get sysIdentityKeyFileTooLarge;

  /// No description provided for @sysIdentityKeyFileUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取这个密钥文件。请选择 PEM 格式的私钥文件。'**
  String get sysIdentityKeyFileUnreadable;

  /// No description provided for @sysIdentityKeyTextInvalid.
  ///
  /// In zh, this message translates to:
  /// **'私钥必须为不超过 32 KiB 的 PEM 文本。'**
  String get sysIdentityKeyTextInvalid;

  /// No description provided for @sysIdentityKeyTextInvalidShort.
  ///
  /// In zh, this message translates to:
  /// **'私钥文本无效。'**
  String get sysIdentityKeyTextInvalidShort;

  /// No description provided for @sysIdentityKeyTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'私钥不能超过 32 KiB'**
  String get sysIdentityKeyTooLarge;

  /// No description provided for @sysIdentityLegacyFileCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'旧身份文件损坏，原文件已保留。'**
  String get sysIdentityLegacyFileCorrupt;

  /// No description provided for @sysIdentityLegacyFileTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'旧身份文件过大。'**
  String get sysIdentityLegacyFileTooLarge;

  /// No description provided for @sysIdentityMaterialMissing.
  ///
  /// In zh, this message translates to:
  /// **'已绑定的授权身份材料缺失，不会自动回退其他密钥。'**
  String get sysIdentityMaterialMissing;

  /// No description provided for @sysIdentityMissing.
  ///
  /// In zh, this message translates to:
  /// **'授权身份材料缺失。'**
  String get sysIdentityMissing;

  /// No description provided for @sysIdentityOverwritten.
  ///
  /// In zh, this message translates to:
  /// **'授权身份被其他写入改变，请重新核验。'**
  String get sysIdentityOverwritten;

  /// No description provided for @sysIdentityOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'授权身份所有者已关闭。'**
  String get sysIdentityOwnerClosed;

  /// No description provided for @sysIdentityPemInvalid.
  ///
  /// In zh, this message translates to:
  /// **'PEM 私钥格式无效'**
  String get sysIdentityPemInvalid;

  /// No description provided for @sysIdentityPublicKeyGiven.
  ///
  /// In zh, this message translates to:
  /// **'需要 PEM 私钥，不能使用公钥'**
  String get sysIdentityPublicKeyGiven;

  /// No description provided for @sysIdentityReadOnly.
  ///
  /// In zh, this message translates to:
  /// **'已有设备的授权身份只读。'**
  String get sysIdentityReadOnly;

  /// No description provided for @sysIdentityRecordIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'私钥已发布，但身份记录未完整提交；请重新打开核对，不要重复提交。'**
  String get sysIdentityRecordIncomplete;

  /// No description provided for @sysIdentityRemoveDeviceFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先移除设备记录。'**
  String get sysIdentityRemoveDeviceFirst;

  /// No description provided for @sysIdentitySelectionEnded.
  ///
  /// In zh, this message translates to:
  /// **'此次身份选择已经结束。'**
  String get sysIdentitySelectionEnded;

  /// No description provided for @sysIdentitySelectionOtherDevice.
  ///
  /// In zh, this message translates to:
  /// **'身份选择属于另一台设备。'**
  String get sysIdentitySelectionOtherDevice;

  /// No description provided for @sysIdentitySourceIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'身份来源记录尚未完整提交，请重新打开核对。'**
  String get sysIdentitySourceIncomplete;

  /// No description provided for @sysIdentityTransactionCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'身份事务损坏，原文件已保留；请核对本机存储。'**
  String get sysIdentityTransactionCorrupt;

  /// No description provided for @sysIdentityTransactionPending.
  ///
  /// In zh, this message translates to:
  /// **'上次身份事务尚未确认，请先核对或重试清理。'**
  String get sysIdentityTransactionPending;

  /// No description provided for @sysIdentityTransactionUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'上次身份事务尚未确认。'**
  String get sysIdentityTransactionUnconfirmed;

  /// No description provided for @sysIdentityTransactionVersion.
  ///
  /// In zh, this message translates to:
  /// **'身份事务版本较新，请更新应用；原文件已保留。'**
  String get sysIdentityTransactionVersion;

  /// No description provided for @sysLinkAdbIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'ADB 操作未完成，请核对设备连接。'**
  String get sysLinkAdbIncomplete;

  /// No description provided for @sysLinkAddressEmpty.
  ///
  /// In zh, this message translates to:
  /// **'设备地址不能为空。'**
  String get sysLinkAddressEmpty;

  /// No description provided for @sysLinkAddressInvalidPortSeparate.
  ///
  /// In zh, this message translates to:
  /// **'设备地址无效；端口须单独填写。'**
  String get sysLinkAddressInvalidPortSeparate;

  /// No description provided for @sysLinkAdmissionCleanupUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'业务接纳失败，精确连接尚未确认释放，请重试断开。'**
  String get sysLinkAdmissionCleanupUnconfirmed;

  /// No description provided for @sysLinkAppListUnparsable.
  ///
  /// In zh, this message translates to:
  /// **'设备没有返回可解析的应用列表。'**
  String get sysLinkAppListUnparsable;

  /// No description provided for @sysLinkAttemptIdInUse.
  ///
  /// In zh, this message translates to:
  /// **'此连接尝试标识仍在使用。'**
  String get sysLinkAttemptIdInUse;

  /// No description provided for @sysLinkAutoConnectStopped.
  ///
  /// In zh, this message translates to:
  /// **'此设备已停止自动连接。'**
  String get sysLinkAutoConnectStopped;

  /// No description provided for @sysLinkCandidateClosed.
  ///
  /// In zh, this message translates to:
  /// **'候选连接已关闭或缺少实际连接身份。'**
  String get sysLinkCandidateClosed;

  /// No description provided for @sysLinkCandidateClosedAfterAdmission.
  ///
  /// In zh, this message translates to:
  /// **'准入准备后候选连接已关闭或缺少实际连接身份。'**
  String get sysLinkCandidateClosedAfterAdmission;

  /// No description provided for @sysLinkConfigKeyMismatch.
  ///
  /// In zh, this message translates to:
  /// **'此连接配置的密钥与本次选择不符。'**
  String get sysLinkConfigKeyMismatch;

  /// No description provided for @sysLinkConfigSaving.
  ///
  /// In zh, this message translates to:
  /// **'设备连接配置正在保存，请稍后重试。'**
  String get sysLinkConfigSaving;

  /// No description provided for @sysLinkConnectionExpired.
  ///
  /// In zh, this message translates to:
  /// **'本次连接已失效。'**
  String get sysLinkConnectionExpired;

  /// No description provided for @sysLinkCoordinatorClosed.
  ///
  /// In zh, this message translates to:
  /// **'设备协调器已关闭。'**
  String get sysLinkCoordinatorClosed;

  /// No description provided for @sysLinkDeployIdentityInUse.
  ///
  /// In zh, this message translates to:
  /// **'该临时部署身份仍由先前查询持有。'**
  String get sysLinkDeployIdentityInUse;

  /// No description provided for @sysLinkDeviceListInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备列表无效或过长。'**
  String get sysLinkDeviceListInvalid;

  /// No description provided for @sysLinkDiscoveryChanged.
  ///
  /// In zh, this message translates to:
  /// **'发现端点已变化，请重新核验。'**
  String get sysLinkDiscoveryChanged;

  /// No description provided for @sysLinkDiscoveryGuidMismatch.
  ///
  /// In zh, this message translates to:
  /// **'发现候选的 GUID 与原设备不符。'**
  String get sysLinkDiscoveryGuidMismatch;

  /// No description provided for @sysLinkDiscoveryNeedsGuid.
  ///
  /// In zh, this message translates to:
  /// **'只有已保存可信 GUID 的无线设备可使用发现候选。'**
  String get sysLinkDiscoveryNeedsGuid;

  /// No description provided for @sysLinkDiscoveryNeedsPairingGuid.
  ///
  /// In zh, this message translates to:
  /// **'无线发现需要已保存的配对 GUID。'**
  String get sysLinkDiscoveryNeedsPairingGuid;

  /// No description provided for @sysLinkDiscoveryNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'无线发现尚未配置。'**
  String get sysLinkDiscoveryNotConfigured;

  /// No description provided for @sysLinkDiscoveryNotOriginalTls.
  ///
  /// In zh, this message translates to:
  /// **'发现候选不是原设备的 TLS 服务。'**
  String get sysLinkDiscoveryNotOriginalTls;

  /// No description provided for @sysLinkDiscoveryPending.
  ///
  /// In zh, this message translates to:
  /// **'尚未发现这台已配对设备的当前连接端点。'**
  String get sysLinkDiscoveryPending;

  /// No description provided for @sysLinkDiscoveryRequired.
  ///
  /// In zh, this message translates to:
  /// **'此记录需要先发现当前无线连接端点。'**
  String get sysLinkDiscoveryRequired;

  /// No description provided for @sysLinkEncoderEntryInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备返回了无效的编码器条目。'**
  String get sysLinkEncoderEntryInvalid;

  /// No description provided for @sysLinkEncoderListTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'设备编码器列表超过限额。'**
  String get sysLinkEncoderListTooLarge;

  /// No description provided for @sysLinkEncoderListUnrecognized.
  ///
  /// In zh, this message translates to:
  /// **'设备未返回可识别的编码器列表。'**
  String get sysLinkEncoderListUnrecognized;

  /// No description provided for @sysLinkEndpointInUse.
  ///
  /// In zh, this message translates to:
  /// **'同一官方 ADB 客户端的端点仍在使用，不能独立创建候选。'**
  String get sysLinkEndpointInUse;

  /// No description provided for @sysLinkGuidMultipleRecords.
  ///
  /// In zh, this message translates to:
  /// **'此 GUID 对应多条记录，请明确选择原设备。'**
  String get sysLinkGuidMultipleRecords;

  /// No description provided for @sysLinkHostStopping.
  ///
  /// In zh, this message translates to:
  /// **'宿主正在停止设备连接，请在清理完成后重试。'**
  String get sysLinkHostStopping;

  /// No description provided for @sysLinkIdentityMismatch.
  ///
  /// In zh, this message translates to:
  /// **'连接目标与原设备身份不符，请核对设备。'**
  String get sysLinkIdentityMismatch;

  /// No description provided for @sysLinkIdentityUnverified.
  ///
  /// In zh, this message translates to:
  /// **'无法核验原设备身份，请检查设备授权与连接。'**
  String get sysLinkIdentityUnverified;

  /// No description provided for @sysLinkImportRecordCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'导入记录损坏，原文件已保留。'**
  String get sysLinkImportRecordCorrupt;

  /// No description provided for @sysLinkInvalidAttemptId.
  ///
  /// In zh, this message translates to:
  /// **'连接尝试标识无效。'**
  String get sysLinkInvalidAttemptId;

  /// No description provided for @sysLinkInvalidDeviceId.
  ///
  /// In zh, this message translates to:
  /// **'设备标识无效。'**
  String get sysLinkInvalidDeviceId;

  /// No description provided for @sysLinkInvalidPairingGuid.
  ///
  /// In zh, this message translates to:
  /// **'配对 GUID 无效。'**
  String get sysLinkInvalidPairingGuid;

  /// No description provided for @sysLinkInvalidPort.
  ///
  /// In zh, this message translates to:
  /// **'连接端口无效。'**
  String get sysLinkInvalidPort;

  /// No description provided for @sysLinkInvalidReconnectOwnerId.
  ///
  /// In zh, this message translates to:
  /// **'重连协调器标识无效。'**
  String get sysLinkInvalidReconnectOwnerId;

  /// No description provided for @sysLinkInvalidRecordId.
  ///
  /// In zh, this message translates to:
  /// **'设备记录标识无效。'**
  String get sysLinkInvalidRecordId;

  /// No description provided for @sysLinkIpv6Invalid.
  ///
  /// In zh, this message translates to:
  /// **'IPv6 地址无效。'**
  String get sysLinkIpv6Invalid;

  /// No description provided for @sysLinkKeyMismatchAfterAdmission.
  ///
  /// In zh, this message translates to:
  /// **'准入准备后的连接密钥与本次选择不符。'**
  String get sysLinkKeyMismatchAfterAdmission;

  /// No description provided for @sysLinkListNotUtf8.
  ///
  /// In zh, this message translates to:
  /// **'设备清单不是有效的 UTF-8。'**
  String get sysLinkListNotUtf8;

  /// No description provided for @sysLinkListQueryCancelled.
  ///
  /// In zh, this message translates to:
  /// **'设备清单查询已取消。'**
  String get sysLinkListQueryCancelled;

  /// No description provided for @sysLinkListQueryClosed.
  ///
  /// In zh, this message translates to:
  /// **'清单查询已停止准入。'**
  String get sysLinkListQueryClosed;

  /// No description provided for @sysLinkListQueryIncompleteState.
  ///
  /// In zh, this message translates to:
  /// **'清单查询未返回完整监督终态。'**
  String get sysLinkListQueryIncompleteState;

  /// No description provided for @sysLinkListQueryNoFinalState.
  ///
  /// In zh, this message translates to:
  /// **'清单查询缺少监督终态。'**
  String get sysLinkListQueryNoFinalState;

  /// No description provided for @sysLinkListQueryTimeout.
  ///
  /// In zh, this message translates to:
  /// **'设备清单查询超时。'**
  String get sysLinkListQueryTimeout;

  /// No description provided for @sysLinkManualEndpointTransport.
  ///
  /// In zh, this message translates to:
  /// **'手动端点仅支持 TCP 或 TLS。'**
  String get sysLinkManualEndpointTransport;

  /// No description provided for @sysLinkNameLength.
  ///
  /// In zh, this message translates to:
  /// **'设备名称需为 1 到 80 个可见字符。'**
  String get sysLinkNameLength;

  /// No description provided for @sysLinkNewDeviceClientOrder.
  ///
  /// In zh, this message translates to:
  /// **'新设备须在绑定身份后取得客户端，不能预先指定临时身份客户端。'**
  String get sysLinkNewDeviceClientOrder;

  /// No description provided for @sysLinkNoConnection.
  ///
  /// In zh, this message translates to:
  /// **'这台设备当前没有可用连接。'**
  String get sysLinkNoConnection;

  /// No description provided for @sysLinkNoScrcpyServer.
  ///
  /// In zh, this message translates to:
  /// **'没有提供受控 scrcpy 服务端，无法查询{label}。'**
  String sysLinkNoScrcpyServer(Object label);

  /// No description provided for @sysLinkOperationCancelled.
  ///
  /// In zh, this message translates to:
  /// **'本次设备操作已取消。'**
  String get sysLinkOperationCancelled;

  /// No description provided for @sysLinkPairingGuidMismatch.
  ///
  /// In zh, this message translates to:
  /// **'配对目标与原设备 GUID 不符。'**
  String get sysLinkPairingGuidMismatch;

  /// No description provided for @sysLinkPairingIdentityMismatch.
  ///
  /// In zh, this message translates to:
  /// **'配对使用的身份不是原设备当前绑定的身份。'**
  String get sysLinkPairingIdentityMismatch;

  /// No description provided for @sysLinkPortRange.
  ///
  /// In zh, this message translates to:
  /// **'连接端口必须为 1 到 65535。'**
  String get sysLinkPortRange;

  /// No description provided for @sysLinkQueryApps.
  ///
  /// In zh, this message translates to:
  /// **'已安装应用'**
  String get sysLinkQueryApps;

  /// No description provided for @sysLinkQueryCheckNotSuccessful.
  ///
  /// In zh, this message translates to:
  /// **'查询进程核验没有返回成功的真实终态。'**
  String get sysLinkQueryCheckNotSuccessful;

  /// No description provided for @sysLinkQueryCheckOutputTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'查询进程核验输出超过限制。'**
  String get sysLinkQueryCheckOutputTooLarge;

  /// No description provided for @sysLinkQueryCommandUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'系统未确认{label}查询命令成功。'**
  String sysLinkQueryCommandUnconfirmed(Object label);

  /// No description provided for @sysLinkQueryEncoders.
  ///
  /// In zh, this message translates to:
  /// **'编码器'**
  String get sysLinkQueryEncoders;

  /// No description provided for @sysLinkQueryExitUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'原查询进程退出尚未确认。'**
  String get sysLinkQueryExitUnconfirmed;

  /// No description provided for @sysLinkQueryExitedEarly.
  ///
  /// In zh, this message translates to:
  /// **'查询在取得启动身份前已退出。'**
  String get sysLinkQueryExitedEarly;

  /// No description provided for @sysLinkQueryFinalStateBounds.
  ///
  /// In zh, this message translates to:
  /// **'查询监督终态边界无效。'**
  String get sysLinkQueryFinalStateBounds;

  /// No description provided for @sysLinkQueryFinalStateInvalid.
  ///
  /// In zh, this message translates to:
  /// **'查询监督终态无效或重复。'**
  String get sysLinkQueryFinalStateInvalid;

  /// No description provided for @sysLinkQueryNotReclaimed.
  ///
  /// In zh, this message translates to:
  /// **'{label}查询的精确进程或流尚未回收：{error}'**
  String sysLinkQueryNotReclaimed(Object label, Object error);

  /// No description provided for @sysLinkQueryOutputTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'设备查询输出超过本次限额。'**
  String get sysLinkQueryOutputTooLarge;

  /// No description provided for @sysLinkQueryStartIdentityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'查询启动身份无效。'**
  String get sysLinkQueryStartIdentityInvalid;

  /// No description provided for @sysLinkQueryStartIdentityMissing.
  ///
  /// In zh, this message translates to:
  /// **'查询启动身份缺失或不完整。'**
  String get sysLinkQueryStartIdentityMissing;

  /// No description provided for @sysLinkQueryStartNoExitProof.
  ///
  /// In zh, this message translates to:
  /// **'START 可能已交付，但缺少原进程的退出证明。'**
  String get sysLinkQueryStartNoExitProof;

  /// No description provided for @sysLinkReconnectOwnerMissing.
  ///
  /// In zh, this message translates to:
  /// **'自动重连协调器已释放或尚未取得租约。'**
  String get sysLinkReconnectOwnerMissing;

  /// No description provided for @sysLinkRecordBoolFieldInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录布尔字段无效：{field}。'**
  String sysLinkRecordBoolFieldInvalid(Object field);

  /// No description provided for @sysLinkRecordContentInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录内容无效。'**
  String get sysLinkRecordContentInvalid;

  /// No description provided for @sysLinkRecordFieldInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录字段无效：{field}。'**
  String sysLinkRecordFieldInvalid(Object field);

  /// No description provided for @sysLinkRecordFieldNameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录字段名称无效。'**
  String get sysLinkRecordFieldNameInvalid;

  /// No description provided for @sysLinkRecordFileTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'设备记录文件超过 1 MB。'**
  String get sysLinkRecordFileTooLarge;

  /// No description provided for @sysLinkRecordFormatUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'设备记录格式或版本不受支持。'**
  String get sysLinkRecordFormatUnsupported;

  /// No description provided for @sysLinkRecordMissing.
  ///
  /// In zh, this message translates to:
  /// **'这台设备的本机记录已不存在。'**
  String get sysLinkRecordMissing;

  /// No description provided for @sysLinkRecordNotObject.
  ///
  /// In zh, this message translates to:
  /// **'设备记录必须是对象。'**
  String get sysLinkRecordNotObject;

  /// No description provided for @sysLinkRecordNumberFieldInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录数字字段无效：{field}。'**
  String sysLinkRecordNumberFieldInvalid(Object field);

  /// No description provided for @sysLinkRecordStateInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录的状态无效。'**
  String get sysLinkRecordStateInvalid;

  /// No description provided for @sysLinkRecordTransportInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设备记录的连接方式无效。'**
  String get sysLinkRecordTransportInvalid;

  /// No description provided for @sysLinkScrcpyQueryClosed.
  ///
  /// In zh, this message translates to:
  /// **'scrcpy 清单查询所有者已关闭。'**
  String get sysLinkScrcpyQueryClosed;

  /// No description provided for @sysLinkSelfDevice.
  ///
  /// In zh, this message translates to:
  /// **'这台手机就是正在运行 FScrcpy 的手机，不能连接自己。'**
  String get sysLinkSelfDevice;

  /// No description provided for @sysLinkSetupCandidateTransport.
  ///
  /// In zh, this message translates to:
  /// **'设置候选仅支持 USB 或已配对 TLS。'**
  String get sysLinkSetupCandidateTransport;

  /// No description provided for @sysLinkSetupIdentityMismatch.
  ///
  /// In zh, this message translates to:
  /// **'设置候选没有使用设备当前绑定的身份。'**
  String get sysLinkSetupIdentityMismatch;

  /// No description provided for @sysLinkSetupStoppedByHost.
  ///
  /// In zh, this message translates to:
  /// **'本次设置连接已被宿主停止。'**
  String get sysLinkSetupStoppedByHost;

  /// No description provided for @sysLinkShellArgInvalid.
  ///
  /// In zh, this message translates to:
  /// **'Shell 参数包含无效字符。'**
  String get sysLinkShellArgInvalid;

  /// No description provided for @sysLinkStopReplaced.
  ///
  /// In zh, this message translates to:
  /// **'停止已被后继连接操作替换。'**
  String get sysLinkStopReplaced;

  /// No description provided for @sysLinkTargetConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'目标设备连接已变化。'**
  String get sysLinkTargetConnectionChanged;

  /// No description provided for @sysLinkTcpCandidateMismatch.
  ///
  /// In zh, this message translates to:
  /// **'TCP 候选不是切换前已核验的设备。'**
  String get sysLinkTcpCandidateMismatch;

  /// No description provided for @sysLinkTcpMissingSerial.
  ///
  /// In zh, this message translates to:
  /// **'TCP 转换缺少已核验的原设备序列号。'**
  String get sysLinkTcpMissingSerial;

  /// No description provided for @sysLinkTcpPortRange.
  ///
  /// In zh, this message translates to:
  /// **'TCP 端口必须为 1 到 65535。'**
  String get sysLinkTcpPortRange;

  /// No description provided for @sysLinkTempFileDeleteUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'系统未确认临时查询文件已删除。'**
  String get sysLinkTempFileDeleteUnconfirmed;

  /// No description provided for @sysLinkTempFileDeleteUnknown.
  ///
  /// In zh, this message translates to:
  /// **'临时查询文件删除结果未知。'**
  String get sysLinkTempFileDeleteUnknown;

  /// No description provided for @sysLinkTlsCandidateNeedsVerification.
  ///
  /// In zh, this message translates to:
  /// **'TLS 候选需要原记录、配对 GUID 与代次核验。'**
  String get sysLinkTlsCandidateNeedsVerification;

  /// No description provided for @sysLinkTlsNoOriginalGuid.
  ///
  /// In zh, this message translates to:
  /// **'TLS 候选没有返回原设备的真实 GUID。'**
  String get sysLinkTlsNoOriginalGuid;

  /// No description provided for @sysLinkTlsNoPairingGuid.
  ///
  /// In zh, this message translates to:
  /// **'TLS 候选没有返回本次配对的真实 GUID。'**
  String get sysLinkTlsNoPairingGuid;

  /// No description provided for @sysLinkUnauthorizedStartReturned.
  ///
  /// In zh, this message translates to:
  /// **'未授权启动返回了监督终态。'**
  String get sysLinkUnauthorizedStartReturned;

  /// No description provided for @sysLinkUploadCloseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'上传会话关闭尚未确认，保留精确句柄供重试：{error}'**
  String sysLinkUploadCloseUnconfirmed(Object error);

  /// No description provided for @sysLinkUploadNoReceipt.
  ///
  /// In zh, this message translates to:
  /// **'{label}查询服务端上传未返回完整字节回执。'**
  String sysLinkUploadNoReceipt(Object label);

  /// No description provided for @sysLinkUploadUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'上传流或关闭未完整确认，保留精确会话供停止时核验：{error}'**
  String sysLinkUploadUnconfirmed(Object error);

  /// No description provided for @sysLinkUsbAccessIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'USB 访问未完成，请重新检查。'**
  String get sysLinkUsbAccessIncomplete;

  /// No description provided for @sysLinkUsbAccessNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'尚未允许 USB 访问。'**
  String get sysLinkUsbAccessNotAllowed;

  /// No description provided for @sysLinkUsbAuthStopped.
  ///
  /// In zh, this message translates to:
  /// **'USB 授权已停止。'**
  String get sysLinkUsbAuthStopped;

  /// No description provided for @sysLinkUsbCleanupUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'USB 平台尚未确认原资源已回收，请保留原权限与标识重试。'**
  String get sysLinkUsbCleanupUnconfirmed;

  /// No description provided for @sysLinkUsbDescriptorLeaseRequired.
  ///
  /// In zh, this message translates to:
  /// **'USB 描述符与平台租约必须同时有效交付。'**
  String get sysLinkUsbDescriptorLeaseRequired;

  /// No description provided for @sysLinkUsbDescriptorStopped.
  ///
  /// In zh, this message translates to:
  /// **'USB 描述符已停止交付。'**
  String get sysLinkUsbDescriptorStopped;

  /// No description provided for @sysLinkUsbNeedsPlatformFlow.
  ///
  /// In zh, this message translates to:
  /// **'USB 连接须通过平台设备选择与授权流程。'**
  String get sysLinkUsbNeedsPlatformFlow;

  /// No description provided for @sysLinkUsbReceiptMismatch.
  ///
  /// In zh, this message translates to:
  /// **'USB 授权回执不属于本次平台权限。'**
  String get sysLinkUsbReceiptMismatch;

  /// No description provided for @sysLinkUsbRecoveryPending.
  ///
  /// In zh, this message translates to:
  /// **'尚未完成本机 USB 资源恢复。'**
  String get sysLinkUsbRecoveryPending;

  /// No description provided for @sysLinkUsbSerialInvalid.
  ///
  /// In zh, this message translates to:
  /// **'USB 候选序列号无效。'**
  String get sysLinkUsbSerialInvalid;

  /// No description provided for @sysLinkUseConfigVerification.
  ///
  /// In zh, this message translates to:
  /// **'设备连接期间请使用连接配置核验流程。'**
  String get sysLinkUseConfigVerification;

  /// No description provided for @sysNotifyAlertUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这条提醒已不可用。请在应用内查看手机的最新状态。'**
  String get sysNotifyAlertUnavailable;

  /// No description provided for @sysNotifyAllowed.
  ///
  /// In zh, this message translates to:
  /// **'系统允许提醒；展示方式由系统通知设置决定。'**
  String get sysNotifyAllowed;

  /// No description provided for @sysNotifyAllowedAndroid.
  ///
  /// In zh, this message translates to:
  /// **'系统允许提醒；勿扰模式和各渠道设置仍可能影响展示。'**
  String get sysNotifyAllowedAndroid;

  /// No description provided for @sysNotifyChannelCalls.
  ///
  /// In zh, this message translates to:
  /// **'远端来电提醒'**
  String get sysNotifyChannelCalls;

  /// No description provided for @sysNotifyChannelCallsDescription.
  ///
  /// In zh, this message translates to:
  /// **'打开 FScrcpy 查看来电，不自动接听或开启麦克风'**
  String get sysNotifyChannelCallsDescription;

  /// No description provided for @sysNotifyChannelNotifications.
  ///
  /// In zh, this message translates to:
  /// **'远端实时通知'**
  String get sysNotifyChannelNotifications;

  /// No description provided for @sysNotifyChannelNotificationsDescription.
  ///
  /// In zh, this message translates to:
  /// **'被控设备仍有效的通知；正文仅在 FScrcpy 中查看'**
  String get sysNotifyChannelNotificationsDescription;

  /// No description provided for @sysNotifyEnableFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法开启系统提醒。请检查系统通知设置。'**
  String get sysNotifyEnableFailed;

  /// No description provided for @sysNotifyIncomingCallTitle.
  ///
  /// In zh, this message translates to:
  /// **'设备有来电'**
  String get sysNotifyIncomingCallTitle;

  /// No description provided for @sysNotifyNewNotificationTitle.
  ///
  /// In zh, this message translates to:
  /// **'设备有新通知'**
  String get sysNotifyNewNotificationTitle;

  /// No description provided for @sysNotifyNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'系统提醒尚未允许；可请求权限或前往系统设置。'**
  String get sysNotifyNotAllowed;

  /// No description provided for @sysNotifyNotAllowedAndroid.
  ///
  /// In zh, this message translates to:
  /// **'系统通知尚未允许或已关闭；手机连接与实时观察不受此设置影响。'**
  String get sysNotifyNotAllowedAndroid;

  /// No description provided for @sysNotifyOpenApp.
  ///
  /// In zh, this message translates to:
  /// **'打开 FScrcpy'**
  String get sysNotifyOpenApp;

  /// No description provided for @sysNotifyOpenToView.
  ///
  /// In zh, this message translates to:
  /// **'请打开 FScrcpy 查看'**
  String get sysNotifyOpenToView;

  /// No description provided for @sysNotifyPermissionUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取通知权限。请在系统设置中检查。'**
  String get sysNotifyPermissionUnreadable;

  /// No description provided for @sysNotifyStatusUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认系统提醒是否已开启。请检查通知设置。'**
  String get sysNotifyStatusUnknown;

  /// No description provided for @sysNotifyUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'本机暂时无法显示系统提醒。请在应用内查看。'**
  String get sysNotifyUnavailable;

  /// No description provided for @sysNotifyUnavailableWindows.
  ///
  /// In zh, this message translates to:
  /// **'Windows 上暂时无法显示系统提醒。请在应用内查看。'**
  String get sysNotifyUnavailableWindows;

  /// No description provided for @sysPlatformAppInfoNotProvided.
  ///
  /// In zh, this message translates to:
  /// **'当前宿主尚未提供安装包信息，请重新启动应用后重试。'**
  String get sysPlatformAppInfoNotProvided;

  /// No description provided for @sysPlatformAppInfoUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取当前安装包信息，请重新启动应用后重试。'**
  String get sysPlatformAppInfoUnreadable;

  /// No description provided for @sysPlatformAppSessionClosed.
  ///
  /// In zh, this message translates to:
  /// **'应用会话已关闭。'**
  String get sysPlatformAppSessionClosed;

  /// No description provided for @sysPlatformAppVersionMissing.
  ///
  /// In zh, this message translates to:
  /// **'当前安装包没有可核实的版本信息。'**
  String get sysPlatformAppVersionMissing;

  /// No description provided for @sysPlatformBackgroundPolicyClosed.
  ///
  /// In zh, this message translates to:
  /// **'后台策略已关闭。'**
  String get sysPlatformBackgroundPolicyClosed;

  /// No description provided for @sysPlatformClosed.
  ///
  /// In zh, this message translates to:
  /// **'应用平台已关闭。'**
  String get sysPlatformClosed;

  /// No description provided for @sysPlatformHostCapabilityMissing.
  ///
  /// In zh, this message translates to:
  /// **'宿主缺少精确恢复和排空所需的执行能力。'**
  String get sysPlatformHostCapabilityMissing;

  /// No description provided for @sysPlatformHostClientReclaiming.
  ///
  /// In zh, this message translates to:
  /// **'此身份客户端正在回收，须先重试确认关闭。'**
  String get sysPlatformHostClientReclaiming;

  /// No description provided for @sysPlatformHostConnectionForeign.
  ///
  /// In zh, this message translates to:
  /// **'待恢复连接不属于本宿主准入域，保留责任但不操作其他所有者。'**
  String get sysPlatformHostConnectionForeign;

  /// No description provided for @sysPlatformHostCreateCleanup.
  ///
  /// In zh, this message translates to:
  /// **'上次宿主创建尚未确认清理，不能启动替代服务器。'**
  String get sysPlatformHostCreateCleanup;

  /// No description provided for @sysPlatformHostExecutableMismatch.
  ///
  /// In zh, this message translates to:
  /// **'存活宿主的执行文件目录不能改变。'**
  String get sysPlatformHostExecutableMismatch;

  /// No description provided for @sysPlatformHostIdentityChanged.
  ///
  /// In zh, this message translates to:
  /// **'存活宿主的授权身份已改变，不能替换或复用原服务器。'**
  String get sysPlatformHostIdentityChanged;

  /// No description provided for @sysPlatformHostIdentityCleanup.
  ///
  /// In zh, this message translates to:
  /// **'身份宿主创建尚未确认清理，请先重试关闭应用宿主。'**
  String get sysPlatformHostIdentityCleanup;

  /// No description provided for @sysPlatformHostInitCleanup.
  ///
  /// In zh, this message translates to:
  /// **'宿主初始化失败，部分原生资源尚未确认关闭，可重试清理。'**
  String get sysPlatformHostInitCleanup;

  /// No description provided for @sysPlatformHostPolicyMismatch.
  ///
  /// In zh, this message translates to:
  /// **'存活的应用宿主正在使用另一套连接策略，请重启进程。'**
  String get sysPlatformHostPolicyMismatch;

  /// No description provided for @sysPlatformHostRecordMismatch.
  ///
  /// In zh, this message translates to:
  /// **'宿主身份记录与私有资源目录不一致。'**
  String get sysPlatformHostRecordMismatch;

  /// No description provided for @sysPlatformHostRecoveryDirInvalid.
  ///
  /// In zh, this message translates to:
  /// **'宿主恢复目录不是普通目录。'**
  String get sysPlatformHostRecoveryDirInvalid;

  /// No description provided for @sysPlatformHostRecoveryUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'宿主标记缺失不能证明旧连接已回收，仍保留精确责任供重试。'**
  String get sysPlatformHostRecoveryUnconfirmed;

  /// No description provided for @sysPlatformHostServerMismatch.
  ///
  /// In zh, this message translates to:
  /// **'原服务器与已登记身份或目录不一致。'**
  String get sysPlatformHostServerMismatch;

  /// No description provided for @sysPlatformHostServerMissing.
  ///
  /// In zh, this message translates to:
  /// **'原服务器登记缺失或不唯一，不能启动替代服务器。'**
  String get sysPlatformHostServerMissing;

  /// No description provided for @sysPlatformHostStale.
  ///
  /// In zh, this message translates to:
  /// **'应用宿主已被后继所有者接管。'**
  String get sysPlatformHostStale;

  /// No description provided for @sysSettingsConflict.
  ///
  /// In zh, this message translates to:
  /// **'设置已被其他操作更新，请重新检查。'**
  String get sysSettingsConflict;

  /// No description provided for @sysSettingsConflictPreview.
  ///
  /// In zh, this message translates to:
  /// **'设置已被其他操作更新，请重新预览。'**
  String get sysSettingsConflictPreview;

  /// No description provided for @sysSettingsFileMissing.
  ///
  /// In zh, this message translates to:
  /// **'设置文件已消失，请重新检查本机存储。'**
  String get sysSettingsFileMissing;

  /// No description provided for @sysSettingsForgetApplyUnknown.
  ///
  /// In zh, this message translates to:
  /// **'设备已遗忘且偏好已清理，应用状态通知或后台策略尚未确认。'**
  String get sysSettingsForgetApplyUnknown;

  /// No description provided for @sysSettingsForgetCleanupPending.
  ///
  /// In zh, this message translates to:
  /// **'设备已遗忘，偏好尚未清理，可单独重试偏好清理。'**
  String get sysSettingsForgetCleanupPending;

  /// No description provided for @sysSettingsForgetCleanupUnknown.
  ///
  /// In zh, this message translates to:
  /// **'设备已遗忘，偏好清理结果未知，请重新读取后核对。'**
  String get sysSettingsForgetCleanupUnknown;

  /// No description provided for @sysSettingsImportPrefsNotSaved.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已导入，全局偏好尚未保存。请检查当前设置。'**
  String get sysSettingsImportPrefsNotSaved;

  /// No description provided for @sysSettingsImportPrefsUnknown.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已导入，全局偏好提交结果待核对。请重新预览同一文件，勿重复导入。'**
  String get sysSettingsImportPrefsUnknown;

  /// No description provided for @sysSettingsImportUnknown.
  ///
  /// In zh, this message translates to:
  /// **'导入结果尚待核对，请重新预览同一文件；不会自动追加设备记录。'**
  String get sysSettingsImportUnknown;

  /// No description provided for @sysSettingsInvalidValue.
  ///
  /// In zh, this message translates to:
  /// **'设置值无效：{key}'**
  String sysSettingsInvalidValue(Object key);

  /// No description provided for @sysSettingsLegacyCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'旧设置记录损坏。'**
  String get sysSettingsLegacyCorrupt;

  /// No description provided for @sysSettingsLegacyRecordsInvalid.
  ///
  /// In zh, this message translates to:
  /// **'旧设备记录格式无效。'**
  String get sysSettingsLegacyRecordsInvalid;

  /// No description provided for @sysSettingsLocalRecordCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'本机设置记录损坏，原文件已保留。'**
  String get sysSettingsLocalRecordCorrupt;

  /// No description provided for @sysSettingsLocalRecordTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'本机设置记录过大。'**
  String get sysSettingsLocalRecordTooLarge;

  /// No description provided for @sysSettingsMigrationMustBeObject.
  ///
  /// In zh, this message translates to:
  /// **'迁移偏好必须是对象。'**
  String get sysSettingsMigrationMustBeObject;

  /// No description provided for @sysSettingsMustBeObject.
  ///
  /// In zh, this message translates to:
  /// **'设置必须是对象。'**
  String get sysSettingsMustBeObject;

  /// No description provided for @sysSettingsOwnerClosed.
  ///
  /// In zh, this message translates to:
  /// **'应用设置所有者已关闭。'**
  String get sysSettingsOwnerClosed;

  /// No description provided for @sysSettingsReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取设置。请重新打开应用。'**
  String get sysSettingsReadFailed;

  /// No description provided for @sysSettingsRecordInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设置记录格式或版本无效。'**
  String get sysSettingsRecordInvalid;

  /// No description provided for @sysSettingsRecordTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'设置记录过大。'**
  String get sysSettingsRecordTooLarge;

  /// No description provided for @sysSettingsRecordsNewer.
  ///
  /// In zh, this message translates to:
  /// **'设备记录版本较新，请更新应用。'**
  String get sysSettingsRecordsNewer;

  /// No description provided for @sysSettingsResetUnknownKey.
  ///
  /// In zh, this message translates to:
  /// **'重置包含未知设置。'**
  String get sysSettingsResetUnknownKey;

  /// No description provided for @sysSettingsSavedApplyUnknown.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存，当前设备应用结果尚未确认。'**
  String get sysSettingsSavedApplyUnknown;

  /// No description provided for @sysSettingsVersionInvalid.
  ///
  /// In zh, this message translates to:
  /// **'设置版本无效。'**
  String get sysSettingsVersionInvalid;

  /// No description provided for @sysSettingsWriteUnknown.
  ///
  /// In zh, this message translates to:
  /// **'设置提交结果未知，请重新读取后核对。'**
  String get sysSettingsWriteUnknown;

  /// No description provided for @sysSizeBytes.
  ///
  /// In zh, this message translates to:
  /// **'{size} B'**
  String sysSizeBytes(String size);

  /// No description provided for @sysSizeGigabytes.
  ///
  /// In zh, this message translates to:
  /// **'{size} GB'**
  String sysSizeGigabytes(String size);

  /// No description provided for @sysSizeKilobytes.
  ///
  /// In zh, this message translates to:
  /// **'{size} KB'**
  String sysSizeKilobytes(String size);

  /// No description provided for @sysSizeMegabytes.
  ///
  /// In zh, this message translates to:
  /// **'{size} MB'**
  String sysSizeMegabytes(String size);

  /// No description provided for @sysSystemSettingsNotOpened.
  ///
  /// In zh, this message translates to:
  /// **'系统设置没有打开。'**
  String get sysSystemSettingsNotOpened;

  /// No description provided for @sysUsbNoPermissionFacts.
  ///
  /// In zh, this message translates to:
  /// **'USB 平台没有提供有效的原权限事实。'**
  String get sysUsbNoPermissionFacts;

  /// No description provided for @sysUsbNoRecoveryReceipt.
  ///
  /// In zh, this message translates to:
  /// **'USB 平台没有返回恢复回执。'**
  String get sysUsbNoRecoveryReceipt;

  /// No description provided for @sysUsbOldAccessUnsealed.
  ///
  /// In zh, this message translates to:
  /// **'USB 平台尚未确认旧准入已封存。'**
  String get sysUsbOldAccessUnsealed;

  /// No description provided for @sysUsbReclaimUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'USB 原始资源回收尚未确认，请使用原候选重试。'**
  String get sysUsbReclaimUnconfirmed;

  /// No description provided for @sysUsbRecoveryUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'USB 资源恢复尚未确认。'**
  String get sysUsbRecoveryUnconfirmed;

  /// No description provided for @sysWindowNativeUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前宿主不支持独立原生窗口。'**
  String get sysWindowNativeUnsupported;

  /// No description provided for @sysWindowNotProvided.
  ///
  /// In zh, this message translates to:
  /// **'当前宿主未提供独立窗口能力。'**
  String get sysWindowNotProvided;

  /// No description provided for @sysWindowOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'系统未能打开独立窗口。'**
  String get sysWindowOpenFailed;

  /// No description provided for @sysWindowUnresponsive.
  ///
  /// In zh, this message translates to:
  /// **'远控窗口已失去响应，请切回工作台重试。'**
  String get sysWindowUnresponsive;

  /// 控制会话的停止超过期限（常见于断网）时显示的原因。
  ///
  /// In zh, this message translates to:
  /// **'画面没能及时停止，可能是连接已断开。窗口已关闭，手机重新连上后会自动清理。'**
  String get sysControlStopTimedOut;

  /// 连接或断开时旧连接收尾超过期限的提示。
  ///
  /// In zh, this message translates to:
  /// **'上一条连接还在收尾，手机可能暂时连不上。会自动重试，手机恢复后即可连接。'**
  String get sysErrorOldConnectionClosing;

  /// No description provided for @devicesSwitchBack.
  ///
  /// In zh, this message translates to:
  /// **'切回'**
  String get devicesSwitchBack;

  /// No description provided for @devicesResumeScreen.
  ///
  /// In zh, this message translates to:
  /// **'回到画面'**
  String get devicesResumeScreen;

  /// No description provided for @devicesTransportWirelessDebugging.
  ///
  /// In zh, this message translates to:
  /// **'无线调试'**
  String get devicesTransportWirelessDebugging;

  /// No description provided for @devicesTransportWirelessDebuggingEndpoint.
  ///
  /// In zh, this message translates to:
  /// **'无线调试 · {endpoint}'**
  String devicesTransportWirelessDebuggingEndpoint(String endpoint);

  /// No description provided for @devicesTransportIp.
  ///
  /// In zh, this message translates to:
  /// **'IP 连接'**
  String get devicesTransportIp;

  /// No description provided for @devicesTransportIpEndpoint.
  ///
  /// In zh, this message translates to:
  /// **'IP 连接 · {endpoint}'**
  String devicesTransportIpEndpoint(String endpoint);

  /// No description provided for @devicesTransportUnknown.
  ///
  /// In zh, this message translates to:
  /// **'连接方式未获取'**
  String get devicesTransportUnknown;

  /// No description provided for @devicesOfflineNoLastSeen.
  ///
  /// In zh, this message translates to:
  /// **'离线 · 暂无最近连接时间'**
  String get devicesOfflineNoLastSeen;

  /// No description provided for @devicesOfflineLastSeen.
  ///
  /// In zh, this message translates to:
  /// **'离线 · 上次连接 {time}'**
  String devicesOfflineLastSeen(String time);

  /// No description provided for @devicesConnectingRetryLater.
  ///
  /// In zh, this message translates to:
  /// **'设备正在连接，请稍后重试。'**
  String get devicesConnectingRetryLater;

  /// No description provided for @devicesPhoneNotAuthorized.
  ///
  /// In zh, this message translates to:
  /// **'手机尚未授权'**
  String get devicesPhoneNotAuthorized;

  /// No description provided for @devicesNotConnected.
  ///
  /// In zh, this message translates to:
  /// **'设备尚未连接'**
  String get devicesNotConnected;

  /// No description provided for @devicesConnectToUseFeature.
  ///
  /// In zh, this message translates to:
  /// **'连接设备后再使用此功能。本机信息与连接偏好仍可查看。'**
  String get devicesConnectToUseFeature;

  /// No description provided for @devicesReauthorizeAction.
  ///
  /// In zh, this message translates to:
  /// **'重新授权'**
  String get devicesReauthorizeAction;

  /// No description provided for @devicesConnectAction.
  ///
  /// In zh, this message translates to:
  /// **'连接设备'**
  String get devicesConnectAction;

  /// No description provided for @devicesConnectFailedFallback.
  ///
  /// In zh, this message translates to:
  /// **'无法连接手机。请确认手机开着，再试一次。'**
  String get devicesConnectFailedFallback;

  /// No description provided for @devicesDisconnectTitle.
  ///
  /// In zh, this message translates to:
  /// **'断开与 {name} 的连接？'**
  String devicesDisconnectTitle(String name);

  /// No description provided for @devicesStopConnectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'停止与 {name} 的连接？'**
  String devicesStopConnectionTitle(String name);

  /// No description provided for @devicesDisconnectMessage.
  ///
  /// In zh, this message translates to:
  /// **'将停止连接和自动重连，关闭此设备的控制画面；进行中的传输和其他活动可能中断。设备记录与已保存文件保留，可稍后手动连接。'**
  String get devicesDisconnectMessage;

  /// No description provided for @devicesDisconnectAction.
  ///
  /// In zh, this message translates to:
  /// **'断开连接'**
  String get devicesDisconnectAction;

  /// No description provided for @devicesStopConnectionAction.
  ///
  /// In zh, this message translates to:
  /// **'停止连接'**
  String get devicesStopConnectionAction;

  /// No description provided for @devicesStopReconnect.
  ///
  /// In zh, this message translates to:
  /// **'停止自动重连'**
  String get devicesStopReconnect;

  /// No description provided for @devicesDisconnectUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认连接是否已断开。请先查看设备列表。'**
  String get devicesDisconnectUnconfirmed;

  /// No description provided for @devicesRemoveTitle.
  ///
  /// In zh, this message translates to:
  /// **'移除 {name}？'**
  String devicesRemoveTitle(String name);

  /// No description provided for @devicesRemoveMessage.
  ///
  /// In zh, this message translates to:
  /// **'将断开连接并删除本机设备记录与偏好。已保存文件会保留。如需撤销手机对本机的调试授权，请在手机的调试设置中操作。'**
  String get devicesRemoveMessage;

  /// No description provided for @devicesRemoveAction.
  ///
  /// In zh, this message translates to:
  /// **'移除设备'**
  String get devicesRemoveAction;

  /// No description provided for @devicesRemoveUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认设备是否已移除。请先查看设备列表。'**
  String get devicesRemoveUnconfirmed;

  /// No description provided for @devicesAddDevice.
  ///
  /// In zh, this message translates to:
  /// **'添加设备'**
  String get devicesAddDevice;

  /// No description provided for @devicesTitle.
  ///
  /// In zh, this message translates to:
  /// **'设备'**
  String get devicesTitle;

  /// No description provided for @devicesSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索设备名称或型号'**
  String get devicesSearchHint;

  /// No description provided for @devicesSearchEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有找到设备'**
  String get devicesSearchEmptyTitle;

  /// No description provided for @devicesSearchEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'试试其他名称或型号。'**
  String get devicesSearchEmptyMessage;

  /// No description provided for @devicesClearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清除搜索'**
  String get devicesClearSearch;

  /// No description provided for @devicesManagement.
  ///
  /// In zh, this message translates to:
  /// **'设备管理'**
  String get devicesManagement;

  /// No description provided for @devicesWelcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加第一台设备'**
  String get devicesWelcomeTitle;

  /// No description provided for @devicesWelcomeSteps.
  ///
  /// In zh, this message translates to:
  /// **'准备好要控制的 Android 手机。首次连接要在那台手机上允许调试，只授权可信设备。'**
  String get devicesWelcomeSteps;

  /// No description provided for @devicesAlertsOfferTitle.
  ///
  /// In zh, this message translates to:
  /// **'手机来通知时，在这台设备上提醒你？'**
  String get devicesAlertsOfferTitle;

  /// No description provided for @devicesAlertsOfferMessage.
  ///
  /// In zh, this message translates to:
  /// **'允许系统提醒后，本机会按以下选择提醒你。'**
  String get devicesAlertsOfferMessage;

  /// No description provided for @devicesAlertsOfferAccept.
  ///
  /// In zh, this message translates to:
  /// **'开启提醒'**
  String get devicesAlertsOfferAccept;

  /// No description provided for @devicesAlertsOfferDecline.
  ///
  /// In zh, this message translates to:
  /// **'不用'**
  String get devicesAlertsOfferDecline;

  /// No description provided for @devicesSwitchToIp.
  ///
  /// In zh, this message translates to:
  /// **'转为 IP 连接'**
  String get devicesSwitchToIp;

  /// No description provided for @devicesWorkbenchTitle.
  ///
  /// In zh, this message translates to:
  /// **'设备工作台'**
  String get devicesWorkbenchTitle;

  /// No description provided for @devicesOpenUnavailableConnecting.
  ///
  /// In zh, this message translates to:
  /// **'连上后可用'**
  String get devicesOpenUnavailableConnecting;

  /// No description provided for @devicesOpenUnavailableOffline.
  ///
  /// In zh, this message translates to:
  /// **'连接后可使用文件、相册和通知。'**
  String get devicesOpenUnavailableOffline;

  /// No description provided for @devicesClipboardSyncConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'开启自动剪贴板同步？'**
  String get devicesClipboardSyncConfirmTitle;

  /// No description provided for @devicesClipboardSyncConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'操作手机画面时，两端会同步新复制的文字，包括验证码和密码。'**
  String get devicesClipboardSyncConfirmMessage;

  /// No description provided for @devicesClipboardSyncConfirmAction.
  ///
  /// In zh, this message translates to:
  /// **'开启同步'**
  String get devicesClipboardSyncConfirmAction;

  /// No description provided for @devicesClipboardSyncFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法更改剪贴板同步。请重试。'**
  String get devicesClipboardSyncFailed;

  /// No description provided for @devicesName.
  ///
  /// In zh, this message translates to:
  /// **'设备名称'**
  String get devicesName;

  /// No description provided for @devicesRenameHint.
  ///
  /// In zh, this message translates to:
  /// **'仅更改本机列表名称'**
  String get devicesRenameHint;

  /// No description provided for @devicesRenameFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法保存设备名称。请重试。'**
  String get devicesRenameFailed;

  /// No description provided for @devicesConnectionSettings.
  ///
  /// In zh, this message translates to:
  /// **'连接配置'**
  String get devicesConnectionSettings;

  /// No description provided for @devicesConnectionDiagnostics.
  ///
  /// In zh, this message translates to:
  /// **'连接诊断'**
  String get devicesConnectionDiagnostics;

  /// No description provided for @devicesDisplayAndControl.
  ///
  /// In zh, this message translates to:
  /// **'画面与控制'**
  String get devicesDisplayAndControl;

  /// No description provided for @devicesClipboardSync.
  ///
  /// In zh, this message translates to:
  /// **'自动同步剪贴板'**
  String get devicesClipboardSync;

  /// No description provided for @devicesClipboardSyncSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'连接时同步两端复制的文字'**
  String get devicesClipboardSyncSubtitle;

  /// No description provided for @devicesDisconnectDevice.
  ///
  /// In zh, this message translates to:
  /// **'断开设备连接'**
  String get devicesDisconnectDevice;

  /// No description provided for @devicesValueUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'未获取'**
  String get devicesValueUnavailable;

  /// No description provided for @devicesDetailSystem.
  ///
  /// In zh, this message translates to:
  /// **'设备与系统'**
  String get devicesDetailSystem;

  /// No description provided for @devicesDetailModel.
  ///
  /// In zh, this message translates to:
  /// **'设备型号'**
  String get devicesDetailModel;

  /// No description provided for @devicesDetailBrandProduct.
  ///
  /// In zh, this message translates to:
  /// **'品牌 / 产品'**
  String get devicesDetailBrandProduct;

  /// No description provided for @devicesDetailHardware.
  ///
  /// In zh, this message translates to:
  /// **'硬件'**
  String get devicesDetailHardware;

  /// No description provided for @devicesDetailSecurityPatch.
  ///
  /// In zh, this message translates to:
  /// **'安全补丁'**
  String get devicesDetailSecurityPatch;

  /// No description provided for @devicesDetailAbi.
  ///
  /// In zh, this message translates to:
  /// **'处理器架构'**
  String get devicesDetailAbi;

  /// No description provided for @devicesDetailBuild.
  ///
  /// In zh, this message translates to:
  /// **'构建版本'**
  String get devicesDetailBuild;

  /// No description provided for @devicesDetailSerial.
  ///
  /// In zh, this message translates to:
  /// **'设备序列号'**
  String get devicesDetailSerial;

  /// No description provided for @devicesDetailBattery.
  ///
  /// In zh, this message translates to:
  /// **'电池与电源'**
  String get devicesDetailBattery;

  /// No description provided for @devicesDetailBatteryLevel.
  ///
  /// In zh, this message translates to:
  /// **'当前电量'**
  String get devicesDetailBatteryLevel;

  /// No description provided for @devicesDetailChargingStatus.
  ///
  /// In zh, this message translates to:
  /// **'充电状态'**
  String get devicesDetailChargingStatus;

  /// No description provided for @devicesDetailBatteryHealth.
  ///
  /// In zh, this message translates to:
  /// **'电池健康'**
  String get devicesDetailBatteryHealth;

  /// No description provided for @devicesBatteryHealthGood.
  ///
  /// In zh, this message translates to:
  /// **'良好'**
  String get devicesBatteryHealthGood;

  /// No description provided for @devicesBatteryHealthOverheat.
  ///
  /// In zh, this message translates to:
  /// **'过热'**
  String get devicesBatteryHealthOverheat;

  /// No description provided for @devicesBatteryHealthDead.
  ///
  /// In zh, this message translates to:
  /// **'电池失效'**
  String get devicesBatteryHealthDead;

  /// No description provided for @devicesBatteryHealthOverVoltage.
  ///
  /// In zh, this message translates to:
  /// **'过压'**
  String get devicesBatteryHealthOverVoltage;

  /// No description provided for @devicesBatteryHealthFailure.
  ///
  /// In zh, this message translates to:
  /// **'电池异常'**
  String get devicesBatteryHealthFailure;

  /// No description provided for @devicesBatteryHealthCold.
  ///
  /// In zh, this message translates to:
  /// **'温度过低'**
  String get devicesBatteryHealthCold;

  /// No description provided for @devicesDetailTemperature.
  ///
  /// In zh, this message translates to:
  /// **'温度'**
  String get devicesDetailTemperature;

  /// No description provided for @devicesDetailVoltage.
  ///
  /// In zh, this message translates to:
  /// **'电压'**
  String get devicesDetailVoltage;

  /// No description provided for @devicesDetailPhysicalScreen.
  ///
  /// In zh, this message translates to:
  /// **'实体屏幕'**
  String get devicesDetailPhysicalScreen;

  /// No description provided for @devicesScreenOn.
  ///
  /// In zh, this message translates to:
  /// **'已点亮'**
  String get devicesScreenOn;

  /// No description provided for @devicesScreenOff.
  ///
  /// In zh, this message translates to:
  /// **'已熄屏'**
  String get devicesScreenOff;

  /// No description provided for @devicesDetailLockState.
  ///
  /// In zh, this message translates to:
  /// **'锁定状态'**
  String get devicesDetailLockState;

  /// No description provided for @devicesLocked.
  ///
  /// In zh, this message translates to:
  /// **'已锁定'**
  String get devicesLocked;

  /// No description provided for @devicesUnlocked.
  ///
  /// In zh, this message translates to:
  /// **'未锁定'**
  String get devicesUnlocked;

  /// No description provided for @devicesDetailDisplay.
  ///
  /// In zh, this message translates to:
  /// **'屏幕与显示'**
  String get devicesDetailDisplay;

  /// No description provided for @devicesDetailResolution.
  ///
  /// In zh, this message translates to:
  /// **'分辨率'**
  String get devicesDetailResolution;

  /// No description provided for @devicesDetailDensity.
  ///
  /// In zh, this message translates to:
  /// **'逻辑密度'**
  String get devicesDetailDensity;

  /// No description provided for @devicesDetailRefreshRate.
  ///
  /// In zh, this message translates to:
  /// **'刷新率'**
  String get devicesDetailRefreshRate;

  /// No description provided for @devicesDetailNetwork.
  ///
  /// In zh, this message translates to:
  /// **'网络与连接'**
  String get devicesDetailNetwork;

  /// No description provided for @devicesDetailCurrentConnection.
  ///
  /// In zh, this message translates to:
  /// **'当前连接'**
  String get devicesDetailCurrentConnection;

  /// No description provided for @devicesDetailAddress.
  ///
  /// In zh, this message translates to:
  /// **'连接地址'**
  String get devicesDetailAddress;

  /// No description provided for @devicesDetailPort.
  ///
  /// In zh, this message translates to:
  /// **'连接端口'**
  String get devicesDetailPort;

  /// No description provided for @devicesDetailMemory.
  ///
  /// In zh, this message translates to:
  /// **'内存与存储'**
  String get devicesDetailMemory;

  /// No description provided for @devicesDetailRam.
  ///
  /// In zh, this message translates to:
  /// **'运行内存'**
  String get devicesDetailRam;

  /// No description provided for @devicesDetailSharedStorage.
  ///
  /// In zh, this message translates to:
  /// **'共享存储'**
  String get devicesDetailSharedStorage;

  /// No description provided for @devicesDetailCapacity.
  ///
  /// In zh, this message translates to:
  /// **'{total} · 可用 {available}'**
  String devicesDetailCapacity(String total, String available);

  /// No description provided for @devicesDetailCpuCores.
  ///
  /// In zh, this message translates to:
  /// **'处理器核心'**
  String get devicesDetailCpuCores;

  /// No description provided for @devicesDetailCoresUnit.
  ///
  /// In zh, this message translates to:
  /// **' 核'**
  String get devicesDetailCoresUnit;

  /// No description provided for @devicesDetailSectionFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取这部分信息。请检查手机连接后刷新。'**
  String get devicesDetailSectionFailed;

  /// No description provided for @devicesDetailStorageUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'存储信息未获取'**
  String get devicesDetailStorageUnavailable;

  /// No description provided for @devicesDetailScreenStateUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'屏幕与锁定状态未获取'**
  String get devicesDetailScreenStateUnavailable;

  /// No description provided for @devicesDetailStale.
  ///
  /// In zh, this message translates to:
  /// **'手机已断开。以下是上次读取的信息。'**
  String get devicesDetailStale;

  /// No description provided for @devicesDetailStaleWithTime.
  ///
  /// In zh, this message translates to:
  /// **'手机已断开。以下是上次读取的信息。\n最近连接 {time}'**
  String devicesDetailStaleWithTime(String time);

  /// No description provided for @devicesDetailUpdatedAt.
  ///
  /// In zh, this message translates to:
  /// **'更新于 {time}'**
  String devicesDetailUpdatedAt(String time);

  /// No description provided for @devicesDetailsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设备详情'**
  String get devicesDetailsTitle;

  /// No description provided for @devicesRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get devicesRefresh;

  /// No description provided for @devicesDetailsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取设备信息'**
  String get devicesDetailsEmpty;

  /// No description provided for @devicesFeatureChecksEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法检查功能'**
  String get devicesFeatureChecksEmpty;

  /// No description provided for @devicesFeatureChecksNeedConnection.
  ///
  /// In zh, this message translates to:
  /// **'请先连接手机，再检查哪些功能可用。'**
  String get devicesFeatureChecksNeedConnection;

  /// No description provided for @devicesFeatureAvailable.
  ///
  /// In zh, this message translates to:
  /// **'可用'**
  String get devicesFeatureAvailable;

  /// No description provided for @devicesFeatureLimited.
  ///
  /// In zh, this message translates to:
  /// **'受限'**
  String get devicesFeatureLimited;

  /// No description provided for @devicesFeatureUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'不可用'**
  String get devicesFeatureUnavailable;

  /// No description provided for @devicesFeatureNeedsSetup.
  ///
  /// In zh, this message translates to:
  /// **'需要设置'**
  String get devicesFeatureNeedsSetup;

  /// No description provided for @devicesFeatureNotChecked.
  ///
  /// In zh, this message translates to:
  /// **'尚未检查'**
  String get devicesFeatureNotChecked;

  /// No description provided for @devicesFeatureStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止'**
  String get devicesFeatureStopped;

  /// No description provided for @devicesFeatureUnverified.
  ///
  /// In zh, this message translates to:
  /// **'待检查'**
  String get devicesFeatureUnverified;

  /// No description provided for @devicesFeatureShell.
  ///
  /// In zh, this message translates to:
  /// **'设备授权'**
  String get devicesFeatureShell;

  /// No description provided for @devicesFeatureFiles.
  ///
  /// In zh, this message translates to:
  /// **'文件'**
  String get devicesFeatureFiles;

  /// No description provided for @devicesFeatureWirelessPairing.
  ///
  /// In zh, this message translates to:
  /// **'无线连接'**
  String get devicesFeatureWirelessPairing;

  /// No description provided for @devicesFeatureScreen.
  ///
  /// In zh, this message translates to:
  /// **'手机画面'**
  String get devicesFeatureScreen;

  /// No description provided for @devicesFeatureClipboard.
  ///
  /// In zh, this message translates to:
  /// **'文字剪贴板'**
  String get devicesFeatureClipboard;

  /// No description provided for @devicesFeatureApps.
  ///
  /// In zh, this message translates to:
  /// **'手机应用'**
  String get devicesFeatureApps;

  /// No description provided for @devicesFeatureAudio.
  ///
  /// In zh, this message translates to:
  /// **'设备声音'**
  String get devicesFeatureAudio;

  /// No description provided for @devicesFeatureNotifications.
  ///
  /// In zh, this message translates to:
  /// **'实时通知'**
  String get devicesFeatureNotifications;

  /// No description provided for @devicesFeatureCalls.
  ///
  /// In zh, this message translates to:
  /// **'电话'**
  String get devicesFeatureCalls;

  /// No description provided for @devicesFeatureBackground.
  ///
  /// In zh, this message translates to:
  /// **'后台保持'**
  String get devicesFeatureBackground;

  /// No description provided for @devicesRecheck.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get devicesRecheck;

  /// No description provided for @devicesDiagnosticsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法完成诊断'**
  String get devicesDiagnosticsEmpty;

  /// No description provided for @devicesCheckConnected.
  ///
  /// In zh, this message translates to:
  /// **'设备连接正常'**
  String get devicesCheckConnected;

  /// No description provided for @devicesCheckNeedsReauth.
  ///
  /// In zh, this message translates to:
  /// **'需要重新授权'**
  String get devicesCheckNeedsReauth;

  /// No description provided for @devicesCheckConnectedMessage.
  ///
  /// In zh, this message translates to:
  /// **'连接已建立。'**
  String get devicesCheckConnectedMessage;

  /// No description provided for @devicesCheckReauthMessage.
  ///
  /// In zh, this message translates to:
  /// **'请在手机上重新授权，再检查连接。'**
  String get devicesCheckReauthMessage;

  /// No description provided for @devicesCheckNotConnectedMessage.
  ///
  /// In zh, this message translates to:
  /// **'检查网络或 USB 状态，再连接手机。'**
  String get devicesCheckNotConnectedMessage;

  /// No description provided for @devicesCheckUsbUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前平台无法使用 USB'**
  String get devicesCheckUsbUnsupported;

  /// No description provided for @devicesCheckUsbConnected.
  ///
  /// In zh, this message translates to:
  /// **'USB 连接已建立'**
  String get devicesCheckUsbConnected;

  /// No description provided for @devicesCheckUsbNeedsCheck.
  ///
  /// In zh, this message translates to:
  /// **'USB 连接需要检查'**
  String get devicesCheckUsbNeedsCheck;

  /// No description provided for @devicesCheckUsbUnsupportedMessage.
  ///
  /// In zh, this message translates to:
  /// **'改用无线连接，并在手机上完成配对。'**
  String get devicesCheckUsbUnsupportedMessage;

  /// No description provided for @devicesCheckUsbMessage.
  ///
  /// In zh, this message translates to:
  /// **'请换一根可传输数据的 USB 线，解锁手机并允许 USB 调试。'**
  String get devicesCheckUsbMessage;

  /// No description provided for @devicesAllowUsb.
  ///
  /// In zh, this message translates to:
  /// **'解锁手机，在 USB 调试提示中点「允许」。'**
  String get devicesAllowUsb;

  /// No description provided for @devicesCheckNetworkDenied.
  ///
  /// In zh, this message translates to:
  /// **'本机没有允许访问局域网'**
  String get devicesCheckNetworkDenied;

  /// No description provided for @devicesCheckReachable.
  ///
  /// In zh, this message translates to:
  /// **'网络地址可达'**
  String get devicesCheckReachable;

  /// No description provided for @devicesCheckUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'无法访问设备地址'**
  String get devicesCheckUnreachable;

  /// No description provided for @devicesCheckNetworkUnchecked.
  ///
  /// In zh, this message translates to:
  /// **'网络路径尚未检查'**
  String get devicesCheckNetworkUnchecked;

  /// No description provided for @devicesCheckNetworkDeniedMessage.
  ///
  /// In zh, this message translates to:
  /// **'在系统设置里允许 FScrcpy 访问本地网络，再重新检查。'**
  String get devicesCheckNetworkDeniedMessage;

  /// No description provided for @devicesCheckReachableMessage.
  ///
  /// In zh, this message translates to:
  /// **'地址可达，仍需确认授权与连接。'**
  String get devicesCheckReachableMessage;

  /// No description provided for @devicesCheckUnreachableMessage.
  ///
  /// In zh, this message translates to:
  /// **'请确认两台设备连着同一 Wi-Fi，再核对手机上的地址和端口。'**
  String get devicesCheckUnreachableMessage;

  /// No description provided for @devicesCheckNetworkUncheckedMessage.
  ///
  /// In zh, this message translates to:
  /// **'核对地址和连接端口后重新检查。'**
  String get devicesCheckNetworkUncheckedMessage;

  /// No description provided for @devicesCheckIdentityReady.
  ///
  /// In zh, this message translates to:
  /// **'本机密钥正常'**
  String get devicesCheckIdentityReady;

  /// No description provided for @devicesCheckIdentityUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取本机的调试授权'**
  String get devicesCheckIdentityUnreadable;

  /// No description provided for @devicesCheckIdentityUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认本机的调试授权'**
  String get devicesCheckIdentityUnknown;

  /// No description provided for @devicesCheckIdentityReadyMessage.
  ///
  /// In zh, this message translates to:
  /// **'以手机实际授权结果为准。'**
  String get devicesCheckIdentityReadyMessage;

  /// No description provided for @devicesCheckIdentityMessage.
  ///
  /// In zh, this message translates to:
  /// **'请检查本机的调试设置，并在手机上允许调试。'**
  String get devicesCheckIdentityMessage;

  /// No description provided for @devicesCurrentEndpoint.
  ///
  /// In zh, this message translates to:
  /// **'当前地址：{address} · 连接端口：{port}'**
  String devicesCurrentEndpoint(String address, String port);

  /// No description provided for @devicesPortNotRecorded.
  ///
  /// In zh, this message translates to:
  /// **'未记录'**
  String get devicesPortNotRecorded;

  /// No description provided for @devicesConnectionChecks.
  ///
  /// In zh, this message translates to:
  /// **'连接检查'**
  String get devicesConnectionChecks;

  /// No description provided for @devicesConnectionProblem.
  ///
  /// In zh, this message translates to:
  /// **'设备连接出现问题。请检查手机是否开着，再按下方提示重新连接。'**
  String get devicesConnectionProblem;

  /// No description provided for @devicesOpenLocalNetworkSettings.
  ///
  /// In zh, this message translates to:
  /// **'打开本地网络设置'**
  String get devicesOpenLocalNetworkSettings;

  /// No description provided for @devicesOpenLocalNetworkSettingsFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开系统设置。请在系统设置的隐私与安全性里允许 FScrcpy 访问本地网络。'**
  String get devicesOpenLocalNetworkSettingsFailed;

  /// No description provided for @devicesFeatureChecks.
  ///
  /// In zh, this message translates to:
  /// **'功能检查'**
  String get devicesFeatureChecks;

  /// No description provided for @devicesShortcutGallery.
  ///
  /// In zh, this message translates to:
  /// **'相册'**
  String get devicesShortcutGallery;

  /// No description provided for @devicesBrowsePhotos.
  ///
  /// In zh, this message translates to:
  /// **'浏览 {device} 的照片'**
  String devicesBrowsePhotos(String device);

  /// No description provided for @devicesOpenNamedApp.
  ///
  /// In zh, this message translates to:
  /// **'打开 {device} 上的{app}应用'**
  String devicesOpenNamedApp(String device, String app);

  /// No description provided for @devicesShortcutNotifications.
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get devicesShortcutNotifications;

  /// No description provided for @devicesStartConnection.
  ///
  /// In zh, this message translates to:
  /// **'开始连接'**
  String get devicesStartConnection;

  /// No description provided for @devicesRemoveThisDevice.
  ///
  /// In zh, this message translates to:
  /// **'移除此设备'**
  String get devicesRemoveThisDevice;

  /// No description provided for @devicesConnectionFailed.
  ///
  /// In zh, this message translates to:
  /// **'连接失败'**
  String get devicesConnectionFailed;

  /// No description provided for @devicesLastSeenToday.
  ///
  /// In zh, this message translates to:
  /// **'今天 {time}'**
  String devicesLastSeenToday(String time);

  /// No description provided for @devicesLastSeenYesterday.
  ///
  /// In zh, this message translates to:
  /// **'昨天 {time}'**
  String devicesLastSeenYesterday(String time);

  /// No description provided for @devicesOpenScreen.
  ///
  /// In zh, this message translates to:
  /// **'打开屏幕'**
  String get devicesOpenScreen;

  /// No description provided for @devicesConnecting.
  ///
  /// In zh, this message translates to:
  /// **'正在连接'**
  String get devicesConnecting;

  /// No description provided for @devicesRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get devicesRetry;

  /// No description provided for @devicesConnect.
  ///
  /// In zh, this message translates to:
  /// **'连接'**
  String get devicesConnect;

  /// No description provided for @devicesActionsSemantics.
  ///
  /// In zh, this message translates to:
  /// **'设备操作'**
  String get devicesActionsSemantics;

  /// No description provided for @devicesCancelConnection.
  ///
  /// In zh, this message translates to:
  /// **'取消连接'**
  String get devicesCancelConnection;

  /// No description provided for @devicesOpenPhoneScreen.
  ///
  /// In zh, this message translates to:
  /// **'打开手机屏幕'**
  String get devicesOpenPhoneScreen;

  /// No description provided for @devicesRunningApps.
  ///
  /// In zh, this message translates to:
  /// **'正在运行'**
  String get devicesRunningApps;

  /// No description provided for @devicesAllApps.
  ///
  /// In zh, this message translates to:
  /// **'全部应用'**
  String get devicesAllApps;

  /// No description provided for @devicesLoadFailedRetry.
  ///
  /// In zh, this message translates to:
  /// **'读取失败，重试'**
  String get devicesLoadFailedRetry;

  /// No description provided for @devicesNoRunningApps.
  ///
  /// In zh, this message translates to:
  /// **'当前没有正在运行的应用'**
  String get devicesNoRunningApps;

  /// No description provided for @devicesFavoriteApps.
  ///
  /// In zh, this message translates to:
  /// **'常用应用'**
  String get devicesFavoriteApps;

  /// No description provided for @devicesAddFavoriteApps.
  ///
  /// In zh, this message translates to:
  /// **'添加常用应用'**
  String get devicesAddFavoriteApps;

  /// No description provided for @devicesEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get devicesEdit;

  /// No description provided for @devicesManageFavoriteApps.
  ///
  /// In zh, this message translates to:
  /// **'管理常用应用'**
  String get devicesManageFavoriteApps;

  /// No description provided for @devicesDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get devicesDone;

  /// No description provided for @devicesMoveUp.
  ///
  /// In zh, this message translates to:
  /// **'上移'**
  String get devicesMoveUp;

  /// No description provided for @devicesMoveDown.
  ///
  /// In zh, this message translates to:
  /// **'下移'**
  String get devicesMoveDown;

  /// No description provided for @devicesReorderHint.
  ///
  /// In zh, this message translates to:
  /// **'按住把手拖动排序；读屏可用上移、下移调整。'**
  String get devicesReorderHint;

  /// No description provided for @devicesChooseApps.
  ///
  /// In zh, this message translates to:
  /// **'选择应用'**
  String get devicesChooseApps;

  /// No description provided for @devicesSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选 {count} 个'**
  String devicesSelectedCount(int count);

  /// No description provided for @devicesChooseFavoriteApps.
  ///
  /// In zh, this message translates to:
  /// **'选择常用应用'**
  String get devicesChooseFavoriteApps;

  /// No description provided for @devicesAppsUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取应用'**
  String get devicesAppsUnavailable;

  /// No description provided for @devicesBatteryUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'未获取电量'**
  String get devicesBatteryUnavailable;

  /// No description provided for @devicesBatteryLevel.
  ///
  /// In zh, this message translates to:
  /// **'电量 {level}%'**
  String devicesBatteryLevel(int level);

  /// No description provided for @devicesBatteryAccessibility.
  ///
  /// In zh, this message translates to:
  /// **'{level}，{status}'**
  String devicesBatteryAccessibility(String level, String status);

  /// No description provided for @devicesUsbDebugging.
  ///
  /// In zh, this message translates to:
  /// **'USB 调试'**
  String get devicesUsbDebugging;

  /// No description provided for @devicesUnknownCaller.
  ///
  /// In zh, this message translates to:
  /// **'来电者未知'**
  String get devicesUnknownCaller;

  /// No description provided for @devicesCallSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{device} · {status}\n声音仍在手机'**
  String devicesCallSubtitle(String device, String status);

  /// No description provided for @setupPairedOtherPhone.
  ///
  /// In zh, this message translates to:
  /// **'这次配对匹配到了另一台手机。请检查后重新配对。'**
  String get setupPairedOtherPhone;

  /// No description provided for @setupPairedCheckConnection.
  ///
  /// In zh, this message translates to:
  /// **'已完成配对。请先检查手机的连接状态。'**
  String get setupPairedCheckConnection;

  /// No description provided for @setupPairedAndConnected.
  ///
  /// In zh, this message translates to:
  /// **'配对与连接已完成。'**
  String get setupPairedAndConnected;

  /// No description provided for @setupPairedConnectFailed.
  ///
  /// In zh, this message translates to:
  /// **'已配对，但无法连上手机。请确认两台设备连着同一 Wi-Fi。'**
  String get setupPairedConnectFailed;

  /// No description provided for @setupPairedNotConnected.
  ///
  /// In zh, this message translates to:
  /// **'已配对，尚未连接'**
  String get setupPairedNotConnected;

  /// No description provided for @setupQrExpired.
  ///
  /// In zh, this message translates to:
  /// **'二维码已过期，请重新生成。'**
  String get setupQrExpired;

  /// No description provided for @setupQrPairingFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法完成配对。请重新生成二维码，让手机再扫一次。'**
  String get setupQrPairingFailed;

  /// No description provided for @setupQrCancelledKeptPairing.
  ///
  /// In zh, this message translates to:
  /// **'扫码已取消，手机上的配对授权已保留。'**
  String get setupQrCancelledKeptPairing;

  /// No description provided for @setupQrCancelled.
  ///
  /// In zh, this message translates to:
  /// **'扫码已取消，可重新生成。'**
  String get setupQrCancelled;

  /// No description provided for @setupPreviousPairingPending.
  ///
  /// In zh, this message translates to:
  /// **'上一次配对还没有完全结束。请先检查当前状态。'**
  String get setupPreviousPairingPending;

  /// No description provided for @setupAddDevice.
  ///
  /// In zh, this message translates to:
  /// **'添加设备'**
  String get setupAddDevice;

  /// No description provided for @setupEditConnectionInfo.
  ///
  /// In zh, this message translates to:
  /// **'修改连接信息'**
  String get setupEditConnectionInfo;

  /// No description provided for @setupRegenerate.
  ///
  /// In zh, this message translates to:
  /// **'重新生成'**
  String get setupRegenerate;

  /// No description provided for @setupMissingDevice.
  ///
  /// In zh, this message translates to:
  /// **'请先选择要设置的手机。'**
  String get setupMissingDevice;

  /// No description provided for @setupConfigurationUnverified.
  ///
  /// In zh, this message translates to:
  /// **'尚未核验原设备的连接配置，请重新检查。'**
  String get setupConfigurationUnverified;

  /// No description provided for @setupCancelledKeptPairing.
  ///
  /// In zh, this message translates to:
  /// **'已取消连接，手机上的配对授权已保留。'**
  String get setupCancelledKeptPairing;

  /// No description provided for @setupAttemptCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消本次尝试。'**
  String get setupAttemptCancelled;

  /// No description provided for @setupCancelUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认连接是否已取消。请先检查手机的连接状态。'**
  String get setupCancelUnconfirmed;

  /// No description provided for @setupApplyConfigTitle.
  ///
  /// In zh, this message translates to:
  /// **'应用连接配置？'**
  String get setupApplyConfigTitle;

  /// No description provided for @setupApplyConfigMessage.
  ///
  /// In zh, this message translates to:
  /// **'会用新方式重新连接这台手机，打开中的画面和传输可能中断。'**
  String get setupApplyConfigMessage;

  /// No description provided for @setupApplyAndConnect.
  ///
  /// In zh, this message translates to:
  /// **'应用并连接'**
  String get setupApplyAndConnect;

  /// No description provided for @setupPairAndConnect.
  ///
  /// In zh, this message translates to:
  /// **'配对并连接'**
  String get setupPairAndConnect;

  /// No description provided for @setupConnectDevice.
  ///
  /// In zh, this message translates to:
  /// **'连接设备'**
  String get setupConnectDevice;

  /// No description provided for @setupConnectionSettings.
  ///
  /// In zh, this message translates to:
  /// **'连接配置'**
  String get setupConnectionSettings;

  /// No description provided for @setupReauthorize.
  ///
  /// In zh, this message translates to:
  /// **'重新授权'**
  String get setupReauthorize;

  /// No description provided for @setupNearbyDevices.
  ///
  /// In zh, this message translates to:
  /// **'附近设备'**
  String get setupNearbyDevices;

  /// No description provided for @setupNearbyScanning.
  ///
  /// In zh, this message translates to:
  /// **'正在查找附近的手机…'**
  String get setupNearbyScanning;

  /// No description provided for @setupNearbyEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没找到。让手机和这台设备连同一个 Wi-Fi，打开「无线调试」，手机就会出现在这里。'**
  String get setupNearbyEmpty;

  /// No description provided for @setupNearbyNewPhone.
  ///
  /// In zh, this message translates to:
  /// **'新手机 · {tail}'**
  String setupNearbyNewPhone(String tail);

  /// No description provided for @setupNearbyNewPhoneUnnamed.
  ///
  /// In zh, this message translates to:
  /// **'新手机'**
  String get setupNearbyNewPhoneUnnamed;

  /// No description provided for @setupNearbyTapConnect.
  ///
  /// In zh, this message translates to:
  /// **'已添加过，点一下连接'**
  String get setupNearbyTapConnect;

  /// No description provided for @setupNearbyTapEnterCode.
  ///
  /// In zh, this message translates to:
  /// **'手机正在显示配对码，点一下输入'**
  String get setupNearbyTapEnterCode;

  /// No description provided for @setupNearbyTapApprove.
  ///
  /// In zh, this message translates to:
  /// **'点一下，再到手机上点「允许」'**
  String get setupNearbyTapApprove;

  /// No description provided for @setupNearbyNeedsPairing.
  ///
  /// In zh, this message translates to:
  /// **'扫上面的二维码，或点这里输入配对码'**
  String get setupNearbyNeedsPairing;

  /// No description provided for @setupOtherWays.
  ///
  /// In zh, this message translates to:
  /// **'其他方式'**
  String get setupOtherWays;

  /// No description provided for @setupWayQrTitle.
  ///
  /// In zh, this message translates to:
  /// **'扫二维码'**
  String get setupWayQrTitle;

  /// No description provided for @setupWayQrHint.
  ///
  /// In zh, this message translates to:
  /// **'用被控手机的「无线调试」扫码'**
  String get setupWayQrHint;

  /// No description provided for @setupWayUsbTitle.
  ///
  /// In zh, this message translates to:
  /// **'数据线'**
  String get setupWayUsbTitle;

  /// No description provided for @setupWayUsbHint.
  ///
  /// In zh, this message translates to:
  /// **'需要支持数据传输的 USB 线'**
  String get setupWayUsbHint;

  /// No description provided for @setupWayCodeTitle.
  ///
  /// In zh, this message translates to:
  /// **'六位配对码'**
  String get setupWayCodeTitle;

  /// No description provided for @setupWayCodeHint.
  ///
  /// In zh, this message translates to:
  /// **'手机不方便扫码时用'**
  String get setupWayCodeHint;

  /// No description provided for @setupWayIpTitle.
  ///
  /// In zh, this message translates to:
  /// **'IP 地址'**
  String get setupWayIpTitle;

  /// No description provided for @setupWayIpHint.
  ///
  /// In zh, this message translates to:
  /// **'手机在虚拟网络里，或已经开过 IP 连接'**
  String get setupWayIpHint;

  /// No description provided for @setupUsbPageTitle.
  ///
  /// In zh, this message translates to:
  /// **'用数据线连接'**
  String get setupUsbPageTitle;

  /// No description provided for @setupCodePageTitle.
  ///
  /// In zh, this message translates to:
  /// **'用配对码连接'**
  String get setupCodePageTitle;

  /// No description provided for @setupIpPageTitle.
  ///
  /// In zh, this message translates to:
  /// **'用 IP 地址连接'**
  String get setupIpPageTitle;

  /// No description provided for @setupUsbWaitingTitle.
  ///
  /// In zh, this message translates to:
  /// **'插上手机的数据线'**
  String get setupUsbWaitingTitle;

  /// No description provided for @setupUsbWaitingMessage.
  ///
  /// In zh, this message translates to:
  /// **'插好后会自动连接。手机要先打开「USB 调试」。'**
  String get setupUsbWaitingMessage;

  /// No description provided for @setupQrStepOpen.
  ///
  /// In zh, this message translates to:
  /// **'在要控制的手机上打开「设置 › 开发者选项 › 无线调试」'**
  String get setupQrStepOpen;

  /// No description provided for @setupQrStepScan.
  ///
  /// In zh, this message translates to:
  /// **'点「使用二维码配对设备」，扫这个二维码'**
  String get setupQrStepScan;

  /// No description provided for @setupGenerateQr.
  ///
  /// In zh, this message translates to:
  /// **'生成二维码'**
  String get setupGenerateQr;

  /// No description provided for @setupHelpEntry.
  ///
  /// In zh, this message translates to:
  /// **'手机上找不到「无线调试」？'**
  String get setupHelpEntry;

  /// No description provided for @setupHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'打开无线调试'**
  String get setupHelpTitle;

  /// No description provided for @setupHelpStepDeveloper.
  ///
  /// In zh, this message translates to:
  /// **'打开手机「设置」，搜「版本号」，找到后连点 7 次，「开发者选项」就打开了。'**
  String get setupHelpStepDeveloper;

  /// No description provided for @setupHelpStepWireless.
  ///
  /// In zh, this message translates to:
  /// **'在设置中搜索「无线调试」并打开。'**
  String get setupHelpStepWireless;

  /// No description provided for @setupHelpStepPair.
  ///
  /// In zh, this message translates to:
  /// **'点进「无线调试」，选「使用二维码配对设备」扫码，或选「使用配对码配对设备」抄下六位码。'**
  String get setupHelpStepPair;

  /// No description provided for @setupHelpBrands.
  ///
  /// In zh, this message translates to:
  /// **'各品牌不一样的地方'**
  String get setupHelpBrands;

  /// No description provided for @setupHelpXiaomi.
  ///
  /// In zh, this message translates to:
  /// **'小米、红米'**
  String get setupHelpXiaomi;

  /// No description provided for @setupHelpXiaomiNote.
  ///
  /// In zh, this message translates to:
  /// **'连点的是「OS 版本」或「MIUI 版本」。还要打开「USB 调试（安全设置）」，否则只能看画面，不能操作。'**
  String get setupHelpXiaomiNote;

  /// No description provided for @setupHelpOppo.
  ///
  /// In zh, this message translates to:
  /// **'OPPO、一加、真我'**
  String get setupHelpOppo;

  /// No description provided for @setupHelpOppoNote.
  ///
  /// In zh, this message translates to:
  /// **'「版本号」在「关于本机 › 版本信息」里。如果能看画面却点不动，打开「禁止权限监控」。'**
  String get setupHelpOppoNote;

  /// No description provided for @setupHelpVivo.
  ///
  /// In zh, this message translates to:
  /// **'vivo、iQOO'**
  String get setupHelpVivo;

  /// No description provided for @setupHelpVivoNote.
  ///
  /// In zh, this message translates to:
  /// **'连点的是「软件版本号」。如果能看画面却点不动，看看开发者选项里有没有「USB 模拟点击」，有就打开。'**
  String get setupHelpVivoNote;

  /// No description provided for @setupHelpSamsung.
  ///
  /// In zh, this message translates to:
  /// **'三星'**
  String get setupHelpSamsung;

  /// No description provided for @setupHelpSamsungNote.
  ///
  /// In zh, this message translates to:
  /// **'连点的是「编译编号」，在「关于手机 › 软件信息」里。'**
  String get setupHelpSamsungNote;

  /// No description provided for @setupHelpHuawei.
  ///
  /// In zh, this message translates to:
  /// **'华为、荣耀'**
  String get setupHelpHuawei;

  /// No description provided for @setupHelpHuaweiNote.
  ///
  /// In zh, this message translates to:
  /// **'调试开关在「系统和更新 › 开发人员选项」里。'**
  String get setupHelpHuaweiNote;

  /// No description provided for @setupIpHelp.
  ///
  /// In zh, this message translates to:
  /// **'IP 连接帮助'**
  String get setupIpHelp;

  /// No description provided for @setupIpHelpStep1Legacy.
  ///
  /// In zh, this message translates to:
  /// **'先用 USB 完成调试授权，并在设备设置中开启 IP 连接。'**
  String get setupIpHelpStep1Legacy;

  /// No description provided for @setupIpHelpStep1.
  ///
  /// In zh, this message translates to:
  /// **'在手机开发者选项中打开无线调试。'**
  String get setupIpHelpStep1;

  /// No description provided for @setupIpHelpStep2.
  ///
  /// In zh, this message translates to:
  /// **'填写手机连接地址和当前连接端口。'**
  String get setupIpHelpStep2;

  /// No description provided for @setupIpHelpStep3.
  ///
  /// In zh, this message translates to:
  /// **'保持网络可达。未加密的 IP 调试只适用于可信网络。'**
  String get setupIpHelpStep3;

  /// No description provided for @setupPhoneAddress.
  ///
  /// In zh, this message translates to:
  /// **'手机地址'**
  String get setupPhoneAddress;

  /// No description provided for @setupIpOrHost.
  ///
  /// In zh, this message translates to:
  /// **'IP 地址或主机名'**
  String get setupIpOrHost;

  /// No description provided for @setupPairingPort.
  ///
  /// In zh, this message translates to:
  /// **'配对端口'**
  String get setupPairingPort;

  /// No description provided for @setupConnectionPort.
  ///
  /// In zh, this message translates to:
  /// **'连接端口'**
  String get setupConnectionPort;

  /// No description provided for @setupPairingCodeLabel.
  ///
  /// In zh, this message translates to:
  /// **'六位配对码'**
  String get setupPairingCodeLabel;

  /// No description provided for @setupPairingCodeInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入手机上显示的 6 位配对码'**
  String get setupPairingCodeInvalid;

  /// No description provided for @setupPairingCodeHint.
  ///
  /// In zh, this message translates to:
  /// **'在手机的「无线调试」里选「使用配对码配对设备」。地址、端口和六位码都在弹窗里。'**
  String get setupPairingCodeHint;

  /// No description provided for @setupLegacyTcpHint.
  ///
  /// In zh, this message translates to:
  /// **'仅连接已授权的手机。请输入当前连接地址，并在可信网络使用。'**
  String get setupLegacyTcpHint;

  /// No description provided for @setupWirelessHint.
  ///
  /// In zh, this message translates to:
  /// **'填「无线调试」主页的连接地址和端口，别用配对码窗口里的端口。'**
  String get setupWirelessHint;

  /// No description provided for @setupAuthRejectedLegacy.
  ///
  /// In zh, this message translates to:
  /// **'手机上没有允许本机调试。点「重试连接」，再在手机弹窗里点「允许」。'**
  String get setupAuthRejectedLegacy;

  /// No description provided for @setupAuthRejected.
  ///
  /// In zh, this message translates to:
  /// **'手机未授权本机，请重新配对。'**
  String get setupAuthRejected;

  /// No description provided for @setupPairingTimeout.
  ///
  /// In zh, this message translates to:
  /// **'手机没有及时响应。请重新打开配对窗口，使用新显示的端口和配对码。'**
  String get setupPairingTimeout;

  /// No description provided for @setupConnectTimeout.
  ///
  /// In zh, this message translates to:
  /// **'手机没有及时响应。请核对地址和端口，确认两台设备连着同一 Wi-Fi。'**
  String get setupConnectTimeout;

  /// No description provided for @setupPairingAuthFailed.
  ///
  /// In zh, this message translates to:
  /// **'配对失败，请使用手机当前显示的配对端口和配对码。'**
  String get setupPairingAuthFailed;

  /// No description provided for @setupPairingInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'配对中断，请确认手机配对窗口仍开启，然后重试。'**
  String get setupPairingInterrupted;

  /// No description provided for @setupPairingFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法完成配对。请打开手机的配对窗口，核对端口和配对码。'**
  String get setupPairingFailed;

  /// No description provided for @setupConnectFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法连接手机。请确认两台设备连着同一 Wi-Fi，再核对地址和端口。'**
  String get setupConnectFailed;

  /// No description provided for @setupCancellingConnection.
  ///
  /// In zh, this message translates to:
  /// **'正在取消连接'**
  String get setupCancellingConnection;

  /// No description provided for @setupTapAllowOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'请在手机上点「允许」'**
  String get setupTapAllowOnPhone;

  /// No description provided for @setupConnecting.
  ///
  /// In zh, this message translates to:
  /// **'正在连接'**
  String get setupConnecting;

  /// No description provided for @setupCheckConnection.
  ///
  /// In zh, this message translates to:
  /// **'请检查连接'**
  String get setupCheckConnection;

  /// No description provided for @setupConnectionFailed.
  ///
  /// In zh, this message translates to:
  /// **'连接失败'**
  String get setupConnectionFailed;

  /// No description provided for @setupApprovalPrompt.
  ///
  /// In zh, this message translates to:
  /// **'手机正在显示调试授权提示。点「允许」后继续连接；点了拒绝或没看到提示时，点「重新检查」。'**
  String get setupApprovalPrompt;

  /// No description provided for @setupEndingAttempt.
  ///
  /// In zh, this message translates to:
  /// **'正在停止连接'**
  String get setupEndingAttempt;

  /// No description provided for @setupVerifyingConnection.
  ///
  /// In zh, this message translates to:
  /// **'正在确认手机是否连上'**
  String get setupVerifyingConnection;

  /// No description provided for @setupPairingAndLocating.
  ///
  /// In zh, this message translates to:
  /// **'正在配对并查找手机的连接地址'**
  String get setupPairingAndLocating;

  /// No description provided for @setupEstablishing.
  ///
  /// In zh, this message translates to:
  /// **'正在与手机建立连接'**
  String get setupEstablishing;

  /// No description provided for @setupIdentityMismatch.
  ///
  /// In zh, this message translates to:
  /// **'这不是原来那台手机'**
  String get setupIdentityMismatch;

  /// No description provided for @setupConnectedUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认手机是否已连接。'**
  String get setupConnectedUnconfirmed;

  /// No description provided for @setupRecheck.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get setupRecheck;

  /// No description provided for @setupRetryConnection.
  ///
  /// In zh, this message translates to:
  /// **'重试连接'**
  String get setupRetryConnection;

  /// No description provided for @setupGoBackEdit.
  ///
  /// In zh, this message translates to:
  /// **'返回修改'**
  String get setupGoBackEdit;

  /// No description provided for @setupCancelConnection.
  ///
  /// In zh, this message translates to:
  /// **'取消连接'**
  String get setupCancelConnection;

  /// No description provided for @setupNotSavedPhone.
  ///
  /// In zh, this message translates to:
  /// **'这不是已保存的手机。请检查 IP 地址。'**
  String get setupNotSavedPhone;

  /// No description provided for @setupThisDevice.
  ///
  /// In zh, this message translates to:
  /// **'本机'**
  String get setupThisDevice;

  /// No description provided for @setupPhone.
  ///
  /// In zh, this message translates to:
  /// **'手机'**
  String get setupPhone;

  /// No description provided for @setupUsbCheckingSupport.
  ///
  /// In zh, this message translates to:
  /// **'正在检查本机 USB 能力…'**
  String get setupUsbCheckingSupport;

  /// No description provided for @setupUsbUnsupportedTitle.
  ///
  /// In zh, this message translates to:
  /// **'本机不支持 USB 连接'**
  String get setupUsbUnsupportedTitle;

  /// No description provided for @setupUsbUnsupportedMessage.
  ///
  /// In zh, this message translates to:
  /// **'可以通过无线调试连接手机。'**
  String get setupUsbUnsupportedMessage;

  /// No description provided for @setupSwitchToPairingCode.
  ///
  /// In zh, this message translates to:
  /// **'切到配对码'**
  String get setupSwitchToPairingCode;

  /// No description provided for @setupChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检查…'**
  String get setupChecking;

  /// No description provided for @setupCancelling.
  ///
  /// In zh, this message translates to:
  /// **'正在取消…'**
  String get setupCancelling;

  /// No description provided for @setupWaitingCleanup.
  ///
  /// In zh, this message translates to:
  /// **'等待清理完成'**
  String get setupWaitingCleanup;

  /// No description provided for @setupCheckConnectionAction.
  ///
  /// In zh, this message translates to:
  /// **'检查连接'**
  String get setupCheckConnectionAction;

  /// No description provided for @setupUsbChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检查 USB'**
  String get setupUsbChecking;

  /// No description provided for @setupUsbDenied.
  ///
  /// In zh, this message translates to:
  /// **'手机上未允许 USB 调试'**
  String get setupUsbDenied;

  /// No description provided for @setupUsbDetected.
  ///
  /// In zh, this message translates to:
  /// **'已检测到 USB 设备'**
  String get setupUsbDetected;

  /// No description provided for @setupUsbNotDetected.
  ///
  /// In zh, this message translates to:
  /// **'未检测到 USB 设备'**
  String get setupUsbNotDetected;

  /// No description provided for @setupConnectPhone.
  ///
  /// In zh, this message translates to:
  /// **'连接手机'**
  String get setupConnectPhone;

  /// No description provided for @setupUsbApprovalMessage.
  ///
  /// In zh, this message translates to:
  /// **'手机正在显示「允许 USB 调试吗？」。点了拒绝或没看到提示时，点「重新检查」。'**
  String get setupUsbApprovalMessage;

  /// No description provided for @setupUsbCheckingMessage.
  ///
  /// In zh, this message translates to:
  /// **'如果本机或手机弹出授权提示，请点按允许。'**
  String get setupUsbCheckingMessage;

  /// No description provided for @setupUsbDeniedMessage.
  ///
  /// In zh, this message translates to:
  /// **'重新检查后，手机会再次弹出授权提示。'**
  String get setupUsbDeniedMessage;

  /// No description provided for @setupUsbDetectedMessage.
  ///
  /// In zh, this message translates to:
  /// **'请按设备名称和序列号核对手机。'**
  String get setupUsbDetectedMessage;

  /// No description provided for @setupUsbNotDetectedMessage.
  ///
  /// In zh, this message translates to:
  /// **'检查数据线和手机的 USB 调试，再重新检查。'**
  String get setupUsbNotDetectedMessage;

  /// No description provided for @setupUsbIdleMessage.
  ///
  /// In zh, this message translates to:
  /// **'用支持数据传输的 USB 线连接手机。'**
  String get setupUsbIdleMessage;

  /// No description provided for @setupRetryCancel.
  ///
  /// In zh, this message translates to:
  /// **'重试取消'**
  String get setupRetryCancel;

  /// No description provided for @setupCancelCheck.
  ///
  /// In zh, this message translates to:
  /// **'取消本次检查'**
  String get setupCancelCheck;

  /// No description provided for @setupUseWireless.
  ///
  /// In zh, this message translates to:
  /// **'改用无线连接'**
  String get setupUseWireless;

  /// No description provided for @setupUsbDeviceNumbered.
  ///
  /// In zh, this message translates to:
  /// **'USB 设备 {number}'**
  String setupUsbDeviceNumbered(int number);

  /// No description provided for @setupUsbIdentityMismatch.
  ///
  /// In zh, this message translates to:
  /// **'USB连接结果不属于原设备，请重新检查。'**
  String get setupUsbIdentityMismatch;

  /// No description provided for @setupUsbPreviousPending.
  ///
  /// In zh, this message translates to:
  /// **'上一次 USB 连接还没有完全结束。请先检查当前状态。'**
  String get setupUsbPreviousPending;

  /// No description provided for @setupUsbOtherPhone.
  ///
  /// In zh, this message translates to:
  /// **'连接到了另一台手机。请检查 USB 线连接的是哪台手机。'**
  String get setupUsbOtherPhone;

  /// No description provided for @setupUsbAuthFailed.
  ///
  /// In zh, this message translates to:
  /// **'手机上没有允许 USB 调试。点「重新检查」，再在手机弹出的「允许 USB 调试吗？」里点「允许」。'**
  String get setupUsbAuthFailed;

  /// No description provided for @setupUsbConnectFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法通过 USB 连接。请解锁手机，确认 USB 调试已开启。'**
  String get setupUsbConnectFailed;

  /// No description provided for @setupUsbCheckCancelled.
  ///
  /// In zh, this message translates to:
  /// **'检查已取消。'**
  String get setupUsbCheckCancelled;

  /// No description provided for @setupUsbCancelFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法取消 USB 检查。请点「重试取消」。'**
  String get setupUsbCancelFailed;

  /// No description provided for @setupDiscoverFailure.
  ///
  /// In zh, this message translates to:
  /// **'请让手机和本机连着同一 Wi-Fi，并打开手机的无线调试。'**
  String get setupDiscoverFailure;

  /// No description provided for @setupSearchAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新查找'**
  String get setupSearchAgain;

  /// No description provided for @setupEndpointUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'端点未获取'**
  String get setupEndpointUnavailable;

  /// No description provided for @setupAddressChanged.
  ///
  /// In zh, this message translates to:
  /// **'目标设备的网络地址已变化，请重新选择。'**
  String get setupAddressChanged;

  /// No description provided for @setupSwitchConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'切换并连接？'**
  String get setupSwitchConfirmTitle;

  /// No description provided for @setupSwitchConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'将在当前授权设备上开启 {port} 端口，再连接 {address}。当前连接、画面和活动将中断；此方式不使用无线调试加密，仅在可信网络使用。验证成功后才更新设备记录。'**
  String setupSwitchConfirmMessage(String port, String address);

  /// No description provided for @setupSwitchAndConnect.
  ///
  /// In zh, this message translates to:
  /// **'切换并连接'**
  String get setupSwitchAndConnect;

  /// No description provided for @setupSwitchToIpTitle.
  ///
  /// In zh, this message translates to:
  /// **'转为 IP 连接'**
  String get setupSwitchToIpTitle;

  /// No description provided for @setupSwitching.
  ///
  /// In zh, this message translates to:
  /// **'正在切换…'**
  String get setupSwitching;

  /// No description provided for @setupCancelSwitch.
  ///
  /// In zh, this message translates to:
  /// **'取消本次切换'**
  String get setupCancelSwitch;

  /// No description provided for @setupChooseAddressRequired.
  ///
  /// In zh, this message translates to:
  /// **'请选择此设备当前的网络地址'**
  String get setupChooseAddressRequired;

  /// No description provided for @setupTargetAddress.
  ///
  /// In zh, this message translates to:
  /// **'目标设备网络地址'**
  String get setupTargetAddress;

  /// No description provided for @setupNoAddresses.
  ///
  /// In zh, this message translates to:
  /// **'暂无可用地址'**
  String get setupNoAddresses;

  /// No description provided for @setupChooseAddress.
  ///
  /// In zh, this message translates to:
  /// **'选择网络地址'**
  String get setupChooseAddress;

  /// No description provided for @setupNoAddressesNote.
  ///
  /// In zh, this message translates to:
  /// **'此设备当前没有可用的网络地址。连接网络后重新获取。'**
  String get setupNoAddressesNote;

  /// No description provided for @setupLoadingAddresses.
  ///
  /// In zh, this message translates to:
  /// **'正在获取…'**
  String get setupLoadingAddresses;

  /// No description provided for @setupRefreshAddresses.
  ///
  /// In zh, this message translates to:
  /// **'重新获取地址'**
  String get setupRefreshAddresses;

  /// No description provided for @setupSwitchWarning.
  ///
  /// In zh, this message translates to:
  /// **'切换将中断当前连接及活动。仅在可信网络使用。'**
  String get setupSwitchWarning;

  /// No description provided for @setupSwitchedToIp.
  ///
  /// In zh, this message translates to:
  /// **'已转为 IP 连接'**
  String get setupSwitchedToIp;

  /// No description provided for @setupAddressNotFound.
  ///
  /// In zh, this message translates to:
  /// **'无法找到手机的网络地址。请确认手机已连上 Wi-Fi。'**
  String get setupAddressNotFound;

  /// No description provided for @setupInvalidPort.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的连接端口。'**
  String get setupInvalidPort;

  /// No description provided for @setupAddressReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取手机的网络地址。请检查 USB 连接。'**
  String get setupAddressReadFailed;

  /// No description provided for @setupIpSwitchUnverified.
  ///
  /// In zh, this message translates to:
  /// **'尚未验证原设备的 IP 连接，请检查设备连接状态。'**
  String get setupIpSwitchUnverified;

  /// No description provided for @setupSwitchFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法切换到无线连接。请保持 USB 连接并检查手机的 Wi-Fi。'**
  String get setupSwitchFailed;

  /// No description provided for @setupRecordUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'设备记录未确认更新，调试服务可能已重启，请核对连接状态。'**
  String get setupRecordUnconfirmed;

  /// No description provided for @setupSwitchCancelledRestarted.
  ///
  /// In zh, this message translates to:
  /// **'已取消切换。调试服务可能已重启，请核对当前连接状态。'**
  String get setupSwitchCancelledRestarted;

  /// No description provided for @setupSwitchCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消本次切换。'**
  String get setupSwitchCancelled;

  /// No description provided for @setupCancelFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法取消连接。请点「重试取消」。'**
  String get setupCancelFailed;

  /// No description provided for @setupConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'设备连接已变化，请重新获取地址。'**
  String get setupConnectionChanged;

  /// No description provided for @setupAddressReadEnded.
  ///
  /// In zh, this message translates to:
  /// **'本次地址读取已结束。'**
  String get setupAddressReadEnded;

  /// No description provided for @devicesRemovedTitle.
  ///
  /// In zh, this message translates to:
  /// **'这台设备已移除'**
  String get devicesRemovedTitle;

  /// No description provided for @devicesRemovedMessage.
  ///
  /// In zh, this message translates to:
  /// **'它的记录已从本机删除，这里的内容不再可用。需要时可以在设备列表重新添加。'**
  String get devicesRemovedMessage;

  /// 设备卡片按钮：已确认停止连接，正在等待旧连接收尾。
  ///
  /// In zh, this message translates to:
  /// **'正在停止…'**
  String get devicesStopping;

  /// 设备卡片按钮：已确认断开，正在等待旧连接收尾。
  ///
  /// In zh, this message translates to:
  /// **'正在断开…'**
  String get devicesDisconnecting;

  /// No description provided for @setupUsbHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'打开 USB 调试'**
  String get setupUsbHelpTitle;

  /// No description provided for @setupHelpStepUsb.
  ///
  /// In zh, this message translates to:
  /// **'在「开发者选项」中打开「USB 调试」。插好数据线，在手机上允许调试。'**
  String get setupHelpStepUsb;

  /// No description provided for @devicesViewCall.
  ///
  /// In zh, this message translates to:
  /// **'查看来电'**
  String get devicesViewCall;

  /// No description provided for @transfersBatchWarning.
  ///
  /// In zh, this message translates to:
  /// **'本批后续遇到的同名文件也会被替换，无法恢复。'**
  String get transfersBatchWarning;

  /// No description provided for @transfersReplaceBatch.
  ///
  /// In zh, this message translates to:
  /// **'批量替换'**
  String get transfersReplaceBatch;

  /// No description provided for @transfersReplaceMore.
  ///
  /// In zh, this message translates to:
  /// **'处理同名文件…'**
  String get transfersReplaceMore;

  /// No description provided for @transfersResolveConflict.
  ///
  /// In zh, this message translates to:
  /// **'处理同名文件'**
  String get transfersResolveConflict;

  /// No description provided for @filesStorageAvailable.
  ///
  /// In zh, this message translates to:
  /// **'{available} / {total} 可用'**
  String filesStorageAvailable(String available, String total);

  /// No description provided for @filesRefreshNeedsConnection.
  ///
  /// In zh, this message translates to:
  /// **'请确认手机已连接，再刷新这个文件夹。'**
  String get filesRefreshNeedsConnection;

  /// No description provided for @filesOpenLocationFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开这个位置。请检查手机连接后重试。'**
  String get filesOpenLocationFailed;

  /// No description provided for @filesRename.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get filesRename;

  /// No description provided for @filesNameInvalidChars.
  ///
  /// In zh, this message translates to:
  /// **'名称里不能使用 / 或 \\'**
  String get filesNameInvalidChars;

  /// No description provided for @filesSelectionMissing.
  ///
  /// In zh, this message translates to:
  /// **'无法找到所选文件。请刷新列表后重新选择。'**
  String get filesSelectionMissing;

  /// No description provided for @filesSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选择 {count} 项'**
  String filesSelectedCount(int count);

  /// No description provided for @filesTitle.
  ///
  /// In zh, this message translates to:
  /// **'文件'**
  String get filesTitle;

  /// No description provided for @filesExitSelection.
  ///
  /// In zh, this message translates to:
  /// **'退出选择'**
  String get filesExitSelection;

  /// No description provided for @filesDeselectAll.
  ///
  /// In zh, this message translates to:
  /// **'取消全选'**
  String get filesDeselectAll;

  /// No description provided for @filesSelectAll.
  ///
  /// In zh, this message translates to:
  /// **'全选'**
  String get filesSelectAll;

  /// No description provided for @filesRetrieveNeedsReconnect.
  ///
  /// In zh, this message translates to:
  /// **'设备已断开，重连后才能取回原文件'**
  String get filesRetrieveNeedsReconnect;

  /// No description provided for @filesRefreshFolderFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先刷新这个文件夹'**
  String get filesRefreshFolderFirst;

  /// No description provided for @filesSomeSelectedMissing.
  ///
  /// In zh, this message translates to:
  /// **'部分选中的文件已找不到，请重新选择'**
  String get filesSomeSelectedMissing;

  /// No description provided for @filesSelectFilesFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先选择文件'**
  String get filesSelectFilesFirst;

  /// No description provided for @filesSelectionNotRetrievable.
  ///
  /// In zh, this message translates to:
  /// **'所选内容暂不可取回'**
  String get filesSelectionNotRetrievable;

  /// No description provided for @filesDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除 {count} 项？'**
  String filesDeleteTitle(int count);

  /// No description provided for @filesDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'将从 {device} 的 {path} 删除所选内容。删除后无法在本机恢复。'**
  String filesDeleteMessage(String device, String path);

  /// No description provided for @filesDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除 {count} 项'**
  String filesDeleteConfirm(int count);

  /// No description provided for @filesDeleteNeedsReconnect.
  ///
  /// In zh, this message translates to:
  /// **'设备已断开，重连后才能删除'**
  String get filesDeleteNeedsReconnect;

  /// No description provided for @filesSend.
  ///
  /// In zh, this message translates to:
  /// **'发送'**
  String get filesSend;

  /// No description provided for @filesSendToPhone.
  ///
  /// In zh, this message translates to:
  /// **'发送到手机'**
  String get filesSendToPhone;

  /// No description provided for @filesMore.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get filesMore;

  /// No description provided for @filesMoreActions.
  ///
  /// In zh, this message translates to:
  /// **'更多文件操作'**
  String get filesMoreActions;

  /// No description provided for @filesSelect.
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get filesSelect;

  /// No description provided for @filesOpen.
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get filesOpen;

  /// No description provided for @filesRetrieveTo.
  ///
  /// In zh, this message translates to:
  /// **'取回到…'**
  String get filesRetrieveTo;

  /// No description provided for @filesRetrieving.
  ///
  /// In zh, this message translates to:
  /// **'正在取回 {count} 项'**
  String filesRetrieving(int count);

  /// No description provided for @filesSavedTo.
  ///
  /// In zh, this message translates to:
  /// **'已保存到「{folder}」'**
  String filesSavedTo(String folder);

  /// No description provided for @filesSendingTo.
  ///
  /// In zh, this message translates to:
  /// **'正在发送 {count} 项到「{folder}」'**
  String filesSendingTo(int count, String folder);

  /// No description provided for @filesSentTo.
  ///
  /// In zh, this message translates to:
  /// **'已发送到手机的「{folder}」'**
  String filesSentTo(String folder);

  /// No description provided for @filesViewTransfer.
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get filesViewTransfer;

  /// No description provided for @filesHandle.
  ///
  /// In zh, this message translates to:
  /// **'处理'**
  String get filesHandle;

  /// No description provided for @filesTransferNeedsChoice.
  ///
  /// In zh, this message translates to:
  /// **'已有同名文件，等你选择怎么处理。'**
  String get filesTransferNeedsChoice;

  /// No description provided for @filesTransferUnfinished.
  ///
  /// In zh, this message translates to:
  /// **'有 {count} 项没有传完'**
  String filesTransferUnfinished(int count);

  /// No description provided for @filesRevealMac.
  ///
  /// In zh, this message translates to:
  /// **'在访达中显示'**
  String get filesRevealMac;

  /// No description provided for @filesRevealWindows.
  ///
  /// In zh, this message translates to:
  /// **'在文件夹中显示'**
  String get filesRevealWindows;

  /// No description provided for @filesRevealFolder.
  ///
  /// In zh, this message translates to:
  /// **'打开文件夹'**
  String get filesRevealFolder;

  /// No description provided for @filesOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'没有能打开这个文件的应用。'**
  String get filesOpenFailed;

  /// No description provided for @filesStagedNeedsSave.
  ///
  /// In zh, this message translates to:
  /// **'未能保存全部内容。可在传输记录中为未保存的项目另选位置。'**
  String get filesStagedNeedsSave;

  /// No description provided for @filesDownloads.
  ///
  /// In zh, this message translates to:
  /// **'下载'**
  String get filesDownloads;

  /// No description provided for @filesFilesApp.
  ///
  /// In zh, this message translates to:
  /// **'文件 App'**
  String get filesFilesApp;

  /// No description provided for @filesNewFolder.
  ///
  /// In zh, this message translates to:
  /// **'新建文件夹'**
  String get filesNewFolder;

  /// No description provided for @filesFolderName.
  ///
  /// In zh, this message translates to:
  /// **'文件夹名称'**
  String get filesFolderName;

  /// No description provided for @filesCreate.
  ///
  /// In zh, this message translates to:
  /// **'创建'**
  String get filesCreate;

  /// No description provided for @filesFolderNameInvalidChars.
  ///
  /// In zh, this message translates to:
  /// **'文件夹名称里不能使用 / 或 \\'**
  String get filesFolderNameInvalidChars;

  /// No description provided for @filesRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get filesRefresh;

  /// No description provided for @filesDirectoryReadFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'无法读取这个目录'**
  String get filesDirectoryReadFailedTitle;

  /// No description provided for @filesFolderReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取这个文件夹。请检查手机连接后重试。'**
  String get filesFolderReadFailed;

  /// No description provided for @filesRecheck.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get filesRecheck;

  /// No description provided for @filesDisconnectedKeptState.
  ///
  /// In zh, this message translates to:
  /// **'手机已断开。已保留当前文件和选择，重新连接并刷新后可继续操作。'**
  String get filesDisconnectedKeptState;

  /// No description provided for @filesRefreshFailedStale.
  ///
  /// In zh, this message translates to:
  /// **'无法刷新文件夹。这里显示的是上次读取的内容。请刷新后再操作。'**
  String get filesRefreshFailedStale;

  /// No description provided for @filesSelectionPartlyMissing.
  ///
  /// In zh, this message translates to:
  /// **'部分选中的文件已找不到。请重新全选当前列表，或退出选择后刷新。'**
  String get filesSelectionPartlyMissing;

  /// No description provided for @filesSearchFiles.
  ///
  /// In zh, this message translates to:
  /// **'搜索文件'**
  String get filesSearchFiles;

  /// No description provided for @filesSearchThisFolder.
  ///
  /// In zh, this message translates to:
  /// **'搜索此目录'**
  String get filesSearchThisFolder;

  /// No description provided for @filesPhoneStorage.
  ///
  /// In zh, this message translates to:
  /// **'手机存储'**
  String get filesPhoneStorage;

  /// No description provided for @filesLoadedScope.
  ///
  /// In zh, this message translates to:
  /// **'当前已加载 {loaded} 项；仅操作已加载范围，未检查内容不纳入全选。'**
  String filesLoadedScope(int loaded);

  /// No description provided for @filesLoadedScopeWithTotal.
  ///
  /// In zh, this message translates to:
  /// **'当前已加载 {loaded} 项，已知共 {total} 项；仅操作已加载范围，未检查内容不纳入全选。'**
  String filesLoadedScopeWithTotal(int loaded, int total);

  /// No description provided for @filesNoMatchesInFolder.
  ///
  /// In zh, this message translates to:
  /// **'当前目录没有匹配内容'**
  String get filesNoMatchesInFolder;

  /// No description provided for @filesFolderEmpty.
  ///
  /// In zh, this message translates to:
  /// **'这个目录是空的'**
  String get filesFolderEmpty;

  /// No description provided for @filesNothingToShow.
  ///
  /// In zh, this message translates to:
  /// **'目录中没有可显示内容'**
  String get filesNothingToShow;

  /// No description provided for @filesTypeFilterHint.
  ///
  /// In zh, this message translates to:
  /// **'文件类型只筛选当前目录中的文件；文件夹仍按原顺序显示。'**
  String get filesTypeFilterHint;

  /// No description provided for @filesEmptySendHint.
  ///
  /// In zh, this message translates to:
  /// **'发送本机文件到 {path}，或新建文件夹。'**
  String filesEmptySendHint(String path);

  /// No description provided for @filesClearFilter.
  ///
  /// In zh, this message translates to:
  /// **'清除筛选'**
  String get filesClearFilter;

  /// No description provided for @filesSendFiles.
  ///
  /// In zh, this message translates to:
  /// **'发送文件'**
  String get filesSendFiles;

  /// No description provided for @filesSendFolder.
  ///
  /// In zh, this message translates to:
  /// **'发送文件夹'**
  String get filesSendFolder;

  /// No description provided for @filesSendDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'手机没有连接，连上后再发送。'**
  String get filesSendDisconnected;

  /// No description provided for @filesSendFailed.
  ///
  /// In zh, this message translates to:
  /// **'没能开始发送。请检查手机连接后重试。'**
  String get filesSendFailed;

  /// No description provided for @filesDropToSend.
  ///
  /// In zh, this message translates to:
  /// **'松开后发送到「{folder}」'**
  String filesDropToSend(String folder);

  /// No description provided for @filesDropToDownloads.
  ///
  /// In zh, this message translates to:
  /// **'仅保存到 {name} · 下载'**
  String filesDropToDownloads(String name);

  /// No description provided for @filesNoFilesOfType.
  ///
  /// In zh, this message translates to:
  /// **'当前目录没有{kind, select, documents{文档} images{图片} videos{视频} audio{音频} other{全部}}文件。文件夹不受文件类型筛选影响。'**
  String filesNoFilesOfType(String kind);

  /// No description provided for @filesTypeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get filesTypeAll;

  /// No description provided for @filesTypeDocuments.
  ///
  /// In zh, this message translates to:
  /// **'文档'**
  String get filesTypeDocuments;

  /// No description provided for @filesTypeImages.
  ///
  /// In zh, this message translates to:
  /// **'图片'**
  String get filesTypeImages;

  /// No description provided for @filesTypeVideos.
  ///
  /// In zh, this message translates to:
  /// **'视频'**
  String get filesTypeVideos;

  /// No description provided for @filesTypeAudio.
  ///
  /// In zh, this message translates to:
  /// **'音频'**
  String get filesTypeAudio;

  /// No description provided for @filesShareUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'本机无法直接分享。你可以先取回并保存原文件。'**
  String get filesShareUnsupported;

  /// No description provided for @filesRetrieveDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'设备已断开，请重连后再取回原文件。'**
  String get filesRetrieveDisconnected;

  /// No description provided for @filesChooseSaveLocation.
  ///
  /// In zh, this message translates to:
  /// **'选择保存位置'**
  String get filesChooseSaveLocation;

  /// No description provided for @filesSomeCantOpen.
  ///
  /// In zh, this message translates to:
  /// **'部分选中的文件无法打开。请换个文件再试。'**
  String get filesSomeCantOpen;

  /// No description provided for @filesRetrieveStartFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法开始取回文件。请检查手机连接后重试。'**
  String get filesRetrieveStartFailed;

  /// No description provided for @filesActionUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认文件操作是否完成。请刷新列表后查看结果。'**
  String get filesActionUnconfirmed;

  /// No description provided for @filesChooseTargetFolder.
  ///
  /// In zh, this message translates to:
  /// **'选择目标目录'**
  String get filesChooseTargetFolder;

  /// No description provided for @filesUseThisFolder.
  ///
  /// In zh, this message translates to:
  /// **'使用此目录'**
  String get filesUseThisFolder;

  /// No description provided for @filesCantVerifyFolder.
  ///
  /// In zh, this message translates to:
  /// **'无法核验当前目录。请刷新后再选择。'**
  String get filesCantVerifyFolder;

  /// No description provided for @filesRefreshFolder.
  ///
  /// In zh, this message translates to:
  /// **'刷新目录'**
  String get filesRefreshFolder;

  /// No description provided for @filesFoldersIn.
  ///
  /// In zh, this message translates to:
  /// **'{folder} 中的文件夹'**
  String filesFoldersIn(String folder);

  /// No description provided for @filesNoSubfolders.
  ///
  /// In zh, this message translates to:
  /// **'此目录没有子文件夹'**
  String get filesNoSubfolders;

  /// No description provided for @filesFolderReadFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'无法读取这个文件夹'**
  String get filesFolderReadFailedTitle;

  /// No description provided for @filesCheckConnectionRetry.
  ///
  /// In zh, this message translates to:
  /// **'请检查手机连接后重试。'**
  String get filesCheckConnectionRetry;

  /// No description provided for @filesWillSendTo.
  ///
  /// In zh, this message translates to:
  /// **'目标为 {device} 的 {path}。返回预览后再发送。'**
  String filesWillSendTo(String device, String path);

  /// No description provided for @filesKindPdf.
  ///
  /// In zh, this message translates to:
  /// **'PDF 文件'**
  String get filesKindPdf;

  /// No description provided for @filesKindArchive.
  ///
  /// In zh, this message translates to:
  /// **'压缩包'**
  String get filesKindArchive;

  /// No description provided for @filesKindVideo.
  ///
  /// In zh, this message translates to:
  /// **'视频'**
  String get filesKindVideo;

  /// No description provided for @filesKindVideoWithExtension.
  ///
  /// In zh, this message translates to:
  /// **'{extension} 视频'**
  String filesKindVideoWithExtension(String extension);

  /// No description provided for @filesKindAudio.
  ///
  /// In zh, this message translates to:
  /// **'音频'**
  String get filesKindAudio;

  /// No description provided for @filesKindImage.
  ///
  /// In zh, this message translates to:
  /// **'图片'**
  String get filesKindImage;

  /// No description provided for @filesKindFile.
  ///
  /// In zh, this message translates to:
  /// **'文件'**
  String get filesKindFile;

  /// No description provided for @filesKindFileWithExtension.
  ///
  /// In zh, this message translates to:
  /// **'{extension} 文件'**
  String filesKindFileWithExtension(String extension);

  /// No description provided for @filesDetailsTitle.
  ///
  /// In zh, this message translates to:
  /// **'文件详情'**
  String get filesDetailsTitle;

  /// No description provided for @filesRetrieveOriginal.
  ///
  /// In zh, this message translates to:
  /// **'取回'**
  String get filesRetrieveOriginal;

  /// No description provided for @filesShare.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get filesShare;

  /// No description provided for @filesSize.
  ///
  /// In zh, this message translates to:
  /// **'大小'**
  String get filesSize;

  /// No description provided for @filesModified.
  ///
  /// In zh, this message translates to:
  /// **'修改时间'**
  String get filesModified;

  /// No description provided for @filesSourceDevice.
  ///
  /// In zh, this message translates to:
  /// **'来源设备'**
  String get filesSourceDevice;

  /// No description provided for @filesLocation.
  ///
  /// In zh, this message translates to:
  /// **'文件位置'**
  String get filesLocation;

  /// No description provided for @filesStopping.
  ///
  /// In zh, this message translates to:
  /// **'正在停止…'**
  String get filesStopping;

  /// No description provided for @filesSearchStarting.
  ///
  /// In zh, this message translates to:
  /// **'正在开始搜索…'**
  String get filesSearchStarting;

  /// No description provided for @filesStopSearch.
  ///
  /// In zh, this message translates to:
  /// **'停止搜索'**
  String get filesStopSearch;

  /// No description provided for @filesSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get filesSearch;

  /// No description provided for @filesFileName.
  ///
  /// In zh, this message translates to:
  /// **'文件名称'**
  String get filesFileName;

  /// No description provided for @filesFileNameHint.
  ///
  /// In zh, this message translates to:
  /// **'输入文件名'**
  String get filesFileNameHint;

  /// No description provided for @filesSearchTooLong.
  ///
  /// In zh, this message translates to:
  /// **'搜索内容太长，请缩短文件名。'**
  String get filesSearchTooLong;

  /// No description provided for @filesRefreshSearchResults.
  ///
  /// In zh, this message translates to:
  /// **'刷新搜索结果'**
  String get filesRefreshSearchResults;

  /// No description provided for @filesSearchEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'在手机文件中查找'**
  String get filesSearchEmptyTitle;

  /// No description provided for @filesSearchEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'只找视频时，选「视频」就能搜索，文件名可以留空。'**
  String get filesSearchEmptyMessage;

  /// No description provided for @filesSearchLocationFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法搜索这个位置。请检查手机上的文件访问权限。'**
  String get filesSearchLocationFailed;

  /// No description provided for @filesNoMatchingFiles.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的文件'**
  String get filesNoMatchingFiles;

  /// No description provided for @filesNoMatchesInScope.
  ///
  /// In zh, this message translates to:
  /// **'已检查范围内没有匹配结果'**
  String get filesNoMatchesInScope;

  /// No description provided for @filesInternalStorage.
  ///
  /// In zh, this message translates to:
  /// **'内部储存'**
  String get filesInternalStorage;

  /// No description provided for @filesCurrentFolderAndSubfolders.
  ///
  /// In zh, this message translates to:
  /// **'当前目录及子目录'**
  String get filesCurrentFolderAndSubfolders;

  /// No description provided for @filesCurrentFolderAndItsSubfolders.
  ///
  /// In zh, this message translates to:
  /// **'当前及其子目录'**
  String get filesCurrentFolderAndItsSubfolders;

  /// No description provided for @filesSearchCompleted.
  ///
  /// In zh, this message translates to:
  /// **'找到 {count} 项'**
  String filesSearchCompleted(int count);

  /// No description provided for @filesSearchPartial.
  ///
  /// In zh, this message translates to:
  /// **'仅完成部分搜索 · 找到 {count} 项'**
  String filesSearchPartial(int count);

  /// No description provided for @filesSearchCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已停止 · 保留 {count} 项'**
  String filesSearchCancelled(int count);

  /// No description provided for @filesSearchInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'连接断开 · 保留 {count} 项，重连后自动重新搜索'**
  String filesSearchInterrupted(int count);

  /// No description provided for @filesSearchFailed.
  ///
  /// In zh, this message translates to:
  /// **'搜索未完成 · 找到 {count} 项'**
  String filesSearchFailed(int count);

  /// No description provided for @filesSearchRunning.
  ///
  /// In zh, this message translates to:
  /// **'搜索中 · 已找到 {count} 项'**
  String filesSearchRunning(int count);

  /// No description provided for @filesSearchChecked.
  ///
  /// In zh, this message translates to:
  /// **'{scope} · 已检查 {folders} 个文件夹 / {entries} 项'**
  String filesSearchChecked(String scope, String folders, String entries);

  /// No description provided for @filesSearchCheckingPath.
  ///
  /// In zh, this message translates to:
  /// **'正在检查 {path}'**
  String filesSearchCheckingPath(String path);

  /// No description provided for @filesSearchResultsGrow.
  ///
  /// In zh, this message translates to:
  /// **'结果会随检查范围逐步增加。'**
  String get filesSearchResultsGrow;

  /// No description provided for @filesSearchSkippedRestUnsearched.
  ///
  /// In zh, this message translates to:
  /// **'跳过 {count} 个无权限目录；其余目录未搜索。'**
  String filesSearchSkippedRestUnsearched(int count);

  /// No description provided for @filesSearchSkippedIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'跳过 {count} 个无权限目录；结果不完整。'**
  String filesSearchSkippedIncomplete(int count);

  /// No description provided for @filesSearchRestUnsearched.
  ///
  /// In zh, this message translates to:
  /// **'其余目录未搜索。'**
  String get filesSearchRestUnsearched;

  /// No description provided for @filesSearchIssues.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个文件或文件夹无法搜索，结果可能不完整。'**
  String filesSearchIssues(int count);

  /// No description provided for @filesSearchCriteriaChanged.
  ///
  /// In zh, this message translates to:
  /// **'条件已修改。以下是上次条件的结果，点击搜索更新。'**
  String get filesSearchCriteriaChanged;

  /// No description provided for @filesSearchCriteriaChangedFrom.
  ///
  /// In zh, this message translates to:
  /// **'条件已修改。以下仍为「{previous}」的结果，点击搜索更新。'**
  String filesSearchCriteriaChangedFrom(String previous);

  /// No description provided for @filesCurrentFolderStorageRoot.
  ///
  /// In zh, this message translates to:
  /// **'当前目录：手机存储 /'**
  String get filesCurrentFolderStorageRoot;

  /// No description provided for @filesCurrentFolderPath.
  ///
  /// In zh, this message translates to:
  /// **'当前目录：{path} /'**
  String filesCurrentFolderPath(String path);

  /// No description provided for @filesTypeAllTypes.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get filesTypeAllTypes;

  /// No description provided for @filesTypeArchives.
  ///
  /// In zh, this message translates to:
  /// **'压缩包'**
  String get filesTypeArchives;

  /// No description provided for @filesTypeFolders.
  ///
  /// In zh, this message translates to:
  /// **'文件夹'**
  String get filesTypeFolders;

  /// No description provided for @filesChooseFileType.
  ///
  /// In zh, this message translates to:
  /// **'选择文件类型'**
  String get filesChooseFileType;

  /// No description provided for @filesDeviceRoot.
  ///
  /// In zh, this message translates to:
  /// **'设备根目录'**
  String get filesDeviceRoot;

  /// No description provided for @filesUnnamedFile.
  ///
  /// In zh, this message translates to:
  /// **'未命名文件'**
  String get filesUnnamedFile;

  /// No description provided for @filesCurrentFolderLabel.
  ///
  /// In zh, this message translates to:
  /// **'当前目录 · {directory}'**
  String filesCurrentFolderLabel(String directory);

  /// No description provided for @filesDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get filesDelete;

  /// No description provided for @filesSwitchToList.
  ///
  /// In zh, this message translates to:
  /// **'切换为列表'**
  String get filesSwitchToList;

  /// No description provided for @filesSwitchToGrid.
  ///
  /// In zh, this message translates to:
  /// **'切换为宫格'**
  String get filesSwitchToGrid;

  /// No description provided for @filesSelectItem.
  ///
  /// In zh, this message translates to:
  /// **'选择此项'**
  String get filesSelectItem;

  /// No description provided for @filesViewAndSort.
  ///
  /// In zh, this message translates to:
  /// **'视图与排序'**
  String get filesViewAndSort;

  /// No description provided for @filesSort.
  ///
  /// In zh, this message translates to:
  /// **'排序'**
  String get filesSort;

  /// No description provided for @filesSortName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get filesSortName;

  /// No description provided for @filesSortType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get filesSortType;

  /// No description provided for @filesOrder.
  ///
  /// In zh, this message translates to:
  /// **'顺序'**
  String get filesOrder;

  /// No description provided for @filesAscending.
  ///
  /// In zh, this message translates to:
  /// **'升序'**
  String get filesAscending;

  /// No description provided for @filesDescending.
  ///
  /// In zh, this message translates to:
  /// **'降序'**
  String get filesDescending;

  /// No description provided for @filesLayout.
  ///
  /// In zh, this message translates to:
  /// **'布局'**
  String get filesLayout;

  /// No description provided for @filesList.
  ///
  /// In zh, this message translates to:
  /// **'列表'**
  String get filesList;

  /// No description provided for @filesGrid.
  ///
  /// In zh, this message translates to:
  /// **'宫格'**
  String get filesGrid;

  /// No description provided for @filesInternalStorageShort.
  ///
  /// In zh, this message translates to:
  /// **'内部存储'**
  String get filesInternalStorageShort;

  /// No description provided for @filesImportReadyTitle.
  ///
  /// In zh, this message translates to:
  /// **'准备发送一个文件夹'**
  String get filesImportReadyTitle;

  /// No description provided for @filesImportReadTitle.
  ///
  /// In zh, this message translates to:
  /// **'已读取的文件夹'**
  String get filesImportReadTitle;

  /// No description provided for @filesImportChooseHint.
  ///
  /// In zh, this message translates to:
  /// **'先选择本机文件夹。开始前会读取并列出文件、子文件夹和无法发送的项目。'**
  String get filesImportChooseHint;

  /// No description provided for @filesImportReviewHint.
  ///
  /// In zh, this message translates to:
  /// **'核对实际文件、子文件夹和无法读取的项目后，再发送到手机。'**
  String get filesImportReviewHint;

  /// No description provided for @filesChooseFolder.
  ///
  /// In zh, this message translates to:
  /// **'选择文件夹'**
  String get filesChooseFolder;

  /// No description provided for @filesChooseFolderAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新选择文件夹'**
  String get filesChooseFolderAgain;

  /// No description provided for @filesImportStructureNote.
  ///
  /// In zh, this message translates to:
  /// **'保留目录结构与空文件夹；符号链接不会跟随。'**
  String get filesImportStructureNote;

  /// No description provided for @filesSendTo.
  ///
  /// In zh, this message translates to:
  /// **'发送到'**
  String get filesSendTo;

  /// No description provided for @filesWaitingForSystemRead.
  ///
  /// In zh, this message translates to:
  /// **'正在等待系统选择或读取实际内容…'**
  String get filesWaitingForSystemRead;

  /// No description provided for @filesCancelling.
  ///
  /// In zh, this message translates to:
  /// **'正在取消…'**
  String get filesCancelling;

  /// No description provided for @filesCancelRead.
  ///
  /// In zh, this message translates to:
  /// **'取消本次读取'**
  String get filesCancelRead;

  /// No description provided for @filesImportPartial.
  ///
  /// In zh, this message translates to:
  /// **'部分内容已取回，请先核对'**
  String get filesImportPartial;

  /// No description provided for @filesImportStaged.
  ///
  /// In zh, this message translates to:
  /// **'已取回本机暂存，尚未发送'**
  String get filesImportStaged;

  /// No description provided for @filesImportCancelled.
  ///
  /// In zh, this message translates to:
  /// **'本次选择已取消'**
  String get filesImportCancelled;

  /// No description provided for @filesImportNothing.
  ///
  /// In zh, this message translates to:
  /// **'尚未取得可发送内容'**
  String get filesImportNothing;

  /// No description provided for @filesContentSummary.
  ///
  /// In zh, this message translates to:
  /// **'{files} 个文件 · {folders} 个文件夹 · {size}'**
  String filesContentSummary(int files, int folders, String size);

  /// No description provided for @filesSkippedCount.
  ///
  /// In zh, this message translates to:
  /// **'跳过 {count} 项'**
  String filesSkippedCount(int count);

  /// No description provided for @filesSendLocation.
  ///
  /// In zh, this message translates to:
  /// **'发送位置：{target}'**
  String filesSendLocation(String target);

  /// No description provided for @filesImportInvalid.
  ///
  /// In zh, this message translates to:
  /// **'系统未提供有效的文件夹名称、路径或可发送内容，请重新选择。'**
  String get filesImportInvalid;

  /// No description provided for @filesImportConfirmPartial.
  ///
  /// In zh, this message translates to:
  /// **'我已核对，只发送已取回的内容'**
  String get filesImportConfirmPartial;

  /// No description provided for @filesStartingTransfer.
  ///
  /// In zh, this message translates to:
  /// **'正在建立传输…'**
  String get filesStartingTransfer;

  /// No description provided for @filesSendReviewed.
  ///
  /// In zh, this message translates to:
  /// **'发送已核对的内容'**
  String get filesSendReviewed;

  /// No description provided for @filesSendThisFolder.
  ///
  /// In zh, this message translates to:
  /// **'发送此文件夹'**
  String get filesSendThisFolder;

  /// No description provided for @filesSendThisFolderQuestion.
  ///
  /// In zh, this message translates to:
  /// **'发送此文件夹？'**
  String get filesSendThisFolderQuestion;

  /// No description provided for @filesSendFolderMessage.
  ///
  /// In zh, this message translates to:
  /// **'将「{name}」发送到 {device} 的 {target}。同名内容逐项确认，不会自动覆盖。'**
  String filesSendFolderMessage(String name, String device, String target);

  /// No description provided for @filesConfirmSend.
  ///
  /// In zh, this message translates to:
  /// **'确认发送'**
  String get filesConfirmSend;

  /// No description provided for @filesItemUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'系统无法读取此项。请重新选择文件。'**
  String get filesItemUnreadable;

  /// No description provided for @filesChooseFolderToSend.
  ///
  /// In zh, this message translates to:
  /// **'选择发送的文件夹'**
  String get filesChooseFolderToSend;

  /// No description provided for @filesSelectedUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取所选文件。请在系统文件选择器中重新选择。'**
  String get filesSelectedUnreadable;

  /// No description provided for @filesSystemCopy.
  ///
  /// In zh, this message translates to:
  /// **'系统副本'**
  String get filesSystemCopy;

  /// No description provided for @filesDeliveryStaged.
  ///
  /// In zh, this message translates to:
  /// **'已取回本机暂存'**
  String get filesDeliveryStaged;

  /// No description provided for @filesDeliveryStaging.
  ///
  /// In zh, this message translates to:
  /// **'正在取回本机暂存'**
  String get filesDeliveryStaging;

  /// No description provided for @filesDeliveryPending.
  ///
  /// In zh, this message translates to:
  /// **'尚未开始'**
  String get filesDeliveryPending;

  /// No description provided for @filesDeliveryComplete.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get filesDeliveryComplete;

  /// No description provided for @filesDeliveryAttention.
  ///
  /// In zh, this message translates to:
  /// **'需要确认'**
  String get filesDeliveryAttention;

  /// No description provided for @filesDeliverySemantics.
  ///
  /// In zh, this message translates to:
  /// **'{source}，{stage}，{system}{state}'**
  String filesDeliverySemantics(
    String source,
    String stage,
    String system,
    String state,
  );

  /// No description provided for @filesLocalStaging.
  ///
  /// In zh, this message translates to:
  /// **'本机暂存'**
  String get filesLocalStaging;

  /// No description provided for @filesSourcePhone.
  ///
  /// In zh, this message translates to:
  /// **'手机'**
  String get filesSourcePhone;

  /// No description provided for @filesShareRoute.
  ///
  /// In zh, this message translates to:
  /// **'{source} → 本机暂存 → 接收应用'**
  String filesShareRoute(String source);

  /// No description provided for @filesShareNotSavedNote.
  ///
  /// In zh, this message translates to:
  /// **'原文件尚未保存到系统位置。选择接收应用后，系统会交给它一份副本。'**
  String get filesShareNotSavedNote;

  /// No description provided for @filesShareSheetUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'此系统不支持文件分享面板，请使用保存到系统位置。'**
  String get filesShareSheetUnsupported;

  /// No description provided for @filesShareFolderUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前系统分享不支持直接交付文件夹，请返回手机选择单个文件或使用已有传输方式。'**
  String get filesShareFolderUnsupported;

  /// No description provided for @filesTempFileUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'临时文件已不可用。请从手机重新取回。'**
  String get filesTempFileUnavailable;

  /// No description provided for @filesShareAgainConfirm.
  ///
  /// In zh, this message translates to:
  /// **'我已在接收应用核对，仍需再次分享'**
  String get filesShareAgainConfirm;

  /// No description provided for @filesShareUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认分享是否完成。请先查看接收文件的应用。'**
  String get filesShareUnconfirmed;

  /// No description provided for @filesOpeningShare.
  ///
  /// In zh, this message translates to:
  /// **'正在打开系统分享…'**
  String get filesOpeningShare;

  /// No description provided for @filesShareAgain.
  ///
  /// In zh, this message translates to:
  /// **'再次系统分享'**
  String get filesShareAgain;

  /// No description provided for @filesSystemShare.
  ///
  /// In zh, this message translates to:
  /// **'系统分享'**
  String get filesSystemShare;

  /// No description provided for @filesShareUnsupportedSave.
  ///
  /// In zh, this message translates to:
  /// **'此系统不支持文件分享，请选择保存到系统位置。'**
  String get filesShareUnsupportedSave;

  /// No description provided for @filesShareRetained.
  ///
  /// In zh, this message translates to:
  /// **'原文件已保留，请返回传输详情继续分享。'**
  String get filesShareRetained;

  /// No description provided for @filesShareDelivered.
  ///
  /// In zh, this message translates to:
  /// **'文件已交给所选应用。请打开该应用查看。'**
  String get filesShareDelivered;

  /// No description provided for @filesShareDismissed.
  ///
  /// In zh, this message translates to:
  /// **'已关闭系统分享，原文件暂存仍保留。'**
  String get filesShareDismissed;

  /// No description provided for @filesShareUnconfirmedOpen.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认分享是否完成。请先打开接收文件的应用查看。'**
  String get filesShareUnconfirmedOpen;

  /// No description provided for @filesConflictReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取同名文件的处理结果。请重新检查。'**
  String get filesConflictReadFailed;

  /// No description provided for @filesConflictUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认同名文件是否已处理。请先检查结果。'**
  String get filesConflictUnconfirmed;

  /// No description provided for @filesConflictTitle.
  ///
  /// In zh, this message translates to:
  /// **'存在同名项目'**
  String get filesConflictTitle;

  /// No description provided for @filesConflictKeepBothNote.
  ///
  /// In zh, this message translates to:
  /// **'保留两份时会为本次文件生成新名称。'**
  String get filesConflictKeepBothNote;

  /// No description provided for @filesConflictApplyToRest.
  ///
  /// In zh, this message translates to:
  /// **'应用于本次保存的后续同名项目'**
  String get filesConflictApplyToRest;

  /// No description provided for @filesKeepBoth.
  ///
  /// In zh, this message translates to:
  /// **'保留两份'**
  String get filesKeepBoth;

  /// No description provided for @filesSkipItem.
  ///
  /// In zh, this message translates to:
  /// **'跳过此项'**
  String get filesSkipItem;

  /// No description provided for @filesCancelSave.
  ///
  /// In zh, this message translates to:
  /// **'取消本次保存'**
  String get filesCancelSave;

  /// No description provided for @filesChooseSaveLocationFor.
  ///
  /// In zh, this message translates to:
  /// **'选择保存 {name} 的位置'**
  String filesChooseSaveLocationFor(String name);

  /// No description provided for @transfersNameGroup.
  ///
  /// In zh, this message translates to:
  /// **'{name} 等 {count} 项'**
  String transfersNameGroup(String name, int count);

  /// No description provided for @transfersNameBatch.
  ///
  /// In zh, this message translates to:
  /// **'{name} · {count} 项'**
  String transfersNameBatch(String name, int count);

  /// No description provided for @transfersClearTitle.
  ///
  /// In zh, this message translates to:
  /// **'清空已结束的传输记录？'**
  String get transfersClearTitle;

  /// No description provided for @transfersClearMessage.
  ///
  /// In zh, this message translates to:
  /// **'手机原件、本机已保存文件和已取回的暂存文件都会保留。'**
  String get transfersClearMessage;

  /// No description provided for @transfersClear.
  ///
  /// In zh, this message translates to:
  /// **'清空记录'**
  String get transfersClear;

  /// No description provided for @transfersClearFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法清空传输记录。请刷新列表后再试。'**
  String get transfersClearFailed;

  /// No description provided for @transfersActive.
  ///
  /// In zh, this message translates to:
  /// **'传输中'**
  String get transfersActive;

  /// No description provided for @transfersFinished.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get transfersFinished;

  /// No description provided for @transfersNoFinished.
  ///
  /// In zh, this message translates to:
  /// **'暂无已结束的传输'**
  String get transfersNoFinished;

  /// No description provided for @transfersNoActive.
  ///
  /// In zh, this message translates to:
  /// **'暂无正在传输的任务'**
  String get transfersNoActive;

  /// No description provided for @transfersFinishedHint.
  ///
  /// In zh, this message translates to:
  /// **'完成、失败或取消的任务会出现在这里。'**
  String get transfersFinishedHint;

  /// No description provided for @transfersActiveHint.
  ///
  /// In zh, this message translates to:
  /// **'发送和接收文件时，可在这里查看进度。'**
  String get transfersActiveHint;

  /// No description provided for @transfersTitle.
  ///
  /// In zh, this message translates to:
  /// **'传输'**
  String get transfersTitle;

  /// No description provided for @transfersReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取传输任务'**
  String get transfersReadFailed;

  /// No description provided for @transfersSourceFallback.
  ///
  /// In zh, this message translates to:
  /// **'来源'**
  String get transfersSourceFallback;

  /// No description provided for @transfersDestinationFallback.
  ///
  /// In zh, this message translates to:
  /// **'目标'**
  String get transfersDestinationFallback;

  /// No description provided for @transfersReplaceOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'替换手机上的文件'**
  String get transfersReplaceOnPhone;

  /// No description provided for @transfersReplaceLocal.
  ///
  /// In zh, this message translates to:
  /// **'替换本机文件'**
  String get transfersReplaceLocal;

  /// No description provided for @transfersReplaceQuestion.
  ///
  /// In zh, this message translates to:
  /// **'{action}？'**
  String transfersReplaceQuestion(String action);

  /// No description provided for @transfersReplaceMessage.
  ///
  /// In zh, this message translates to:
  /// **'{destination} 上的「{name}」会被此次文件替换，原文件无法恢复。'**
  String transfersReplaceMessage(String destination, String name);

  /// No description provided for @transfersReplace.
  ///
  /// In zh, this message translates to:
  /// **'替换'**
  String get transfersReplace;

  /// No description provided for @transfersSameName.
  ///
  /// In zh, this message translates to:
  /// **'同名文件'**
  String get transfersSameName;

  /// No description provided for @transfersExistingFileBanner.
  ///
  /// In zh, this message translates to:
  /// **'已有同名文件 · {destination}「{name}」'**
  String transfersExistingFileBanner(String destination, String name);

  /// No description provided for @transfersTwoVersions.
  ///
  /// In zh, this message translates to:
  /// **'来源和去向'**
  String get transfersTwoVersions;

  /// No description provided for @transfersThisSend.
  ///
  /// In zh, this message translates to:
  /// **'本次发送'**
  String get transfersThisSend;

  /// No description provided for @transfersThisRetrieve.
  ///
  /// In zh, this message translates to:
  /// **'本次取回'**
  String get transfersThisRetrieve;

  /// No description provided for @transfersExistingFile.
  ///
  /// In zh, this message translates to:
  /// **'已有同名文件 · {destination}'**
  String transfersExistingFile(String destination);

  /// No description provided for @transfersResolution.
  ///
  /// In zh, this message translates to:
  /// **'处理方式'**
  String get transfersResolution;

  /// No description provided for @transfersKeepBoth.
  ///
  /// In zh, this message translates to:
  /// **'保留两份'**
  String get transfersKeepBoth;

  /// No description provided for @transfersSkipItem.
  ///
  /// In zh, this message translates to:
  /// **'跳过此项'**
  String get transfersSkipItem;

  /// No description provided for @transfersSkipKeepPhone.
  ///
  /// In zh, this message translates to:
  /// **'保留手机上的文件，不发送此项'**
  String get transfersSkipKeepPhone;

  /// No description provided for @transfersSkipKeepLocal.
  ///
  /// In zh, this message translates to:
  /// **'保留本机文件，不取回此项'**
  String get transfersSkipKeepLocal;

  /// No description provided for @transfersReplaceNeedsConfirm.
  ///
  /// In zh, this message translates to:
  /// **'需要再次确认，原文件无法恢复'**
  String get transfersReplaceNeedsConfirm;

  /// No description provided for @transfersApplyToRest.
  ///
  /// In zh, this message translates to:
  /// **'应用到本任务的后续冲突'**
  String get transfersApplyToRest;

  /// No description provided for @transfersContinue.
  ///
  /// In zh, this message translates to:
  /// **'继续'**
  String get transfersContinue;

  /// No description provided for @transfersTemporaryCopy.
  ///
  /// In zh, this message translates to:
  /// **'本机有一份暂存副本，系统可能会清理它。'**
  String get transfersTemporaryCopy;

  /// No description provided for @transfersSavedTo.
  ///
  /// In zh, this message translates to:
  /// **'已保存至 {path}'**
  String transfersSavedTo(String path);

  /// No description provided for @transfersSaveToSystem.
  ///
  /// In zh, this message translates to:
  /// **'保存到系统位置'**
  String get transfersSaveToSystem;

  /// No description provided for @transfersFolderRetrievedSaveHint.
  ///
  /// In zh, this message translates to:
  /// **'文件夹结构已取回。保存到系统位置后，可在文件应用中查看。'**
  String get transfersFolderRetrievedSaveHint;

  /// No description provided for @transfersFolderRetrievedViewHint.
  ///
  /// In zh, this message translates to:
  /// **'文件夹结构已取回，请在保存位置查看。'**
  String get transfersFolderRetrievedViewHint;

  /// No description provided for @transfersOpenWithLocalApp.
  ///
  /// In zh, this message translates to:
  /// **'用本机应用打开'**
  String get transfersOpenWithLocalApp;

  /// No description provided for @transfersShareOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开系统分享。你可以先保存文件。'**
  String get transfersShareOpenFailed;

  /// No description provided for @transfersSystemShare.
  ///
  /// In zh, this message translates to:
  /// **'系统分享'**
  String get transfersSystemShare;

  /// No description provided for @transfersPartialSaveNote.
  ///
  /// In zh, this message translates to:
  /// **'目前只取回了部分文件。继续保存只会保存已取回的文件。'**
  String get transfersPartialSaveNote;

  /// No description provided for @transfersSavePartial.
  ///
  /// In zh, this message translates to:
  /// **'保存已取回的部分'**
  String get transfersSavePartial;

  /// No description provided for @transfersStopRemaining.
  ///
  /// In zh, this message translates to:
  /// **'停止剩余文件'**
  String get transfersStopRemaining;

  /// No description provided for @transfersStop.
  ///
  /// In zh, this message translates to:
  /// **'停止传输'**
  String get transfersStop;

  /// No description provided for @transfersCancelRemainingTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消剩余未完成项？'**
  String get transfersCancelRemainingTitle;

  /// No description provided for @transfersCancelTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消未完成的传输？'**
  String get transfersCancelTitle;

  /// No description provided for @transfersCancelMessage.
  ///
  /// In zh, this message translates to:
  /// **'已完成内容会保留。未完成的临时项将按实际情况清理，不会作为完整文件保存。'**
  String get transfersCancelMessage;

  /// No description provided for @transfersCancelRemaining.
  ///
  /// In zh, this message translates to:
  /// **'取消剩余项'**
  String get transfersCancelRemaining;

  /// No description provided for @transfersCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消传输'**
  String get transfersCancel;

  /// No description provided for @transfersRetry.
  ///
  /// In zh, this message translates to:
  /// **'重新传输'**
  String get transfersRetry;

  /// No description provided for @transfersRetryTitle.
  ///
  /// In zh, this message translates to:
  /// **'从头重新传输？'**
  String get transfersRetryTitle;

  /// No description provided for @transfersRetryMessage.
  ///
  /// In zh, this message translates to:
  /// **'本次将从 0 开始，并重新检查来源与目标。来源已经变化时，需要重新确认，已有内容不会作为续传进度。'**
  String get transfersRetryMessage;

  /// No description provided for @transfersDetailsTitle.
  ///
  /// In zh, this message translates to:
  /// **'传输详情'**
  String get transfersDetailsTitle;

  /// No description provided for @transfersResultReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取传输结果'**
  String get transfersResultReadFailed;

  /// No description provided for @transfersDeviceFallback.
  ///
  /// In zh, this message translates to:
  /// **'设备'**
  String get transfersDeviceFallback;

  /// No description provided for @transfersRetrievingOriginal.
  ///
  /// In zh, this message translates to:
  /// **'正在取回'**
  String get transfersRetrievingOriginal;

  /// No description provided for @transfersSending.
  ///
  /// In zh, this message translates to:
  /// **'正在发送'**
  String get transfersSending;

  /// No description provided for @transfersDirectionSend.
  ///
  /// In zh, this message translates to:
  /// **'发送 · {direction}'**
  String transfersDirectionSend(String direction);

  /// No description provided for @transfersDirectionRetrieve.
  ///
  /// In zh, this message translates to:
  /// **'取回 · {direction}'**
  String transfersDirectionRetrieve(String direction);

  /// No description provided for @transfersToLocalStaging.
  ///
  /// In zh, this message translates to:
  /// **'{device} → 本机暂存'**
  String transfersToLocalStaging(String device);

  /// No description provided for @transfersFolderCreatedChecking.
  ///
  /// In zh, this message translates to:
  /// **'已建好文件夹，正在检查里边的文件。'**
  String get transfersFolderCreatedChecking;

  /// No description provided for @transfersCantSave.
  ///
  /// In zh, this message translates to:
  /// **'这个文件暂时无法保存。请先查看传输结果。'**
  String get transfersCantSave;

  /// No description provided for @transfersTempFileUnavailableSaveShare.
  ///
  /// In zh, this message translates to:
  /// **'临时文件已不可用。请从手机重新取回后再保存或分享。'**
  String get transfersTempFileUnavailableSaveShare;

  /// No description provided for @transfersThisFile.
  ///
  /// In zh, this message translates to:
  /// **'本次文件'**
  String get transfersThisFile;

  /// No description provided for @transfersLocation.
  ///
  /// In zh, this message translates to:
  /// **'位置'**
  String get transfersLocation;

  /// No description provided for @transfersPhoneFolder.
  ///
  /// In zh, this message translates to:
  /// **'手机目录'**
  String get transfersPhoneFolder;

  /// No description provided for @transfersSource.
  ///
  /// In zh, this message translates to:
  /// **'来源'**
  String get transfersSource;

  /// No description provided for @transfersCheckUnfinished.
  ///
  /// In zh, this message translates to:
  /// **'请在列表里打开还没传完的项目，逐项检查后再重试。'**
  String get transfersCheckUnfinished;

  /// No description provided for @transfersTransferring.
  ///
  /// In zh, this message translates to:
  /// **'正在传输'**
  String get transfersTransferring;

  /// No description provided for @transfersProgress.
  ///
  /// In zh, this message translates to:
  /// **'传输进度'**
  String get transfersProgress;

  /// No description provided for @transfersStopRemoveTitle.
  ///
  /// In zh, this message translates to:
  /// **'停止并移除这项传输？'**
  String get transfersStopRemoveTitle;

  /// No description provided for @transfersRemoveTitle.
  ///
  /// In zh, this message translates to:
  /// **'移除传输记录？'**
  String get transfersRemoveTitle;

  /// No description provided for @transfersStopRemoveMessage.
  ///
  /// In zh, this message translates to:
  /// **'先停止正在进行的传输，再移除记录。已完成部分和文件会保留。'**
  String get transfersStopRemoveMessage;

  /// No description provided for @transfersStopRemoveMessageUnsaved.
  ///
  /// In zh, this message translates to:
  /// **'先停止正在进行的传输，再移除记录。已完成部分和文件会保留。未保存的暂存内容将无法从此处保存。'**
  String get transfersStopRemoveMessageUnsaved;

  /// No description provided for @transfersRemoveMessage.
  ///
  /// In zh, this message translates to:
  /// **'仅移除这条记录，不会删除已保存文件。'**
  String get transfersRemoveMessage;

  /// No description provided for @transfersRemoveMessageUnsaved.
  ///
  /// In zh, this message translates to:
  /// **'仅移除这条记录，不会删除已保存文件。未保存的暂存内容将无法从此处保存。'**
  String get transfersRemoveMessageUnsaved;

  /// No description provided for @transfersStopRemove.
  ///
  /// In zh, this message translates to:
  /// **'停止并移除'**
  String get transfersStopRemove;

  /// No description provided for @transfersRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除记录'**
  String get transfersRemove;

  /// No description provided for @transfersStoppingThenRemove.
  ///
  /// In zh, this message translates to:
  /// **'正在停止，结束后可移除记录。'**
  String get transfersStoppingThenRemove;

  /// No description provided for @transfersUpdateFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法更新这条传输。请先查看它的当前状态。'**
  String get transfersUpdateFailed;

  /// No description provided for @transfersStopping.
  ///
  /// In zh, this message translates to:
  /// **'正在停止…'**
  String get transfersStopping;

  /// No description provided for @transfersResultUnknown.
  ///
  /// In zh, this message translates to:
  /// **'结果待确认'**
  String get transfersResultUnknown;

  /// No description provided for @transfersConflictOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'手机上已有同名文件'**
  String get transfersConflictOnPhone;

  /// No description provided for @transfersConflictLocal.
  ///
  /// In zh, this message translates to:
  /// **'本机已有同名文件'**
  String get transfersConflictLocal;

  /// No description provided for @transfersActions.
  ///
  /// In zh, this message translates to:
  /// **'传输操作'**
  String get transfersActions;

  /// No description provided for @transfersViewDetails.
  ///
  /// In zh, this message translates to:
  /// **'查看详情'**
  String get transfersViewDetails;

  /// No description provided for @transfersStopRemoveEllipsis.
  ///
  /// In zh, this message translates to:
  /// **'停止并移除…'**
  String get transfersStopRemoveEllipsis;

  /// No description provided for @transfersRetrieveFile.
  ///
  /// In zh, this message translates to:
  /// **'取回文件'**
  String get transfersRetrieveFile;

  /// No description provided for @transfersShareOriginal.
  ///
  /// In zh, this message translates to:
  /// **'分享原文件'**
  String get transfersShareOriginal;

  /// No description provided for @transfersSaveOriginal.
  ///
  /// In zh, this message translates to:
  /// **'保存原文件'**
  String get transfersSaveOriginal;

  /// No description provided for @transfersOriginalReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取原文件'**
  String get transfersOriginalReadFailed;

  /// No description provided for @transfersCheckRecord.
  ///
  /// In zh, this message translates to:
  /// **'请检查传输记录，确认文件是否已取回。'**
  String get transfersCheckRecord;

  /// No description provided for @transfersShareUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认分享是否完成。请先查看接收文件的应用。'**
  String get transfersShareUnconfirmed;

  /// No description provided for @transfersOwnershipTitle.
  ///
  /// In zh, this message translates to:
  /// **'不确定这个文件来自哪台手机'**
  String get transfersOwnershipTitle;

  /// No description provided for @transfersOwnershipMessage.
  ///
  /// In zh, this message translates to:
  /// **'当前记录不是这次取回的本机暂存。请返回原设备重新选择。'**
  String get transfersOwnershipMessage;

  /// No description provided for @transfersSourcePhone.
  ///
  /// In zh, this message translates to:
  /// **'手机'**
  String get transfersSourcePhone;

  /// No description provided for @transfersOpenWithThisDevice.
  ///
  /// In zh, this message translates to:
  /// **'使用本机应用打开'**
  String get transfersOpenWithThisDevice;

  /// No description provided for @transfersShareWithSystem.
  ///
  /// In zh, this message translates to:
  /// **'交给系统分享'**
  String get transfersShareWithSystem;

  /// No description provided for @transfersReopenShare.
  ///
  /// In zh, this message translates to:
  /// **'重新打开系统分享'**
  String get transfersReopenShare;

  /// No description provided for @transfersViewThisTransfer.
  ///
  /// In zh, this message translates to:
  /// **'查看本次传输'**
  String get transfersViewThisTransfer;

  /// No description provided for @transfersPreparingOriginal.
  ///
  /// In zh, this message translates to:
  /// **'正在准备原文件'**
  String get transfersPreparingOriginal;

  /// No description provided for @transfersOriginalReady.
  ///
  /// In zh, this message translates to:
  /// **'原文件已准备好'**
  String get transfersOriginalReady;

  /// No description provided for @transfersReceivingApp.
  ///
  /// In zh, this message translates to:
  /// **'接收应用'**
  String get transfersReceivingApp;

  /// No description provided for @transfersSystemCopy.
  ///
  /// In zh, this message translates to:
  /// **'系统副本'**
  String get transfersSystemCopy;

  /// No description provided for @transfersSizeUnknown.
  ///
  /// In zh, this message translates to:
  /// **'大小未知'**
  String get transfersSizeUnknown;

  /// No description provided for @transfersCancelThisTransfer.
  ///
  /// In zh, this message translates to:
  /// **'取消本次传输'**
  String get transfersCancelThisTransfer;

  /// No description provided for @transfersCancelPrepareTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消准备原文件？'**
  String get transfersCancelPrepareTitle;

  /// No description provided for @transfersCancelPrepareMessage.
  ///
  /// In zh, this message translates to:
  /// **'只取消本次传输，已完成内容保留；不会删除被控手机上的原文件。'**
  String get transfersCancelPrepareMessage;

  /// No description provided for @transfersTempFileUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'临时文件已不可用。请从手机重新取回。'**
  String get transfersTempFileUnavailable;

  /// No description provided for @transfersShareAgainConfirm.
  ///
  /// In zh, this message translates to:
  /// **'我已在接收应用核对，仍需再次分享'**
  String get transfersShareAgainConfirm;

  /// No description provided for @transfersFolderShareAndroid.
  ///
  /// In zh, this message translates to:
  /// **'文件夹请先保存到系统位置，再从文件应用中选择需要分享的内容。'**
  String get transfersFolderShareAndroid;

  /// No description provided for @transfersFolderShareUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'这台设备还不能把文件夹保存到系统位置。请在手机上处理，或从文件页换一种方式取回。'**
  String get transfersFolderShareUnsupported;

  /// No description provided for @transfersViewThisTransferDetails.
  ///
  /// In zh, this message translates to:
  /// **'查看本次传输详情'**
  String get transfersViewThisTransferDetails;

  /// No description provided for @transfersRefreshFileStatus.
  ///
  /// In zh, this message translates to:
  /// **'刷新文件状态'**
  String get transfersRefreshFileStatus;

  /// No description provided for @transfersShareOriginalTitle.
  ///
  /// In zh, this message translates to:
  /// **'系统分享原文件'**
  String get transfersShareOriginalTitle;

  /// No description provided for @transfersPartialSaveCheck.
  ///
  /// In zh, this message translates to:
  /// **'目前只取回了部分文件。保存前请检查还缺哪些文件。'**
  String get transfersPartialSaveCheck;

  /// No description provided for @transfersSaveFooter.
  ///
  /// In zh, this message translates to:
  /// **'选择系统位置保存一份。只有系统确认写入完成后，才显示保存成功。本机暂存仍保留。'**
  String get transfersSaveFooter;

  /// No description provided for @transfersWaitingForSystemWrite.
  ///
  /// In zh, this message translates to:
  /// **'正在等待系统选择或实际写入结果…'**
  String get transfersWaitingForSystemWrite;

  /// No description provided for @transfersCancelling.
  ///
  /// In zh, this message translates to:
  /// **'正在取消…'**
  String get transfersCancelling;

  /// No description provided for @transfersCancelSave.
  ///
  /// In zh, this message translates to:
  /// **'取消本次保存'**
  String get transfersCancelSave;

  /// No description provided for @transfersCheckingSaved.
  ///
  /// In zh, this message translates to:
  /// **'正在检查这份文件是否已保存…'**
  String get transfersCheckingSaved;

  /// No description provided for @transfersCheckSaveResult.
  ///
  /// In zh, this message translates to:
  /// **'检查保存结果'**
  String get transfersCheckSaveResult;

  /// No description provided for @transfersSaveConfirmed.
  ///
  /// In zh, this message translates to:
  /// **'系统已确认保存'**
  String get transfersSaveConfirmed;

  /// No description provided for @transfersSavePartialReview.
  ///
  /// In zh, this message translates to:
  /// **'部分内容已保存，请核对'**
  String get transfersSavePartialReview;

  /// No description provided for @transfersSaveNothing.
  ///
  /// In zh, this message translates to:
  /// **'本次未保存内容'**
  String get transfersSaveNothing;

  /// No description provided for @transfersSaveIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'保存未完成，请核对'**
  String get transfersSaveIncomplete;

  /// No description provided for @transfersSaveCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消选择位置'**
  String get transfersSaveCancelled;

  /// No description provided for @transfersSaveNotStarted.
  ///
  /// In zh, this message translates to:
  /// **'本次保存未开始'**
  String get transfersSaveNotStarted;

  /// No description provided for @transfersSavePending.
  ///
  /// In zh, this message translates to:
  /// **'上次系统保存尚未结束'**
  String get transfersSavePending;

  /// No description provided for @transfersSaveNoReceipt.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认是否已保存'**
  String get transfersSaveNoReceipt;

  /// No description provided for @transfersCloudSyncNote.
  ///
  /// In zh, this message translates to:
  /// **'如保存到了云盘，云端同步结果请在对应应用核对。'**
  String get transfersCloudSyncNote;

  /// No description provided for @transfersSystemName.
  ///
  /// In zh, this message translates to:
  /// **'系统名称：{name}'**
  String transfersSystemName(String name);

  /// No description provided for @transfersContentSummary.
  ///
  /// In zh, this message translates to:
  /// **'{files} 个文件 · {folders} 个文件夹 · {size}'**
  String transfersContentSummary(int files, int folders, String size);

  /// No description provided for @transfersSkippedCount.
  ///
  /// In zh, this message translates to:
  /// **'跳过 {count} 项'**
  String transfersSkippedCount(int count);

  /// No description provided for @transfersCheckBeforeRepeat.
  ///
  /// In zh, this message translates to:
  /// **'请先在系统文件应用核对实际内容，已有结果不会自动重复写入。'**
  String get transfersCheckBeforeRepeat;

  /// No description provided for @transfersPartialDestination.
  ///
  /// In zh, this message translates to:
  /// **'系统位置可能已留下部分内容。请在系统文件应用核对；本机暂存未被删除。'**
  String get transfersPartialDestination;

  /// No description provided for @transfersResaveConfirm.
  ///
  /// In zh, this message translates to:
  /// **'我已在系统文件应用核对，仍需重新保存'**
  String get transfersResaveConfirm;

  /// No description provided for @transfersSaveAnotherTitle.
  ///
  /// In zh, this message translates to:
  /// **'再保存一份？'**
  String get transfersSaveAnotherTitle;

  /// No description provided for @transfersSaveAnotherMessage.
  ///
  /// In zh, this message translates to:
  /// **'已经保存过这份原件。继续会重新选择系统位置并保存额外副本，不会自动覆盖已有内容。'**
  String get transfersSaveAnotherMessage;

  /// No description provided for @transfersChooseNewLocation.
  ///
  /// In zh, this message translates to:
  /// **'选择新位置'**
  String get transfersChooseNewLocation;

  /// No description provided for @transfersSaveAnother.
  ///
  /// In zh, this message translates to:
  /// **'再保存一份'**
  String get transfersSaveAnother;

  /// No description provided for @transfersChooseAndSave.
  ///
  /// In zh, this message translates to:
  /// **'选择系统位置并保存'**
  String get transfersChooseAndSave;

  /// No description provided for @transfersChooseLocationAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新选择系统位置'**
  String get transfersChooseLocationAgain;

  /// No description provided for @transfersBackToTransfers.
  ///
  /// In zh, this message translates to:
  /// **'返回传输'**
  String get transfersBackToTransfers;

  /// No description provided for @transfersSaveResultUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认保存结果。请先查看保存位置。'**
  String get transfersSaveResultUnconfirmed;

  /// No description provided for @gallerySelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选择 {count} 项'**
  String gallerySelectedCount(int count);

  /// No description provided for @galleryTitle.
  ///
  /// In zh, this message translates to:
  /// **'相册'**
  String get galleryTitle;

  /// No description provided for @galleryExitSelection.
  ///
  /// In zh, this message translates to:
  /// **'退出选择'**
  String get galleryExitSelection;

  /// No description provided for @galleryRetrieveOriginal.
  ///
  /// In zh, this message translates to:
  /// **'取回'**
  String get galleryRetrieveOriginal;

  /// No description provided for @galleryRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get galleryRefresh;

  /// No description provided for @gallerySelect.
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get gallerySelect;

  /// No description provided for @galleryRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get galleryRetry;

  /// No description provided for @galleryReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取手机相册'**
  String get galleryReadFailed;

  /// No description provided for @galleryEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有照片或视频'**
  String get galleryEmptyTitle;

  /// No description provided for @galleryEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'手机上拍摄、保存的照片和视频会显示在这里。'**
  String get galleryEmptyMessage;

  /// No description provided for @galleryPhotoCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张照片'**
  String galleryPhotoCount(int count);

  /// No description provided for @galleryVideoCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个视频'**
  String galleryVideoCount(int count);

  /// No description provided for @galleryPhotosAndVideos.
  ///
  /// In zh, this message translates to:
  /// **'{photos}、{videos}'**
  String galleryPhotosAndVideos(String photos, String videos);

  /// No description provided for @galleryPreviewFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法预览此内容'**
  String get galleryPreviewFailed;

  /// No description provided for @galleryPreviewOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开预览。请检查手机连接，也可以尝试保存原文件。'**
  String get galleryPreviewOpenFailed;

  /// No description provided for @galleryPreviewAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新预览'**
  String get galleryPreviewAgain;

  /// No description provided for @galleryViewOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'在手机上查看'**
  String get galleryViewOnPhone;

  /// No description provided for @galleryFormatUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'无法预览此格式'**
  String get galleryFormatUnsupported;

  /// No description provided for @galleryFormatUnsupportedMessage.
  ///
  /// In zh, this message translates to:
  /// **'无法预览这种内容。可以保存原文件，或在手机上查看。'**
  String get galleryFormatUnsupportedMessage;

  /// No description provided for @galleryImageReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取这张图片'**
  String get galleryImageReadFailed;

  /// No description provided for @galleryShare.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get galleryShare;

  /// No description provided for @galleryFitScreen.
  ///
  /// In zh, this message translates to:
  /// **'适合屏幕'**
  String get galleryFitScreen;

  /// No description provided for @galleryActualSize.
  ///
  /// In zh, this message translates to:
  /// **'原尺寸'**
  String get galleryActualSize;

  /// No description provided for @galleryDateUnknown.
  ///
  /// In zh, this message translates to:
  /// **'日期未知'**
  String get galleryDateUnknown;

  /// No description provided for @gallerySelectDay.
  ///
  /// In zh, this message translates to:
  /// **'全选这一天'**
  String get gallerySelectDay;

  /// No description provided for @galleryDeselectDay.
  ///
  /// In zh, this message translates to:
  /// **'取消这一天'**
  String get galleryDeselectDay;

  /// No description provided for @galleryPrevious.
  ///
  /// In zh, this message translates to:
  /// **'上一张'**
  String get galleryPrevious;

  /// No description provided for @galleryNext.
  ///
  /// In zh, this message translates to:
  /// **'下一张'**
  String get galleryNext;

  /// No description provided for @galleryPlayLocally.
  ///
  /// In zh, this message translates to:
  /// **'用本机播放器打开'**
  String get galleryPlayLocally;

  /// No description provided for @galleryVideo.
  ///
  /// In zh, this message translates to:
  /// **'视频'**
  String get galleryVideo;

  /// No description provided for @contentRetryThumbnail.
  ///
  /// In zh, this message translates to:
  /// **'重试缩略图'**
  String get contentRetryThumbnail;

  /// No description provided for @contentThumbnailUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法显示缩略图。可以打开文件查看。'**
  String get contentThumbnailUnavailable;

  /// No description provided for @contentThumbnailFailed.
  ///
  /// In zh, this message translates to:
  /// **'缩略图无法显示，请重试。'**
  String get contentThumbnailFailed;

  /// No description provided for @galleryDate.
  ///
  /// In zh, this message translates to:
  /// **'{month} 月 {day} 日'**
  String galleryDate(String month, String day);

  /// No description provided for @galleryDateWithYear.
  ///
  /// In zh, this message translates to:
  /// **'{year} 年 {month} 月 {day} 日'**
  String galleryDateWithYear(String year, String month, String day);

  /// No description provided for @filesSendCount.
  ///
  /// In zh, this message translates to:
  /// **'发送 {count} 项'**
  String filesSendCount(int count);

  /// No description provided for @transfersReviewReplace.
  ///
  /// In zh, this message translates to:
  /// **'下一步，确认替换'**
  String get transfersReviewReplace;

  /// No description provided for @gallerySelectGroup.
  ///
  /// In zh, this message translates to:
  /// **'全选这一组'**
  String get gallerySelectGroup;

  /// No description provided for @galleryDeselectGroup.
  ///
  /// In zh, this message translates to:
  /// **'取消选择这一组'**
  String get galleryDeselectGroup;

  /// No description provided for @filesSendImmediately.
  ///
  /// In zh, this message translates to:
  /// **'选好后直接发送'**
  String get filesSendImmediately;

  /// No description provided for @filesReviewFirst.
  ///
  /// In zh, this message translates to:
  /// **'先核对内容再发送'**
  String get filesReviewFirst;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法保存设置。请重试。'**
  String get settingsSaveFailed;

  /// No description provided for @settingsAlertsNotAllowedTitle.
  ///
  /// In zh, this message translates to:
  /// **'系统没有允许提醒'**
  String get settingsAlertsNotAllowedTitle;

  /// No description provided for @settingsAlertsNotAllowedMessage.
  ///
  /// In zh, this message translates to:
  /// **'在系统设置里允许 FScrcpy 发送通知。回到 FScrcpy 后会自动开启这项提醒。'**
  String get settingsAlertsNotAllowedMessage;

  /// No description provided for @settingsOpenSettingsAction.
  ///
  /// In zh, this message translates to:
  /// **'去设置'**
  String get settingsOpenSettingsAction;

  /// No description provided for @settingsOpenNotificationSettingsFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法打开系统通知设置。'**
  String get settingsOpenNotificationSettingsFailed;

  /// No description provided for @settingsAlertsNotAllowedYet.
  ///
  /// In zh, this message translates to:
  /// **'系统暂未允许提醒。'**
  String get settingsAlertsNotAllowedYet;

  /// No description provided for @settingsBackgroundUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法在后台保持连接。请让应用保持在前台。'**
  String get settingsBackgroundUnavailable;

  /// No description provided for @settingsAppearanceSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get settingsAppearanceSystem;

  /// No description provided for @settingsAppearanceLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get settingsAppearanceLight;

  /// No description provided for @settingsAppearanceDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get settingsAppearanceDark;

  /// No description provided for @settingsGlassTitle.
  ///
  /// In zh, this message translates to:
  /// **'液态玻璃'**
  String get settingsGlassTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @settingsPreferencesSection.
  ///
  /// In zh, this message translates to:
  /// **'使用偏好'**
  String get settingsPreferencesSection;

  /// No description provided for @settingsHideAlertContentTitle.
  ///
  /// In zh, this message translates to:
  /// **'隐藏提醒内容'**
  String get settingsHideAlertContentTitle;

  /// No description provided for @settingsHideAlertContentHint.
  ///
  /// In zh, this message translates to:
  /// **'只显示哪台手机的哪个应用有新通知'**
  String get settingsHideAlertContentHint;

  /// No description provided for @settingsRunningSection.
  ///
  /// In zh, this message translates to:
  /// **'后台与保存'**
  String get settingsRunningSection;

  /// No description provided for @settingsSaveLocationTitle.
  ///
  /// In zh, this message translates to:
  /// **'保存位置'**
  String get settingsSaveLocationTitle;

  /// No description provided for @settingsSaveLocationChoose.
  ///
  /// In zh, this message translates to:
  /// **'选择文件夹…'**
  String get settingsSaveLocationChoose;

  /// No description provided for @settingsSaveLocationReset.
  ///
  /// In zh, this message translates to:
  /// **'恢复为「下载」'**
  String get settingsSaveLocationReset;

  /// No description provided for @settingsAdvancedSection.
  ///
  /// In zh, this message translates to:
  /// **'高级与排错'**
  String get settingsAdvancedSection;

  /// No description provided for @settingsBackgroundOff.
  ///
  /// In zh, this message translates to:
  /// **'已关闭'**
  String get settingsBackgroundOff;

  /// No description provided for @settingsBackgroundRunning.
  ///
  /// In zh, this message translates to:
  /// **'正常'**
  String get settingsBackgroundRunning;

  /// No description provided for @settingsBackgroundStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止'**
  String get settingsBackgroundStopped;

  /// No description provided for @settingsCacheLimitTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂存上限'**
  String get settingsCacheLimitTitle;

  /// No description provided for @settingsCacheLimitHint.
  ///
  /// In zh, this message translates to:
  /// **'看照片、视频和传文件时，会先在本机放一份临时文件'**
  String get settingsCacheLimitHint;

  /// No description provided for @settingsAppearanceTitle.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get settingsAppearanceTitle;

  /// No description provided for @settingsKeepAliveTitle.
  ///
  /// In zh, this message translates to:
  /// **'后台保持'**
  String get settingsKeepAliveTitle;

  /// No description provided for @settingsKeepAliveAlways.
  ///
  /// In zh, this message translates to:
  /// **'始终保持'**
  String get settingsKeepAliveAlways;

  /// No description provided for @settingsNotificationAlertsTitle.
  ///
  /// In zh, this message translates to:
  /// **'通知提醒'**
  String get settingsNotificationAlertsTitle;

  /// No description provided for @settingsCallAlertsTitle.
  ///
  /// In zh, this message translates to:
  /// **'来电提醒'**
  String get settingsCallAlertsTitle;

  /// No description provided for @settingsBackgroundRunTitle.
  ///
  /// In zh, this message translates to:
  /// **'后台运行'**
  String get settingsBackgroundRunTitle;

  /// No description provided for @settingsAllowBackground.
  ///
  /// In zh, this message translates to:
  /// **'允许后台运行'**
  String get settingsAllowBackground;

  /// No description provided for @settingsMediaCacheTitle.
  ///
  /// In zh, this message translates to:
  /// **'媒体暂存'**
  String get settingsMediaCacheTitle;

  /// No description provided for @settingsDataPreferencesTitle.
  ///
  /// In zh, this message translates to:
  /// **'设备记录与恢复'**
  String get settingsDataPreferencesTitle;

  /// No description provided for @settingsAdbIdentityTitle.
  ///
  /// In zh, this message translates to:
  /// **'授权密钥'**
  String get settingsAdbIdentityTitle;

  /// No description provided for @settingsRuntimeLogsTitle.
  ///
  /// In zh, this message translates to:
  /// **'运行日志'**
  String get settingsRuntimeLogsTitle;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In zh, this message translates to:
  /// **'关于与更新'**
  String get settingsAboutTitle;

  /// No description provided for @settingsGlassPremium.
  ///
  /// In zh, this message translates to:
  /// **'极致'**
  String get settingsGlassPremium;

  /// No description provided for @settingsGlassStandard.
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get settingsGlassStandard;

  /// No description provided for @settingsGlassOff.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get settingsGlassOff;

  /// No description provided for @settingsUpdateHistoryTitle.
  ///
  /// In zh, this message translates to:
  /// **'更新记录'**
  String get settingsUpdateHistoryTitle;

  /// No description provided for @settingsNoReleaseRecords.
  ///
  /// In zh, this message translates to:
  /// **'暂无可用的版本记录'**
  String get settingsNoReleaseRecords;

  /// No description provided for @settingsInstalledVersion.
  ///
  /// In zh, this message translates to:
  /// **'已安装 {version}'**
  String settingsInstalledVersion(String version);

  /// No description provided for @settingsUpdateCheckUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这个版本暂时无法在应用内检查更新。'**
  String get settingsUpdateCheckUnavailable;

  /// No description provided for @settingsCheckForReleaseNotes.
  ///
  /// In zh, this message translates to:
  /// **'检查更新后可查看发布说明。'**
  String get settingsCheckForReleaseNotes;

  /// No description provided for @settingsOpenUpdatePageFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开更新页面。请检查网络后重试。'**
  String get settingsOpenUpdatePageFailed;

  /// No description provided for @settingsChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检查…'**
  String get settingsChecking;

  /// No description provided for @settingsUpdateRecordsUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取更新记录'**
  String get settingsUpdateRecordsUnreadable;

  /// No description provided for @settingsUpdateServiceTimeout.
  ///
  /// In zh, this message translates to:
  /// **'连接更新服务超时或中断。请稍后重试。'**
  String get settingsUpdateServiceTimeout;

  /// No description provided for @settingsUpdateServiceUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'更新服务暂时不可用。请稍后重试。'**
  String get settingsUpdateServiceUnavailable;

  /// No description provided for @settingsUpdateServiceUnverified.
  ///
  /// In zh, this message translates to:
  /// **'无法验证更新服务。请稍后重试。'**
  String get settingsUpdateServiceUnverified;

  /// No description provided for @settingsUpdateCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'检查更新没有完成。请稍后重试。'**
  String get settingsUpdateCheckFailed;

  /// No description provided for @settingsUpdateVersionUnknown.
  ///
  /// In zh, this message translates to:
  /// **'读不到当前安装的版本，无法判断是否需要更新。最新版本是 {version}。'**
  String settingsUpdateVersionUnknown(String version);

  /// No description provided for @settingsUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'已是最新版本'**
  String get settingsUpToDate;

  /// No description provided for @settingsFoundVersion.
  ///
  /// In zh, this message translates to:
  /// **'发现 {version}'**
  String settingsFoundVersion(String version);

  /// No description provided for @settingsCurrentVersionTitle.
  ///
  /// In zh, this message translates to:
  /// **'当前版本'**
  String get settingsCurrentVersionTitle;

  /// No description provided for @settingsReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'读取失败'**
  String get settingsReadFailed;

  /// No description provided for @settingsReading.
  ///
  /// In zh, this message translates to:
  /// **'读取中…'**
  String get settingsReading;

  /// No description provided for @settingsVersionWithBuild.
  ///
  /// In zh, this message translates to:
  /// **'{version}（构建 {build}）'**
  String settingsVersionWithBuild(String version, String build);

  /// No description provided for @settingsCheckForUpdatesTitle.
  ///
  /// In zh, this message translates to:
  /// **'软件更新'**
  String get settingsCheckForUpdatesTitle;

  /// No description provided for @settingsCheckAction.
  ///
  /// In zh, this message translates to:
  /// **'检查'**
  String get settingsCheckAction;

  /// No description provided for @settingsPreviewUpdatesTitle.
  ///
  /// In zh, this message translates to:
  /// **'接收预览版更新'**
  String get settingsPreviewUpdatesTitle;

  /// No description provided for @settingsPreviewUpdatesDescription.
  ///
  /// In zh, this message translates to:
  /// **'检查更新时包括预览版。预览版更早提供新功能，但可能不稳定。'**
  String get settingsPreviewUpdatesDescription;

  /// No description provided for @settingsNewVersionAvailable.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本 {version}'**
  String settingsNewVersionAvailable(String version);

  /// No description provided for @settingsAboutSection.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get settingsAboutSection;

  /// No description provided for @settingsLicensesTitle.
  ///
  /// In zh, this message translates to:
  /// **'开源许可'**
  String get settingsLicensesTitle;

  /// No description provided for @settingsLicenseAppName.
  ///
  /// In zh, this message translates to:
  /// **'FScrcpy FScrcpy'**
  String get settingsLicenseAppName;

  /// No description provided for @settingsLicenseLegalese.
  ///
  /// In zh, this message translates to:
  /// **'媒体解码使用 LGPL 2.1 或更高版本许可的 FFmpeg。'**
  String get settingsLicenseLegalese;

  /// No description provided for @settingsCrossDeviceTitle.
  ///
  /// In zh, this message translates to:
  /// **'跨设备互联'**
  String get settingsCrossDeviceTitle;

  /// No description provided for @settingsInstalledTag.
  ///
  /// In zh, this message translates to:
  /// **'已安装'**
  String get settingsInstalledTag;

  /// No description provided for @settingsCurrentVersionShort.
  ///
  /// In zh, this message translates to:
  /// **'当前 {version}'**
  String settingsCurrentVersionShort(String version);

  /// No description provided for @settingsPackageSize.
  ///
  /// In zh, this message translates to:
  /// **'安装包 {size} MB'**
  String settingsPackageSize(String size);

  /// No description provided for @settingsWhatsNew.
  ///
  /// In zh, this message translates to:
  /// **'本次更新'**
  String get settingsWhatsNew;

  /// No description provided for @settingsViewHistoryAction.
  ///
  /// In zh, this message translates to:
  /// **'查看更新记录'**
  String get settingsViewHistoryAction;

  /// No description provided for @settingsLaterAction.
  ///
  /// In zh, this message translates to:
  /// **'稍后'**
  String get settingsLaterAction;

  /// No description provided for @settingsDownloadUpdate.
  ///
  /// In zh, this message translates to:
  /// **'下载更新'**
  String get settingsDownloadUpdate;

  /// No description provided for @settingsUpdateSource.
  ///
  /// In zh, this message translates to:
  /// **'下载源'**
  String get settingsUpdateSource;

  /// No description provided for @settingsUpdateVerify.
  ///
  /// In zh, this message translates to:
  /// **'正在校验安装包…'**
  String get settingsUpdateVerify;

  /// No description provided for @settingsUpdateReady.
  ///
  /// In zh, this message translates to:
  /// **'校验通过。安装可能会中断远控和传输。'**
  String get settingsUpdateReady;

  /// No description provided for @settingsUpdateInstall.
  ///
  /// In zh, this message translates to:
  /// **'安装更新'**
  String get settingsUpdateInstall;

  /// No description provided for @settingsUpdateRestart.
  ///
  /// In zh, this message translates to:
  /// **'安装并重启'**
  String get settingsUpdateRestart;

  /// No description provided for @settingsUpdateOpening.
  ///
  /// In zh, this message translates to:
  /// **'正在准备安装…'**
  String get settingsUpdateOpening;

  /// No description provided for @settingsUpdateDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'下载失败，请重试或切换下载源。'**
  String get settingsUpdateDownloadFailed;

  /// No description provided for @settingsUpdateMismatch.
  ///
  /// In zh, this message translates to:
  /// **'安装包校验失败，请重新下载。'**
  String get settingsUpdateMismatch;

  /// No description provided for @settingsUpdateStorageFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读写安装包，请检查可用空间后重试。'**
  String get settingsUpdateStorageFailed;

  /// No description provided for @settingsUpdateOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法安装更新，请重试或前往发布页。'**
  String get settingsUpdateOpenFailed;

  /// No description provided for @settingsReleasePage.
  ///
  /// In zh, this message translates to:
  /// **'前往发布页'**
  String get settingsReleasePage;

  /// No description provided for @settingsOpenReleaseChannelAction.
  ///
  /// In zh, this message translates to:
  /// **'前往发布渠道'**
  String get settingsOpenReleaseChannelAction;

  /// No description provided for @settingsRestartKeepAliveFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法重新开启后台保持。请重试。'**
  String get settingsRestartKeepAliveFailed;

  /// No description provided for @settingsOpenSystemPageFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开这个系统设置页。请在系统设置里找到 FScrcpy 后修改。'**
  String get settingsOpenSystemPageFailed;

  /// No description provided for @settingsNotificationsNotAllowedTitle.
  ///
  /// In zh, this message translates to:
  /// **'系统没有允许通知'**
  String get settingsNotificationsNotAllowedTitle;

  /// No description provided for @settingsNotificationsNotAllowedMessage.
  ///
  /// In zh, this message translates to:
  /// **'在系统设置里允许 FScrcpy 发送通知。回到 FScrcpy 后会自动重新检查。'**
  String get settingsNotificationsNotAllowedMessage;

  /// No description provided for @settingsSystemAlertsUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这台设备暂时无法显示系统提醒。'**
  String get settingsSystemAlertsUnavailable;

  /// No description provided for @settingsRecheckTooltip.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get settingsRecheckTooltip;

  /// No description provided for @settingsBackgroundStatusUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取后台运行状态'**
  String get settingsBackgroundStatusUnreadable;

  /// No description provided for @settingsCheckingBackground.
  ///
  /// In zh, this message translates to:
  /// **'正在检查后台运行'**
  String get settingsCheckingBackground;

  /// No description provided for @settingsRestarting.
  ///
  /// In zh, this message translates to:
  /// **'正在重新开启…'**
  String get settingsRestarting;

  /// No description provided for @settingsRestartKeepAlive.
  ///
  /// In zh, this message translates to:
  /// **'重新开启后台保持'**
  String get settingsRestartKeepAlive;

  /// No description provided for @settingsSystemLimitsSection.
  ///
  /// In zh, this message translates to:
  /// **'系统限制'**
  String get settingsSystemLimitsSection;

  /// No description provided for @settingsBatteryUsageTitle.
  ///
  /// In zh, this message translates to:
  /// **'电池使用'**
  String get settingsBatteryUsageTitle;

  /// No description provided for @settingsBatteryRestrictedHint.
  ///
  /// In zh, this message translates to:
  /// **'受限制时，系统可能在后台结束连接。点按后选择「无限制」或「允许」。'**
  String get settingsBatteryRestrictedHint;

  /// No description provided for @settingsRestricted.
  ///
  /// In zh, this message translates to:
  /// **'受限制'**
  String get settingsRestricted;

  /// No description provided for @settingsUnrestricted.
  ///
  /// In zh, this message translates to:
  /// **'无限制'**
  String get settingsUnrestricted;

  /// No description provided for @settingsAutostartTitle.
  ///
  /// In zh, this message translates to:
  /// **'自启动'**
  String get settingsAutostartTitle;

  /// No description provided for @settingsAutostartHint.
  ///
  /// In zh, this message translates to:
  /// **'在系统列表里允许 FScrcpy 自启动，系统结束后台后才能恢复连接。'**
  String get settingsAutostartHint;

  /// No description provided for @settingsSystemAlertsSection.
  ///
  /// In zh, this message translates to:
  /// **'系统提醒'**
  String get settingsSystemAlertsSection;

  /// No description provided for @settingsAlertPermissionTitle.
  ///
  /// In zh, this message translates to:
  /// **'通知与来电权限'**
  String get settingsAlertPermissionTitle;

  /// No description provided for @settingsAllowed.
  ///
  /// In zh, this message translates to:
  /// **'已允许'**
  String get settingsAllowed;

  /// No description provided for @settingsNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'未允许'**
  String get settingsNotAllowed;

  /// No description provided for @settingsIdentityChangeWarning.
  ///
  /// In zh, this message translates to:
  /// **'生成或导入新全局私钥后，使用全局私钥的连接将断开，需要在手机上重新授权。使用设备专用私钥的设备不受影响。'**
  String get settingsIdentityChangeWarning;

  /// No description provided for @settingsIdentityResultUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认密钥是否已更新。请重新打开此页检查。'**
  String get settingsIdentityResultUnconfirmed;

  /// No description provided for @settingsIdentityUpdated.
  ///
  /// In zh, this message translates to:
  /// **'私钥已更新，请在手机上重新授权。'**
  String get settingsIdentityUpdated;

  /// No description provided for @settingsIdentityUpdateFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法更新调试密钥。请检查所选文件后重试。'**
  String get settingsIdentityUpdateFailed;

  /// No description provided for @settingsIdentityImportTitle.
  ///
  /// In zh, this message translates to:
  /// **'将中断现有连接'**
  String get settingsIdentityImportTitle;

  /// No description provided for @settingsIdentityImportAction.
  ///
  /// In zh, this message translates to:
  /// **'导入并更换'**
  String get settingsIdentityImportAction;

  /// No description provided for @settingsIdentityResetTitle.
  ///
  /// In zh, this message translates to:
  /// **'重置密钥？'**
  String get settingsIdentityResetTitle;

  /// No description provided for @settingsIdentityResetAction.
  ///
  /// In zh, this message translates to:
  /// **'重置密钥'**
  String get settingsIdentityResetAction;

  /// No description provided for @settingsFingerprintTitle.
  ///
  /// In zh, this message translates to:
  /// **'本机指纹'**
  String get settingsFingerprintTitle;

  /// No description provided for @settingsNotRead.
  ///
  /// In zh, this message translates to:
  /// **'未读取'**
  String get settingsNotRead;

  /// No description provided for @settingsReadingProgress.
  ///
  /// In zh, this message translates to:
  /// **'正在读取…'**
  String get settingsReadingProgress;

  /// No description provided for @settingsDoneAction.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get settingsDoneAction;

  /// No description provided for @settingsIdentityImportRowTitle.
  ///
  /// In zh, this message translates to:
  /// **'导入密钥'**
  String get settingsIdentityImportRowTitle;

  /// No description provided for @settingsIdentityImportRowSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'替换为已有的 RSA 私钥'**
  String get settingsIdentityImportRowSubtitle;

  /// No description provided for @settingsFingerprintFooter.
  ///
  /// In zh, this message translates to:
  /// **'手机「无线调试」中显示同一指纹时，说明授权来自本机。'**
  String get settingsFingerprintFooter;

  /// No description provided for @settingsIdentityReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取调试密钥。请重新打开此页。'**
  String get settingsIdentityReadFailed;

  /// No description provided for @settingsIdentityResetFooter.
  ///
  /// In zh, this message translates to:
  /// **'重置后，已授权的手机需要重新允许调试。'**
  String get settingsIdentityResetFooter;

  /// No description provided for @settingsUpdating.
  ///
  /// In zh, this message translates to:
  /// **'正在更新…'**
  String get settingsUpdating;

  /// No description provided for @settingsRefreshFingerprintAction.
  ///
  /// In zh, this message translates to:
  /// **'更新指纹'**
  String get settingsRefreshFingerprintAction;

  /// No description provided for @settingsPickPemTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择 PEM 私钥文件'**
  String get settingsPickPemTitle;

  /// No description provided for @settingsKeyFileTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'密钥文件太大。请选择不超过 32 KB 的文件。'**
  String get settingsKeyFileTooLarge;

  /// No description provided for @settingsSelectedFileUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取所选文件，请重新选择。'**
  String get settingsSelectedFileUnreadable;

  /// No description provided for @settingsReviewReplaceAction.
  ///
  /// In zh, this message translates to:
  /// **'查看受影响的设备'**
  String get settingsReviewReplaceAction;

  /// No description provided for @settingsPrivateKeyLabel.
  ///
  /// In zh, this message translates to:
  /// **'私钥文本'**
  String get settingsPrivateKeyLabel;

  /// No description provided for @settingsPrivateKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'粘贴 RSA 私钥'**
  String get settingsPrivateKeyHint;

  /// No description provided for @settingsChooseFileAction.
  ///
  /// In zh, this message translates to:
  /// **'选取文件'**
  String get settingsChooseFileAction;

  /// No description provided for @settingsLogsExported.
  ///
  /// In zh, this message translates to:
  /// **'运行日志已导出'**
  String get settingsLogsExported;

  /// No description provided for @settingsLogsExportFailed.
  ///
  /// In zh, this message translates to:
  /// **'日志未能导出，请重新选择保存位置。'**
  String get settingsLogsExportFailed;

  /// No description provided for @settingsLogsClearTitle.
  ///
  /// In zh, this message translates to:
  /// **'清空运行日志？'**
  String get settingsLogsClearTitle;

  /// No description provided for @settingsLogsClearMessage.
  ///
  /// In zh, this message translates to:
  /// **'本机已有日志将被删除，之后仍会记录新的运行事件。'**
  String get settingsLogsClearMessage;

  /// No description provided for @settingsLogsClearAction.
  ///
  /// In zh, this message translates to:
  /// **'清空日志'**
  String get settingsLogsClearAction;

  /// No description provided for @settingsLogsCleared.
  ///
  /// In zh, this message translates to:
  /// **'运行日志已清空'**
  String get settingsLogsCleared;

  /// No description provided for @settingsLogsClearFailed.
  ///
  /// In zh, this message translates to:
  /// **'日志未能清空，请稍后重试。'**
  String get settingsLogsClearFailed;

  /// No description provided for @settingsLogsServiceDisabled.
  ///
  /// In zh, this message translates to:
  /// **'本次运行未启用日志服务。'**
  String get settingsLogsServiceDisabled;

  /// No description provided for @settingsLogsStorageUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法写入本机存储，当前仅保留最近的内存记录。'**
  String get settingsLogsStorageUnavailable;

  /// No description provided for @settingsLogsHistoryIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'部分日志无法读取，已显示可用记录。'**
  String get settingsLogsHistoryIncomplete;

  /// No description provided for @settingsLogsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无符合条件的日志。'**
  String get settingsLogsEmpty;

  /// No description provided for @settingsLogsAllLevels.
  ///
  /// In zh, this message translates to:
  /// **'全部级别'**
  String get settingsLogsAllLevels;

  /// No description provided for @settingsLogsAllAreas.
  ///
  /// In zh, this message translates to:
  /// **'全部来源'**
  String get settingsLogsAllAreas;

  /// No description provided for @settingsLogsFileSection.
  ///
  /// In zh, this message translates to:
  /// **'日志文件'**
  String get settingsLogsFileSection;

  /// No description provided for @settingsLogsExportAction.
  ///
  /// In zh, this message translates to:
  /// **'导出日志'**
  String get settingsLogsExportAction;

  /// No description provided for @settingsToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get settingsToday;

  /// No description provided for @settingsCloseAction.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get settingsCloseAction;

  /// No description provided for @settingsLogsFilterTitle.
  ///
  /// In zh, this message translates to:
  /// **'日志筛选'**
  String get settingsLogsFilterTitle;

  /// No description provided for @settingsLogsApplyFilter.
  ///
  /// In zh, this message translates to:
  /// **'应用筛选'**
  String get settingsLogsApplyFilter;

  /// No description provided for @settingsLogsLevel.
  ///
  /// In zh, this message translates to:
  /// **'级别'**
  String get settingsLogsLevel;

  /// No description provided for @settingsLogsArea.
  ///
  /// In zh, this message translates to:
  /// **'来源'**
  String get settingsLogsArea;

  /// No description provided for @settingsLogsAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get settingsLogsAll;

  /// No description provided for @settingsLogLevelInfo.
  ///
  /// In zh, this message translates to:
  /// **'信息'**
  String get settingsLogLevelInfo;

  /// No description provided for @settingsLogLevelWarning.
  ///
  /// In zh, this message translates to:
  /// **'警告'**
  String get settingsLogLevelWarning;

  /// No description provided for @settingsLogLevelError.
  ///
  /// In zh, this message translates to:
  /// **'错误'**
  String get settingsLogLevelError;

  /// No description provided for @settingsLogAreaApp.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get settingsLogAreaApp;

  /// No description provided for @settingsLogAreaConnection.
  ///
  /// In zh, this message translates to:
  /// **'连接'**
  String get settingsLogAreaConnection;

  /// No description provided for @settingsLogAreaVideo.
  ///
  /// In zh, this message translates to:
  /// **'画面'**
  String get settingsLogAreaVideo;

  /// No description provided for @settingsLogAreaAudio.
  ///
  /// In zh, this message translates to:
  /// **'声音'**
  String get settingsLogAreaAudio;

  /// No description provided for @settingsLogAreaRuntime.
  ///
  /// In zh, this message translates to:
  /// **'核心'**
  String get settingsLogAreaRuntime;

  /// No description provided for @settingsLogDecoderSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选用解码器：{decoder}（{mode}）'**
  String settingsLogDecoderSelected(String decoder, String mode);

  /// No description provided for @settingsLogHardwareDecoding.
  ///
  /// In zh, this message translates to:
  /// **'硬件解码'**
  String get settingsLogHardwareDecoding;

  /// No description provided for @settingsLogSoftwareDecoding.
  ///
  /// In zh, this message translates to:
  /// **'软件解码'**
  String get settingsLogSoftwareDecoding;

  /// No description provided for @settingsLogAccelerationUnknown.
  ///
  /// In zh, this message translates to:
  /// **'硬件加速状态未知'**
  String get settingsLogAccelerationUnknown;

  /// No description provided for @settingsLogDecoderFailed.
  ///
  /// In zh, this message translates to:
  /// **'解码器尝试失败：{decoder}'**
  String settingsLogDecoderFailed(String decoder);

  /// No description provided for @settingsLogRequestCompleted.
  ///
  /// In zh, this message translates to:
  /// **'操作已完成：{command}'**
  String settingsLogRequestCompleted(String command);

  /// No description provided for @settingsLogRequestFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作未完成：{command}'**
  String settingsLogRequestFailed(String command);

  /// No description provided for @settingsLogPlaybackFailed.
  ///
  /// In zh, this message translates to:
  /// **'播放失败'**
  String get settingsLogPlaybackFailed;

  /// No description provided for @settingsLogOutputReleased.
  ///
  /// In zh, this message translates to:
  /// **'播放器释放回执'**
  String get settingsLogOutputReleased;

  /// No description provided for @settingsLogAppStarted.
  ///
  /// In zh, this message translates to:
  /// **'应用启动'**
  String get settingsLogAppStarted;

  /// No description provided for @settingsLogBootstrapStarted.
  ///
  /// In zh, this message translates to:
  /// **'正在初始化'**
  String get settingsLogBootstrapStarted;

  /// No description provided for @settingsLogBootstrapReady.
  ///
  /// In zh, this message translates to:
  /// **'初始化完成'**
  String get settingsLogBootstrapReady;

  /// No description provided for @settingsLogBootstrapFailed.
  ///
  /// In zh, this message translates to:
  /// **'初始化失败'**
  String get settingsLogBootstrapFailed;

  /// No description provided for @settingsLogFlutterError.
  ///
  /// In zh, this message translates to:
  /// **'界面发生错误'**
  String get settingsLogFlutterError;

  /// No description provided for @settingsLogAsyncError.
  ///
  /// In zh, this message translates to:
  /// **'异步任务发生错误'**
  String get settingsLogAsyncError;

  /// No description provided for @settingsLogAppLifecycle.
  ///
  /// In zh, this message translates to:
  /// **'应用状态变化'**
  String get settingsLogAppLifecycle;

  /// No description provided for @settingsLogDeviceChanged.
  ///
  /// In zh, this message translates to:
  /// **'设备连接状态变化'**
  String get settingsLogDeviceChanged;

  /// No description provided for @settingsLogDevicesChanged.
  ///
  /// In zh, this message translates to:
  /// **'设备状态变化'**
  String get settingsLogDevicesChanged;

  /// No description provided for @settingsLogSessionDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'控制会话已断开'**
  String get settingsLogSessionDisconnected;

  /// No description provided for @settingsLogSessionFailed.
  ///
  /// In zh, this message translates to:
  /// **'控制会话失败'**
  String get settingsLogSessionFailed;

  /// No description provided for @settingsLogSessionStopped.
  ///
  /// In zh, this message translates to:
  /// **'控制会话已结束'**
  String get settingsLogSessionStopped;

  /// No description provided for @settingsLogSessionOutputFailed.
  ///
  /// In zh, this message translates to:
  /// **'画面输出失败'**
  String get settingsLogSessionOutputFailed;

  /// No description provided for @settingsLogAudioUpdated.
  ///
  /// In zh, this message translates to:
  /// **'设备声音状态变化'**
  String get settingsLogAudioUpdated;

  /// No description provided for @settingsLogDropped.
  ///
  /// In zh, this message translates to:
  /// **'日志写入繁忙，部分记录已丢弃'**
  String get settingsLogDropped;

  /// No description provided for @settingsLogVideoPrepare.
  ///
  /// In zh, this message translates to:
  /// **'视频准备完成'**
  String get settingsLogVideoPrepare;

  /// No description provided for @settingsLogVideoTexture.
  ///
  /// In zh, this message translates to:
  /// **'视频纹理已创建'**
  String get settingsLogVideoTexture;

  /// No description provided for @settingsLogVideoPresentation.
  ///
  /// In zh, this message translates to:
  /// **'平台视频纹理已准备'**
  String get settingsLogVideoPresentation;

  /// No description provided for @settingsRecordsImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导入记录未完成。请检查所选文件或位置后重试。'**
  String get settingsRecordsImportFailed;

  /// No description provided for @settingsRecordsFileTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'设备记录文件须小于 1 MB。'**
  String get settingsRecordsFileTooLarge;

  /// No description provided for @settingsRecordsAlreadyImported.
  ///
  /// In zh, this message translates to:
  /// **'此文件已导入，已核对本机记录。'**
  String get settingsRecordsAlreadyImported;

  /// No description provided for @settingsRecordsImported.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已导入。请在手机上重新允许调试。'**
  String get settingsRecordsImported;

  /// No description provided for @settingsRecordsSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存记录未完成。请检查所选文件或位置后重试。'**
  String get settingsRecordsSaveFailed;

  /// No description provided for @settingsRecordsSavedTo.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已保存至 {location}'**
  String settingsRecordsSavedTo(String location);

  /// No description provided for @settingsRecordsReloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'重新加载记录未完成。请检查所选文件或位置后重试。'**
  String get settingsRecordsReloadFailed;

  /// No description provided for @settingsRecordsImportedReloaded.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已导入，界面已重新加载。'**
  String get settingsRecordsImportedReloaded;

  /// No description provided for @settingsRecordsImportedNeedsReload.
  ///
  /// In zh, this message translates to:
  /// **'设备记录已导入。请点「重新加载记录」，无需再次导入。'**
  String get settingsRecordsImportedNeedsReload;

  /// No description provided for @settingsRecordsReloadAction.
  ///
  /// In zh, this message translates to:
  /// **'重新加载记录'**
  String get settingsRecordsReloadAction;

  /// No description provided for @settingsRecordsExportTitle.
  ///
  /// In zh, this message translates to:
  /// **'导出记录'**
  String get settingsRecordsExportTitle;

  /// No description provided for @settingsRecordsExportSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'导出设备与偏好，不含手机授权'**
  String get settingsRecordsExportSubtitle;

  /// No description provided for @settingsRecordsImportTitle.
  ///
  /// In zh, this message translates to:
  /// **'导入记录'**
  String get settingsRecordsImportTitle;

  /// No description provided for @settingsRecordsImportSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'导入前可预览将新增的设备'**
  String get settingsRecordsImportSubtitle;

  /// No description provided for @settingsRecordsFooter.
  ///
  /// In zh, this message translates to:
  /// **'记录包含设备名称、连接方式和偏好，不含手机授权。'**
  String get settingsRecordsFooter;

  /// No description provided for @settingsCacheClearTitle.
  ///
  /// In zh, this message translates to:
  /// **'释放 {size} 空间？'**
  String settingsCacheClearTitle(String size);

  /// No description provided for @settingsCacheClearMessage.
  ///
  /// In zh, this message translates to:
  /// **'使用中的 {size} 将继续保留。清理后再次查看时，将从手机重新获取。'**
  String settingsCacheClearMessage(String size);

  /// No description provided for @settingsCacheClearAction.
  ///
  /// In zh, this message translates to:
  /// **'清理 {size}'**
  String settingsCacheClearAction(String size);

  /// No description provided for @settingsCacheNothingReclaimed.
  ///
  /// In zh, this message translates to:
  /// **'本次没有可回收内容，使用中的暂存已保留。'**
  String get settingsCacheNothingReclaimed;

  /// No description provided for @settingsCacheReclaimed.
  ///
  /// In zh, this message translates to:
  /// **'已回收 {size}，受保护内容已保留。'**
  String settingsCacheReclaimed(String size);

  /// No description provided for @settingsCacheClearFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法清理媒体暂存。请关闭正在使用的文件后再试。'**
  String get settingsCacheClearFailed;

  /// No description provided for @settingsCacheRecheckTooltip.
  ///
  /// In zh, this message translates to:
  /// **'重新检查占用'**
  String get settingsCacheRecheckTooltip;

  /// No description provided for @settingsCacheUnreadableTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取媒体暂存'**
  String get settingsCacheUnreadableTitle;

  /// No description provided for @settingsCacheUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'无法读取媒体暂存。请重试。'**
  String get settingsCacheUnreadable;

  /// No description provided for @settingsCacheUsed.
  ///
  /// In zh, this message translates to:
  /// **'已占用'**
  String get settingsCacheUsed;

  /// No description provided for @settingsCacheReclaimable.
  ///
  /// In zh, this message translates to:
  /// **'可清理'**
  String get settingsCacheReclaimable;

  /// No description provided for @settingsCacheReclaimableDetail.
  ///
  /// In zh, this message translates to:
  /// **'已完成且未在使用的副本'**
  String get settingsCacheReclaimableDetail;

  /// No description provided for @settingsCacheInUse.
  ///
  /// In zh, this message translates to:
  /// **'使用中'**
  String get settingsCacheInUse;

  /// No description provided for @settingsCacheInUseDetail.
  ///
  /// In zh, this message translates to:
  /// **'正在传输或预览，暂不清理'**
  String get settingsCacheInUseDetail;

  /// No description provided for @settingsCacheReserved.
  ///
  /// In zh, this message translates to:
  /// **'准备中'**
  String get settingsCacheReserved;

  /// No description provided for @settingsCacheFooter.
  ///
  /// In zh, this message translates to:
  /// **'清理只删除本机暂存副本，手机原件和已保存到系统的文件均会保留。'**
  String get settingsCacheFooter;

  /// No description provided for @settingsCacheSpaceUnverified.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取本机剩余空间。请检查存储空间后重试。'**
  String get settingsCacheSpaceUnverified;

  /// No description provided for @settingsCacheProtectedSection.
  ///
  /// In zh, this message translates to:
  /// **'还没保存到本机的文件'**
  String get settingsCacheProtectedSection;

  /// No description provided for @settingsCacheViewTransfer.
  ///
  /// In zh, this message translates to:
  /// **'查看传输'**
  String get settingsCacheViewTransfer;

  /// No description provided for @settingsCacheSaveToSystem.
  ///
  /// In zh, this message translates to:
  /// **'保存到系统位置'**
  String get settingsCacheSaveToSystem;

  /// No description provided for @settingsCacheShareUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认分享是否完成。请先查看接收文件的应用。'**
  String get settingsCacheShareUnconfirmed;

  /// No description provided for @settingsCacheSystemShare.
  ///
  /// In zh, this message translates to:
  /// **'系统分享'**
  String get settingsCacheSystemShare;

  /// No description provided for @settingsCacheClearing.
  ///
  /// In zh, this message translates to:
  /// **'正在清理…'**
  String get settingsCacheClearing;

  /// No description provided for @settingsImportPreviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'导入预览'**
  String get settingsImportPreviewTitle;

  /// No description provided for @settingsImportRecordsAction.
  ///
  /// In zh, this message translates to:
  /// **'导入 {count} 条记录'**
  String settingsImportRecordsAction(int count);

  /// No description provided for @settingsImportAlreadyDone.
  ///
  /// In zh, this message translates to:
  /// **'此文件已经导入'**
  String get settingsImportAlreadyDone;

  /// No description provided for @settingsImportWillAdd.
  ///
  /// In zh, this message translates to:
  /// **'将新增 {count} 条记录'**
  String settingsImportWillAdd(int count);

  /// No description provided for @settingsImportLastAdded.
  ///
  /// In zh, this message translates to:
  /// **'上次新增 {count} 条记录'**
  String settingsImportLastAdded(int count);

  /// No description provided for @settingsImportPrefsMatch.
  ///
  /// In zh, this message translates to:
  /// **'当前全局偏好与此文件一致。'**
  String get settingsImportPrefsMatch;

  /// No description provided for @settingsImportPrefsChanged.
  ///
  /// In zh, this message translates to:
  /// **'全局偏好已变化，可在设置中核对当前值。'**
  String get settingsImportPrefsChanged;

  /// No description provided for @settingsImportPrefsKept.
  ///
  /// In zh, this message translates to:
  /// **'上次导入保留了本机全局偏好。'**
  String get settingsImportPrefsKept;

  /// No description provided for @settingsImportAuthNote.
  ///
  /// In zh, this message translates to:
  /// **'导入后，手机仍需单独授权。各设备的画质、电源和剪贴板偏好需重新设置。'**
  String get settingsImportAuthNote;

  /// No description provided for @settingsImportOptionsSection.
  ///
  /// In zh, this message translates to:
  /// **'选项'**
  String get settingsImportOptionsSection;

  /// No description provided for @settingsImportGlobalPrefs.
  ///
  /// In zh, this message translates to:
  /// **'同时导入全局偏好'**
  String get settingsImportGlobalPrefs;

  /// No description provided for @settingsPrefAdbBurstMode.
  ///
  /// In zh, this message translates to:
  /// **'连接性能偏好'**
  String get settingsPrefAdbBurstMode;

  /// No description provided for @settingsPrefFileViewMode.
  ///
  /// In zh, this message translates to:
  /// **'文件显示方式'**
  String get settingsPrefFileViewMode;

  /// No description provided for @settingsPrefFileSortKey.
  ///
  /// In zh, this message translates to:
  /// **'文件排序'**
  String get settingsPrefFileSortKey;

  /// No description provided for @settingsPrefFileSortAscending.
  ///
  /// In zh, this message translates to:
  /// **'文件升序排列'**
  String get settingsPrefFileSortAscending;

  /// No description provided for @settingsPrefQualityPreset.
  ///
  /// In zh, this message translates to:
  /// **'默认画质'**
  String get settingsPrefQualityPreset;

  /// No description provided for @settingsPrefMaxSize.
  ///
  /// In zh, this message translates to:
  /// **'默认分辨率上限'**
  String get settingsPrefMaxSize;

  /// No description provided for @settingsPrefMaxFps.
  ///
  /// In zh, this message translates to:
  /// **'默认帧率'**
  String get settingsPrefMaxFps;

  /// No description provided for @settingsPrefVideoBitRate.
  ///
  /// In zh, this message translates to:
  /// **'默认码率'**
  String get settingsPrefVideoBitRate;

  /// No description provided for @settingsPrefVideoCodec.
  ///
  /// In zh, this message translates to:
  /// **'默认视频格式'**
  String get settingsPrefVideoCodec;

  /// No description provided for @settingsPrefVideoEncoder.
  ///
  /// In zh, this message translates to:
  /// **'默认编码器'**
  String get settingsPrefVideoEncoder;

  /// No description provided for @settingsPrefGlobal.
  ///
  /// In zh, this message translates to:
  /// **'全局偏好'**
  String get settingsPrefGlobal;

  /// No description provided for @settingsValueFollowPlatform.
  ///
  /// In zh, this message translates to:
  /// **'跟随平台'**
  String get settingsValueFollowPlatform;

  /// No description provided for @settingsValueOriginal.
  ///
  /// In zh, this message translates to:
  /// **'原画'**
  String get settingsValueOriginal;

  /// No description provided for @settingsValueOn.
  ///
  /// In zh, this message translates to:
  /// **'开启'**
  String get settingsValueOn;

  /// No description provided for @settingsValueAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动'**
  String get settingsValueAuto;

  /// No description provided for @settingsValueFollowSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get settingsValueFollowSystem;

  /// No description provided for @settingsValueGrid.
  ///
  /// In zh, this message translates to:
  /// **'宫格'**
  String get settingsValueGrid;

  /// No description provided for @settingsValueList.
  ///
  /// In zh, this message translates to:
  /// **'列表'**
  String get settingsValueList;

  /// No description provided for @settingsValueName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get settingsValueName;

  /// No description provided for @settingsValueSize.
  ///
  /// In zh, this message translates to:
  /// **'大小'**
  String get settingsValueSize;

  /// No description provided for @settingsValueModified.
  ///
  /// In zh, this message translates to:
  /// **'修改时间'**
  String get settingsValueModified;

  /// No description provided for @settingsValueType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get settingsValueType;

  /// No description provided for @settingsValueSmooth.
  ///
  /// In zh, this message translates to:
  /// **'流畅'**
  String get settingsValueSmooth;

  /// No description provided for @settingsValueBalanced.
  ///
  /// In zh, this message translates to:
  /// **'均衡'**
  String get settingsValueBalanced;

  /// No description provided for @settingsValueClear.
  ///
  /// In zh, this message translates to:
  /// **'清晰'**
  String get settingsValueClear;

  /// No description provided for @pagesNotificationsRefreshFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先刷新通知列表，再清除通知。'**
  String get pagesNotificationsRefreshFirst;

  /// No description provided for @pagesNotificationsNothingToClear.
  ///
  /// In zh, this message translates to:
  /// **'没有可清除的通知；常驻通知由手机应用管理。'**
  String get pagesNotificationsNothingToClear;

  /// No description provided for @pagesNotificationsClearedSummary.
  ///
  /// In zh, this message translates to:
  /// **'已清除 {count} 条通知{details}。'**
  String pagesNotificationsClearedSummary(int count, String details);

  /// No description provided for @pagesNotificationsPendingDetail.
  ///
  /// In zh, this message translates to:
  /// **'，{count} 条等待手机确认'**
  String pagesNotificationsPendingDetail(int count);

  /// No description provided for @pagesNotificationsFailedDetail.
  ///
  /// In zh, this message translates to:
  /// **'，{count} 条暂时无法确认，请刷新列表'**
  String pagesNotificationsFailedDetail(int count);

  /// No description provided for @pagesNotificationsClearAllUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认哪些通知已清除。请先刷新列表。'**
  String get pagesNotificationsClearAllUnconfirmed;

  /// No description provided for @pagesNotificationCleared.
  ///
  /// In zh, this message translates to:
  /// **'已清除手机上的通知。'**
  String get pagesNotificationCleared;

  /// No description provided for @pagesNotificationClearPending.
  ///
  /// In zh, this message translates to:
  /// **'清除请求已提交，等待手机确认。'**
  String get pagesNotificationClearPending;

  /// No description provided for @pagesNotificationClearUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认这条通知是否已清除。请先刷新列表。'**
  String get pagesNotificationClearUnconfirmed;

  /// No description provided for @pagesNotificationsTitle.
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get pagesNotificationsTitle;

  /// No description provided for @pagesNotificationsClearing.
  ///
  /// In zh, this message translates to:
  /// **'正在清除通知'**
  String get pagesNotificationsClearing;

  /// No description provided for @pagesNotificationsClearAllTooltip.
  ///
  /// In zh, this message translates to:
  /// **'清除全部通知'**
  String get pagesNotificationsClearAllTooltip;

  /// No description provided for @pagesNotificationsSyncUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前无法同步通知'**
  String get pagesNotificationsSyncUnavailable;

  /// No description provided for @pagesNotificationsSyncFailure.
  ///
  /// In zh, this message translates to:
  /// **'请确认手机已连接，也可以直接在手机上查看。'**
  String get pagesNotificationsSyncFailure;

  /// No description provided for @pagesContinueOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'在手机上继续处理'**
  String get pagesContinueOnPhone;

  /// No description provided for @pagesNotificationsOpenOnPhoneFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法在手机上打开通知。请解锁手机后再试。'**
  String get pagesNotificationsOpenOnPhoneFailed;

  /// No description provided for @pagesNotificationsNeedsSetup.
  ///
  /// In zh, this message translates to:
  /// **'通知访问需要设置'**
  String get pagesNotificationsNeedsSetup;

  /// No description provided for @pagesNotificationsStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止接收通知'**
  String get pagesNotificationsStopped;

  /// No description provided for @pagesNotificationsUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'没能读取手机通知'**
  String get pagesNotificationsUnreadable;

  /// No description provided for @pagesNotificationsLimited.
  ///
  /// In zh, this message translates to:
  /// **'通知同步受限'**
  String get pagesNotificationsLimited;

  /// No description provided for @pagesNotificationsUnreadableMessage.
  ///
  /// In zh, this message translates to:
  /// **'可以刷新列表，或打开手机屏幕查看。'**
  String get pagesNotificationsUnreadableMessage;

  /// No description provided for @pagesEnableNotificationsAndCalls.
  ///
  /// In zh, this message translates to:
  /// **'开启通知与来电'**
  String get pagesEnableNotificationsAndCalls;

  /// No description provided for @pagesNotificationsEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'手机上没有通知'**
  String get pagesNotificationsEmptyTitle;

  /// No description provided for @pagesRefreshCurrentNotifications.
  ///
  /// In zh, this message translates to:
  /// **'刷新当前通知'**
  String get pagesRefreshCurrentNotifications;

  /// No description provided for @pagesNotificationsPartial.
  ///
  /// In zh, this message translates to:
  /// **'这里只能显示部分手机通知。其余通知请在手机上查看。'**
  String get pagesNotificationsPartial;

  /// No description provided for @pagesToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get pagesToday;

  /// No description provided for @pagesYesterday.
  ///
  /// In zh, this message translates to:
  /// **'昨天'**
  String get pagesYesterday;

  /// No description provided for @pagesNotificationOriginalMissing.
  ///
  /// In zh, this message translates to:
  /// **'找不到这条通知的原内容。你可以打开手机屏幕查看。'**
  String get pagesNotificationOriginalMissing;

  /// No description provided for @pagesNotificationOpenOnPhoneFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法在手机上打开这条通知。请解锁手机后再试。'**
  String get pagesNotificationOpenOnPhoneFailed;

  /// No description provided for @pagesNow.
  ///
  /// In zh, this message translates to:
  /// **'现在'**
  String get pagesNow;

  /// No description provided for @pagesMinutesAgo.
  ///
  /// In zh, this message translates to:
  /// **'{minutes}分钟前'**
  String pagesMinutesAgo(int minutes);

  /// No description provided for @pagesPhoneNotification.
  ///
  /// In zh, this message translates to:
  /// **'手机通知'**
  String get pagesPhoneNotification;

  /// No description provided for @pagesReceivedAt.
  ///
  /// In zh, this message translates to:
  /// **'收到于 {date} {time}'**
  String pagesReceivedAt(String date, String time);

  /// No description provided for @pagesClearNotificationTooltip.
  ///
  /// In zh, this message translates to:
  /// **'清除通知'**
  String get pagesClearNotificationTooltip;

  /// No description provided for @pagesCallActionUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认操作是否生效。请先查看手机上的来电状态。'**
  String get pagesCallActionUnconfirmed;

  /// No description provided for @pagesCallsTitle.
  ///
  /// In zh, this message translates to:
  /// **'电话'**
  String get pagesCallsTitle;

  /// No description provided for @pagesCallsRingingOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'{name} · 铃声在手机'**
  String pagesCallsRingingOnPhone(String name);

  /// No description provided for @pagesCallsAudioOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'{name} · 声音仍在手机'**
  String pagesCallsAudioOnPhone(String name);

  /// No description provided for @pagesCallsStatusUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取通话状态'**
  String get pagesCallsStatusUnreadable;

  /// No description provided for @pagesCallsCheckConnection.
  ///
  /// In zh, this message translates to:
  /// **'请检查手机连接，或直接在手机上查看。'**
  String get pagesCallsCheckConnection;

  /// No description provided for @pagesCallsOpenPhoneUi.
  ///
  /// In zh, this message translates to:
  /// **'打开手机电话界面'**
  String get pagesCallsOpenPhoneUi;

  /// No description provided for @pagesCallsOpenCallUiFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开来电界面。请直接在手机上处理。'**
  String get pagesCallsOpenCallUiFailed;

  /// No description provided for @pagesCallsObservationStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止接收来电'**
  String get pagesCallsObservationStopped;

  /// No description provided for @pagesCallsNoCall.
  ///
  /// In zh, this message translates to:
  /// **'当前没有通话'**
  String get pagesCallsNoCall;

  /// No description provided for @pagesCallsIdleMessage.
  ///
  /// In zh, this message translates to:
  /// **'来电时，这里会显示是谁打来的。'**
  String get pagesCallsIdleMessage;

  /// No description provided for @pagesOpening.
  ///
  /// In zh, this message translates to:
  /// **'正在打开…'**
  String get pagesOpening;

  /// No description provided for @pagesCallsOpenPhone.
  ///
  /// In zh, this message translates to:
  /// **'打开手机电话'**
  String get pagesCallsOpenPhone;

  /// No description provided for @pagesCallsAnswerOnScreen.
  ///
  /// In zh, this message translates to:
  /// **'打开手机画面接听'**
  String get pagesCallsAnswerOnScreen;

  /// No description provided for @pagesCallsOpenCallScreen.
  ///
  /// In zh, this message translates to:
  /// **'打开手机通话界面'**
  String get pagesCallsOpenCallScreen;

  /// No description provided for @pagesCallsReadInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取来电状态。请直接在手机上查看。'**
  String get pagesCallsReadInterrupted;

  /// No description provided for @pagesCallsEnableObservation.
  ///
  /// In zh, this message translates to:
  /// **'重新接收'**
  String get pagesCallsEnableObservation;

  /// No description provided for @pagesCallsCheckStatus.
  ///
  /// In zh, this message translates to:
  /// **'检查通话状态'**
  String get pagesCallsCheckStatus;

  /// No description provided for @pagesCallsUnknownCaller.
  ///
  /// In zh, this message translates to:
  /// **'来电者未知'**
  String get pagesCallsUnknownCaller;

  /// No description provided for @pagesAppsTitle.
  ///
  /// In zh, this message translates to:
  /// **'全部应用'**
  String get pagesAppsTitle;

  /// No description provided for @pagesAppsSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索应用'**
  String get pagesAppsSearchHint;

  /// No description provided for @pagesAppsSearchResults.
  ///
  /// In zh, this message translates to:
  /// **'搜索结果'**
  String get pagesAppsSearchResults;

  /// No description provided for @pagesAppsUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取应用'**
  String get pagesAppsUnreadable;

  /// No description provided for @pagesAppsEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有可显示的应用'**
  String get pagesAppsEmptyTitle;

  /// No description provided for @pagesAppsNotFound.
  ///
  /// In zh, this message translates to:
  /// **'未找到应用'**
  String get pagesAppsNotFound;

  /// No description provided for @pagesAppsEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'连接设备后重新获取应用列表。'**
  String get pagesAppsEmptyMessage;

  /// No description provided for @pagesAppsSearchTip.
  ///
  /// In zh, this message translates to:
  /// **'试试应用名称或包名。'**
  String get pagesAppsSearchTip;

  /// No description provided for @pagesRecheck.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get pagesRecheck;

  /// No description provided for @pagesClearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清除搜索'**
  String get pagesClearSearch;

  /// No description provided for @pagesAppsFooter.
  ///
  /// In zh, this message translates to:
  /// **'点一下按上次的方式打开。长按或右键可以换成手机屏幕或独立窗口，也可以固定到常用。'**
  String get pagesAppsFooter;

  /// No description provided for @pagesAppOpenUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认应用是否已打开。请先查看手机屏幕。'**
  String get pagesAppOpenUnconfirmed;

  /// No description provided for @pagesAppMoveToPhone.
  ///
  /// In zh, this message translates to:
  /// **'放回手机'**
  String get pagesAppMoveToPhone;

  /// No description provided for @pagesAppOpenOnPhone.
  ///
  /// In zh, this message translates to:
  /// **'在手机屏幕中打开'**
  String get pagesAppOpenOnPhone;

  /// No description provided for @pagesAppSwitchToWindow.
  ///
  /// In zh, this message translates to:
  /// **'切到已打开的窗口'**
  String get pagesAppSwitchToWindow;

  /// No description provided for @pagesAppOpenWindow.
  ///
  /// In zh, this message translates to:
  /// **'在独立窗口中打开'**
  String get pagesAppOpenWindow;

  /// No description provided for @pagesAppPin.
  ///
  /// In zh, this message translates to:
  /// **'固定到常用'**
  String get pagesAppPin;

  /// No description provided for @pagesAppUnpin.
  ///
  /// In zh, this message translates to:
  /// **'从常用移除'**
  String get pagesAppUnpin;

  /// No description provided for @pagesCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get pagesCancel;

  /// No description provided for @pagesAppIconUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'图标暂不可用'**
  String get pagesAppIconUnavailable;

  /// No description provided for @pagesAppIconLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取图标'**
  String get pagesAppIconLoading;

  /// No description provided for @pagesActivitiesTitle.
  ///
  /// In zh, this message translates to:
  /// **'当前活动'**
  String get pagesActivitiesTitle;

  /// No description provided for @pagesActivitiesUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取活动'**
  String get pagesActivitiesUnreadable;

  /// No description provided for @pagesActivitiesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无正在进行的活动'**
  String get pagesActivitiesEmpty;

  /// No description provided for @pagesThisDevice.
  ///
  /// In zh, this message translates to:
  /// **'此设备'**
  String get pagesThisDevice;

  /// No description provided for @pagesActivitiesPendingSection.
  ///
  /// In zh, this message translates to:
  /// **'需要确认'**
  String get pagesActivitiesPendingSection;

  /// No description provided for @pagesActivitiesOngoingSection.
  ///
  /// In zh, this message translates to:
  /// **'正在进行'**
  String get pagesActivitiesOngoingSection;

  /// No description provided for @pagesActivityStopTitle.
  ///
  /// In zh, this message translates to:
  /// **'停止「{name}」？'**
  String pagesActivityStopTitle(String name);

  /// No description provided for @pagesActivityStopAction.
  ///
  /// In zh, this message translates to:
  /// **'停止活动'**
  String get pagesActivityStopAction;

  /// No description provided for @pagesStop.
  ///
  /// In zh, this message translates to:
  /// **'停止'**
  String get pagesStop;

  /// No description provided for @pagesWindowCloseUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认窗口是否已关闭。请先查看窗口状态。'**
  String get pagesWindowCloseUnconfirmed;

  /// No description provided for @pagesLaunchStillPending.
  ///
  /// In zh, this message translates to:
  /// **'不确定应用有没有打开。请看一眼手机，没打开就再点一次。'**
  String get pagesLaunchStillPending;

  /// No description provided for @pagesRecheckAction.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get pagesRecheckAction;

  /// No description provided for @pagesLaunchCloseMessage.
  ///
  /// In zh, this message translates to:
  /// **'这会停止本次画面，不会强制关闭手机上的应用。重新打开时，已有任务可能会移到新窗口。'**
  String get pagesLaunchCloseMessage;

  /// No description provided for @pagesRouteErrorTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法打开'**
  String get pagesRouteErrorTitle;

  /// No description provided for @pagesBackToDevices.
  ///
  /// In zh, this message translates to:
  /// **'返回设备列表'**
  String get pagesBackToDevices;

  /// No description provided for @pagesCloseWindow.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗口'**
  String get pagesCloseWindow;

  /// No description provided for @pagesReload.
  ///
  /// In zh, this message translates to:
  /// **'重新读取'**
  String get pagesReload;

  /// No description provided for @pagesRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get pagesRetry;

  /// No description provided for @pagesShareCancelFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法关闭这次分享。请稍后重试。'**
  String get pagesShareCancelFailed;

  /// No description provided for @pagesShareAlreadyHandled.
  ///
  /// In zh, this message translates to:
  /// **'这次分享已处理，请重新从系统分享。'**
  String get pagesShareAlreadyHandled;

  /// No description provided for @pagesShareImporting.
  ///
  /// In zh, this message translates to:
  /// **'分享内容还未准备完成。'**
  String get pagesShareImporting;

  /// No description provided for @pagesShareEmptySelection.
  ///
  /// In zh, this message translates to:
  /// **'请选择要发送的内容。'**
  String get pagesShareEmptySelection;

  /// No description provided for @pagesShareConnectionChanged.
  ///
  /// In zh, this message translates to:
  /// **'手机刚才断开过。请再选一次要发到哪里。'**
  String get pagesShareConnectionChanged;

  /// No description provided for @pagesShareDirectoryUnverified.
  ///
  /// In zh, this message translates to:
  /// **'目标设备或目录无法核验，请重新选择。'**
  String get pagesShareDirectoryUnverified;

  /// No description provided for @pagesShareCopyTextFailed.
  ///
  /// In zh, this message translates to:
  /// **'未能把文字复制到手机。请检查手机连接后重试。'**
  String get pagesShareCopyTextFailed;

  /// No description provided for @pagesShareSendFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法发送这次分享。请检查手机连接后重试。'**
  String get pagesShareSendFailed;

  /// No description provided for @pagesShareHandledOrChanged.
  ///
  /// In zh, this message translates to:
  /// **'这次分享已处理或来源已变化，请重新从系统分享。'**
  String get pagesShareHandledOrChanged;

  /// No description provided for @pagesShareReading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取分享内容，完成后即可发送。你也可以取消本次分享。'**
  String get pagesShareReading;

  /// No description provided for @pagesShareIncomingFiles.
  ///
  /// In zh, this message translates to:
  /// **'传入 {count} 个文件'**
  String pagesShareIncomingFiles(int count);

  /// No description provided for @pagesShareWriteClipboard.
  ///
  /// In zh, this message translates to:
  /// **'写入设备剪贴板'**
  String get pagesShareWriteClipboard;

  /// No description provided for @pagesShareReceiverSection.
  ///
  /// In zh, this message translates to:
  /// **'接收设备'**
  String get pagesShareReceiverSection;

  /// No description provided for @pagesShareNoDevices.
  ///
  /// In zh, this message translates to:
  /// **'当前没有已连接设备。先恢复设备连接，再返回这里选择；也可以取消本次分享。'**
  String get pagesShareNoDevices;

  /// No description provided for @pagesShareDirectorySection.
  ///
  /// In zh, this message translates to:
  /// **'目标目录'**
  String get pagesShareDirectorySection;

  /// No description provided for @pagesShareDirectoryLabel.
  ///
  /// In zh, this message translates to:
  /// **'设备上的完整目录'**
  String get pagesShareDirectoryLabel;

  /// No description provided for @pagesShareDirectoryHelper.
  ///
  /// In zh, this message translates to:
  /// **'同名文件会在传输中心等待你确认'**
  String get pagesShareDirectoryHelper;

  /// No description provided for @pagesShareBrowseDirectory.
  ///
  /// In zh, this message translates to:
  /// **'浏览设备目录'**
  String get pagesShareBrowseDirectory;

  /// No description provided for @pagesShareTarget.
  ///
  /// In zh, this message translates to:
  /// **'本次目标：{device} · {destination}'**
  String pagesShareTarget(String device, String destination);

  /// No description provided for @pagesShareClipboard.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板'**
  String get pagesShareClipboard;

  /// No description provided for @pagesShareFilesSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'文件任务已提交；再次确认不会重复提交这批文件。'**
  String get pagesShareFilesSubmitted;

  /// No description provided for @pagesShareTextCopied.
  ///
  /// In zh, this message translates to:
  /// **'文字已写入指定设备剪贴板。'**
  String get pagesShareTextCopied;

  /// No description provided for @pagesShareSendText.
  ///
  /// In zh, this message translates to:
  /// **'发送文字'**
  String get pagesShareSendText;

  /// No description provided for @pagesShareSendFiles.
  ///
  /// In zh, this message translates to:
  /// **'发送文件'**
  String get pagesShareSendFiles;

  /// No description provided for @pagesShareSendToDevice.
  ///
  /// In zh, this message translates to:
  /// **'发送到设备'**
  String get pagesShareSendToDevice;

  /// No description provided for @pagesSubmitting.
  ///
  /// In zh, this message translates to:
  /// **'正在提交…'**
  String get pagesSubmitting;

  /// No description provided for @pagesShareContinue.
  ///
  /// In zh, this message translates to:
  /// **'继续完成'**
  String get pagesShareContinue;

  /// No description provided for @pagesShareConfirmSend.
  ///
  /// In zh, this message translates to:
  /// **'确认发送'**
  String get pagesShareConfirmSend;

  /// No description provided for @pagesClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get pagesClose;

  /// No description provided for @pagesShareReadErrors.
  ///
  /// In zh, this message translates to:
  /// **'有些分享内容无法读取。请回原应用重新分享这些内容。'**
  String get pagesShareReadErrors;

  /// No description provided for @pagesShareConnectedVia.
  ///
  /// In zh, this message translates to:
  /// **'已连接 · {transport}'**
  String pagesShareConnectedVia(String transport);

  /// No description provided for @pagesRetryAfterUpdate.
  ///
  /// In zh, this message translates to:
  /// **'更新后重新读取'**
  String get pagesRetryAfterUpdate;

  /// No description provided for @settingsIdentityNoDevices.
  ///
  /// In zh, this message translates to:
  /// **'目前没有设备使用全局密钥。更换后，新连接将使用新密钥。'**
  String get settingsIdentityNoDevices;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'ja',
    'ko',
    'pt',
    'ru',
    'th',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'th':
      return AppLocalizationsTh();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
