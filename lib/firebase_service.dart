
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ============================================================
// MODEL PROFIL FIREBASE
// ============================================================

class FirebaseUserProfile {
  final String uid;
  final String email;
  final String username;
  final String? nama;

  const FirebaseUserProfile({
    required this.uid,
    required this.email,
    required this.username,
    this.nama,
  });
}

// ============================================================
// FIREBASE SERVICE
// ============================================================

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static final FirebaseFirestore _db =
      FirebaseFirestore.instance;

  static User? get currentUser => _auth.currentUser;

  // ==========================================================
  // REFERENSI FIRESTORE
  // ==========================================================

  static DocumentReference<Map<String, dynamic>> _userRef(
    String uid,
  ) {
    return _db.collection('users').doc(uid);
  }

  static CollectionReference<Map<String, dynamic>> taskRef(
    String uid,
  ) {
    return _userRef(uid).collection('tasks');
  }

  static CollectionReference<Map<String, dynamic>> trashRef(
    String uid,
  ) {
    return _userRef(uid).collection('trash');
  }

  // ==========================================================
  // REGISTRASI
  // ==========================================================

  static Future<FirebaseUserProfile> register({
    required String email,
    required String username,
    required String password,
    String? nama,
  }) async {
    final emailBersih = email.trim().toLowerCase();
    final usernameBersih = username.trim().toLowerCase();

    final credential =
        await _auth.createUserWithEmailAndPassword(
      email: emailBersih,
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Akun Firebase gagal dibuat.');
    }

    final profile = FirebaseUserProfile(
      uid: user.uid,
      email: emailBersih,
      username: usernameBersih,
      nama: nama,
    );

    await _userRef(user.uid).set({
      'uid': user.uid,
      'email': emailBersih,
      'username': usernameBersih,
      'nama': nama,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return profile;
  }

  // ==========================================================
  // LOGIN
  // ==========================================================

  static Future<FirebaseUserProfile> login({
    required String email,
    required String password,
  }) async {
    final credential =
        await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Login Firebase gagal.');
    }

    return getProfile(user);
  }

  // ==========================================================
  // LUPA PASSWORD
  // ==========================================================

  static Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    try {
      await _auth.sendPasswordResetEmail(
        email: email.trim().toLowerCase(),
      );
    } on FirebaseAuthException catch (e) {
      // Jangan ungkap apakah email terdaftar atau tidak.
      if (e.code == 'user-not-found') return;
      rethrow;
    }
  }

  static String resetPasswordErrorMessage(
    FirebaseAuthException error,
  ) {
    switch (error.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';

      case 'too-many-requests':
        return 'Terlalu banyak permintaan. Coba lagi nanti.';

      case 'network-request-failed':
        return 'Koneksi internet bermasalah.';

      case 'operation-not-allowed':
        return 'Fitur reset password belum diaktifkan.';

      default:
        return error.message ??
            'Gagal mengirim email reset password.';
    }
  }

  // ==========================================================
  // MEMUAT PROFIL
  // ==========================================================

  static Future<FirebaseUserProfile> getProfile(
    User user,
  ) async {
    final ref = _userRef(user.uid);
    final snapshot = await ref.get();

    final email = user.email ?? '';
    final data = snapshot.data() ?? {};

    final username =
        (data['username'] as String?)?.trim().isNotEmpty == true
            ? (data['username'] as String).trim()
            : email.split('@').first;

    final nama = data['nama'] as String?;

    if (!snapshot.exists) {
      await ref.set({
        'uid': user.uid,
        'email': email,
        'username': username,
        'nama': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    return FirebaseUserProfile(
      uid: user.uid,
      email: email,
      username: username,
      nama: nama,
    );
  }

  // ==========================================================
  // UBAH NAMA PROFIL
  // ==========================================================

  static Future<void> updateName({
    required String uid,
    required String nama,
  }) async {
    await _userRef(uid).set({
      'nama': nama.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _auth.currentUser?.updateDisplayName(
      nama.trim(),
    );
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  static Future<void> logout() async {
    await _auth.signOut();
  }

  // ==========================================================
  // MEMUAT TUGAS
  // ==========================================================

  static Future<List<Map<String, dynamic>>> loadTasks(
    String uid,
  ) async {
    final snapshot = await taskRef(uid).get();

    return snapshot.docs.map((doc) {
      return <String, dynamic>{
        ...doc.data(),
        'id': doc.id,
      };
    }).toList();
  }

  // ==========================================================
  // MEMANTAU TUGAS SECARA REALTIME
  // ==========================================================

  static Stream<List<Map<String, dynamic>>> watchTasks(
    String uid,
  ) {
    return taskRef(uid).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return <String, dynamic>{
          ...doc.data(),
          'id': doc.id,
        };
      }).toList();
    });
  }

  // ==========================================================
  // MENYIMPAN TUGAS
  // ==========================================================

  static Future<void> saveTask({
    required String uid,
    required String id,
    required Map<String, dynamic> data,
  }) async {
    final cleanData = Map<String, dynamic>.from(data);
    cleanData.remove('id');

    await taskRef(uid).doc(id).set(
      cleanData,
      SetOptions(merge: true),
    );
  }

  // ==========================================================
  // MENGHAPUS TUGAS
  // ==========================================================

  static Future<void> deleteTask({
    required String uid,
    required String id,
  }) async {
    await taskRef(uid).doc(id).delete();
  }

  // ==========================================================
  // MEMUAT SAMPAH
  // ==========================================================

  static Future<List<Map<String, dynamic>>> loadTrash(
    String uid,
  ) async {
    final snapshot = await trashRef(uid).get();

    return snapshot.docs.map((doc) {
      return <String, dynamic>{
        ...doc.data(),
        'id': doc.id,
      };
    }).toList();
  }

  // ==========================================================
  // MEMANTAU SAMPAH SECARA REALTIME
  // ==========================================================

  static Stream<List<Map<String, dynamic>>> watchTrash(
    String uid,
  ) {
    return trashRef(uid).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return <String, dynamic>{
          ...doc.data(),
          'id': doc.id,
        };
      }).toList();
    });
  }

  // ==========================================================
  // MENYIMPAN SAMPAH
  // ==========================================================

  static Future<void> saveTrash({
    required String uid,
    required String id,
    required Map<String, dynamic> data,
  }) async {
    final cleanData = Map<String, dynamic>.from(data);
    cleanData.remove('id');

    await trashRef(uid).doc(id).set(
      cleanData,
      SetOptions(merge: true),
    );
  }

  // ==========================================================
  // MENGHAPUS SAMPAH
  // ==========================================================

  static Future<void> deleteTrash({
    required String uid,
    required String id,
  }) async {
    await trashRef(uid).doc(id).delete();
  }

  // ==========================================================
  // MIGRASI DATA LOKAL LAMA
  // ==========================================================

  static Future<void> migrateLegacyData({
    required String uid,
    required List<Map<String, dynamic>> tasks,
    required List<Map<String, dynamic>> trash,
  }) async {
    final profileRef = _userRef(uid);

    final profileSnapshot = await profileRef.get();
    final profileData = profileSnapshot.data() ?? {};

    if (profileData['legacyDataMigrated'] == true) {
      return;
    }

    final remoteTasks = await taskRef(uid).limit(1).get();
    final remoteTrash = await trashRef(uid).limit(1).get();

    // Migrasi hanya jika database online pengguna masih kosong.
    if (remoteTasks.docs.isEmpty &&
        remoteTrash.docs.isEmpty) {
      await _writeLegacyCollection(
        taskRef(uid),
        tasks,
      );

      await _writeLegacyCollection(
        trashRef(uid),
        trash,
      );
    }

    await profileRef.set({
      'legacyDataMigrated': true,
      'legacyDataMigratedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ==========================================================
  // MENULIS DATA MIGRASI
  // ==========================================================

  static Future<void> _writeLegacyCollection(
    CollectionReference<Map<String, dynamic>> ref,
    List<Map<String, dynamic>> items,
  ) async {
    const int batchLimit = 450;

    for (var start = 0; start < items.length; start += batchLimit) {
      final end = (start + batchLimit < items.length)
          ? start + batchLimit
          : items.length;

      final batch = _db.batch();

      for (var i = start; i < end; i++) {
        final data = Map<String, dynamic>.from(items[i]);

        final oldId = data['id'] as String?;
        data.remove('id');

        final doc = oldId != null && oldId.isNotEmpty
            ? ref.doc(oldId)
            : ref.doc();

        batch.set(doc, data);
      }

      await batch.commit();
    }
  }

  // ==========================================================
  // PESAN ERROR AUTENTIKASI
  // ==========================================================

  static String authErrorMessage(
    FirebaseAuthException error,
  ) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'Email sudah digunakan.';

      case 'invalid-email':
        return 'Format email tidak valid.';

      case 'weak-password':
        return 'Password terlalu lemah.';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';

      case 'user-disabled':
        return 'Akun ini sedang dinonaktifkan.';

      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';

      case 'network-request-failed':
        return 'Koneksi internet bermasalah.';

      case 'operation-not-allowed':
        return 'Metode Email/Password belum diaktifkan.';

      default:
        return error.message ?? 'Terjadi kesalahan autentikasi.';
    }
  }
}
