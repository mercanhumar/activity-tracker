import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'activity_repository.dart';

class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();

  final _firestore = FirebaseFirestore.instance;
  bool _isSyncing = false;

  void start() {
    syncPendingActivities();
    Connectivity().onConnectivityChanged.listen((results) {
      final isOnline = !results.contains(ConnectivityResult.none);
      if (isOnline) {
        syncPendingActivities();
      }
    });
  }

  Future<void> syncPendingActivities() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final pending = await ActivityRepository.instance.getUnsyncedActivities();
      for (final activity in pending) {
        final full = await ActivityRepository.instance.getActivityWithRoute(
          activity.id,
        );
        if (full == null) continue;

        await _firestore.collection('activities').doc(full.id).set({
          'uid': full.uid,
          'startedAt': full.startedAt.millisecondsSinceEpoch,
          'endedAt': full.endedAt?.millisecondsSinceEpoch,
          'distanceM': full.distanceM,
          'durationS': full.durationS,
          'avgSpeedKmh': full.avgSpeedKmh,
          'weather': {
            'description': full.weatherDescription,
            'tempC': full.weatherTempC,
          },
          'route': full.route.map((p) => p.toFirestoreMap()).toList(),
        });

        await ActivityRepository.instance.markSynced(full.id);
      }
    } catch (_) {
      // Network or transient failure - will retry on the next connectivity
      // change or the next app launch.
    } finally {
      _isSyncing = false;
    }
  }
}
