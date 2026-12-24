
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ============================================================
// MODEL STATISTIK HARIAN
// ============================================================

class ProductivityDay {
  final DateTime date;
  final int completedTasks;

  const ProductivityDay({
    required this.date,
    required this.completedTasks,
  });
}

// ============================================================
// MODEL STATISTIK PRODUKTIVITAS
// ============================================================

class ProductivityStats {
  final int totalCompletedTasks;
  final int currentStreak;
  final int bestDayCount;
  final DateTime? bestDay;
  final List<ProductivityDay> dailyStats;

  const ProductivityStats({
    this.totalCompletedTasks = 0,
    this.currentStreak = 0,
    this.bestDayCount = 0,
    this.bestDay,
    this.dailyStats = const [],
  });

  int get weeklyCompletedTasks {
    return dailyStats.fold<int>(
      0,
      (total, day) => total + day.completedTasks,
    );
  }

  double get dailyAverage {
    if (dailyStats.isEmpty) return 0;
    return weeklyCompletedTasks / dailyStats.length;
  }

  int get todayCompletedTasks {
    if (dailyStats.isEmpty) return 0;
    return dailyStats.last.completedTasks;
  }
}

// ============================================================
// PRODUCTIVITY STATS SERVICE
// ============================================================

class ProductivityStatsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _rootRef {
    return _firestore
        .collection('users')
        .doc(_uid)
        .collection('productivity_stats');
  }

  DocumentReference<Map<String, dynamic>> get _summaryRef {
    return _rootRef.doc('summary');
  }

  CollectionReference<Map<String, dynamic>> get _dailyRef {
    return _rootRef.doc('summary').collection('daily');
  }

  CollectionReference<Map<String, dynamic>> get _recordsRef {
    return _rootRef.doc('summary').collection('records');
  }

  // ==========================================================
  // FORMAT TANGGAL
  // ==========================================================

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // ==========================================================
  // CATAT TUGAS SELESAI
  // ==========================================================

  Future<bool> recordTaskCompletion(
    String taskId, {
    DateTime? completedAt,
  }) async {
    if (taskId.trim().isEmpty) {
      throw ArgumentError('ID tugas tidak boleh kosong.');
    }

    final safeTaskId = base64Url
        .encode(utf8.encode(taskId))
        .replaceAll('=', '');

    final date = _dateOnly(
      (completedAt ?? DateTime.now()).toLocal(),
    );

    final dateKey = _dateKey(date);

    final recordRef = _recordsRef.doc(safeTaskId);
    final dailyRef = _dailyRef.doc(dateKey);
    final summaryRef = _summaryRef;

    return _firestore.runTransaction<bool>((transaction) async {
      final recordSnapshot = await transaction.get(recordRef);

      final dailySnapshot = await transaction.get(dailyRef);

      final summarySnapshot = await transaction.get(summaryRef);

      // Mencegah tugas yang sama dihitung berkali-kali.
      if (recordSnapshot.exists) {
        return false;
      }

      final dailyData =
          dailySnapshot.data() ?? <String, dynamic>{};

      final summaryData =
          summarySnapshot.data() ?? <String, dynamic>{};

      final dailyCount =
          (dailyData['completedTasks'] as num?)?.toInt() ?? 0;

      final totalCount =
          (summaryData['totalCompletedTasks'] as num?)?.toInt() ?? 0;

      transaction.set(recordRef, {
        'taskId': taskId,
        'dateKey': dateKey,
        'completedAt': FieldValue.serverTimestamp(),
      });

      transaction.set(
        dailyRef,
        {
          'dateKey': dateKey,
          'completedTasks': dailyCount + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      transaction.set(
        summaryRef,
        {
          'totalCompletedTasks': totalCount + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      return true;
    });
  }

  // ==========================================================
  // AMBIL STATISTIK
  // ==========================================================

  Future<ProductivityStats> loadStats({
    int days = 7,
    int streakLookbackDays = 365,
  }) async {
    if (_auth.currentUser == null) {
      return const ProductivityStats();
    }

    if (days < 1 || streakLookbackDays < 1) {
      throw ArgumentError('Jumlah hari harus lebih dari nol.');
    }

    final today = _dateOnly(DateTime.now());

    final rangeDays = days > streakLookbackDays
        ? days
        : streakLookbackDays;

    final startDate = today.subtract(
      Duration(days: rangeDays - 1),
    );

    final startKey = _dateKey(startDate);
    final todayKey = _dateKey(today);

    final results = await Future.wait([
      _summaryRef.get(),
      _dailyRef
          .where('dateKey', isGreaterThanOrEqualTo: startKey)
          .where('dateKey', isLessThanOrEqualTo: todayKey)
          .orderBy('dateKey')
          .get(),
    ]);

    final summarySnapshot =
        results[0] as DocumentSnapshot<Map<String, dynamic>>;

    final dailySnapshot =
        results[1] as QuerySnapshot<Map<String, dynamic>>;

    final summaryData =
        summarySnapshot.data() ?? <String, dynamic>{};

    final totalCompletedTasks =
        (summaryData['totalCompletedTasks'] as num?)?.toInt() ?? 0;

    final counts = <String, int>{};

    for (final doc in dailySnapshot.docs) {
      final data = doc.data();

      counts[doc.id] =
          (data['completedTasks'] as num?)?.toInt() ?? 0;
    }

    // Statistik harian untuk grafik.
    final dailyStats = List.generate(days, (index) {
      final date = today.subtract(
        Duration(days: days - 1 - index),
      );

      return ProductivityDay(
        date: date,
        completedTasks: counts[_dateKey(date)] ?? 0,
      );
    });

    // Menghitung streak saat ini.
    var cursor = today;

    if ((counts[_dateKey(cursor)] ?? 0) == 0) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var currentStreak = 0;

    for (var i = 0; i < streakLookbackDays; i++) {
      final count = counts[_dateKey(cursor)] ?? 0;

      if (count <= 0) break;

      currentStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    // Mencari hari paling produktif.
    var bestDayCount = 0;
    DateTime? bestDay;

    for (final entry in counts.entries) {
      if (entry.value > bestDayCount) {
        bestDayCount = entry.value;

        final parts = entry.key.split('-');

        bestDay = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }
    }

    return ProductivityStats(
      totalCompletedTasks: totalCompletedTasks,
      currentStreak: currentStreak,
      bestDayCount: bestDayCount,
      bestDay: bestDay,
      dailyStats: dailyStats,
    );
  }
}
