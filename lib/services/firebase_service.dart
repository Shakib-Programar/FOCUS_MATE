import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  static User? get currentUser => _auth.currentUser;
  static bool get isLoggedIn => currentUser != null;

  // Auth state stream
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign Up with Email & Password
  static Future<({bool success, String? error, User? user})> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (displayName != null && credential.user != null) {
        await credential.user!.updateDisplayName(displayName);
      }

      // Create user document in Firestore
      if (credential.user != null) {
        await _firestore.collection('users').doc(credential.user!.uid).set({
          'email': email,
          'displayName': displayName ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return (success: true, error: null, user: credential.user);
    } on FirebaseAuthException catch (e) {
      return (success: false, error: _getAuthErrorMessage(e.code), user: null);
    } catch (e) {
      // Handle other Firebase errors
      if (e is FirebaseException) {
        return (
          success: false,
          error: _getAuthErrorMessage(e.code),
          user: null,
        );
      }
      return (
        success: false,
        error: 'Registration failed: ${e.toString()}',
        user: null,
      );
    }
  }

  // Sign In with Email & Password
  static Future<({bool success, String? error, User? user})> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return (success: true, error: null, user: credential.user);
    } on FirebaseAuthException catch (e) {
      return (success: false, error: _getAuthErrorMessage(e.code), user: null);
    } catch (e) {
      // Handle other Firebase errors
      if (e is FirebaseException) {
        return (
          success: false,
          error: _getAuthErrorMessage(e.code),
          user: null,
        );
      }
      return (
        success: false,
        error: 'Login failed: ${e.toString()}',
        user: null,
      );
    }
  }

  // Sign Out
  static Future<void> signOut() async {
    await _auth.signOut();
  }

  // Reset Password
  static Future<({bool success, String? error})> resetPassword(
    String email,
  ) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return (success: true, error: null);
    } on FirebaseAuthException catch (e) {
      return (success: false, error: _getAuthErrorMessage(e.code));
    } catch (e) {
      if (e is FirebaseException) {
        return (success: false, error: _getAuthErrorMessage(e.code));
      }
      return (success: false, error: 'Reset failed: ${e.toString()}');
    }
  }

  // Firestore - Save Task
  static Future<void> saveTask(Map<String, dynamic> task) async {
    if (currentUser == null) return;
    await _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .collection('tasks')
        .doc(task['id'])
        .set(task);
  }

  // Firestore - Get Tasks
  static Stream<QuerySnapshot> getTasks() {
    if (currentUser == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .collection('tasks')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Firestore - Delete Task
  static Future<void> deleteTask(String taskId) async {
    if (currentUser == null) return;
    await _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .collection('tasks')
        .doc(taskId)
        .delete();
  }

  // Firestore - Save Event
  static Future<void> saveEvent(Map<String, dynamic> event) async {
    if (currentUser == null) return;
    await _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .collection('events')
        .doc(event['id'])
        .set(event);
  }

  // Firestore - Get Events
  static Stream<QuerySnapshot> getEvents() {
    if (currentUser == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .collection('events')
        .snapshots();
  }

  // Error message helper
  static String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'weak-password':
        return 'Password is too weak';
      case 'email-already-in-use':
        return 'Email is already registered';
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-not-found':
        return 'No user found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'invalid-credential':
        return 'Invalid email or password';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Try again later';
      case 'network-request-failed':
        return 'Network error. Check your connection';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled';
      default:
        return 'Authentication failed ($code)';
    }
  }
}
