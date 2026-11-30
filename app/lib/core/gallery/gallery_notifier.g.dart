// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'gallery_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 一个相册页的照片和视频。首次读取边到边显示；已有内容时读完再整批替换，
/// 浏览中不会被半份结果打乱。读取失败保留已显示的内容。
/// 读取跟随设备连接：连接变化时停止旧连接上的读取，重新连上后自动再读一次。

@ProviderFor(GalleryNotifier)
final galleryProvider = GalleryNotifierFamily._();

/// 一个相册页的照片和视频。首次读取边到边显示；已有内容时读完再整批替换，
/// 浏览中不会被半份结果打乱。读取失败保留已显示的内容。
/// 读取跟随设备连接：连接变化时停止旧连接上的读取，重新连上后自动再读一次。
final class GalleryNotifierProvider
    extends $NotifierProvider<GalleryNotifier, GalleryState> {
  /// 一个相册页的照片和视频。首次读取边到边显示；已有内容时读完再整批替换，
  /// 浏览中不会被半份结果打乱。读取失败保留已显示的内容。
  /// 读取跟随设备连接：连接变化时停止旧连接上的读取，重新连上后自动再读一次。
  GalleryNotifierProvider._({
    required GalleryNotifierFamily super.from,
    required (DeviceSnapshot, {Object scope}) super.argument,
  }) : super(
         retry: null,
         name: r'galleryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$galleryNotifierHash();

  @override
  String toString() {
    return r'galleryProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  GalleryNotifier create() => GalleryNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GalleryState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GalleryState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is GalleryNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$galleryNotifierHash() => r'4281d0e2103e05c64b2054bd3e32206d4a774df6';

/// 一个相册页的照片和视频。首次读取边到边显示；已有内容时读完再整批替换，
/// 浏览中不会被半份结果打乱。读取失败保留已显示的内容。
/// 读取跟随设备连接：连接变化时停止旧连接上的读取，重新连上后自动再读一次。

final class GalleryNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          GalleryNotifier,
          GalleryState,
          GalleryState,
          GalleryState,
          (DeviceSnapshot, {Object scope})
        > {
  GalleryNotifierFamily._()
    : super(
        retry: null,
        name: r'galleryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 一个相册页的照片和视频。首次读取边到边显示；已有内容时读完再整批替换，
  /// 浏览中不会被半份结果打乱。读取失败保留已显示的内容。
  /// 读取跟随设备连接：连接变化时停止旧连接上的读取，重新连上后自动再读一次。

  GalleryNotifierProvider call(
    DeviceSnapshot device, {
    required Object scope,
  }) => GalleryNotifierProvider._(argument: (device, scope: scope), from: this);

  @override
  String toString() => r'galleryProvider';
}

/// 一个相册页的照片和视频。首次读取边到边显示；已有内容时读完再整批替换，
/// 浏览中不会被半份结果打乱。读取失败保留已显示的内容。
/// 读取跟随设备连接：连接变化时停止旧连接上的读取，重新连上后自动再读一次。

abstract class _$GalleryNotifier extends $Notifier<GalleryState> {
  late final _$args = ref.$arg as (DeviceSnapshot, {Object scope});
  DeviceSnapshot get device => _$args.$1;
  Object get scope => _$args.scope;

  GalleryState build(DeviceSnapshot device, {required Object scope});
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GalleryState, GalleryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<GalleryState, GalleryState>,
              GalleryState,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(_$args.$1, scope: _$args.scope),
    );
  }
}
