import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:focus_mate/sign_login/loginScreen.dart';
import 'package:focus_mate/sign_login/registrationScreen.dart';
import 'package:focus_mate/splash_screen.dart';
import 'package:focus_mate/groups_page.dart';
import 'package:focus_mate/student_support_page.dart';
import 'package:focus_mate/services/stats_service.dart';
import 'package:focus_mate/services/notification_service.dart' as notif;
import 'focus_mode_page.dart';
import 'tasks_page.dart';
import 'calendar_page.dart';
import 'wellness_page.dart';
import 'focusmate_assistant_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyDv9GjENm2B09dEt0A-UzSxMfyOnc2MaeE",
        authDomain: "focusmate-1ad71.firebaseapp.com",
        projectId: "focusmate-1ad71",
        storageBucket: "focusmate-1ad71.firebasestorage.app",
        messagingSenderId: "1020543671156",
        appId: "1:1020543671156:web:24652af8b955daf8986a21",
      ),
    );
  } else {
    await Firebase.initializeApp();
  }

  // Initialize notification service
  await notif.NotificationService.initialize();

  runApp(const FocusMateApp());
}

class ThemeNotifier extends ChangeNotifier {
  // Light mode only
  bool get isDarkMode => false;

  // Theme colors (light mode)
  Color get bgColor => const Color(0xFFF8F9FF);
  Color get cardColor => Colors.white;
  Color get textColor => const Color(0xFF1A1A2E);
  Color get subtextColor => Colors.grey.shade600;
  Color get borderColor => Colors.grey.shade200;
}

final themeNotifier = ThemeNotifier();

class FocusMateApp extends StatefulWidget {
  const FocusMateApp({super.key});

  @override
  State<FocusMateApp> createState() => _FocusMateAppState();
}

class _FocusMateAppState extends State<FocusMateApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: notif.navigatorKey, // For showing notification popups
      debugShowCheckedModeBanner: false,
      title: 'FocusMate',
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF8F9FF),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF6B37FB),
          secondary: Color(0xFFE91E8C),
          surface: Colors.white,
        ),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/LoginScreen': (context) => const LoginScreen(),
        '/registrationScreen': (context) => const registrationScreen(),
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    const isDark = false;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8F9FF),
              Color(0xFFEEF2FF),
              Color(0xFFE8EDFF),
              Color(0xFFE0E7FF),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildHeader(context, isDark),
                  const SizedBox(height: 20),
                  _buildHeroSection(context, isDark),
                  const SizedBox(height: 30),
                  _buildQuickActions(context, isDark),
                  const SizedBox(height: 30),
                  _buildFeaturesList(context, isDark),
                  const SizedBox(height: 30),
                  _buildMetrics(isDark),
                  const SizedBox(height: 100), // Space for navbar
                ],
              ),
            ),
          ),
        ),
      ),
      extendBody: true,
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  Widget _buildBottomNavBar(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 25),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF2D1B4E)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(0, Icons.home_rounded, 'Home', () {}),
          _buildNavItem(1, Icons.task_alt_rounded, 'Tasks', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TasksPage()),
            ).then((_) => setState(() => _selectedIndex = 0));
          }),
          _buildNavItem(2, Icons.timer_rounded, 'Focus', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FocusModePage()),
            ).then((_) => setState(() => _selectedIndex = 0));
          }),
          _buildNavItem(3, Icons.calendar_month_rounded, 'Calendar', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CalendarPage()),
            ).then((_) => setState(() => _selectedIndex = 0));
          }),
          _buildNavItem(4, Icons.auto_awesome, 'AI', () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FocusMateAssistantPage()),
            ).then((_) => setState(() => _selectedIndex = 0));
          }),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final isSelected = _selectedIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() => _selectedIndex = index);
        if (index != 0) onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 16 : 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
                )
              : null,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey.shade400,
              size: 22,
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6B37FB), Color(0xFFE91E8C)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'FocusMate',
              style: TextStyle(
                color: Color(0xFF1A1A2E),
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        // User Profile Button
        GestureDetector(
          onTap: () => _showUserProfile(context, isDark),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6B37FB), Color(0xFF8B5CF6)],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6B37FB).withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  void _showUserProfile(BuildContext context, bool isDark) {
    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;
    final user = auth.currentUser;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            // Profile Header
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6B37FB), Color(0xFFE91E8C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: StreamBuilder<DocumentSnapshot>(
                stream: user != null
                    ? firestore.collection('users').doc(user.uid).snapshots()
                    : null,
                builder: (context, snapshot) {
                  String displayName = 'Guest User';
                  String email = user?.email ?? 'Not signed in';
                  String? photoUrl;

                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>?;
                    displayName =
                        data?['displayName'] ?? data?['name'] ?? 'User';
                    photoUrl = data?['photoUrl'];
                  } else if (user != null) {
                    displayName = user.displayName ?? 'User';
                    photoUrl = user.photoURL;
                  }

                  return Column(
                    children: [
                      GestureDetector(
                        onTap: () => _showPhotoOptions(context, user?.uid),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 40,
                                backgroundColor: const Color(
                                  0xFF6B37FB,
                                ).withAlpha(50),
                                backgroundImage: photoUrl != null
                                    ? NetworkImage(photoUrl)
                                    : null,
                                child: photoUrl == null
                                    ? const Icon(
                                        Icons.person,
                                        size: 45,
                                        color: Color(0xFF6B37FB),
                                      )
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF6B37FB),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(
                          color: Colors.white.withAlpha(200),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            // Stats Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: StreamBuilder<Map<String, dynamic>>(
                stream: StatsService.streamStats(),
                builder: (context, snapshot) {
                  final stats = snapshot.data ?? {};
                  final totalTasks = stats['totalTasks'] ?? 0;
                  final completedTasks = stats['completedTasks'] ?? 0;
                  final focusSessions = stats['focusSessions'] ?? 0;
                  final totalFocusMinutes = stats['totalFocusMinutes'] ?? 0;

                  return Row(
                    children: [
                      _statCard(
                        'Tasks',
                        '$completedTasks/$totalTasks',
                        Icons.task_alt,
                        const Color(0xFF10B981),
                      ),
                      const SizedBox(width: 12),
                      _statCard(
                        'Sessions',
                        '$focusSessions',
                        Icons.timer,
                        const Color(0xFF6B37FB),
                      ),
                      const SizedBox(width: 12),
                      _statCard(
                        'Minutes',
                        '$totalFocusMinutes',
                        Icons.schedule,
                        const Color(0xFFE91E8C),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            // Menu Options
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _profileMenuItem(
                    Icons.person_outline,
                    'Edit Profile',
                    () => _showEditProfile(context),
                  ),
                  _profileMenuItem(
                    Icons.notifications_outlined,
                    'Notifications',
                    () {},
                  ),
                  _profileMenuItem(Icons.security, 'Privacy & Security', () {}),
                  _profileMenuItem(Icons.help_outline, 'Help & Support', () {}),
                  _profileMenuItem(Icons.info_outline, 'About', () {}),
                  const SizedBox(height: 10),
                  _profileMenuItem(Icons.logout, 'Sign Out', () async {
                    Navigator.pop(ctx);
                    await auth.signOut();
                    Navigator.pushReplacementNamed(context, '/LoginScreen');
                  }, isDestructive: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileMenuItem(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isDestructive ? Colors.red : Colors.grey.shade700,
              size: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isDestructive ? Colors.red : Colors.black87,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  void _showPhotoOptions(BuildContext context, String? userId) {
    if (userId == null) {
      // Show message that login is required
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to update your profile photo'),
          backgroundColor: Color(0xFFE91E8C),
        ),
      );
      return;
    }

    final firestore = FirebaseFirestore.instance;
    final storage = FirebaseStorage.instance;
    final picker = ImagePicker();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Update Profile Photo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Navigator.pop(ctx);
                      try {
                        final XFile? image = await picker.pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 512,
                          maxHeight: 512,
                          imageQuality: 75,
                        );
                        if (image != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Uploading photo...')),
                          );
                          final bytes = await image.readAsBytes();
                          final ref = storage.ref().child(
                            'profile_photos/$userId.jpg',
                          );
                          await ref.putData(
                            bytes,
                            SettableMetadata(contentType: 'image/jpeg'),
                          );
                          final url = await ref.getDownloadURL();
                          await firestore.collection('users').doc(userId).set({
                            'photoUrl': url,
                            'updatedAt': FieldValue.serverTimestamp(),
                          }, SetOptions(merge: true));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Photo updated!'),
                              backgroundColor: Color(0xFF10B981),
                            ),
                          );
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6B37FB).withAlpha(15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.photo_library,
                            size: 40,
                            color: const Color(0xFF6B37FB),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Gallery',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Navigator.pop(ctx);
                      try {
                        final XFile? image = await picker.pickImage(
                          source: ImageSource.camera,
                          maxWidth: 512,
                          maxHeight: 512,
                          imageQuality: 75,
                        );
                        if (image != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Uploading photo...')),
                          );
                          final bytes = await image.readAsBytes();
                          final ref = storage.ref().child(
                            'profile_photos/$userId.jpg',
                          );
                          await ref.putData(
                            bytes,
                            SettableMetadata(contentType: 'image/jpeg'),
                          );
                          final url = await ref.getDownloadURL();
                          await firestore.collection('users').doc(userId).set({
                            'photoUrl': url,
                            'updatedAt': FieldValue.serverTimestamp(),
                          }, SetOptions(merge: true));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Photo updated!'),
                              backgroundColor: Color(0xFF10B981),
                            ),
                          );
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE91E8C).withAlpha(15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.camera_alt,
                            size: 40,
                            color: const Color(0xFFE91E8C),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Camera',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await firestore.collection('users').doc(userId).set({
                    'photoUrl': FieldValue.delete(),
                  }, SetOptions(merge: true));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Photo removed')),
                  );
                },
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text(
                  'Remove Photo',
                  style: TextStyle(color: Colors.red),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _showEditProfile(BuildContext context) {
    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;
    final user = auth.currentUser;
    final nameController = TextEditingController();

    if (user != null) {
      firestore.collection('users').doc(user.uid).get().then((doc) {
        if (doc.exists) {
          final data = doc.data();
          nameController.text = data?['displayName'] ?? data?['name'] ?? '';
        }
      });
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Edit Profile',
          style: TextStyle(color: Colors.black87),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.black),
              decoration: InputDecoration(
                labelText: 'Display Name',
                labelStyle: const TextStyle(color: Colors.grey),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (user != null && nameController.text.trim().isNotEmpty) {
                await firestore.collection('users').doc(user.uid).set({
                  'displayName': nameController.text.trim(),
                  'updatedAt': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Profile updated!'),
                    backgroundColor: Color(0xFF10B981),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6B37FB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(BuildContext context, bool isDark) {
    return Column(
      children: [
        const Text(
          'Master your studies\nwith smart planning',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Stay organized and achieve your academic goals',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            icon: Icons.add_task,
            label: 'New Task',
            gradient: const [Color(0xFF6B37FB), Color(0xFFE91E8C)],
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TasksPage()),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.timer,
            label: 'Focus',
            gradient: const [Color(0xFF2E74FF), Color(0xFF6B37FB)],
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FocusModePage()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturesList(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Features',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        _FeatureCard(
          icon: Icons.groups,
          iconGradient: const [Color(0xFF2E74FF), Color(0xFF6B37FB)],
          title: 'Groups',
          description: 'Collaborate with classmates',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const GroupsPage()),
          ),
        ),
        const SizedBox(height: 12),
        _FeatureCard(
          icon: Icons.favorite,
          iconGradient: const [Color(0xFFFF6B6B), Color(0xFFE91E8C)],
          title: 'Wellness',
          description: 'Balance study with self-care',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WellnessPage()),
          ),
        ),
        const SizedBox(height: 12),
        _FeatureCard(
          icon: Icons.calendar_month,
          iconGradient: const [Color(0xFFE91E8C), Color(0xFFFF6B6B)],
          title: 'Calendar',
          description: 'Plan and track deadlines',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CalendarPage()),
          ),
        ),
        const SizedBox(height: 12),
        _FeatureCard(
          icon: Icons.support_agent,
          iconGradient: const [Color(0xFFFF8E53), Color(0xFFFF6B6B)],
          title: 'Support',
          description: 'Get help from mentors',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StudentSupportPage()),
          ),
        ),
        const SizedBox(height: 12),
        _FeatureCard(
          icon: Icons.smart_toy_rounded,
          iconGradient: const [Color(0xFF6B37FB), Color(0xFF00D9F5)],
          title: 'AI Assistant',
          description: 'Get instant study help',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FocusMateAssistantPage()),
          ),
        ),
      ],
    );
  }

  Widget _buildMetrics(bool isDark) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: StatsService.streamStats(),
      builder: (context, snapshot) {
        final stats =
            snapshot.data ??
            {
              'totalTasks': 0,
              'completedTasks': 0,
              'totalFocusMinutes': 0,
              'focusSessions': 0,
            };

        final totalTasks = stats['totalTasks'] ?? 0;
        final completedTasks = stats['completedTasks'] ?? 0;
        final totalFocusMinutes = stats['totalFocusMinutes'] ?? 0;
        final focusSessions = stats['focusSessions'] ?? 0;

        final successRate = StatsService.calculateSuccessRate(
          completedTasks,
          totalTasks,
        );
        final avgStudy = StatsService.formatFocusTime(
          totalFocusMinutes,
          focusSessions,
        );

        return Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.trending_up,
                value: '${successRate.toStringAsFixed(0)}%',
                label: 'Success',
                gradient: const [Color(0xFF10B981), Color(0xFF059669)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.schedule,
                value: avgStudy,
                label: 'Avg Study',
                gradient: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.check_circle,
                value: '$completedTasks/$totalTasks',
                label: 'Tasks',
                gradient: const [Color(0xFFEC4899), Color(0xFFF472B6)],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final List<Color> gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withAlpha(80),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatefulWidget {
  const _FeatureCard({
    required this.icon,
    required this.iconGradient,
    required this.title,
    required this.description,
    required this.onTap,
  });
  final IconData icon;
  final List<Color> iconGradient;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        transform: Matrix4.identity()..scale(_isPressed ? 0.98 : 1.0),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, widget.iconGradient[0].withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: widget.iconGradient[0].withOpacity(0.2),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.iconGradient[0].withOpacity(
                _isPressed ? 0.3 : 0.15,
              ),
              blurRadius: _isPressed ? 20 : 15,
              offset: Offset(0, _isPressed ? 8 : 6),
              spreadRadius: _isPressed ? 2 : 0,
            ),
            BoxShadow(
              color: widget.iconGradient[1].withOpacity(0.1),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            // Animated icon container with glow
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: widget.iconGradient,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: widget.iconGradient[0].withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(widget.icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: Color(0xFF1A1A2E),
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.description,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: widget.iconGradient[0].withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                color: widget.iconGradient[0],
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatefulWidget {
  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
    this.gradient,
  });
  final IconData icon;
  final String value;
  final String label;
  final List<Color>? gradient;

  @override
  State<_MetricCard> createState() => _MetricCardState();
}

class _MetricCardState extends State<_MetricCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        widget.gradient ?? [const Color(0xFF6366F1), const Color(0xFFEC4899)];

    return ListenableBuilder(
      listenable: _scaleAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors[0].withOpacity(0.1), colors[1].withOpacity(0.05)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors[0].withOpacity(0.2), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: colors[0].withOpacity(0.15),
                blurRadius: 15,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Transform.scale(
                scale: _scaleAnimation.value,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: colors),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: colors[0].withOpacity(0.4),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(widget.icon, color: Colors.white, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              ShaderMask(
                shaderCallback: (bounds) =>
                    LinearGradient(colors: colors).createShader(bounds),
                child: Text(
                  widget.value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
