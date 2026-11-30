import 'package:fscrcpy/core/activities/models/activity.dart';

export 'package:fscrcpy/core/activities/models/activity.dart';

abstract interface class ActivityManagement {
  Future<ActivityCollection> readActivities({String? deviceId});
  Future<void> stopActivity(ActivityTarget target);
}
