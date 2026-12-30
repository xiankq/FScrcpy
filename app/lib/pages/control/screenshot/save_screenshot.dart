import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/content/content_cache_failure.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/files/saved_copies.dart';
import 'package:fscrcpy/core/media/video_screenshots.dart';
import 'package:fscrcpy/core/platform/clipboard_image.dart';
import 'package:fscrcpy/pages/control/widgets/remote_notices.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 截图默认保存。桌面用户点「复制」时才将图片写入剪贴板。
Future<void> saveScreenshot(
  BuildContext context,
  VideoScreenshot capture, {
  required String deviceId,
  required RemoteNotices notices,
  required String? directory,
  Future<bool> Function(String) copyImage = copyImageToClipboard,
}) async {
  final strings = context.l10n;
  final name =
      '${strings.controlScreenshotFileName(DateFormat('yyyyMMdd-HHmmss').format(DateTime.now()))}.png';
  void review() {
    if (context.mounted) {
      unawaited(
        ScreenshotRoute(
          deviceId: deviceId,
          $extra: capture,
        ).push<void>(context),
      );
    }
  }

  String? saved;
  try {
    if (SavedCopies.direct) {
      saved = await SavedCopies.copyInto(
        capture.localPath,
        await SavedCopies.directory(directory),
        name,
      );
    } else {
      await SavedCopies.publish(capture.localPath, name, image: true);
    }
  } catch (error) {
    if (error is! FileSystemException &&
        error is! RequestFailure &&
        error is! FileFailure &&
        error is! ContentCacheFailure &&
        error is! PlatformException) {
      rethrow;
    }
    review();
    return;
  }
  if (!context.mounted) return;
  final file = saved;
  Future<void> copy(String path) async {
    bool copied;
    try {
      copied = await copyImage(path);
    } catch (error) {
      if (error is! IOException && error is! PlatformException) rethrow;
      copied = false;
    }
    if (context.mounted) {
      notices.show(
        copied
            ? context.l10n.controlScreenshotSavedCopied
            : context.l10n.controlScreenshotCopyFailed,
      );
    }
  }

  notices.show(
    strings.controlScreenshotSaved,
    leading: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(DesignTokens.roundedSm),
      child: Image.file(
        File(file ?? capture.localPath),
        width: DesignTokens.componentBarButtonSize,
        height: DesignTokens.componentBarButtonSize,
        cacheWidth: DesignTokens.componentBarButtonSize.toInt() * 3,
        fit: BoxFit.cover,
      ),
    ),
    action: (label: strings.controlReviewActivities, onPressed: review),
    secondary: file == null
        ? null
        : (
            label: MaterialLocalizations.of(context).copyButtonLabel,
            onPressed: () => unawaited(copy(file)),
          ),
  );
}
