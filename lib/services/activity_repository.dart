import 'package:uuid/uuid.dart';
import '../db/app_database.dart';
import '../models/activity.dart';
import '../models/route_point.dart';

class ActivityAggregates {
  final double totalDistanceM;
  final int totalDurationS;
  final int activityCount;

  const ActivityAggregates({
    required this.totalDistanceM,
    required this.totalDurationS,
    required this.activityCount,
  });
}

class PersonalRecords {
  final double longestDistanceM;
  final double bestAvgSpeedKmh;
  final int longestDurationS;

  const PersonalRecords({
    required this.longestDistanceM,
    required this.bestAvgSpeedKmh,
    required this.longestDurationS,
  });

  factory PersonalRecords.fromActivities(List<Activity> activities) {
    if (activities.isEmpty) {
      return const PersonalRecords(
        longestDistanceM: 0,
        bestAvgSpeedKmh: 0,
        longestDurationS: 0,
      );
    }
    return PersonalRecords(
      longestDistanceM: activities
          .map((a) => a.distanceM)
          .reduce((a, b) => a > b ? a : b),
      bestAvgSpeedKmh: activities
          .map((a) => a.avgSpeedKmh)
          .reduce((a, b) => a > b ? a : b),
      longestDurationS: activities
          .map((a) => a.durationS)
          .reduce((a, b) => a > b ? a : b),
    );
  }
}

class ActivityRepository {
  ActivityRepository._();
  static final ActivityRepository instance = ActivityRepository._();

  final _uuid = const Uuid();

  String newActivityId() => _uuid.v4();

  Future<void> saveActivity(Activity activity) async {
    final db = await AppDatabase.instance.database;
    await db.transaction((txn) async {
      await txn.insert('activities', activity.toMap());
      for (final point in activity.route) {
        await txn.insert('route_points', point.toMap(activity.id));
      }
    });
  }

  Future<List<Activity>> getAllActivities({required String uid}) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'activities',
      where: 'uid = ?',
      whereArgs: [uid],
      orderBy: 'started_at DESC',
    );
    return rows.map(Activity.fromMap).toList();
  }

  Future<Activity?> getActivityWithRoute(String id) async {
    final db = await AppDatabase.instance.database;
    final activityRows = await db.query(
      'activities',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (activityRows.isEmpty) return null;

    final pointRows = await db.query(
      'route_points',
      where: 'activity_id = ?',
      whereArgs: [id],
      orderBy: 'ts ASC',
    );
    final route = pointRows.map(RoutePoint.fromMap).toList();
    return Activity.fromMap(activityRows.first).copyWith(route: route);
  }

  Future<List<Activity>> getUnsyncedActivities() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query('activities', where: 'synced = 0');
    return rows.map(Activity.fromMap).toList();
  }

  Future<void> markSynced(String id) async {
    final db = await AppDatabase.instance.database;
    await db.update(
      'activities',
      {'synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<ActivityAggregates> getAggregates({required String uid}) async {
    final db = await AppDatabase.instance.database;
    final result = await db.rawQuery('''
      SELECT
        COALESCE(SUM(distance_m), 0) as total_distance,
        COALESCE(SUM(duration_s), 0) as total_duration,
        COUNT(*) as activity_count
      FROM activities WHERE uid = ?
    ''', [uid]);
    final row = result.first;
    return ActivityAggregates(
      totalDistanceM: (row['total_distance'] as num).toDouble(),
      totalDurationS: (row['total_duration'] as num).toInt(),
      activityCount: (row['activity_count'] as num).toInt(),
    );
  }

  Future<ActivityAggregates> getAggregatesInRange({
    required String uid,
    required DateTime from,
    DateTime? until,
  }) async {
    final db = await AppDatabase.instance.database;
    final untilMs = (until ?? DateTime.now()).millisecondsSinceEpoch;
    final result = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(distance_m), 0) as total_distance,
        COALESCE(SUM(duration_s), 0) as total_duration,
        COUNT(*) as activity_count
      FROM activities WHERE uid = ? AND started_at >= ? AND started_at < ?
    ''',
      [uid, from.millisecondsSinceEpoch, untilMs],
    );
    final row = result.first;
    return ActivityAggregates(
      totalDistanceM: (row['total_distance'] as num).toDouble(),
      totalDurationS: (row['total_duration'] as num).toInt(),
      activityCount: (row['activity_count'] as num).toInt(),
    );
  }

  Future<PersonalRecords> getPersonalRecords({required String uid}) async {
    final activities = await getAllActivities(uid: uid);
    return PersonalRecords.fromActivities(activities);
  }

  Future<int> getCurrentStreakDays({required String uid}) async {
    final activities = await getAllActivities(uid: uid);
    if (activities.isEmpty) return 0;

    final days = activities
        .map((a) => DateTime(a.startedAt.year, a.startedAt.month, a.startedAt.day))
        .toSet();

    var today = DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);

    // Not having done anything yet today shouldn't break the streak - only
    // check yesterday onwards in that case.
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}
