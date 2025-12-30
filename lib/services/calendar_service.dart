import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CalendarEventModel {
  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final String? location;
  final int colorValue;
  final List<String> notifications;
  final int? customNotificationMinutes;
  final String? userId;

  CalendarEventModel({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.location,
    required this.colorValue,
    this.notifications = const [],
    this.customNotificationMinutes,
    this.userId,
  });

  factory CalendarEventModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CalendarEventModel(
      id: doc.id,
      title: data['title'] ?? '',
      start: (data['start'] as Timestamp).toDate(),
      end: (data['end'] as Timestamp).toDate(),
      location: data['location'],
      colorValue: data['colorValue'] ?? 0xFF3B82F6,
      notifications: List<String>.from(data['notifications'] ?? []),
      customNotificationMinutes: data['customNotificationMinutes'],
      userId: data['userId'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'start': Timestamp.fromDate(start),
      'end': Timestamp.fromDate(end),
      'location': location,
      'colorValue': colorValue,
      'notifications': notifications,
      'customNotificationMinutes': customNotificationMinutes,
      'userId': userId,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Color get color => Color(colorValue);
}

class CalendarService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  CollectionReference get _eventsCollection =>
      _firestore.collection('calendar_events');

  // Get all events for current user
  Stream<List<CalendarEventModel>> getEventsStream() {
    final userId = _userId;
    if (userId == null) {
      return Stream.value([]);
    }

    return _eventsCollection
        .where('userId', isEqualTo: userId)
        .orderBy('start')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CalendarEventModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Get events for a specific date range
  Future<List<CalendarEventModel>> getEventsForRange(
    DateTime start,
    DateTime end,
  ) async {
    final userId = _userId;
    if (userId == null) return [];

    final snapshot = await _eventsCollection
        .where('userId', isEqualTo: userId)
        .where('start', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('start', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    return snapshot.docs
        .map((doc) => CalendarEventModel.fromFirestore(doc))
        .toList();
  }

  // Add a new event
  Future<String> addEvent(CalendarEventModel event) async {
    final userId = _userId;
    if (userId == null) throw Exception('User not logged in');

    final docRef = await _eventsCollection.add({
      ...event.toFirestore(),
      'userId': userId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  // Update an existing event
  Future<void> updateEvent(CalendarEventModel event) async {
    final userId = _userId;
    if (userId == null) throw Exception('User not logged in');

    await _eventsCollection.doc(event.id).update({
      ...event.toFirestore(),
      'userId': userId,
    });
  }

  // Delete an event
  Future<void> deleteEvent(String eventId) async {
    await _eventsCollection.doc(eventId).delete();
  }

  // Get events for a specific day
  Future<List<CalendarEventModel>> getEventsForDay(DateTime day) async {
    final startOfDay = DateTime(day.year, day.month, day.day);
    final endOfDay = DateTime(day.year, day.month, day.day, 23, 59, 59);
    return getEventsForRange(startOfDay, endOfDay);
  }

  // Check if user is logged in
  bool get isLoggedIn => _userId != null;
}
