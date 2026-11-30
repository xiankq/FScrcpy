// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'background_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BackgroundStatus _$BackgroundStatusFromJson(Map<String, dynamic> json) =>
    $checkedCreate('_BackgroundStatus', json, ($checkedConvert) {
      final val = _BackgroundStatus(
        supported: $checkedConvert('supported', (v) => v as bool? ?? false),
        canRequest: $checkedConvert('canRequest', (v) => v as bool? ?? false),
        running: $checkedConvert('running', (v) => v as bool? ?? false),
        stopped: $checkedConvert('stopped', (v) => v as bool? ?? false),
        stopReason: $checkedConvert(
          'stopReason',
          (v) => $enumDecodeNullable(_$BackgroundStopReasonEnumMap, v),
        ),
        batteryRestricted: $checkedConvert(
          'batteryRestricted',
          (v) => v as bool?,
        ),
        autostartSettings: $checkedConvert(
          'autostartSettings',
          (v) => v as bool? ?? false,
        ),
        connectionRequested: $checkedConvert(
          'connectionRequested',
          (v) => v as bool?,
        ),
        audioRequested: $checkedConvert('audioRequested', (v) => v as bool?),
        mediaPlaybackReady: $checkedConvert(
          'mediaPlaybackReady',
          (v) => v as bool?,
        ),
        notificationPermission: $checkedConvert(
          'notificationPermission',
          (v) => v as bool?,
        ),
        requested: $checkedConvert('requested', (v) => v as bool?),
        platform: $checkedConvert('platform', (v) => v as String?),
        failed: $checkedConvert('failed', (v) => v as bool?),
        title: $checkedConvert('title', (v) => v as String? ?? ''),
        reason: $checkedConvert('reason', (v) => v as String? ?? ''),
      );
      return val;
    });

Map<String, dynamic> _$BackgroundStatusToJson(_BackgroundStatus instance) =>
    <String, dynamic>{
      'supported': instance.supported,
      'canRequest': instance.canRequest,
      'running': instance.running,
      'stopped': instance.stopped,
      'stopReason': _$BackgroundStopReasonEnumMap[instance.stopReason],
      'batteryRestricted': instance.batteryRestricted,
      'autostartSettings': instance.autostartSettings,
      'connectionRequested': instance.connectionRequested,
      'audioRequested': instance.audioRequested,
      'mediaPlaybackReady': instance.mediaPlaybackReady,
      'notificationPermission': instance.notificationPermission,
      'requested': instance.requested,
      'platform': instance.platform,
      'failed': instance.failed,
      'title': instance.title,
      'reason': instance.reason,
    };

const _$BackgroundStopReasonEnumMap = {
  BackgroundStopReason.user: 'user',
  BackgroundStopReason.system: 'system',
};
