import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Global navigator key for showing dialogs from anywhere
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Background message handler - must be top-level function
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Background message: ${message.notification?.title}');
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final FirebaseMessaging _firebaseMessaging =
      FirebaseMessaging.instance;
  static bool _initialized = false;
  static final Map<String, Timer> _scheduledTimers = {};

  /// Initialize notification service
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Skip local notifications on web (not supported)
      if (!kIsWeb) {
        // Initialize local notifications
        const androidSettings = AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        );
        const iosSettings = DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );
        const initSettings = InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        );

        await _localNotifications.initialize(
          initSettings,
          onDidReceiveNotificationResponse: _onNotificationTapped,
        );
      }

      // Request permissions
      await _requestPermissions();

      // Setup Firebase Messaging (with error handling for web)
      await _setupFirebaseMessaging();

      _initialized = true;
      print('NotificationService initialized');
    } catch (e) {
      print('NotificationService initialization error: $e');
      _initialized = true; // Mark as initialized to prevent retry loops
    }
  }

  static Future<void> _requestPermissions() async {
    try {
      // Request local notification permissions (skip on web)
      if (!kIsWeb) {
        await _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      }

      // Request FCM permissions
      await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
    } catch (e) {
      print('Permission request error: $e');
    }
  }

  static Future<void> _setupFirebaseMessaging() async {
    try {
      // Get FCM token and save to Firestore
      final token = await _firebaseMessaging.getToken();
      if (token != null) {
        await _saveFcmToken(token);
      }

      // Listen for token refresh
      _firebaseMessaging.onTokenRefresh.listen(_saveFcmToken);

      // Handle foreground messages - show popup
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle background message tap
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

      // Set background handler (skip on web)
      if (!kIsWeb) {
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );
      }
    } catch (e) {
      print('Firebase Messaging setup error: $e');
    }
  }

  static Future<void> _saveFcmToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fcmToken': token,
        'tokenUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      print('FCM Token saved');
    }
  }

  /// Handle foreground messages - show popup dialog
  static void _handleForegroundMessage(RemoteMessage message) {
    print('Foreground message received: ${message.notification?.title}');

    final title = message.notification?.title ?? 'Reminder';
    final body = message.notification?.body ?? '';

    // Show popup dialog
    _showPopupNotification(title, body);

    // Also show local notification
    showLocalNotification(id: message.hashCode, title: title, body: body);
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    print('Message opened app: ${message.notification?.title}');
    // Navigate to relevant screen based on message data
  }

  static void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapped: ${response.payload}');
    // Handle notification tap - navigate to relevant screen
  }

  /// Show a popup notification dialog
  static void _showPopupNotification(String title, String body) {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _NotificationPopup(title: title, body: body),
    );
  }

  /// Show local notification immediately
  static Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'focusmate_reminders',
      'Reminders',
      channelDescription: 'Task and event reminders',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
      icon: '@mipmap/ic_launcher',
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      styleInformation: BigTextStyleInformation(''),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Skip local notifications on web
    if (!kIsWeb) {
      await _localNotifications.show(
        id,
        title,
        body,
        details,
        payload: payload,
      );
    }
  }

  /// Schedule a notification for a specific time
  static Future<void> scheduleNotification({
    required String id,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    await initialize();

    final now = DateTime.now();
    if (scheduledTime.isBefore(now)) {
      print('Cannot schedule notification in the past');
      return;
    }

    // Cancel existing notification with same ID
    cancelNotification(id);

    final delay = scheduledTime.difference(now);
    print('Scheduling notification "$title" in ${delay.inMinutes} minutes');

    // Use timer for in-app notifications
    final timer = Timer(delay, () {
      // Show popup
      _showPopupNotification(title, body);

      // Show local notification
      showLocalNotification(id: id.hashCode, title: title, body: body);

      _scheduledTimers.remove(id);
    });

    _scheduledTimers[id] = timer;

    // Also save to Firestore for server-side scheduling (if you have Cloud Functions)
    await _saveScheduledNotification(id, title, body, scheduledTime);
  }

  static Future<void> _saveScheduledNotification(
    String id,
    String title,
    String body,
    DateTime scheduledTime,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('scheduled_notifications')
        .doc(id)
        .set({
          'userId': user.uid,
          'title': title,
          'body': body,
          'scheduledTime': Timestamp.fromDate(scheduledTime),
          'sent': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  /// Cancel a scheduled notification
  static void cancelNotification(String id) {
    _scheduledTimers[id]?.cancel();
    _scheduledTimers.remove(id);
    if (!kIsWeb) {
      _localNotifications.cancel(id.hashCode);
    }

    // Remove from Firestore
    FirebaseFirestore.instance
        .collection('scheduled_notifications')
        .doc(id)
        .delete();
  }

  /// Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    for (final timer in _scheduledTimers.values) {
      timer.cancel();
    }
    _scheduledTimers.clear();
    if (!kIsWeb) {
      await _localNotifications.cancelAll();
    }
  }

  /// Show immediate popup reminder
  static void showReminderPopup({required String title, required String body}) {
    _showPopupNotification(title, body);
    showLocalNotification(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
    );
  }

  static int get activeNotificationCount => _scheduledTimers.length;
}

/// Beautiful popup notification widget
class _NotificationPopup extends StatefulWidget {
  final String title;
  final String body;

  const _NotificationPopup({required this.title, required this.body});

  @override
  State<_NotificationPopup> createState() => _NotificationPopupState();
}

class _NotificationPopupState extends State<_NotificationPopup>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    // Auto dismiss after 8 seconds
    Future.delayed(const Duration(seconds: 8), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A1A2E), Color(0xFF2D1B4E)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withOpacity(0.4),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with bell icon
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF6366F1).withOpacity(0.3),
                        const Color(0xFFEC4899).withOpacity(0.2),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.5),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'REMINDER',
                              style: TextStyle(
                                color: Color(0xFF6366F1),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Body
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        widget.body,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 15,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => Navigator.of(context).pop(),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.2),
                                  ),
                                ),
                                child: const Text(
                                  'Dismiss',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => Navigator.of(context).pop(),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF6366F1),
                                      Color(0xFFEC4899),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF6366F1,
                                      ).withOpacity(0.4),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'Got it!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Helper class to show notifications from anywhere in the app
class ReminderHelper {
  /// Schedule a task reminder
  static Future<void> scheduleTaskReminder({
    required String taskId,
    required String taskTitle,
    required DateTime reminderTime,
  }) async {
    await NotificationService.scheduleNotification(
      id: 'task_$taskId',
      title: '📋 Task Reminder',
      body: 'Don\'t forget: $taskTitle',
      scheduledTime: reminderTime,
    );
  }

  /// Schedule an event reminder
  static Future<void> scheduleEventReminder({
    required String eventId,
    required String eventTitle,
    required DateTime eventTime,
    required Duration beforeEvent,
  }) async {
    final reminderTime = eventTime.subtract(beforeEvent);

    String timeText;
    if (beforeEvent.inDays > 0) {
      timeText =
          '${beforeEvent.inDays} day${beforeEvent.inDays > 1 ? 's' : ''}';
    } else if (beforeEvent.inHours > 0) {
      timeText =
          '${beforeEvent.inHours} hour${beforeEvent.inHours > 1 ? 's' : ''}';
    } else if (beforeEvent.inMinutes > 0) {
      timeText =
          '${beforeEvent.inMinutes} minute${beforeEvent.inMinutes > 1 ? 's' : ''}';
    } else {
      timeText = 'now';
    }

    await NotificationService.scheduleNotification(
      id: 'event_${eventId}_${beforeEvent.inMinutes}',
      title: '📅 Event Starting ${timeText == 'now' ? 'Now' : 'in $timeText'}',
      body: eventTitle,
      scheduledTime: reminderTime,
    );
  }

  /// Show immediate reminder
  static void showImmediateReminder({
    required String title,
    required String body,
  }) {
    NotificationService.showReminderPopup(title: title, body: body);
  }
}
