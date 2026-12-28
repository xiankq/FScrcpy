// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'app_update_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 更新任务归主窗口所有，关闭弹窗或离开设置页不影响下载。

@ProviderFor(AppUpdateNotifier)
final appUpdateProvider = AppUpdateNotifierProvider._();

/// 更新任务归主窗口所有，关闭弹窗或离开设置页不影响下载。
final class AppUpdateNotifierProvider
    extends $NotifierProvider<AppUpdateNotifier, AppUpdateState?> {
  /// 更新任务归主窗口所有，关闭弹窗或离开设置页不影响下载。
  AppUpdateNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdateNotifierHash();

  @$internal
  @override
  AppUpdateNotifier create() => AppUpdateNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppUpdateState? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppUpdateState?>(value),
    );
  }
}

String _$appUpdateNotifierHash() => r'1ca1d960f25cc3f0c49d8a2434c25b0af758ae6a';

/// 更新任务归主窗口所有，关闭弹窗或离开设置页不影响下载。

abstract class _$AppUpdateNotifier extends $Notifier<AppUpdateState?> {
  AppUpdateState? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppUpdateState?, AppUpdateState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppUpdateState?, AppUpdateState?>,
              AppUpdateState?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
