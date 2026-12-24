
import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FocusModePage extends StatefulWidget {
  const FocusModePage({
    super.key,
    this.onFocusSessionCompleted,
  });

  final ValueChanged<Duration>? onFocusSessionCompleted;

  @override
  State<FocusModePage> createState() => _FocusModePageState();
}

enum _PomodoroMode {
  focus,
  shortBreak,
  longBreak,
}

class _FocusModePageState extends State<FocusModePage> {
  static const Color _primary = Color(0xFF2563EB);
  static const Color _background = Color(0xFFF5F8FF);

  static const int _sessionsBeforeLongBreak = 4;

  static const String _focusKey = 'focus_mode_focus_minutes';
  static const String _shortBreakKey = 'focus_mode_short_break_minutes';
  static const String _longBreakKey = 'focus_mode_long_break_minutes';
  static const String _sessionsKey = 'focus_mode_completed_sessions';

  Timer? _timer;
  DateTime? _endTime;

  _PomodoroMode _mode = _PomodoroMode.focus;

  int _focusMinutes = 25;
  int _shortBreakMinutes = 5;
  int _longBreakMinutes = 15;

  int _remainingSeconds = 25 * 60;
  int _completedFocusSessions = 0;

  bool _isRunning = false;
  bool _isLoadingSettings = true;

  int get _currentDurationSeconds => _minutesForMode(_mode) * 60;

  int _minutesForMode(_PomodoroMode mode) {
    switch (mode) {
      case _PomodoroMode.focus:
        return _focusMinutes;
      case _PomodoroMode.shortBreak:
        return _shortBreakMinutes;
      case _PomodoroMode.longBreak:
        return _longBreakMinutes;
    }
  }

  String get _modeTitle {
    switch (_mode) {
      case _PomodoroMode.focus:
        return 'Waktu Fokus';
      case _PomodoroMode.shortBreak:
        return 'Istirahat Singkat';
      case _PomodoroMode.longBreak:
        return 'Istirahat Panjang';
    }
  }

  String get _modeDescription {
    switch (_mode) {
      case _PomodoroMode.focus:
        return 'Fokus pada satu tugas. Kurangi gangguan sampai sesi selesai.';
      case _PomodoroMode.shortBreak:
        return 'Ambil jeda sebentar sebelum melanjutkan aktivitas.';
      case _PomodoroMode.longBreak:
        return 'Nikmati istirahat panjang setelah menyelesaikan 4 sesi fokus.';
    }
  }

  Color get _modeColor => _mode == _PomodoroMode.focus
      ? _primary
      : const Color(0xFF0F9D83);

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final focus = prefs.getInt(_focusKey) ?? 25;
      final shortBreak = prefs.getInt(_shortBreakKey) ?? 5;
      final longBreak = prefs.getInt(_longBreakKey) ?? 15;
      final sessions = prefs.getInt(_sessionsKey) ?? 0;

      if (!mounted) return;

      setState(() {
        _focusMinutes = focus.clamp(1, 180);
        _shortBreakMinutes = shortBreak.clamp(1, 180);
        _longBreakMinutes = longBreak.clamp(1, 180);
        _completedFocusSessions = sessions < 0 ? 0 : sessions;
        _remainingSeconds = _focusMinutes * 60;
        _isLoadingSettings = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _remainingSeconds = _focusMinutes * 60;
        _isLoadingSettings = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(_focusKey, _focusMinutes);
    await prefs.setInt(_shortBreakKey, _shortBreakMinutes);
    await prefs.setInt(_longBreakKey, _longBreakMinutes);
    await prefs.setInt(_sessionsKey, _completedFocusSessions);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (_isLoadingSettings || _isRunning || _remainingSeconds <= 0) return;

    _endTime = DateTime.now().add(
      Duration(seconds: _remainingSeconds),
    );

    setState(() {
      _isRunning = true;
    });

    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        final endTime = _endTime;

        if (endTime == null || !mounted) return;

        final difference = endTime.difference(DateTime.now());

        final secondsLeft = ((difference.inMilliseconds + 999) ~/ 1000)
            .clamp(0, _currentDurationSeconds)
            .toInt();

        if (secondsLeft <= 0) {
          _finishCurrentMode();
        } else {
          setState(() {
            _remainingSeconds = secondsLeft;
          });
        }
      },
    );
  }

  void _pauseTimer() {
    if (!_isRunning) return;

    final endTime = _endTime;

    final difference = endTime == null
        ? Duration.zero
        : endTime.difference(DateTime.now());

    final secondsLeft = ((difference.inMilliseconds + 999) ~/ 1000)
        .clamp(0, _currentDurationSeconds)
        .toInt();

    _timer?.cancel();
    _timer = null;
    _endTime = null;

    setState(() {
      _isRunning = false;
      _remainingSeconds = secondsLeft;
    });
  }

  void _resetTimer() {
    if (_isLoadingSettings) return;

    _timer?.cancel();
    _timer = null;
    _endTime = null;

    setState(() {
      _isRunning = false;
      _remainingSeconds = _currentDurationSeconds;
    });
  }

  void _selectMode(_PomodoroMode mode) {
    if (_isRunning || _isLoadingSettings) return;

    setState(() {
      _mode = mode;
      _remainingSeconds = _currentDurationSeconds;
    });
  }

  Future<void> _showDurationSettings() async {
    if (_isRunning || _isLoadingSettings) return;

    int focus = _focusMinutes;
    int shortBreak = _shortBreakMinutes;
    int longBreak = _longBreakMinutes;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        Widget durationControl({
          required String title,
          required int value,
          required ValueChanged<int> onChanged,
          required Color color,
        }) {
          return StatefulBuilder(
            builder: (context, setLocalState) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        IconButton(
                          onPressed: value > 1
                              ? () {
                                  setLocalState(() {
                                    onChanged(value - 1);
                                  });
                                }
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              '$value menit',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: value < 180
                              ? () {
                                  setLocalState(() {
                                    onChanged(value + 1);
                                  });
                                }
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    Slider(
                      value: value.toDouble(),
                      min: 1,
                      max: 180,
                      divisions: 179,
                      activeColor: color,
                      onChanged: (newValue) {
                        setLocalState(() {
                          onChanged(newValue.round());
                        });
                      },
                    ),
                  ],
                ),
              );
            },
          );
        }

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Atur Durasi Pomodoro',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    durationControl(
                      title: 'Durasi Fokus',
                      value: focus,
                      color: _primary,
                      onChanged: (value) {
                        focus = value;
                        setDialogState(() {});
                      },
                    ),
                    durationControl(
                      title: 'Istirahat Singkat',
                      value: shortBreak,
                      color: const Color(0xFF0F9D83),
                      onChanged: (value) {
                        shortBreak = value;
                        setDialogState(() {});
                      },
                    ),
                    durationControl(
                      title: 'Istirahat Panjang',
                      value: longBreak,
                      color: const Color(0xFF0F9D83),
                      onChanged: (value) {
                        longBreak = value;
                        setDialogState(() {});
                      },
                    ),
                    const Text(
                      'Rentang durasi: 1 sampai 180 menit.',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && mounted) {
      setState(() {
        _focusMinutes = focus;
        _shortBreakMinutes = shortBreak;
        _longBreakMinutes = longBreak;
        _remainingSeconds = _currentDurationSeconds;
      });

      await _saveSettings();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengaturan Pomodoro berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _finishCurrentMode() {
    _timer?.cancel();
    _timer = null;
    _endTime = null;

    final finishedMode = _mode;

    setState(() {
      _isRunning = false;

      if (finishedMode == _PomodoroMode.focus) {
        _completedFocusSessions++;

        _mode = _completedFocusSessions % _sessionsBeforeLongBreak == 0
            ? _PomodoroMode.longBreak
            : _PomodoroMode.shortBreak;
      } else {
        _mode = _PomodoroMode.focus;
      }

      _remainingSeconds = _currentDurationSeconds;
    });

    if (finishedMode == _PomodoroMode.focus) {
      widget.onFocusSessionCompleted?.call(
        Duration(minutes: _focusMinutes),
      );
    }

    _saveSettings();

    if (!mounted) return;

    final message = finishedMode == _PomodoroMode.focus
        ? 'Sesi fokus selesai. Saatnya ${_mode == _PomodoroMode.longBreak ? 'istirahat panjang' : 'istirahat singkat'}.'
        : 'Waktu istirahat selesai. Siap kembali fokus?';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildModeButton({
    required String label,
    required _PomodoroMode mode,
  }) {
    final selected = _mode == mode;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_isRunning || _isLoadingSettings)
          ? null
          : (_) => _selectMode(mode),
      selectedColor: _primary.withValues(alpha: 0.12),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? _primary : const Color(0xFF64748B),
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(
        color: selected
            ? _primary.withValues(alpha: 0.35)
            : const Color(0xFFE2E8F0),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
      ),
      showCheckmark: false,
    );
  }

  Widget _buildTimer() {
    final progress =
        (1 - (_remainingSeconds / _currentDurationSeconds).clamp(0.0, 1.0))
            .toDouble();

    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 10,
              backgroundColor: Colors.transparent,
              valueColor: const AlwaysStoppedAnimation(
                Color(0xFFE7EDF8),
              ),
            ),
          ),
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation(_modeColor),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _modeTitle.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _formatTime(_remainingSeconds),
                style: const TextStyle(
                  color: Color(0xFF172554),
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isRunning ? 'Sedang berjalan' : 'Siap dimulai',
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCounter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EEF8)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            color: _primary,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Sesi fokus selesai',
              style: TextStyle(
                color: Color(0xFF475569),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            '$_completedFocusSessions',
            style: const TextStyle(
              color: Color(0xFF172554),
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'Focus Mode',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: _background,
        foregroundColor: const Color(0xFF172554),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Atur durasi',
            onPressed: (_isRunning || _isLoadingSettings)
                ? null
                : _showDurationSettings,
            icon: const Icon(Icons.settings_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: const Color(0xFFE8EEF8)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1E40AF).withValues(alpha: 0.05),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildModeButton(
                              label: 'Fokus $_focusMinutes m',
                              mode: _PomodoroMode.focus,
                            ),
                            _buildModeButton(
                              label: 'Jeda $_shortBreakMinutes m',
                              mode: _PomodoroMode.shortBreak,
                            ),
                            _buildModeButton(
                              label: 'Jeda $_longBreakMinutes m',
                              mode: _PomodoroMode.longBreak,
                            ),
                          ],
                        ),
                        const SizedBox(height: 30),
                        _buildTimer(),
                        const SizedBox(height: 20),
                        Text(
                          _isLoadingSettings
                              ? 'Memuat pengaturan...'
                              : _modeDescription,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _isLoadingSettings ? null : _resetTimer,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Reset'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF475569),
                                side: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: _isLoadingSettings
                                  ? null
                                  : (_isRunning ? _pauseTimer : _startTimer),
                              icon: Icon(
                                _isRunning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(_isRunning ? 'Jeda' : 'Mulai'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _modeColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 26,
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildSessionCounter(),
                  const SizedBox(height: 14),
                  const Text(
                    'Setelah 4 sesi fokus, timer akan beralih ke istirahat panjang.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
