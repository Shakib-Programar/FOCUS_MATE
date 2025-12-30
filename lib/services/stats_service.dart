import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StatsService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String? get _userId => _auth.currentUser?.uid;

  // Get user stats document reference
  static DocumentReference get _statsRef =>
      _firestore.collection('user_stats').doc(_userId);

  // Initialize stats for new user
  static Future<void> initializeStats() async {
    if (_userId == null) return;
    final doc = await _statsRef.get();
    if (!doc.exists) {
      await _statsRef.set({
        'totalTasks': 0,
        'completedTasks': 0,
        'totalFocusMinutes': 0,
        'focusSessions': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    }
  }

  // Stream user stats
  static Stream<Map<String, dynamic>> streamStats() {
    if (_userId == null) {
      return Stream.value({
        'totalTasks': 0,
        'completedTasks': 0,
        'totalFocusMinutes': 0,
        'focusSessions': 0,
      });
    }
    return _statsRef.snapshots().map((doc) {
      if (!doc.exists) {
        return {
          'totalTasks': 0,
          'completedTasks': 0,
          'totalFocusMinutes': 0,
          'focusSessions': 0,
        };
      }
      return doc.data() as Map<String, dynamic>;
    });
  }

  // Add a task
  static Future<void> addTask() async {
    if (_userId == null) return;
    await _statsRef.set({
      'totalTasks': FieldValue.increment(1),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Complete a task
  static Future<void> completeTask() async {
    if (_userId == null) return;
    await _statsRef.set({
      'completedTasks': FieldValue.increment(1),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Uncomplete a task (when status changes from completed to something else)
  static Future<void> uncompleteTask() async {
    if (_userId == null) return;
    await _statsRef.set({
      'completedTasks': FieldValue.increment(-1),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Delete a task
  static Future<void> deleteTask({bool wasCompleted = false}) async {
    if (_userId == null) return;
    final updates = <String, dynamic>{
      'totalTasks': FieldValue.increment(-1),
      'lastUpdated': FieldValue.serverTimestamp(),
    };
    if (wasCompleted) {
      updates['completedTasks'] = FieldValue.increment(-1);
    }
    await _statsRef.set(updates, SetOptions(merge: true));
  }

  // Add focus session time
  static Future<void> addFocusSession(int minutes) async {
    if (_userId == null) return;
    await _statsRef.set({
      'totalFocusMinutes': FieldValue.increment(minutes),
      'focusSessions': FieldValue.increment(1),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Calculate success rate
  static double calculateSuccessRate(int completed, int total) {
    if (total == 0) return 0;
    return (completed / total) * 100;
  }

  // Format focus time
  static String formatFocusTime(int totalMinutes, int sessions) {
    if (sessions == 0) return '0m';
    final avgMinutes = totalMinutes ~/ sessions;
    if (avgMinutes >= 60) {
      final hours = avgMinutes ~/ 60;
      final mins = avgMinutes % 60;
      return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
    }
    return '${avgMinutes}m';
  }
}
