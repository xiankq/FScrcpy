import 'package:flutter/services.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/styles/locale.dart';

String remoteFailure(Object error, {String? fallback}) {
  if (error is MissingPluginException) return l10n.commonRemoteUnsupported;
  return failureMessage(
    error,
    fallback: fallback ?? l10n.commonRemoteActionFailed,
  );
}

String? remoteFailureCode(Object error) => switch (error) {
  RequestFailure(:final code) => code,
  PlatformException(:final code) => code,
  _ => null,
};
