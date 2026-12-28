import 'dart:io';

import '../app_release.dart';

enum AppUpdateStage {
  downloading,
  verifying,
  ready,
  opening,
  downloadFailed,
  verificationFailed,
  storageFailed,
  openFailed;

  bool get busy => this == downloading || this == verifying || this == opening;
}

final class AppUpdateState {
  const AppUpdateState(
    this.release,
    this.stage, {
    this.source,
    this.received = 0,
    this.file,
  });

  final AppRelease release;
  final AppUpdateStage stage;
  final String? source;
  final int received;
  final File? file;
}
