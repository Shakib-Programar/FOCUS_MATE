import 'dart:math';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'main.dart';
import 'services/spiritual_quotes_service.dart';

class WellnessPage extends StatefulWidget {
  const WellnessPage({super.key});

  @override
  State<WellnessPage> createState() => _WellnessPageState();
}

class _WellnessPageState extends State<WellnessPage>
    with TickerProviderStateMixin {
  double _moodValue = 4;
  final TextEditingController _noteController = TextEditingController();
  final List<MoodEntry> _entries = [];

  late final AnimationController _breathController;
  int _breathCycle = 0;
  String _breathLabel = 'Ready';
  int _breathSecondsLeft = 0;
  bool _isBreathing = false;

  @override
  void initState() {
    super.initState();
    _initBreathingController();
  }

  @override
  void dispose() {
    _noteController.dispose();
    _breathController.dispose();
    super.dispose();
  }

  void _saveMood() {
    final entry = MoodEntry(
      timestamp: DateTime.now(),
      score: _moodValue.round(),
      note: _noteController.text.trim(),
    );
    setState(() {
      _entries.insert(0, entry);
      _noteController.clear();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Mood entry saved')));
  }

  double get _averageMood {
    if (_entries.isEmpty) return _moodValue;
    final total = _entries.fold<int>(0, (sum, e) => sum + e.score);
    return total / _entries.length;
  }

  void _initBreathingController() {
    _breathController =
        AnimationController(
            vsync: this,
            duration: const Duration(seconds: 12), // 4s in, 4s hold, 4s out
          )
          ..addListener(_updateBreathingPhase)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              setState(() => _breathCycle++);
              _breathController.forward(from: 0);
            }
          });
  }

  void _updateBreathingPhase() {
    final totalSeconds = 12.0;
    final t = _breathController.value * totalSeconds;
    String phase;
    int remaining;

    if (t < 4) {
      phase = 'Breathe In';
      remaining = (4 - t).ceil();
    } else if (t < 8) {
      phase = 'Hold';
      remaining = (8 - t).ceil();
    } else {
      phase = 'Breathe Out';
      remaining = (12 - t).ceil();
    }

    setState(() {
      _breathLabel = phase;
      _breathSecondsLeft = remaining;
    });
  }

  void _startBreathing() {
    if (_isBreathing) return;
    setState(() => _isBreathing = true);
    _breathController.forward(from: 0);
  }

  void _pauseBreathing() {
    _breathController.stop();
    setState(() => _isBreathing = false);
  }

  void _resetBreathing() {
    _breathController.stop();
    _breathController.reset();
    setState(() {
      _isBreathing = false;
      _breathCycle = 0;
      _breathLabel = 'Ready';
      _breathSecondsLeft = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D0D1A)
          : const Color(0xFFF7F5FF),
      appBar: AppBar(
        title: Text(
          'Wellness & Mood Tracker',
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: isDark ? Colors.white : Colors.black,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black),
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _MoodTodayCard(
                  moodValue: _moodValue,
                  onMoodChanged: (v) => setState(() => _moodValue = v),
                  noteController: _noteController,
                  onSave: _saveMood,
                ),
                const SizedBox(height: 16),
                _SpiritualQuotesCard(moodScore: _moodValue.round()),
                const SizedBox(height: 16),
                _MoodHistoryCard(entries: _entries, averageMood: _averageMood),
                const SizedBox(height: 16),
                _BreathingCard(
                  controller: _breathController,
                  breathCycle: _breathCycle,
                  breathLabel: _breathLabel,
                  secondsLeft: _breathSecondsLeft,
                  isPlaying: _isBreathing,
                  onToggle: () =>
                      _isBreathing ? _pauseBreathing() : _startBreathing(),
                  onReset: _resetBreathing,
                ),
                const SizedBox(height: 16),
                const _StretchingCard(),
                const SizedBox(height: 16),
                const _FocusMusicCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MoodEntry {
  MoodEntry({required this.timestamp, required this.score, required this.note});

  final DateTime timestamp;
  final int score; // 1-5
  final String note;
}

class _SpiritualQuotesCard extends StatefulWidget {
  final int moodScore;

  const _SpiritualQuotesCard({required this.moodScore});

  @override
  State<_SpiritualQuotesCard> createState() => _SpiritualQuotesCardState();
}

class _SpiritualQuotesCardState extends State<_SpiritualQuotesCard> {
  final SpiritualQuotesService _quotesService = SpiritualQuotesService();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  String? _selectedReligion;
  SpiritualQuote? _currentQuote;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserReligion();
  }

  Future<void> _loadUserReligion() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      setState(() {
        _selectedReligion = 'Islam';
        _isLoading = false;
      });
      _loadQuote();
      return;
    }

    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists && doc.data()?['religion'] != null) {
        setState(() => _selectedReligion = doc.data()!['religion']);
        _loadQuote();
      } else {
        // Show selection dialog
        setState(() => _isLoading = false);
        _showReligionSelectionDialog();
      }
    } catch (e) {
      setState(() {
        _selectedReligion = 'Islam';
        _isLoading = false;
      });
      _loadQuote();
    }
  }

  void _showReligionSelectionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Color(0xFF6B37FB)),
            SizedBox(width: 10),
            Text('Spiritual Preference'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Choose your spiritual preference for personalized quotes:',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            _buildReligionOptionCard(
              ctx,
              'Islam',
              Icons.mosque,
              const Color(0xFF1E3A5F),
            ),
            const SizedBox(height: 12),
            _buildReligionOptionCard(
              ctx,
              'Hindu',
              Icons.temple_hindu,
              const Color(0xFFFF6B35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReligionOptionCard(
    BuildContext ctx,
    String religion,
    IconData icon,
    Color color,
  ) {
    return GestureDetector(
      onTap: () async {
        Navigator.pop(ctx);
        await _saveReligionPreference(religion);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color, color.withAlpha(180)]),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(width: 14),
            Text(
              religion,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white70,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveReligionPreference(String religion) async {
    final userId = _auth.currentUser?.uid;
    if (userId != null) {
      await _firestore.collection('users').doc(userId).set({
        'religion': religion,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    setState(() => _selectedReligion = religion);
    _loadQuote();
  }

  @override
  void didUpdateWidget(_SpiritualQuotesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.moodScore != widget.moodScore) {
      _loadQuote();
    }
  }

  Future<void> _loadQuote() async {
    if (_selectedReligion == null) return;
    setState(() => _isLoading = true);
    try {
      final quote = await _quotesService.getRandomQuote(
        religion: _selectedReligion!,
        moodScore: widget.moodScore,
      );
      if (mounted) {
        setState(() {
          _currentQuote = quote;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _changeReligion() {
    _showReligionSelectionDialog();
  }

  @override
  Widget build(BuildContext context) {
    final religion = _selectedReligion ?? 'Islam';
    final gradientColors = religion == 'Islam'
        ? [const Color(0xFF1E3A5F), const Color(0xFF2E5077)]
        : [const Color(0xFFFF6B35), const Color(0xFFFF8C42)];

    final iconData = religion == 'Islam'
        ? Icons.auto_awesome
        : Icons.self_improvement;

    final religionIcon = religion == 'Islam'
        ? Icons.mosque
        : Icons.temple_hindu;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with religion selector
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconData, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Spiritual Guidance',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Personalized quotes for your mood',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                // Religion indicator (tap to change)
                GestureDetector(
                  onTap: _changeReligion,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(religionIcon, color: Colors.white, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          religion,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Quote content
          Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: _isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    )
                  : _currentQuote == null
                  ? const Center(
                      child: Text(
                        'No quote available',
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  : Column(
                      children: [
                        Icon(
                          Icons.format_quote,
                          color: Colors.white.withValues(alpha: 0.6),
                          size: 32,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _currentQuote!.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            height: 1.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_currentQuote!.source} • ${_currentQuote!.reference}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          // Action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _loadQuote,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('New Quote'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: gradientColors[0],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodTodayCard extends StatelessWidget {
  const _MoodTodayCard({
    required this.moodValue,
    required this.onMoodChanged,
    required this.noteController,
    required this.onSave,
  });

  final double moodValue;
  final ValueChanged<double> onMoodChanged;
  final TextEditingController noteController;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    final int level = moodValue.round();
    final String label = switch (level) {
      1 => 'Very Low',
      2 => 'Low',
      3 => 'Okay',
      4 => 'Good',
      _ => 'Excellent',
    };
    final emoji = switch (level) {
      1 => '😢',
      2 => '🙁',
      3 => '😐',
      4 => '🙂',
      _ => '😄',
    };

    final moodColors = switch (level) {
      1 => [const Color(0xFF6366F1), const Color(0xFF8B5CF6)],
      2 => [const Color(0xFFF59E0B), const Color(0xFFEF4444)],
      3 => [const Color(0xFF10B981), const Color(0xFF059669)],
      4 => [const Color(0xFF6366F1), const Color(0xFFEC4899)],
      _ => [const Color(0xFFFFD700), const Color(0xFFFF6B6B)],
    };

    return _SectionCard(
      title: 'How are you feeling today?',
      subtitle: 'Track your mood to build better habits.',
      leadingIcon: Icons.sentiment_satisfied_alt_rounded,
      accentColor: const Color(0xFFEC4899),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Premium emoji display with glow
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  moodColors[0].withOpacity(0.15),
                  moodColors[1].withOpacity(0.08),
                ],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: moodColors[0].withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 50)),
          ),
          const SizedBox(height: 16),
          // Mood label with gradient
          ShaderMask(
            shaderCallback: (bounds) =>
                LinearGradient(colors: moodColors).createShader(bounds),
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 22,
                color: Colors.white,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Premium slider
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: moodColors[0],
              inactiveTrackColor: moodColors[0].withOpacity(0.2),
              thumbColor: Colors.white,
              overlayColor: moodColors[0].withOpacity(0.2),
              trackHeight: 8,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 14,
                elevation: 6,
              ),
            ),
            child: Slider(
              value: moodValue,
              min: 1,
              max: 5,
              divisions: 4,
              onChanged: onMoodChanged,
            ),
          ),
          const SizedBox(height: 16),
          // Premium text field
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.grey.shade100, Colors.grey.shade50],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: moodColors[0].withOpacity(0.2),
                width: 1.5,
              ),
            ),
            child: TextField(
              controller: noteController,
              minLines: 2,
              maxLines: 3,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: '✨ Add a note about your day...',
                hintStyle: TextStyle(
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w400,
                ),
                filled: false,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Premium save button
          Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: moodColors),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: moodColors[0].withOpacity(0.4),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Save Mood Entry',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Motivational text
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: moodColors[0].withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.auto_awesome, color: moodColors[0], size: 16),
                const SizedBox(width: 8),
                Text(
                  'Building your wellness journey, one day at a time.',
                  style: TextStyle(
                    fontSize: 12,
                    color: moodColors[0],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodHistoryCard extends StatelessWidget {
  const _MoodHistoryCard({required this.entries, required this.averageMood});

  final List<MoodEntry> entries;
  final double averageMood;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Mood History',
      subtitle: 'Your emotional journey over time',
      leadingIcon: Icons.timeline,
      accentColor: const Color(0xFF4F46E5),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Average',
            style: TextStyle(fontSize: 11, color: Colors.black54),
          ),
          Text(
            averageMood.toStringAsFixed(1),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF111827),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Container(
            height: 140,
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(12),
            child: entries.isEmpty
                ? const Center(
                    child: Text(
                      'No entries yet. Start by saving how you feel today.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : CustomPaint(
                    painter: _MoodChartPainter(entries: entries),
                    child: Container(),
                  ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Recent entries',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            const Text('No recent entries.')
          else
            ...entries
                .take(3)
                .map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Text(
                          _emojiForScore(e.score),
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            e.note.isEmpty ? 'No note added' : e.note,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDay(e.timestamp),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  static String _emojiForScore(int s) {
    switch (s) {
      case 1:
        return '😢';
      case 2:
        return '🙁';
      case 3:
        return '😐';
      case 4:
        return '🙂';
      default:
        return '😄';
    }
  }

  static String _formatDay(DateTime dt) {
    return '${dt.month}/${dt.day}';
  }
}

class _MoodChartPainter extends CustomPainter {
  _MoodChartPainter({required this.entries});

  final List<MoodEntry> entries;

  @override
  void paint(Canvas canvas, Size size) {
    final paintLine = Paint()
      ..color = const Color(0xFF4F46E5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final paintPoint = Paint()
      ..color = const Color(0xFF4F46E5)
      ..style = PaintingStyle.fill;

    if (entries.isEmpty) return;

    final path = Path();
    final maxIndex = entries.length - 1;
    for (var i = 0; i < entries.length; i++) {
      final x = size.width * (i / (maxIndex == 0 ? 1 : maxIndex));
      final y = size.height - (entries[i].score - 1) / 4 * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3, paintPoint);
    }
    canvas.drawPath(path, paintLine);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _BreathingCard extends StatelessWidget {
  const _BreathingCard({
    required this.controller,
    required this.breathCycle,
    required this.breathLabel,
    required this.secondsLeft,
    required this.isPlaying,
    required this.onToggle,
    required this.onReset,
  });

  final Animation<double> controller;
  final int breathCycle;
  final String breathLabel;
  final int secondsLeft;
  final bool isPlaying;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Breathing Routine',
      subtitle: 'Tip: Find a quiet space and focus on your breath.',
      leadingIcon: Icons.self_improvement,
      accentColor: const Color(0xFF10B981),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          _BreathingVisual(
            controller: controller,
            label: breathLabel,
            secondsLeft: secondsLeft,
          ),
          const SizedBox(height: 12),
          Text(
            'Cycles completed: $breathCycle',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onToggle,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(isPlaying ? 'Pause' : 'Start'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onReset,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Reset'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BreathingVisual extends StatelessWidget {
  const _BreathingVisual({
    required this.controller,
    required this.label,
    required this.secondsLeft,
  });

  final Animation<double> controller;
  final String label;
  final int secondsLeft;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          // smooth in/out scaling
          final scale = 0.9 + 0.2 * sin(controller.value * pi * 2);
          final opacity = (0.6 + 0.4 * (1 - (scale - 0.9)))
              .clamp(0.0, 1.0)
              .toDouble();
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 120,
                width: 120,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0FC9E7), Color(0xFF0CC0C9)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.teal.withOpacity(0.2),
                      blurRadius: 18,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Container(
                  height: 120 * scale,
                  width: 120 * scale,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(opacity),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0C2E3F),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          secondsLeft > 0 ? '${secondsLeft}s' : '',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StretchingCard extends StatefulWidget {
  const _StretchingCard();

  @override
  State<_StretchingCard> createState() => _StretchingCardState();
}

class _StretchingCardState extends State<_StretchingCard> {
  // Exercise data: (name, duration, icon, instruction, tip)
  static const exercises = [
    (
      'Neck Rolls',
      30,
      '🔄',
      'Slowly roll your head in a circle, chin to chest, ear to shoulder',
      'Keep shoulders relaxed and move gently',
    ),
    (
      'Shoulder Shrugs',
      30,
      '⬆️',
      'Raise shoulders up to ears, hold 2 sec, then release down',
      'Breathe out as you release tension',
    ),
    (
      'Wrist Circles',
      30,
      '🔃',
      'Extend arms forward, rotate wrists in circles both directions',
      'Great for relieving typing strain',
    ),
    (
      'Side Bend Stretch',
      30,
      '↔️',
      'Raise one arm overhead, lean to opposite side, hold, then switch',
      'Feel the stretch along your side',
    ),
    (
      'Seated Twist',
      30,
      '🔁',
      'Sit tall, twist torso to one side, hold, then twist to other side',
      'Keep hips facing forward',
    ),
    (
      'Forward Fold',
      30,
      '⬇️',
      'Stand or sit, slowly fold forward reaching toward toes',
      'Let your head hang heavy, relax your neck',
    ),
  ];

  bool _isRunning = false;
  bool _isPaused = false;
  int _currentExerciseIndex = 0;
  int _secondsRemaining = 0;
  int _totalSecondsRemaining = 180; // 3 minutes total

  void _startRoutine() {
    setState(() {
      _isRunning = true;
      _isPaused = false;
      _currentExerciseIndex = 0;
      _secondsRemaining = exercises[0].$2;
      _totalSecondsRemaining = 180;
    });
    _tick();
  }

  void _tick() {
    if (!_isRunning || _isPaused) return;

    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted || !_isRunning || _isPaused) return;

      setState(() {
        _secondsRemaining--;
        _totalSecondsRemaining--;

        if (_secondsRemaining <= 0) {
          if (_currentExerciseIndex < exercises.length - 1) {
            _currentExerciseIndex++;
            _secondsRemaining = exercises[_currentExerciseIndex].$2;
          } else {
            _isRunning = false;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('🎉 Great job! Routine complete!')),
            );
            return;
          }
        }
      });
      _tick();
    });
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
    });
    if (!_isPaused) _tick();
  }

  void _resetRoutine() {
    setState(() {
      _isRunning = false;
      _isPaused = false;
      _currentExerciseIndex = 0;
      _secondsRemaining = 0;
      _totalSecondsRemaining = 180;
    });
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    final currentExercise = _isRunning
        ? exercises[_currentExerciseIndex].$1
        : null;
    final progress = _isRunning ? (180 - _totalSecondsRemaining) / 180 : 0.0;

    return _SectionCard(
      title: 'Stretching Routine',
      subtitle: 'Quick exercises to stay flexible',
      leadingIcon: Icons.accessibility_new,
      accentColor: const Color(0xFF10B981),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          if (!_isRunning) ...[
            // Premium start state
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF10B981).withOpacity(0.1),
                    const Color(0xFF059669).withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF10B981).withOpacity(0.2),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF10B981), Color(0xFF059669)],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withOpacity(0.4),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.self_improvement_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ready for a quick stretch?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '6 exercises • ~3 minutes',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Premium start button
            Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF059669)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10B981).withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _startRoutine,
                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                label: const Text(
                  'Start Routine',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ] else ...[
            // Premium active state
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10B981).withOpacity(0.3),
                    blurRadius: 25,
                    offset: const Offset(0, 12),
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Exercise emoji with glow
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF10B981).withOpacity(0.2),
                          const Color(0xFF059669).withOpacity(0.1),
                        ],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Text(
                      exercises[_currentExerciseIndex].$3,
                      style: const TextStyle(fontSize: 50),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Exercise name with gradient
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xFF10B981), Color(0xFF34D399)],
                    ).createShader(bounds),
                    child: Text(
                      currentExercise ?? '',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Premium timer display
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF10B981), Color(0xFF059669)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withOpacity(0.5),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Text(
                      _formatTime(_secondsRemaining),
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 4,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Instruction card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF10B981).withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          exercises[_currentExerciseIndex].$4,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.tips_and_updates_rounded,
                                size: 16,
                                color: Color(0xFF34D399),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  exercises[_currentExerciseIndex].$5,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontStyle: FontStyle.italic,
                                    color: Color(0xFF34D399),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Progress section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total: ${_formatTime(_totalSecondsRemaining)}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.7),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Exercise ${_currentExerciseIndex + 1} of ${exercises.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF34D399),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Premium progress bar
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.transparent,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF10B981),
                        ),
                        minHeight: 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Premium control buttons
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF10B981), Color(0xFF059669)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _togglePause,
                      icon: Icon(
                        _isPaused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        size: 24,
                      ),
                      label: Text(
                        _isPaused ? 'Resume' : 'Pause',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF10B981),
                        width: 2,
                      ),
                    ),
                    child: OutlinedButton.icon(
                      onPressed: _resetRoutine,
                      icon: const Icon(Icons.stop_rounded, size: 24),
                      label: const Text(
                        'Stop',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF10B981),
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          // Premium exercise chips
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: exercises.asMap().entries.map((entry) {
              final index = entry.key;
              final e = entry.value;
              final isActive = _isRunning && index == _currentExerciseIndex;
              final isCompleted = _isRunning && index < _currentExerciseIndex;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: isActive
                      ? const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF059669)],
                        )
                      : null,
                  color: isActive
                      ? null
                      : isCompleted
                      ? const Color(0xFF10B981).withOpacity(0.15)
                      : (isDark
                            ? const Color(0xFF2A2A3E)
                            : Colors.grey.shade100),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: isActive
                        ? Colors.transparent
                        : isCompleted
                        ? const Color(0xFF10B981)
                        : Colors.grey.shade300,
                    width: 1.5,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: const Color(0xFF10B981).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isCompleted)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    Text(
                      '${e.$1} • ${e.$2}s',
                      style: TextStyle(
                        fontSize: 12,
                        color: isActive
                            ? Colors.white
                            : isCompleted
                            ? const Color(0xFF10B981)
                            : (isDark ? Colors.white70 : Colors.grey.shade700),
                        fontWeight: isActive || isCompleted
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _FocusMusicCard extends StatefulWidget {
  const _FocusMusicCard();

  @override
  State<_FocusMusicCard> createState() => _FocusMusicCardState();
}

class _FocusMusicCardState extends State<_FocusMusicCard> {
  String? _currentTrackId;

  final tracks = [
    (
      'Lofi Hip Hop Radio',
      'ChilledCow',
      'https://www.youtube.com/watch?v=jfKfPfyJRdk',
      [Color(0xFFFF6B6B), Color(0xFFFF8E53)],
      Icons.headphones,
    ),
    (
      'Peaceful Piano',
      'Spotify',
      'https://open.spotify.com/playlist/37i9dQZF1DX4sWSpwq3LiO',
      [Color(0xFF667EEA), Color(0xFF764BA2)],
      Icons.piano,
    ),
    (
      'Deep Focus',
      'Spotify',
      'https://open.spotify.com/playlist/37i9dQZF1DWZeKCadgRdKQ',
      [Color(0xFF11998E), Color(0xFF38EF7D)],
      Icons.psychology,
    ),
    (
      'Nature Sounds',
      'Ambient',
      'https://open.spotify.com/album/0fG6Jhn7nrmGpQ6iNs4hk7',
      [Color(0xFF56AB2F), Color(0xFFA8E063)],
      Icons.forest,
    ),
    (
      'Coffee Shop Ambience',
      'White Noise',
      'https://open.spotify.com/track/1JkW2YsmW8BfZ6zNy6wVF8',
      [Color(0xFFB06AB3), Color(0xFF4568DC)],
      Icons.coffee,
    ),
    (
      'Classical Study Music',
      'Classical',
      'https://open.spotify.com/playlist/37i9dQZF1DWWEJlAGA9gs0',
      [Color(0xFFF093FB), Color(0xFFF5576C)],
      Icons.music_note,
    ),
  ];

  Future<void> _toggle(String id, String url) async {
    setState(() {
      _currentTrackId = _currentTrackId == id ? null : id;
    });
    if (_currentTrackId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Playback stopped')));
      return;
    }
    final ok = await launchUrl(Uri.parse(url));
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open track')));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Opening: $id')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1A1A2E), const Color(0xFF16213E)]
              : [const Color(0xFFFDFBFB), const Color(0xFFEBEDEE)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEC4899).withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEC4899), Color(0xFFF472B6)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFEC4899).withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.headphones,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Focus Music',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        color: isDark ? Colors.white : const Color(0xFF1F2937),
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Curated playlists to help you concentrate',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? Colors.white60
                            : const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEC4899).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.equalizer,
                      size: 14,
                      color: const Color(0xFFEC4899),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${tracks.length} tracks',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFEC4899),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...tracks.asMap().entries.map((entry) {
            final index = entry.key;
            final t = entry.value;
            final id = t.$1;
            final url = t.$3;
            final gradientColors = t.$4;
            final icon = t.$5;
            final isActive = _currentTrackId == id;

            return Padding(
              padding: EdgeInsets.only(
                bottom: index < tracks.length - 1 ? 12 : 0,
              ),
              child: GestureDetector(
                onTap: () => _toggle(id, url),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: isActive
                        ? LinearGradient(colors: gradientColors)
                        : null,
                    color: isActive
                        ? null
                        : (isDark ? const Color(0xFF252542) : Colors.white),
                    borderRadius: BorderRadius.circular(16),
                    border: isActive
                        ? null
                        : Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.black.withValues(alpha: 0.06),
                          ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: gradientColors[0].withValues(alpha: 0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 44,
                        width: 44,
                        decoration: BoxDecoration(
                          gradient: isActive
                              ? LinearGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.3),
                                    Colors.white.withValues(alpha: 0.1),
                                  ],
                                )
                              : LinearGradient(colors: gradientColors),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.$1,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: isActive
                                    ? Colors.white
                                    : (isDark
                                          ? Colors.white
                                          : const Color(0xFF1F2937)),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.$2,
                              style: TextStyle(
                                fontSize: 12,
                                color: isActive
                                    ? Colors.white70
                                    : (isDark
                                          ? Colors.white54
                                          : const Color(0xFF9CA3AF)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 36,
                        width: 36,
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.white.withValues(alpha: 0.2)
                              : gradientColors[0].withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isActive
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: isActive ? Colors.white : gradientColors[0],
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: isDark ? Colors.white38 : const Color(0xFF9CA3AF),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tap to open in your preferred music app',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white38 : const Color(0xFF9CA3AF),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.leadingIcon,
    required this.accentColor,
    this.child,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final IconData leadingIcon;
  final Color accentColor;
  final Widget? child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1A1A2E), const Color(0xFF252542)]
              : [Colors.white, accentColor.withOpacity(0.03)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: accentColor.withOpacity(0.15), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.15),
            blurRadius: 25,
            offset: const Offset(0, 12),
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accentColor, accentColor.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(leadingIcon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          if (child != null) ...[const SizedBox(height: 20), child!],
        ],
      ),
    );
  }
}
