import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:focus_mate/services/notification_service.dart' as notif;

enum NotificationTiming {
  none,
  atTime,
  minutes15,
  minutes30,
  hours1,
  hours2,
  hours3,
  hours6,
  hours12,
  day1,
  days2,
  week1,
  custom,
}

extension NotificationTimingMeta on NotificationTiming {
  String get label {
    switch (this) {
      case NotificationTiming.none:
        return 'No notification';
      case NotificationTiming.atTime:
        return 'At event time';
      case NotificationTiming.minutes15:
        return '15 minutes before';
      case NotificationTiming.minutes30:
        return '30 minutes before';
      case NotificationTiming.hours1:
        return '1 hour before';
      case NotificationTiming.hours2:
        return '2 hours before';
      case NotificationTiming.hours3:
        return '3 hours before';
      case NotificationTiming.hours6:
        return '6 hours before';
      case NotificationTiming.hours12:
        return '12 hours before';
      case NotificationTiming.day1:
        return '1 day before';
      case NotificationTiming.days2:
        return '2 days before';
      case NotificationTiming.week1:
        return '1 week before';
      case NotificationTiming.custom:
        return 'Custom time';
    }
  }

  Duration? get duration {
    switch (this) {
      case NotificationTiming.none:
        return null;
      case NotificationTiming.atTime:
        return Duration.zero;
      case NotificationTiming.minutes15:
        return const Duration(minutes: 15);
      case NotificationTiming.minutes30:
        return const Duration(minutes: 30);
      case NotificationTiming.hours1:
        return const Duration(hours: 1);
      case NotificationTiming.hours2:
        return const Duration(hours: 2);
      case NotificationTiming.hours3:
        return const Duration(hours: 3);
      case NotificationTiming.hours6:
        return const Duration(hours: 6);
      case NotificationTiming.hours12:
        return const Duration(hours: 12);
      case NotificationTiming.day1:
        return const Duration(days: 1);
      case NotificationTiming.days2:
        return const Duration(days: 2);
      case NotificationTiming.week1:
        return const Duration(days: 7);
      case NotificationTiming.custom:
        return null;
    }
  }

  IconData get icon {
    switch (this) {
      case NotificationTiming.none:
        return Icons.notifications_off;
      case NotificationTiming.atTime:
        return Icons.notifications_active;
      case NotificationTiming.minutes15:
      case NotificationTiming.minutes30:
        return Icons.access_time;
      case NotificationTiming.hours1:
      case NotificationTiming.hours2:
      case NotificationTiming.hours3:
      case NotificationTiming.hours6:
      case NotificationTiming.hours12:
        return Icons.schedule;
      case NotificationTiming.day1:
      case NotificationTiming.days2:
        return Icons.today;
      case NotificationTiming.week1:
        return Icons.date_range;
      case NotificationTiming.custom:
        return Icons.tune;
    }
  }
}

class NotificationService {
  static final Map<String, Timer> _scheduledNotifications = {};
  static bool _initialized = false;
  static bool _permissionGranted = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    // Request notification permission for web
    try {
      _permissionGranted = await _requestNotificationPermission();
      _initialized = true;
      print(
        'Notification service initialized. Permission granted: $_permissionGranted',
      );
    } catch (e) {
      print('Error initializing notifications: $e');
      _initialized = true;
    }
  }

  static Future<bool> _requestNotificationPermission() async {
    // For web, we'll simulate permission request
    // In a real web app, you'd use the Notification API
    return true;
  }

  static Future<void> scheduleEventNotification({
    required String id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    await initialize();

    final now = DateTime.now();
    if (scheduledDate.isBefore(now)) {
      return; // Don't schedule notifications for past events
    }

    // Cancel existing notification with same ID
    await cancelNotification(id);

    final delay = scheduledDate.difference(now);

    print(
      'Scheduling notification "$title" for ${scheduledDate.toString()} (in ${delay.inHours}h ${delay.inMinutes % 60}m)',
    );

    final timer = Timer(delay, () {
      _showNotification(title, body);
    });

    _scheduledNotifications[id] = timer;
  }

  static void _showNotification(String title, String body) {
    print('🔔 NOTIFICATION: $title - $body');

    // For web demo, we'll show a visual notification in the app
    // In a real app, this would trigger browser notifications
    _showInAppNotification(title, body);
  }

  static void _showInAppNotification(String title, String body) {
    // This will be handled by the UI layer
    NotificationDisplay.show(title, body);
  }

  static Future<void> cancelNotification(String id) async {
    final timer = _scheduledNotifications[id];
    if (timer != null) {
      timer.cancel();
      _scheduledNotifications.remove(id);
      print('Cancelled notification: $id');
    }
  }

  static Future<void> cancelAllNotifications() async {
    for (final timer in _scheduledNotifications.values) {
      timer.cancel();
    }
    _scheduledNotifications.clear();
    print('Cancelled all notifications');
  }

  static int get activeNotificationCount => _scheduledNotifications.length;
}

class NotificationDisplay {
  static final List<NotificationMessage> _notifications = [];
  static final List<VoidCallback> _listeners = [];

  static void show(String title, String body) {
    final notification = NotificationMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      body: body,
      timestamp: DateTime.now(),
    );

    _notifications.insert(0, notification);

    // Keep only last 10 notifications
    if (_notifications.length > 10) {
      _notifications.removeLast();
    }

    // Notify listeners
    for (final listener in _listeners) {
      listener();
    }

    // Auto-remove after 10 seconds
    Timer(const Duration(seconds: 10), () {
      _notifications.remove(notification);
      for (final listener in _listeners) {
        listener();
      }
    });
  }

  static void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  static void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  static List<NotificationMessage> get notifications =>
      List.unmodifiable(_notifications);

  static void clear() {
    _notifications.clear();
    for (final listener in _listeners) {
      listener();
    }
  }
}

class NotificationMessage {
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;

  NotificationMessage({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
  });
}

class _EventForm extends StatefulWidget {
  const _EventForm({this.initial, required this.onSubmit, this.onDelete});

  final CalendarEvent? initial;
  final ValueChanged<CalendarEvent> onSubmit;
  final VoidCallback? onDelete;

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _customHours;
  late final TextEditingController _customMinutes;
  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  Color _color = const Color(0xFF3B82F6);
  List<NotificationTiming> _notifications = [
    NotificationTiming.hours2,
    NotificationTiming.day1,
  ];
  Duration? _customNotificationTime;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initial?.title ?? '');
    _location = TextEditingController(text: widget.initial?.location ?? '');
    _date = widget.initial?.start ?? DateTime.now();
    _start = TimeOfDay.fromDateTime(widget.initial?.start ?? DateTime.now());
    _end = TimeOfDay.fromDateTime(
      widget.initial?.end ?? DateTime.now().add(const Duration(hours: 1)),
    );
    _color = widget.initial?.color ?? _color;
    _notifications =
        widget.initial?.notifications ??
        [NotificationTiming.hours2, NotificationTiming.day1];
    _customNotificationTime = widget.initial?.customNotificationTime;

    final customTime = _customNotificationTime ?? const Duration(hours: 2);
    _customHours = TextEditingController(text: customTime.inHours.toString());
    _customMinutes = TextEditingController(
      text: (customTime.inMinutes % 60).toString(),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _customHours.dispose();
    _customMinutes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickStart() async {
    final picked = await showTimePicker(context: context, initialTime: _start);
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _pickEnd() async {
    final picked = await showTimePicker(context: context, initialTime: _end);
    if (picked != null) setState(() => _end = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final startDt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _start.hour,
      _start.minute,
    );
    final endDt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _end.hour,
      _end.minute,
    );
    if (endDt.isBefore(startDt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time')),
      );
      return;
    }

    // Calculate custom notification time if custom is selected
    Duration? customTime;
    if (_notifications.contains(NotificationTiming.custom)) {
      final hours = int.tryParse(_customHours.text) ?? 0;
      final minutes = int.tryParse(_customMinutes.text) ?? 0;
      customTime = Duration(hours: hours, minutes: minutes);
    }

    final event = CalendarEvent(
      id:
          widget.initial?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: _title.text.trim(),
      start: startDt,
      end: endDt,
      location: _location.text.trim().isEmpty ? null : _location.text.trim(),
      color: _color,
      notifications: _notifications,
      customNotificationTime: customTime,
    );

    // Schedule notifications
    event.scheduleNotifications();

    widget.onSubmit(event);
  }

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFF3B82F6),
      const Color(0xFF22C55E),
      const Color(0xFFF59E0B),
      const Color(0xFFE11D48),
      const Color(0xFF8B5CF6),
      Colors.grey,
    ];
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.initial == null ? 'Add Event' : 'Edit Event',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  if (widget.onDelete != null)
                    IconButton(
                      onPressed: widget.onDelete,
                      icon: const Icon(Icons.delete, color: Colors.red),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _location,
                decoration: const InputDecoration(
                  labelText: 'Location (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickDate,
                      child: Text(DateFormat.yMMMd().format(_date)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickStart,
                      child: Text('Start ${_start.format(context)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickEnd,
                      child: Text('End ${_end.format(context)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Color',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: colors
                    .map(
                      (c) => GestureDetector(
                        onTap: () => setState(() => _color = c),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == c
                                  ? Colors.black
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),

              // Notifications Section
              const Text(
                'Notifications',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Get notified before your event:',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: NotificationTiming.values.map((timing) {
                        final isSelected = _notifications.contains(timing);
                        return FilterChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(timing.icon, size: 16),
                              const SizedBox(width: 4),
                              Text(timing.label),
                            ],
                          ),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                if (!_notifications.contains(timing)) {
                                  _notifications.add(timing);
                                }
                              } else {
                                _notifications.remove(timing);
                              }
                            });
                          },
                          selectedColor: const Color(
                            0xFF6B37FB,
                          ).withOpacity(0.2),
                          checkmarkColor: const Color(0xFF6B37FB),
                        );
                      }).toList(),
                    ),

                    // Custom notification time input
                    if (_notifications.contains(NotificationTiming.custom)) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Custom notification time:',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _customHours,
                              decoration: const InputDecoration(
                                labelText: 'Hours',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (_notifications.contains(
                                  NotificationTiming.custom,
                                )) {
                                  final hours = int.tryParse(v ?? '');
                                  if (hours == null || hours < 0) {
                                    return 'Valid hours required';
                                  }
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _customMinutes,
                              decoration: const InputDecoration(
                                labelText: 'Minutes',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (_notifications.contains(
                                  NotificationTiming.custom,
                                )) {
                                  final minutes = int.tryParse(v ?? '');
                                  if (minutes == null ||
                                      minutes < 0 ||
                                      minutes >= 60) {
                                    return 'Valid minutes (0-59)';
                                  }
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text('before event'),
                        ],
                      ),
                    ],

                    if (_notifications.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6B37FB).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Color(0xFF6B37FB),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_notifications.length} notification${_notifications.length != 1 ? 's' : ''} will be scheduled',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B37FB),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B37FB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    widget.initial == null ? 'Create Event' : 'Update Event',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  String _calendarName = "My Calendar";
  List<CalendarEvent> _events = [];
  late DateTime _focusedDay;
  late DateTime _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;
  bool _isLoading = true;
  StreamSubscription<QuerySnapshot>? _eventsSubscription;

  // Firebase references
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime.now();
    _selectedDay = DateTime.now();

    // Initialize notification service
    notif.NotificationService.initialize();

    // Load events from Firebase
    _loadEvents();
  }

  @override
  void dispose() {
    _eventsSubscription?.cancel();
    super.dispose();
  }

  void _loadEvents() {
    final userId = _userId;
    if (userId == null) {
      setState(() {
        _events = [];
        _isLoading = false;
      });
      return;
    }

    _eventsSubscription = _firestore
        .collection('calendar_events')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .listen(
          (snapshot) {
            final events = snapshot.docs
                .map((doc) => CalendarEvent.fromFirestore(doc))
                .toList();

            setState(() {
              _events = events;
              _isLoading = false;
            });

            // Schedule notifications for events
            for (final event in events) {
              if (event.notifications.isNotEmpty) {
                event.scheduleNotifications();
              }
            }
          },
          onError: (e) {
            print('Error loading events: $e');
            setState(() => _isLoading = false);
          },
        );
  }

  void _goTo(DateTime day) {
    setState(() {
      _focusedDay = DateTime(day.year, day.month, day.day);
      _selectedDay = DateTime(day.year, day.month, day.day);
    });
  }

  List<CalendarEvent> _getEventsForDay(DateTime day) {
    return _events.where((event) {
      return event.start.year == day.year &&
          event.start.month == day.month &&
          event.start.day == day.day;
    }).toList()..sort((a, b) => a.start.compareTo(b.start));
  }

  void _renameCalendar() async {
    final controller = TextEditingController(text: _calendarName);
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rename calendar'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Calendar name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, controller.text.trim());
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null && result.isNotEmpty) {
      setState(() => _calendarName = result);
    }
  }

  Future<void> _addOrUpdateEvent(CalendarEvent event) async {
    final userId = _userId;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to add events')),
      );
      return;
    }

    try {
      final eventData = {...event.toFirestore(), 'userId': userId};

      // Check if this is a new event (ID is a timestamp number) or existing (Firestore doc ID)
      final isNewEvent = int.tryParse(event.id) != null;

      if (isNewEvent) {
        // New event - add to Firestore
        await _firestore.collection('calendar_events').add({
          ...eventData,
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Event created!')));
        }
      } else {
        // Existing event - update in Firestore
        await _firestore
            .collection('calendar_events')
            .doc(event.id)
            .update(eventData);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Event updated!')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving event: $e')));
      }
    }
  }

  Future<void> _deleteEvent(String id) async {
    try {
      await _firestore.collection('calendar_events').doc(id).delete();
      notif.NotificationService.cancelNotification(id);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Event deleted!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting event: $e')));
      }
    }
  }

  void _showNotificationSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.notifications, color: Color(0xFF6B37FB)),
            SizedBox(width: 8),
            Text('Notification Settings'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Active Notifications: ${notif.NotificationService.activeNotificationCount}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Manage your event notifications:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            _NotificationSettingTile(
              icon: Icons.schedule,
              title: 'Upcoming Notifications',
              subtitle: 'View notifications scheduled for the next hour',
              onTap: () {
                Navigator.pop(context);
                _showUpcomingNotifications();
              },
            ),
            _NotificationSettingTile(
              icon: Icons.settings,
              title: 'Default Reminders',
              subtitle: 'Set default notification times for new events',
              onTap: () {
                Navigator.pop(context);
                _showDefaultRemindersDialog();
              },
            ),
            _NotificationSettingTile(
              icon: Icons.volume_up,
              title: 'Notification Sound',
              subtitle: 'Choose notification sound and vibration',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sound settings coming soon!')),
                );
              },
            ),
            _NotificationSettingTile(
              icon: Icons.clear_all,
              title: 'Clear All Notifications',
              subtitle:
                  'Cancel ${notif.NotificationService.activeNotificationCount} scheduled notifications',
              onTap: () {
                Navigator.pop(context);
                _clearAllNotifications();
              },
            ),
            _NotificationSettingTile(
              icon: Icons.history,
              title: 'Clear Notification History',
              subtitle: 'Clear displayed notifications',
              onTap: () {
                Navigator.pop(context);
                NotificationDisplay.clear();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification history cleared!'),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showUpcomingNotifications() {
    final now = DateTime.now();
    final nextHour = now.add(const Duration(hours: 1));

    final upcomingEvents = _events.where((event) {
      return event.notifications.isNotEmpty &&
          event.start.isAfter(now) &&
          event.start.isBefore(nextHour);
    }).toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Upcoming Notifications'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Events in the next hour with notifications:'),
            const SizedBox(height: 16),
            if (upcomingEvents.isEmpty)
              const Text('No events with notifications in the next hour.')
            else
              ...upcomingEvents.map((event) {
                final timeUntil = event.start.difference(now);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'In ${timeUntil.inMinutes} minutes • ${event.notifications.length} reminder(s)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showDefaultRemindersDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Default Reminders'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Default reminder settings will be applied to new events:'),
            SizedBox(height: 16),
            Text('• 2 hours before event'),
            Text('• 1 day before event'),
            SizedBox(height: 16),
            Text('You can customize reminders for each event individually.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _clearAllNotifications() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Notifications'),
        content: const Text(
          'Are you sure you want to cancel all scheduled notifications?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              notif.NotificationService.cancelAllNotifications();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All notifications cleared!')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text(
              'Clear All',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _openEventForm({CalendarEvent? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: _EventForm(
            initial: existing,
            onSubmit: (event) {
              Navigator.pop(context);
              _addOrUpdateEvent(event);
            },
            onDelete: existing == null
                ? null
                : () {
                    Navigator.pop(context);
                    _deleteEvent(existing.id);
                  },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedDayEvents = _getEventsForDay(_selectedDay);
    final selectedDayLabel = DateFormat.yMMMd().format(_selectedDay);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 0.5,
            title: Row(
              children: [
                Text(
                  _calendarName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: _renameCalendar,
                icon: const Icon(Icons.edit, color: Colors.blue),
                tooltip: 'Rename Calendar',
              ),
              IconButton(
                onPressed: _showNotificationSettings,
                icon: Stack(
                  children: [
                    const Icon(Icons.notifications, color: Color(0xFF6B37FB)),
                    if (notif.NotificationService.activeNotificationCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 12,
                            minHeight: 12,
                          ),
                          child: Text(
                            '${notif.NotificationService.activeNotificationCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
                tooltip: 'Notification Settings',
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedDay = DateTime.now();
                    _focusedDay = DateTime.now();
                  });
                },
                icon: const Icon(Icons.today, color: Colors.green),
                tooltip: 'Go to Today',
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: Colors.red,
            onPressed: () => _openEventForm(),
            child: const Icon(Icons.add, color: Colors.white),
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Full Calendar Widget
                Container(
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: TableCalendar<CalendarEvent>(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    focusedDay: _focusedDay,
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    calendarFormat: _calendarFormat,
                    eventLoader: _getEventsForDay,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    calendarStyle: const CalendarStyle(
                      outsideDaysVisible: false,
                      weekendTextStyle: TextStyle(color: Colors.red),
                      holidayTextStyle: TextStyle(color: Colors.red),
                      selectedDecoration: BoxDecoration(
                        color: Color(0xFF1D4ED8),
                        shape: BoxShape.circle,
                      ),
                      todayDecoration: BoxDecoration(
                        color: Color(0xFF3B82F6),
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      markersMaxCount: 3,
                    ),
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: true,
                      titleCentered: true,
                      formatButtonShowsNext: false,
                      formatButtonDecoration: BoxDecoration(
                        color: Color(0xFF1D4ED8),
                        borderRadius: BorderRadius.all(Radius.circular(12.0)),
                      ),
                      formatButtonTextStyle: TextStyle(color: Colors.white),
                    ),
                    onDaySelected: (selectedDay, focusedDay) {
                      if (!isSameDay(_selectedDay, selectedDay)) {
                        setState(() {
                          _selectedDay = selectedDay;
                          _focusedDay = focusedDay;
                        });
                      }
                    },
                    onFormatChanged: (format) {
                      if (_calendarFormat != format) {
                        setState(() {
                          _calendarFormat = format;
                        });
                      }
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                  ),
                ),

                // Events for Selected Day
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DividerLabel(label: 'Events for $selectedDayLabel'),
                        const SizedBox(height: 8),
                        Expanded(
                          child: selectedDayEvents.isEmpty
                              ? Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.04),
                                          blurRadius: 10,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      isSameDay(_selectedDay, DateTime.now())
                                          ? 'No events today. Tap + to add one.'
                                          : 'No events on this date. Tap + to add one.',
                                      style: const TextStyle(
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: selectedDayEvents.length,
                                  itemBuilder: (context, index) {
                                    final event = selectedDayEvents[index];
                                    return _AgendaTile(
                                      event: event,
                                      onTap: () =>
                                          _openEventForm(existing: event),
                                    );
                                  },
                                ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Notification Overlay
        const _NotificationOverlay(),
      ],
    );
  }
}

class _NotificationOverlay extends StatefulWidget {
  const _NotificationOverlay();

  @override
  State<_NotificationOverlay> createState() => _NotificationOverlayState();
}

class _NotificationOverlayState extends State<_NotificationOverlay> {
  @override
  void initState() {
    super.initState();
    NotificationDisplay.addListener(_onNotificationUpdate);
  }

  @override
  void dispose() {
    NotificationDisplay.removeListener(_onNotificationUpdate);
    super.dispose();
  }

  void _onNotificationUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = NotificationDisplay.notifications;

    if (notifications.isEmpty) {
      return const SizedBox.shrink();
    }

    return Positioned(
      top: 100,
      right: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: notifications.map((notification) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: _NotificationCard(notification: notification),
          );
        }).toList(),
      ),
    );
  }
}

class _NotificationCard extends StatefulWidget {
  const _NotificationCard({required this.notification});

  final NotificationMessage notification;

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: const Color(0xFF6B37FB), width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6B37FB),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Icon(
                      Icons.notifications_active,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.notification.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    DateFormat('HH:mm').format(widget.notification.timestamp),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                widget.notification.body,
                style: const TextStyle(fontSize: 13, color: Colors.black87),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DividerLabel extends StatelessWidget {
  const _DividerLabel({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: Colors.grey.shade300)),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.blue,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 1, color: Colors.grey.shade300)),
      ],
    );
  }
}

class _AgendaTile extends StatelessWidget {
  const _AgendaTile({required this.event, required this.onTap});
  final CalendarEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final timeLabel =
        '${DateFormat.jm().format(event.start)} - ${DateFormat.jm().format(event.end)}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 6, right: 10),
                decoration: BoxDecoration(
                  color: event.color,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timeLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (event.location != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        event.location!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                    if (event.notifications.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.notifications_active,
                            size: 14,
                            color: Color(0xFF6B37FB),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${event.notifications.length} reminder${event.notifications.length != 1 ? 's' : ''}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6B37FB),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationSettingTile extends StatelessWidget {
  const _NotificationSettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF6B37FB).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: const Color(0xFF6B37FB), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

class _EmptyAgenda extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Center(
        child: Text(
          'No events today. Tap + to add one.',
          style: TextStyle(color: Colors.black54),
        ),
      ),
    );
  }
}

class CalendarEvent {
  CalendarEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.location,
    required this.color,
    this.notifications = const [],
    this.customNotificationTime,
    this.userId,
  });

  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final String? location;
  final Color color;
  final List<NotificationTiming> notifications;
  final Duration? customNotificationTime;
  final String? userId;

  // Convert from Firestore document
  factory CalendarEvent.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Parse notifications
    final notificationStrings = List<String>.from(data['notifications'] ?? []);
    final notifications = notificationStrings
        .map(
          (s) => NotificationTiming.values.firstWhere(
            (e) => e.name == s,
            orElse: () => NotificationTiming.none,
          ),
        )
        .where((n) => n != NotificationTiming.none)
        .toList();

    // Parse custom notification time
    Duration? customTime;
    if (data['customNotificationMinutes'] != null) {
      customTime = Duration(minutes: data['customNotificationMinutes'] as int);
    }

    return CalendarEvent(
      id: doc.id,
      title: data['title'] ?? '',
      start: (data['start'] as Timestamp).toDate(),
      end: (data['end'] as Timestamp).toDate(),
      location: data['location'],
      color: Color(data['colorValue'] ?? 0xFF3B82F6),
      notifications: notifications,
      customNotificationTime: customTime,
      userId: data['userId'],
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'start': Timestamp.fromDate(start),
      'end': Timestamp.fromDate(end),
      'location': location,
      'colorValue': color.value,
      'notifications': notifications.map((n) => n.name).toList(),
      'customNotificationMinutes': customNotificationTime?.inMinutes,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  CalendarEvent copyWith({
    String? id,
    String? title,
    DateTime? start,
    DateTime? end,
    String? location,
    Color? color,
    List<NotificationTiming>? notifications,
    Duration? customNotificationTime,
    String? userId,
  }) {
    return CalendarEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      start: start ?? this.start,
      end: end ?? this.end,
      location: location ?? this.location,
      color: color ?? this.color,
      notifications: notifications ?? this.notifications,
      customNotificationTime:
          customNotificationTime ?? this.customNotificationTime,
      userId: userId ?? this.userId,
    );
  }

  Future<void> scheduleNotifications() async {
    // Cancel existing notifications for this event
    notif.NotificationService.cancelNotification(id);

    for (final timing in notifications) {
      DateTime? notificationTime;

      if (timing == NotificationTiming.custom &&
          customNotificationTime != null) {
        notificationTime = start.subtract(customNotificationTime!);
      } else if (timing.duration != null) {
        notificationTime = start.subtract(timing.duration!);
      }

      if (notificationTime != null &&
          notificationTime.isAfter(DateTime.now())) {
        final timeUntil = timing == NotificationTiming.atTime
            ? 'now'
            : timing.label.toLowerCase();

        await notif.NotificationService.scheduleNotification(
          id: '${id}_${timing.name}',
          title: '🔔 Upcoming Event: $title',
          body: location != null
              ? 'Starting $timeUntil at $location'
              : 'Starting $timeUntil',
          scheduledTime: notificationTime,
        );
      }
    }
  }
}

// No sample events - using Firebase
