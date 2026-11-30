import 'package:fscrcpy/core/settings/app_text.dart';

final class FileActionState {
  const FileActionState({this.busy = false, this.error});

  final bool busy;
  final AppText? error;
}
