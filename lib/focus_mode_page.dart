import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'services/stats_service.dart';
import 'main.dart';

class FocusModePage extends StatefulWidget {
  const FocusModePage({super.key});

  @override
  State<FocusModePage> createState() => _FocusModePageState();
}

class _FocusModePageState extends State<FocusModePage> {
  static const List<int> _defaultPresets = [15, 25, 45, 60];
  final List<int> _presetMinutes = [15, 25, 45, 60];
  int _selectedMinutes = 25;
  String? _selectedSubject;
  final List<String> _subjects = [
    'Math',
    'Science',
    'History',
    'Language',
    'Other',
  ];
  final TextEditingController _newSubjectController = TextEditingController();
  Timer? _timer;
  Duration _remaining = const Duration(minutes: 25);
  bool _isRunning = false;
  int _sessionsCompleted = 0;

  int get _initialSeconds => _selectedMinutes * 60;
  int get _elapsedSeconds => _initialSeconds - _remaining.inSeconds;

  @override
  void dispose() {
    _timer?.cancel();
    _newSubjectController.dispose();
    super.dispose();
  }

  void _showAddSubjectDialog() {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add subject'),
          content: TextField(
            controller: _newSubjectController,
            decoration: const InputDecoration(
              hintText: 'e.g. Biology, Algebra...',
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () {
                _newSubjectController.clear();
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final text = _newSubjectController.text.trim();
                if (text.isEmpty) return;
                setState(() {
                  if (!_subjects.contains(text)) {
                    _subjects.add(text);
                  }
                  _selectedSubject = text;
                });
                _newSubjectController.clear();
                Navigator.of(context).pop();
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _showManageSubjectsDialog() {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Manage subjects'),
          content: SizedBox(
            width: 320,
            height: 260,
            child: _subjects.isEmpty
                ? const Center(child: Text('No subjects yet'))
                : ListView.builder(
                    itemCount: _subjects.length,
                    itemBuilder: (context, index) {
                      final subject = _subjects[index];
                      final canDelete = _subjects.length > 1;
                      return ListTile(
                        title: Text(subject),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: canDelete
                              ? () {
                                  setState(() {
                                    _subjects.removeAt(index);
                                    if (_selectedSubject == subject) {
                                      _selectedSubject = null;
                                    }
                                  });
                                  Navigator.of(context).pop();
                                  _showManageSubjectsDialog();
                                }
                              : null,
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showCustomDurationDialog() async {
    final hoursController = TextEditingController();
    final minutesController = TextEditingController();
    final isDark = themeNotifier.isDarkMode;
    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Custom Duration',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: hoursController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: TextStyle(
                          color: isDark ? Colors.white38 : Colors.grey,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? Colors.white.withAlpha(10)
                            : Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        labelText: 'Hours',
                        labelStyle: TextStyle(
                          color: isDark ? Colors.white54 : Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      ':',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white54 : Colors.grey,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: minutesController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      textAlign: TextAlign.center,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: TextStyle(
                          color: isDark ? Colors.white38 : Colors.grey,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? Colors.white.withAlpha(10)
                            : Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        labelText: 'Minutes',
                        labelStyle: TextStyle(
                          color: isDark ? Colors.white54 : Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Quick picks',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white54 : Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildQuickPick(context, '5 min', 5),
                  _buildQuickPick(context, '10 min', 10),
                  _buildQuickPick(context, '30 min', 30),
                  _buildQuickPick(context, '1 hr', 60),
                  _buildQuickPick(context, '2 hr', 120),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final hours = int.tryParse(hoursController.text.trim()) ?? 0;
                final minutes =
                    int.tryParse(minutesController.text.trim()) ?? 0;
                final totalMinutes = (hours * 60) + minutes;
                if (totalMinutes <= 0) return;
                Navigator.of(context).pop(totalMinutes);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B37FB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Set'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      if (!_presetMinutes.contains(result)) {
        setState(() => _presetMinutes.add(result));
      }
      _selectMinutes(result);
    }
  }

  Widget _buildQuickPick(BuildContext context, String label, int mins) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(mins),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF0FC9E7).withAlpha(20),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF0FC9E7).withAlpha(50)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF0FC9E7),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  void _deletePreset(int minutes) {
    setState(() {
      _presetMinutes.remove(minutes);
      if (_selectedMinutes == minutes) {
        _selectedMinutes = _presetMinutes.first;
        _resetTimer(start: false);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Removed ${minutes >= 60 ? '${minutes ~/ 60}h${minutes % 60 > 0 ? ' ${minutes % 60}m' : ''}' : '${minutes}m'} timer',
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _showSubjectChooser() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              const Text(
                'Select Subject',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ..._subjects.map(
                (s) => ListTile(
                  title: Text(s),
                  trailing: _selectedSubject == s
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.of(context).pop(s),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text('Add new subject'),
                onTap: () {
                  Navigator.of(context).pop();
                  _showAddSubjectDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('Manage subjects'),
                onTap: () {
                  Navigator.of(context).pop();
                  _showManageSubjectsDialog();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (choice != null) {
      setState(() => _selectedSubject = choice);
    }
  }

  void _selectMinutes(int minutes) {
    setState(() {
      _selectedMinutes = minutes;
      _resetTimer(start: false);
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _pauseTimer();
    } else {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remaining.inSeconds <= 1) {
        _handleCompletion();
        return;
      }
      setState(() {
        _remaining -= const Duration(seconds: 1);
      });
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() => _isRunning = false);
    _showProgressSnack('Paused');
  }

  void _resetTimer({bool start = false}) {
    _timer?.cancel();
    final minutes = _selectedMinutes;
    setState(() {
      _remaining = Duration(minutes: minutes);
      _isRunning = false;
    });
    if (start) _startTimer();
    _showProgressSnack('Stopped');
  }

  void _handleCompletion() async {
    _timer?.cancel();

    // Track focus session in Firebase
    await StatsService.addFocusSession(_selectedMinutes);

    setState(() {
      _isRunning = false;
      _remaining = Duration(minutes: _selectedMinutes);
      _sessionsCompleted++;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_selectedMinutes}m completed!'
            '${_selectedSubject != null ? ' ($_selectedSubject)' : ''}',
          ),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    }
  }

  void _showProgressSnack(String prefix) {
    final elapsed = _elapsedSeconds.clamp(0, _initialSeconds);
    final mins = (elapsed ~/ 60).toString().padLeft(2, '0');
    final secs = (elapsed % 60).toString().padLeft(2, '0');
    final subjectSuffix = _selectedSubject != null
        ? ' • $_selectedSubject'
        : '';
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$prefix at $mins:$secs$subjectSuffix')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    final totalMinutes = _remaining.inMinutes;
    final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final progress = 1 - (_remaining.inSeconds / _initialSeconds);

    final isRunning = _isRunning;
    final actionLabel = isRunning ? 'End Now' : 'Start Focus';

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D0D1A)
          : const Color(0xFFF7FAFB),
      appBar: AppBar(
        title: Text(
          'Focus Mode',
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: isDark ? Colors.white : Colors.black,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 12),
                  _FancyTimerRing(
                    progress: progress.isNaN ? 0 : progress.clamp(0, 1),
                    hours: hours,
                    minutes: minutes,
                    seconds: seconds,
                    subject: _selectedSubject ?? 'No subject selected',
                    onEditSubject: _showSubjectChooser,
                    onAction: isRunning
                        ? () => _resetTimer(start: false)
                        : _toggleTimer,
                    actionLabel: actionLabel,
                  ),
                  const SizedBox(height: 20),
                  _SessionRow(completed: _sessionsCompleted),
                  const SizedBox(height: 20),
                  _PresetBar(
                    presets: _presetMinutes,
                    selected: _selectedMinutes,
                    onSelect: (m) => _selectMinutes(m),
                    onCreateNew: _showCustomDurationDialog,
                    onDelete: _deletePreset,
                    defaultPresets: _defaultPresets,
                  ),
                  const SizedBox(height: 24),
                  const _MotivationTips(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FancyTimerRing extends StatelessWidget {
  const _FancyTimerRing({
    required this.progress,
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.subject,
    required this.onEditSubject,
    required this.onAction,
    required this.actionLabel,
  });

  final double progress;
  final String hours;
  final String minutes;
  final String seconds;
  final String subject;
  final VoidCallback onEditSubject;
  final VoidCallback onAction;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    final clamped = progress.clamp(0.0, 1.0);
    final angle = -90 + (360 * clamped);
    final radians = angle * pi / 180;
    const ringSize = 280.0;
    const stroke = 16.0;
    final radius = (ringSize / 2) - (stroke / 2);
    final knobX = (ringSize / 2) + radius * cos(radians);
    final knobY = (ringSize / 2) + radius * sin(radians);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SizedBox(
        height: ringSize,
        width: ringSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(ringSize, ringSize),
              painter: _RingPainter(
                progress: clamped,
                stroke: stroke,
                isDark: isDark,
              ),
            ),
            Positioned(
              left: knobX - 10,
              top: knobY - 10,
              child: Container(
                height: 20,
                width: 20,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2A2A3E) : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(38),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontFamily: 'RobotoMono',
                      color: isDark ? Colors.white : const Color(0xFF0C2E3F),
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                    ),
                    children: [
                      TextSpan(text: hours),
                      const TextSpan(text: ' : '),
                      TextSpan(text: minutes),
                      const TextSpan(text: ' : '),
                      TextSpan(text: seconds),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "I'm focusing on",
                  style: TextStyle(
                    color: isDark ? Colors.white54 : Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      subject,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0C2E3F),
                      ),
                    ),
                    IconButton(
                      onPressed: onEditSubject,
                      icon: Icon(
                        Icons.edit,
                        size: 18,
                        color: isDark ? Colors.white54 : Colors.grey,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0C2E3F),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 4,
                  ),
                  child: Text(actionLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.stroke,
    this.isDark = false,
  });

  final double progress;
  final double stroke;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - (stroke / 2);
    final basePaint = Paint()
      ..color = isDark ? const Color(0xFF2A2A3E) : Colors.grey.shade200
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final gradient = SweepGradient(
      startAngle: -pi / 2,
      endAngle: 2 * pi - pi / 2,
      colors: const [Color(0xFF0FC9E7), Color(0xFF0CC0C9)],
    );

    final progressPaint = Paint()
      ..shader = gradient.createShader(
        Rect.fromCircle(center: center, radius: radius),
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, basePaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      progress * 2 * pi,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.completed});

  final int completed;

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    const totalSlots = 8;
    return Column(
      children: [
        const SizedBox(height: 6),
        Text(
          'Session Today',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            totalSlots,
            (index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                index < completed ? Icons.star : Icons.circle,
                size: 12,
                color: index < completed
                    ? const Color(0xFF8F65F6)
                    : isDark
                    ? Colors.white24
                    : Colors.grey.shade400,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PresetBar extends StatelessWidget {
  const _PresetBar({
    required this.presets,
    required this.selected,
    required this.onSelect,
    required this.onCreateNew,
    required this.onDelete,
    required this.defaultPresets,
  });

  final List<int> presets;
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onCreateNew;
  final ValueChanged<int> onDelete;
  final List<int> defaultPresets;

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.isDarkMode;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ...presets.map((m) {
              final isCustom = !defaultPresets.contains(m);
              final isSelected = selected == m;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF0FC9E7).withAlpha(38)
                        : isDark
                        ? Colors.white.withAlpha(10)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF0FC9E7)
                          : isDark
                          ? Colors.white24
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () => onSelect(m),
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: 14,
                            right: isCustom ? 4 : 14,
                            top: 8,
                            bottom: 8,
                          ),
                          child: Text(
                            _formatTime(m),
                            style: TextStyle(
                              color: isSelected
                                  ? const Color(0xFF0FC9E7)
                                  : isDark
                                  ? Colors.white70
                                  : Colors.black87,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      if (isCustom)
                        GestureDetector(
                          onTap: () => _showDeleteDialog(context, m),
                          child: Padding(
                            padding: const EdgeInsets.only(
                              right: 8,
                              top: 8,
                              bottom: 8,
                            ),
                            child: Icon(
                              Icons.close,
                              size: 16,
                              color: isSelected
                                  ? const Color(0xFF0FC9E7)
                                  : Colors.red.shade400,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onCreateNew,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF6B37FB).withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF6B37FB).withAlpha(50),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 18, color: const Color(0xFF6B37FB)),
                    const SizedBox(width: 4),
                    Text(
                      'Custom',
                      style: TextStyle(
                        color: const Color(0xFF6B37FB),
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
    );
  }

  String _formatTime(int minutes) {
    if (minutes >= 60 && minutes % 60 == 0) {
      return '${minutes ~/ 60}h';
    } else if (minutes >= 60) {
      return '${minutes ~/ 60}h ${minutes % 60}m';
    }
    return '$minutes';
  }

  void _showDeleteDialog(BuildContext context, int minutes) {
    final isDark = themeNotifier.isDarkMode;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1A1A2E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Timer',
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        ),
        content: Text(
          'Remove ${_formatTime(minutes)} from your presets?',
          style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onDelete(minutes);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _MotivationTips extends StatefulWidget {
  const _MotivationTips();
  @override
  State<_MotivationTips> createState() => _MotivationTipsState();
}

class _MotivationTipsState extends State<_MotivationTips> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<Map<String, dynamic>> _tips = [
    {
      'title': 'Deep Work',
      'description':
          'Silence notifications. Put your phone away. One task. One goal.',
      'chips': [
        'Eliminate distractions',
        'Time-box your session',
        'Set a clear objective',
        'Short breaks between sets',
      ],
      'gradient': [Color(0xFF8B5CF6), Color(0xFFEC4899)],
      'icon': Icons.psychology_rounded,
    },
    {
      'title': 'Pomodoro Technique',
      'description': 'Work in focused 25-minute sprints with 5-minute breaks.',
      'chips': [
        '25 min focus time',
        '5 min short break',
        'After 4 rounds, long break',
        'Track your progress',
      ],
      'gradient': [Color(0xFF06B6D4), Color(0xFF3B82F6)],
      'icon': Icons.timer_rounded,
    },
    {
      'title': 'Morning Routine',
      'description':
          'Start your day with intention. Win the morning, win the day.',
      'chips': [
        'Wake up early',
        'Hydrate first thing',
        'Plan your top 3 tasks',
        'Avoid social media',
      ],
      'gradient': [Color(0xFFF59E0B), Color(0xFFEF4444)],
      'icon': Icons.wb_sunny_rounded,
    },
    {
      'title': 'Energy Management',
      'description':
          'Match your tasks to your energy levels throughout the day.',
      'chips': [
        'Hard tasks when fresh',
        'Easy tasks when tired',
        'Take regular breaks',
        'Stay hydrated',
      ],
      'gradient': [Color(0xFF10B981), Color(0xFF059669)],
      'icon': Icons.bolt_rounded,
    },
    {
      'title': 'Focus Ritual',
      'description':
          'Set a clear intention: What will be done when the timer ends?',
      'chips': [
        'Clear your desk',
        'Close unused tabs',
        'Set specific goal',
        'Prepare materials',
      ],
      'gradient': [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      'icon': Icons.auto_awesome_rounded,
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextTip() {
    if (_currentIndex < _tips.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _prevTip() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 195,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemCount: _tips.length,
            itemBuilder: (context, index) {
              final tip = _tips[index];
              return _buildTipCard(tip, index);
            },
          ),
        ),
        const SizedBox(height: 12),
        // Page indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_tips.length, (index) {
            final isActive = _currentIndex == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                gradient: isActive
                    ? LinearGradient(
                        colors: _tips[_currentIndex]['gradient'] as List<Color>,
                      )
                    : null,
                color: isActive ? null : Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTipCard(Map<String, dynamic> tip, int index) {
    final gradient = tip['gradient'] as List<Color>;
    final chips = tip['chips'] as List<String>;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradient[0].withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative circles
          Positioned(
            top: -15,
            right: -15,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.1),
              ),
            ),
          ),
          Positioned(
            bottom: -20,
            left: -20,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          tip['icon'] as IconData,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Focus Tips',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        _buildNavArrow(
                          Icons.chevron_left_rounded,
                          index > 0,
                          _prevTip,
                        ),
                        const SizedBox(width: 4),
                        _buildNavArrow(
                          Icons.chevron_right_rounded,
                          index < _tips.length - 1,
                          _nextTip,
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Title
                Text(
                  tip['title'] as String,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                // Description
                Text(
                  tip['description'] as String,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 13,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const Spacer(),

                // Chips
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: chips
                      .take(4)
                      .map((c) => _TipChip(icon: _getChipIcon(c), label: c))
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavArrow(IconData icon, bool enabled, VoidCallback onTap) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(enabled ? 0.2 : 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: Colors.white.withOpacity(enabled ? 1 : 0.4),
          size: 18,
        ),
      ),
    );
  }

  IconData _getChipIcon(String text) {
    final t = text.toLowerCase();
    if (t.contains('distraction') || t.contains('eliminate')) {
      return Icons.check_circle_outline_rounded;
    }
    if (t.contains('time') || t.contains('min')) return Icons.schedule_rounded;
    if (t.contains('break')) return Icons.coffee_rounded;
    if (t.contains('objective') ||
        t.contains('task') ||
        t.contains('plan') ||
        t.contains('goal')) {
      return Icons.flag_rounded;
    }
    if (t.contains('wake') || t.contains('morning') || t.contains('early')) {
      return Icons.alarm_rounded;
    }
    if (t.contains('hydrat') || t.contains('water')) {
      return Icons.water_drop_rounded;
    }
    if (t.contains('avoid') || t.contains('social') || t.contains('close')) {
      return Icons.phone_disabled_rounded;
    }
    if (t.contains('track') || t.contains('progress')) {
      return Icons.trending_up_rounded;
    }
    if (t.contains('hard') || t.contains('fresh')) return Icons.bolt_rounded;
    if (t.contains('easy') || t.contains('tired')) {
      return Icons.nightlight_rounded;
    }
    if (t.contains('clear') || t.contains('desk') || t.contains('prepare')) {
      return Icons.cleaning_services_rounded;
    }
    if (t.contains('tab')) return Icons.tab_rounded;
    return Icons.lightbulb_outline_rounded;
  }
}

class _TipChip extends StatelessWidget {
  const _TipChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
