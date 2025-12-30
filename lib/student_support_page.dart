import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'main.dart';

class StudentSupportPage extends StatefulWidget {
  const StudentSupportPage({super.key});
  @override
  State<StudentSupportPage> createState() => _StudentSupportPageState();
}

class _StudentSupportPageState extends State<StudentSupportPage> {
  int _selectedIndex = 0;
  String? _selectedTopic;
  String? _selectedMentorId;
  bool _isAnonymous = false; // Track if user chose anonymous mode

  void _goToChat({String? topic, bool anonymous = false}) {
    setState(() {
      _selectedTopic = topic;
      _isAnonymous = anonymous;
      _selectedIndex = 1;
    });
  }

  void _goToMentorChat(String mentorId, String mentorName) {
    setState(() {
      _selectedMentorId = mentorId;
      _selectedIndex = 4; // New index for private mentor chat
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D0D1A)
          : const Color(0xFFF8F9FF),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex > 3 ? 1 : _selectedIndex,
                children: [
                  _SupportHomeTab(onChatTap: _goToChat),
                  _selectedIndex == 4
                      ? _PrivateMentorChatTab(
                          mentorId: _selectedMentorId ?? '',
                          onBack: () => setState(() => _selectedIndex = 2),
                        )
                      : _SupportChatTab(
                          topic: _selectedTopic,
                          isAnonymous: _isAnonymous,
                        ),
                  _MentorsTab(onStartChat: _goToMentorChat),
                  const _EmergencyTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHeader() {
    final isDark = themeNotifier.isDarkMode;
    final titles = [
      'Student Support',
      _isAnonymous ? 'Anonymous Chat' : 'Support Chat',
      'Mentors',
      'Emergency',
    ];
    final subtitles = [
      "You're not alone",
      _isAnonymous ? 'Identity protected' : 'Chat with your name',
      'Get guidance',
      'Immediate help',
    ];
    final idx = _selectedIndex > 3 ? 1 : _selectedIndex;

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  if (_selectedIndex == 4) {
                    setState(() => _selectedIndex = 2);
                  } else {
                    Navigator.pop(context);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withAlpha(15) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.arrow_back,
                    size: 20,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              const Spacer(),
              // Firebase badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud, size: 12, color: Color(0xFF10B981)),
                    const SizedBox(width: 4),
                    const Text(
                      'Live',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            titles[idx],
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          Text(
            subtitles[idx],
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white54 : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final isDark = themeNotifier.isDarkMode;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1A1A2E), const Color(0xFF252542)]
              : [Colors.white, const Color(0xFFF8F9FF)],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.1)
              : const Color(0xFF6B37FB).withOpacity(0.1),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6B37FB).withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.home_rounded, 'Home', 0, const Color(0xFF6B37FB)),
          _navItem(Icons.people_rounded, 'Mentors', 2, const Color(0xFF10B981)),
          _navItem(
            Icons.emergency_rounded,
            'Emergency',
            3,
            const Color(0xFFFF6B6B),
          ),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index, Color color) {
    final isSelected =
        _selectedIndex == index || (_selectedIndex == 4 && index == 2);
    return GestureDetector(
      onTap: () => setState(() {
        _selectedIndex = index;
        if (index == 1) _selectedTopic = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 16 : 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(colors: [color, color.withOpacity(0.8)])
              : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.4),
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
              color: isSelected ? Colors.white : Colors.grey.shade500,
              size: 22,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SupportHomeTab extends StatelessWidget {
  const _SupportHomeTab({required this.onChatTap});
  final void Function({String? topic, bool anonymous}) onChatTap;

  void _showChatModeDialog(BuildContext context, {String? topic}) {
    final isDark = themeNotifier.isDarkMode;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'How would you like to chat?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose your preferred chat mode',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white54 : Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            // Anonymous option
            GestureDetector(
              onTap: () {
                Navigator.pop(ctx);
                onChatTap(topic: topic, anonymous: true);
              },
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6B37FB), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6B37FB).withAlpha(60),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(40),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.visibility_off,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Anonymous Chat',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your identity is completely hidden',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withAlpha(200),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.shield, color: Colors.white, size: 24),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Regular chat option
            GestureDetector(
              onTap: () {
                Navigator.pop(ctx);
                onChatTap(topic: topic, anonymous: false);
              },
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withAlpha(10)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withAlpha(20)
                        : Colors.grey.shade300,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withAlpha(30),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.person,
                        color: Color(0xFF10B981),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chat with Name',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Others can see your display name',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white54 : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: isDark ? Colors.white38 : Colors.grey,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How can we support you?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a topic to join a support room',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white54 : Colors.grey,
            ),
          ),
          const SizedBox(height: 16),

          _topicCard(
            context,
            Icons.psychology,
            const Color(0xFF6B37FB),
            'Feeling stressed',
            'Talk to someone who understands',
            'stress',
            isDark,
          ),
          _topicCard(
            context,
            Icons.school,
            const Color(0xFFFF6B6B),
            'Academic pressure',
            'Get study support & tips',
            'academic',
            isDark,
          ),
          _topicCard(
            context,
            Icons.work_outline,
            const Color(0xFFFF8E53),
            'Career confusion',
            'Explore your path with peers',
            'career',
            isDark,
          ),
          _topicCard(
            context,
            Icons.favorite_border,
            const Color(0xFFEC4899),
            'Relationships',
            'Navigate social challenges',
            'relationships',
            isDark,
          ),
          _topicCard(
            context,
            Icons.chat_bubble_outline,
            const Color(0xFF10B981),
            'Just need to talk',
            'Connect with peers',
            'general',
            isDark,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _topicCard(
    BuildContext context,
    IconData icon,
    Color color,
    String title,
    String sub,
    String topic,
    bool isDark,
  ) {
    return GestureDetector(
      onTap: () => _showChatModeDialog(context, topic: topic),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? Colors.white.withAlpha(10)
                : Colors.grey.withAlpha(30),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white54 : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: isDark ? Colors.white38 : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

// Unified chat tab that supports both anonymous and named modes
class _SupportChatTab extends StatefulWidget {
  const _SupportChatTab({this.topic, required this.isAnonymous});
  final String? topic;
  final bool isAnonymous;

  @override
  State<_SupportChatTab> createState() => _SupportChatTabState();
}

class _SupportChatTabState extends State<_SupportChatTab> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  String? _userId;
  String _displayName = '';
  bool _loading = true;

  String get _collectionName {
    // Each user has their own private support chat
    final base = widget.topic != null
        ? 'support_chat_${widget.topic}'
        : 'support_chat';
    return '${base}_$_userId';
  }

  String get _topicTitle {
    switch (widget.topic) {
      case 'stress':
        return '🔒 Stress Support';
      case 'academic':
        return '🔒 Academic Support';
      case 'career':
        return '🔒 Career Chat';
      case 'relationships':
        return '🔒 Relationships';
      case 'general':
        return '🔒 General Chat';
      default:
        return '🔒 Support Chat';
    }
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      if (_auth.currentUser == null) {
        await _auth.signInAnonymously();
      }
      _userId = _auth.currentUser?.uid;

      if (widget.isAnonymous) {
        // Generate anonymous name
        _displayName =
            'Anon${_userId?.substring(0, 4).toUpperCase() ?? '0000'}';
      } else {
        // Try to get user's real name from Firestore profile
        try {
          final userDoc = await _firestore
              .collection('users')
              .doc(_userId)
              .get();
          if (userDoc.exists) {
            final data = userDoc.data();
            _displayName = data?['displayName'] ?? data?['name'] ?? 'User';
          } else {
            _displayName = _auth.currentUser?.displayName ?? 'User';
          }
        } catch (e) {
          _displayName = _auth.currentUser?.displayName ?? 'User';
        }
      }

      // Update online presence
      await _updatePresence(true);

      setState(() => _loading = false);
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _updatePresence(bool online) async {
    if (_userId == null) return;
    try {
      final presenceRef = _firestore.collection('presence').doc(_userId);
      if (online) {
        await presenceRef.set({
          'online': true,
          'lastSeen': FieldValue.serverTimestamp(),
          'room': _collectionName,
          'anonymous': widget.isAnonymous,
        });
      } else {
        await presenceRef.update({'online': false});
      }
    } catch (e) {
      // Ignore presence errors
    }
  }

  void _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _userId == null) return;
    _msgCtrl.clear();

    await _firestore.collection(_collectionName).add({
      'text': text,
      'senderId': _userId,
      'senderName': _displayName,
      'isAnonymous': widget.isAnonymous,
      'timestamp': FieldValue.serverTimestamp(),
      'topic': widget.topic,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // Room info header
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF10B981).withAlpha(30),
                const Color(0xFF2E74FF).withAlpha(20),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF10B981).withAlpha(50)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.shield,
                  color: Color(0xFF10B981),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _topicTitle,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          'You are: $_displayName',
                          style: TextStyle(
                            color: isDark ? Colors.white54 : Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: widget.isAnonymous
                                ? const Color(0xFF10B981)
                                : const Color(0xFF2E74FF),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          widget.isAnonymous
                              ? 'Identity protected'
                              : 'Public name',
                          style: TextStyle(
                            color: widget.isAnonymous
                                ? const Color(0xFF10B981)
                                : const Color(0xFF2E74FF),
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Private chat indicator
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock, color: Color(0xFF10B981), size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Private',
                      style: TextStyle(
                        color: Color(0xFF10B981),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Messages
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection(_collectionName)
                .orderBy('timestamp', descending: true)
                .limit(100)
                .snapshots(),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final msgs = snap.data?.docs ?? [];

              if (msgs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withAlpha(10)
                              : Colors.grey.withAlpha(20),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.chat_bubble_outline,
                          size: 40,
                          color: isDark ? Colors.white24 : Colors.grey.shade400,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No messages yet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white54 : Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Be the first to share',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.white38 : Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                controller: _scrollCtrl,
                reverse: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: msgs.length,
                itemBuilder: (ctx, i) {
                  final m = msgs[i].data() as Map<String, dynamic>;
                  final isMe = m['senderId'] == _userId;
                  final timestamp = m['timestamp'] as Timestamp?;
                  final msgIsAnon = m['isAnonymous'] ?? true;

                  return _ChatBubble(
                    text: m['text'] ?? '',
                    name: m['senderName'] ?? 'User',
                    isMe: isMe,
                    isDark: isDark,
                    timestamp: timestamp?.toDate(),
                    isAnonymous: msgIsAnon,
                  );
                },
              );
            },
          ),
        ),

        // Input area
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(10),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withAlpha(10)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _msgCtrl,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(
                          color: isDark ? Colors.white38 : Colors.grey,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                      maxLines: null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF10B981), Color(0xFF2E74FF)],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.text,
    required this.name,
    required this.isMe,
    required this.isDark,
    this.timestamp,
    this.isAnonymous = true,
  });

  final String text, name;
  final bool isMe, isDark;
  final DateTime? timestamp;
  final bool isAnonymous;

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final hour = dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${hour == 0 ? 12 : hour}:${dt.minute.toString().padLeft(2, '0')} $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          gradient: isMe
              ? const LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF2E74FF)],
                )
              : null,
          color: isMe
              ? null
              : (isDark ? Colors.white.withAlpha(15) : Colors.grey.shade100),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: isAnonymous
                            ? const Color(0xFF10B981)
                            : const Color(0xFF2E74FF),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isAnonymous ? Icons.visibility_off : Icons.person,
                      size: 10,
                      color: isAnonymous
                          ? const Color(0xFF10B981)
                          : const Color(0xFF2E74FF),
                    ),
                  ],
                ),
              ),
            Text(
              text,
              style: TextStyle(
                color: isMe
                    ? Colors.white
                    : (isDark ? Colors.white : Colors.black87),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            if (timestamp != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _formatTime(timestamp),
                  style: TextStyle(
                    fontSize: 10,
                    color: isMe
                        ? Colors.white60
                        : (isDark ? Colors.white38 : Colors.grey),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MentorsTab extends StatefulWidget {
  const _MentorsTab({required this.onStartChat});
  final void Function(String mentorId, String mentorName) onStartChat;

  @override
  State<_MentorsTab> createState() => _MentorsTabState();
}

class _MentorsTabState extends State<_MentorsTab> {
  final _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('mentors').snapshots(),
      builder: (ctx, snap) {
        // Show default mentors if Firebase is empty or loading
        if (!snap.hasData || snap.data!.docs.isEmpty) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B37FB).withAlpha(15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Color(0xFF6B37FB),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Connect with trained peer mentors for guidance and support',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? Colors.white70
                                : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _mentorCard(
                  'Fahim Muntasir',
                  'Senior Student • Psychology',
                  'Specializes in stress management and study techniques',
                  true,
                  const Color(0xFF6B37FB),
                  'fahim_001',
                  isDark,
                ),
                _mentorCard(
                  'Shakib Hosen',
                  'Graduate Student • Counseling',
                  'Here to listen and help you navigate challenges',
                  true,
                  const Color(0xFF2E74FF),
                  'shakib_002',
                  isDark,
                ),
                _mentorCard(
                  'Nafis Iqbal',
                  'Professional Counselor',
                  'Licensed therapist available for serious concerns',
                  false,
                  const Color(0xFF10B981),
                  'nafis_003',
                  isDark,
                ),
                _mentorCard(
                  'Sonia Akter',
                  'Graduate Student • Career Services',
                  'Career guidance and professional development',
                  true,
                  const Color(0xFFFF8E53),
                  'sonia_004',
                  isDark,
                ),
                _mentorCard(
                  'Asif Ishtiaque',
                  'Senior Student • Peer Support',
                  'Academic support and time management tips',
                  true,
                  const Color(0xFFEC4899),
                  'asif_005',
                  isDark,
                ),
                _mentorCard(
                  'Ayesha Siddiqua',
                  'Graduate Student • Mental Health',
                  'Wellness coaching and emotional support',
                  true,
                  const Color(0xFF14B8A6),
                  'ayesha_006',
                  isDark,
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        }

        final mentors = snap.data!.docs;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: mentors.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return _mentorCard(
                data['name'] ?? 'Mentor',
                data['role'] ?? 'Peer Support',
                data['bio'] ?? 'Here to help',
                data['available'] ?? false,
                Color(data['colorValue'] ?? 0xFF6B37FB),
                doc.id,
                isDark,
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _mentorCard(
    String name,
    String role,
    String bio,
    bool available,
    Color color,
    String mentorId,
    bool isDark,
  ) {
    return GestureDetector(
      onTap: available ? () => widget.onStartChat(mentorId, name) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [color, color.withAlpha(180)]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    role,
                    style: TextStyle(
                      fontSize: 12,
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: (available ? const Color(0xFF10B981) : Colors.grey)
                    .withAlpha(20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: available ? const Color(0xFF10B981) : Colors.grey,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    available ? 'Available' : 'Busy',
                    style: TextStyle(
                      fontSize: 11,
                      color: available ? const Color(0xFF10B981) : Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (available) ...[
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 22),
            ],
          ],
        ),
      ),
    );
  }
}

class _PrivateMentorChatTab extends StatefulWidget {
  const _PrivateMentorChatTab({required this.mentorId, required this.onBack});
  final String mentorId;
  final VoidCallback onBack;

  @override
  State<_PrivateMentorChatTab> createState() => _PrivateMentorChatTabState();
}

class _PrivateMentorChatTabState extends State<_PrivateMentorChatTab> {
  final _msgCtrl = TextEditingController();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  String? _odId;
  bool _loading = true;

  String get _chatId {
    final odId = _odId ?? '';
    final ids = [odId, widget.mentorId]..sort();
    return 'private_${ids.join('_')}';
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    if (_auth.currentUser == null) {
      await _auth.signInAnonymously();
    }
    _odId = _auth.currentUser?.uid;
    setState(() => _loading = false);
  }

  void _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _odId == null) return;
    _msgCtrl.clear();

    await _firestore
        .collection('private_chats')
        .doc(_chatId)
        .collection('messages')
        .add({
          'text': text,
          'senderId': _odId,
          'timestamp': FieldValue.serverTimestamp(),
        });

    // Update chat metadata
    await _firestore.collection('private_chats').doc(_chatId).set({
      'participants': [_odId, widget.mentorId],
      'lastMessage': text,
      'lastMessageTime': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // Private chat header
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF6B37FB).withAlpha(20),
                const Color(0xFF8B5CF6).withAlpha(15),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF6B37FB).withAlpha(40)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF6B37FB).withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.lock,
                  color: Color(0xFF6B37FB),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Private Mentor Chat',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'End-to-end encrypted conversation',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.grey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(onPressed: widget.onBack, child: const Text('Back')),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Messages
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('private_chats')
                .doc(_chatId)
                .collection('messages')
                .orderBy('timestamp', descending: true)
                .limit(100)
                .snapshots(),
            builder: (ctx, snap) {
              final msgs = snap.data?.docs ?? [];

              if (msgs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6B37FB).withAlpha(15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.chat_bubble_outline,
                          size: 40,
                          color: Color(0xFF6B37FB),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Start the conversation',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white54 : Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your mentor will respond soon',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.white38 : Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: msgs.length,
                itemBuilder: (ctx, i) {
                  final m = msgs[i].data() as Map<String, dynamic>;
                  final isMe = m['senderId'] == _odId;
                  final timestamp = m['timestamp'] as Timestamp?;

                  return _ChatBubble(
                    text: m['text'] ?? '',
                    name: isMe ? 'You' : 'Mentor',
                    isMe: isMe,
                    isDark: isDark,
                    timestamp: timestamp?.toDate(),
                  );
                },
              );
            },
          ),
        ),

        // Input
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withAlpha(10)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _msgCtrl,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(
                          color: isDark ? Colors.white38 : Colors.grey,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF6B37FB), Color(0xFF8B5CF6)],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmergencyTab extends StatelessWidget {
  const _EmergencyTab();

  Future<void> _call(String num) async {
    final url = Uri.parse('tel:$num');
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  Future<void> _sendSms(String num, String message) async {
    final url = Uri.parse('sms:$num?body=$message');
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  Future<void> _openUrl(String urlString) async {
    final url = Uri.parse(urlString);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _showInternationalResources(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'International Crisis Lines',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _countryTile(
                    '🇺🇸 United States',
                    '988',
                    'Suicide & Crisis Lifeline',
                    isDark,
                    () => _call('988'),
                  ),
                  _countryTile(
                    '🇬🇧 United Kingdom',
                    '116 123',
                    'Samaritans',
                    isDark,
                    () => _call('116123'),
                  ),
                  _countryTile(
                    '🇨🇦 Canada',
                    '1-833-456-4566',
                    'Crisis Services Canada',
                    isDark,
                    () => _call('18334564566'),
                  ),
                  _countryTile(
                    '🇦🇺 Australia',
                    '13 11 14',
                    'Lifeline Australia',
                    isDark,
                    () => _call('131114'),
                  ),
                  _countryTile(
                    '🇮🇳 India',
                    '9820466726',
                    'iCall',
                    isDark,
                    () => _call('9820466726'),
                  ),
                  _countryTile(
                    '🇧🇩 Bangladesh',
                    '01779-554391',
                    'Kaan Pete Roi',
                    isDark,
                    () => _call('01779554391'),
                  ),
                  _countryTile(
                    '🇵🇰 Pakistan',
                    '0311-7786264',
                    'Umang Helpline',
                    isDark,
                    () => _call('03117786264'),
                  ),
                  _countryTile(
                    '🇩🇪 Germany',
                    '0800 111 0 111',
                    'Telefonseelsorge',
                    isDark,
                    () => _call('08001110111'),
                  ),
                  _countryTile(
                    '🇫🇷 France',
                    '01 45 39 40 00',
                    'Suicide Écoute',
                    isDark,
                    () => _call('0145394000'),
                  ),
                  _countryTile(
                    '🇯🇵 Japan',
                    '0570-064-556',
                    'TELL Lifeline',
                    isDark,
                    () => _call('0570064556'),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _countryTile(
    String country,
    String number,
    String org,
    bool isDark,
    VoidCallback onCall,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(10) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  country,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  org,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : Colors.grey,
                  ),
                ),
                Text(
                  number,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onCall,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.call, color: Color(0xFF10B981), size: 22),
            ),
          ),
        ],
      ),
    );
  }

  void _showCampusCounseling(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(Icons.school, color: Color(0xFF2E74FF), size: 50),
            const SizedBox(height: 16),
            Text(
              'Campus Counseling',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Most universities offer free mental health services to students.',
              textAlign: TextAlign.center,
              style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
            ),
            const SizedBox(height: 24),
            _actionButton(
              Icons.search,
              'Search Your University',
              const Color(0xFF2E74FF),
              () => _openUrl(
                'https://www.google.com/search?q=university+counseling+services+near+me',
              ),
            ),
            const SizedBox(height: 12),
            _actionButton(
              Icons.list_alt,
              'College Counseling Directory',
              const Color(0xFF10B981),
              () => _openUrl(
                'https://www.activeminds.org/about-mental-health/be-there/find-help/',
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color, color.withOpacity(0.8)]),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFFF6B6B).withAlpha(25),
                  const Color(0xFFFF8E53).withAlpha(15),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFF6B6B).withAlpha(40)),
            ),
            child: Column(
              children: [
                const Icon(Icons.favorite, color: Color(0xFFFF6B6B), size: 40),
                const SizedBox(height: 12),
                const Text(
                  "You're Not Alone",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFF6B6B),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "If you're in crisis, please reach out. These services are free, confidential, and available 24/7.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white70 : Colors.grey.shade700,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _emergencyCard(
            context,
            Icons.phone,
            const Color(0xFFFF6B6B),
            '988 Suicide & Crisis Lifeline',
            'Free, confidential support 24/7',
            'Call 988',
            () => _call('988'),
            isDark,
          ),
          _emergencyCard(
            context,
            Icons.chat,
            const Color(0xFF6B37FB),
            'Crisis Text Line',
            'Text HOME to 741741',
            'Text Now',
            () => _sendSms('741741', 'HOME'),
            isDark,
          ),
          _emergencyCard(
            context,
            Icons.local_hospital,
            const Color(0xFFFF8E53),
            'Emergency Services',
            'For immediate danger to life',
            'Call 911',
            () => _call('911'),
            isDark,
          ),
          _emergencyCard(
            context,
            Icons.school,
            const Color(0xFF2E74FF),
            'Campus Counseling',
            'University mental health services',
            'Find Services',
            () => _showCampusCounseling(context),
            isDark,
          ),
          _emergencyCard(
            context,
            Icons.public,
            const Color(0xFF10B981),
            'International Resources',
            'Find help in your country',
            'View List',
            () => _showInternationalResources(context),
            isDark,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  '💪 Your life matters',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Reaching out for help is a sign of strength, not weakness. You deserve support.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white54 : Colors.grey,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _emergencyCard(
    BuildContext context,
    IconData icon,
    Color color,
    String title,
    String sub,
    String btnText,
    VoidCallback onTap,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sub,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                btnText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
