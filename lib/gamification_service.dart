import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ============================================================
// ACHIEVEMENT
// ============================================================

class AchievementDefinition {
  final String id;
  final String nama;
  final String deskripsi;
  final int target;
  final String ikon;

  const AchievementDefinition({
    required this.id,
    required this.nama,
    required this.deskripsi,
    required this.target,
    required this.ikon,
  });
}

const List<AchievementDefinition> daftarAchievement = [
  AchievementDefinition(
    id: 'first_task',
    nama: 'Langkah Pertama',
    deskripsi: 'Selesaikan tugas pertama.',
    target: 1,
    ikon: '🌱',
  ),
  AchievementDefinition(
    id: 'five_tasks',
    nama: 'Mulai Produktif',
    deskripsi: 'Selesaikan 5 tugas.',
    target: 5,
    ikon: '⭐',
  ),
  AchievementDefinition(
    id: 'ten_tasks',
    nama: 'Konsisten',
    deskripsi: 'Selesaikan 10 tugas.',
    target: 10,
    ikon: '🏆',
  ),
  AchievementDefinition(
    id: 'twentyfive_tasks',
    nama: 'Pejuang Produktivitas',
    deskripsi: 'Selesaikan 25 tugas.',
    target: 25,
    ikon: '🔥',
  ),
  AchievementDefinition(
    id: 'fifty_tasks',
    nama: 'Master Produktivitas',
    deskripsi: 'Selesaikan 50 tugas.',
    target: 50,
    ikon: '💎',
  ),
  AchievementDefinition(
    id: 'hundred_tasks',
    nama: 'Legenda Produktivitas',
    deskripsi: 'Selesaikan 100 tugas.',
    target: 100,
    ikon: '👑',
  ),
];

// ============================================================
// MODEL PROGRES XP
// ============================================================

class GamificationProgress {
  final int xp;
  final int completedTasks;
  final List<String> unlockedAchievementIds;

  const GamificationProgress({
    this.xp = 0,
    this.completedTasks = 0,
    this.unlockedAchievementIds = const [],
  });

  factory GamificationProgress.fromMap(Map<String, dynamic>? data) {
    if (data == null) {
      return const GamificationProgress();
    }

    return GamificationProgress(
      xp: (data['xp'] as num?)?.toInt() ?? 0,
      completedTasks:
          (data['completedTasks'] as num?)?.toInt() ?? 0,
      unlockedAchievementIds:
          List<String>.from(data['unlockedAchievementIds'] ?? []),
    );
  }
}

// ============================================================
// GAMIFICATION SERVICE
// ============================================================

class GamificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const int xpPerTask = 10;

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> get _statsRef {
    return _firestore
        .collection('users')
        .doc(_uid)
        .collection('gamification')
        .doc('stats');
  }

  // ==========================================================
  // AMBIL PROGRES
  // ==========================================================

  Future<GamificationProgress> loadProgress() async {
    if (_auth.currentUser == null) {
      return const GamificationProgress();
    }

    final snapshot = await _statsRef.get();

    return GamificationProgress.fromMap(snapshot.data());
  }

  // ==========================================================
  // PANTAU PROGRES REALTIME
  // ==========================================================

  Stream<GamificationProgress> watchProgress() {
    if (_auth.currentUser == null) {
      return Stream.value(const GamificationProgress());
    }

    return _statsRef.snapshots().map(
      (snapshot) => GamificationProgress.fromMap(snapshot.data()),
    );
  }

  // ==========================================================
  // TAMBAH XP KETIKA TUGAS SELESAI
  // ==========================================================

  Future<bool> awardTaskCompletion(String taskId) async {
    if (taskId.trim().isEmpty) {
      throw ArgumentError('ID tugas tidak boleh kosong.');
    }

    final safeTaskId = base64Url
        .encode(utf8.encode(taskId))
        .replaceAll('=', '');

    final statsRef = _statsRef;
    final awardRef = statsRef.collection('awards').doc(safeTaskId);

    return _firestore.runTransaction<bool>((transaction) async {
      final awardSnapshot = await transaction.get(awardRef);
      final statsSnapshot = await transaction.get(statsRef);

      // XP tidak diberikan dua kali untuk tugas yang sama.
      if (awardSnapshot.exists) {
        return false;
      }

      final data = statsSnapshot.data() ?? <String, dynamic>{};

      final currentXp = (data['xp'] as num?)?.toInt() ?? 0;
      final currentCompleted =
          (data['completedTasks'] as num?)?.toInt() ?? 0;

      final nextXp = currentXp + xpPerTask;
      final nextCompleted = currentCompleted + 1;

      final unlocked = Set<String>.from(
        List<String>.from(data['unlockedAchievementIds'] ?? []),
      );

      // Buka achievement sesuai jumlah tugas selesai.
      for (final achievement in daftarAchievement) {
        if (nextCompleted >= achievement.target) {
          unlocked.add(achievement.id);
        }
      }

      transaction.set(awardRef, {
        'taskId': taskId,
        'xp': xpPerTask,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.set(
        statsRef,
        {
          'xp': nextXp,
          'completedTasks': nextCompleted,
          'unlockedAchievementIds': unlocked.toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      return true;
    });
  }

  // ==========================================================
  // CEK ACHIEVEMENT
  // ==========================================================

  bool isAchievementUnlocked(
    GamificationProgress progress,
    String achievementId,
  ) {
    return progress.unlockedAchievementIds.contains(achievementId);
  }
}