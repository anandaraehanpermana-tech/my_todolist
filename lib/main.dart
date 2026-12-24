
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'firebase_service.dart';
import 'focus_mode_page.dart';
import 'gamification_service.dart';
import 'notification_center_page.dart';
import 'productivity_stats_service.dart';
import 'task_reminder_service.dart';
import 'subtask_checklist.dart';

// ============================================================
// TODO LIST PREMIUM - RED & BLACK + FIREBASE
// ============================================================

const Color kPrimary = Color(0xFFEF3340);
const Color kPrimaryDark = Color(0xFF8B111B);
const Color kPrimarySoft = Color(0xFF35151A);
const Color kBackground = Color(0xFF0D0D12);
const Color kSurface = Color(0xFF1A1A20);
const Color kText = Color(0xFFF5F5F7);
const Color kMuted = Color(0xFFA1A1AA);
const Color kBorder = Color(0xFF303039);
const Color kGreen = Color(0xFF30C48D);
const Color kOrange = Color(0xFFF6AD45);
const Color kRed = Color(0xFFFF5364);
const Color kPurple = Color(0xFFA78BFA);

const List<String> kBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

DateTime tanggalSaja(DateTime date) => DateUtils.dateOnly(date);

String formatTanggal(DateTime date) {
  return '${date.day} ${kBulan[date.month - 1]} ${date.year}';
}

DateTime? parseTanggal(String? value) {
  if (value == null || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

String tanggalIso(DateTime date) {
  final d = tanggalSaja(date);

  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

String sapaanWaktu() {
  final jam = DateTime.now().hour;

  if (jam < 11) return 'Selamat pagi';
  if (jam < 15) return 'Selamat siang';
  if (jam < 19) return 'Selamat sore';

  return 'Selamat malam';
}

Color warnaPrioritas(String prioritas) {
  switch (prioritas) {
    case 'Tinggi':
      return kRed;
    case 'Rendah':
      return kGreen;
    default:
      return kOrange;
  }
}

// ============================================================
// ID TUGAS
// ============================================================

int _penghitungIdTugas = 0;

String buatIdTugas() {
  _penghitungIdTugas++;
  return '${DateTime.now().microsecondsSinceEpoch}_$_penghitungIdTugas';
}

// ============================================================
// MODEL AKUN
// ============================================================

class Akun {
  final String username;
  final String? password;
  final String? email;
  final String? uid;

  String? nama;

  Akun({
    required this.username,
    this.password,
    this.email,
    this.uid,
    this.nama,
  });
}

final List<Akun> kDaftarAkun = [];

Future<void> muatAkun() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('akun') ?? [];

    kDaftarAkun.clear();

    for (final item in data) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;

        kDaftarAkun.add(
          Akun(
            username: map['username'] as String? ?? '',
            password: map['password'] as String?,
            email: map['email'] as String?,
            uid: map['uid'] as String?,
            nama: map['nama'] as String?,
          ),
        );
      } catch (e) {
        debugPrint('Data akun tidak valid: $e');
      }
    }
  } catch (e) {
    debugPrint('Gagal memuat akun: $e');
    kDaftarAkun.clear();
  }
}

Future<void> simpanAkun() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    final data = kDaftarAkun.map((akun) {
      return jsonEncode({
        'username': akun.username,
        'email': akun.email,
        'uid': akun.uid,
        'nama': akun.nama,
        'password': akun.password,
      });
    }).toList();

    await prefs.setStringList('akun', data);
  } catch (e) {
    debugPrint('Gagal menyimpan akun: $e');
  }
}

Future<void> simpanProfilLokal(Akun akun) async {
  final index = kDaftarAkun.indexWhere(
    (item) =>
        (akun.uid != null && item.uid == akun.uid) ||
        (item.username == akun.username && item.uid == null),
  );

  if (index >= 0) {
    kDaftarAkun[index] = akun;
  } else {
    kDaftarAkun.add(akun);
  }

  await simpanAkun();
}

// ============================================================
// MODEL TUGAS
// ============================================================

class Tugas {
  String id;
  String judul;
  int waktu;
  String daftar;
  bool selesai;
  String? tanggal;
  int subtugas;
  String prioritas;
  String catatan;
  DateTime? waktuDihapus;

  Tugas({
    String? id,
    required this.judul,
    required this.waktu,
    required this.daftar,
    this.selesai = false,
    this.tanggal,
    this.subtugas = 0,
    this.prioritas = 'Sedang',
    this.catatan = '',
    this.waktuDihapus,
  }) : id = (id == null || id.isEmpty) ? buatIdTugas() : id;

  factory Tugas.dariMap(Map<String, dynamic> map) {
    return Tugas(
      id: map['id'] as String?,
      judul: map['judul'] as String? ?? '',
      waktu: (map['waktu'] as num?)?.toInt() ?? 0,
      daftar: map['daftar'] as String? ?? 'Tugas',
      selesai: map['selesai'] as bool? ?? false,
      tanggal: map['tanggal'] as String?,
      subtugas: (map['subtugas'] as num?)?.toInt() ?? 0,
      prioritas: map['prioritas'] as String? ?? 'Sedang',
      catatan: map['catatan'] as String? ?? '',
      waktuDihapus: DateTime.tryParse(
        map['waktuDihapus'] as String? ?? '',
      ),
    );
  }

  Map<String, dynamic> keMap() {
    return {
      'id': id,
      'judul': judul,
      'waktu': waktu,
      'daftar': daftar,
      'selesai': selesai,
      'tanggal': tanggal,
      'subtugas': subtugas,
      'prioritas': prioritas,
      'catatan': catatan,
      'waktuDihapus': waktuDihapus?.toIso8601String(),
    };
  }
}

// ============================================================
// TRANSISI
// ============================================================

Route<void> rutaGeser(Widget halaman) {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, animation, secondaryAnimation) => halaman,
    transitionsBuilder: (_, animation, secondaryAnimation, child) {
      final tween = Tween<Offset>(
        begin: const Offset(0.08, 0),
        end: Offset.zero,
      ).chain(
        CurveTween(curve: Curves.easeOutCubic),
      );

      return FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: animation.drive(tween),
          child: child,
        ),
      );
    },
  );
}

// ============================================================
// INPUT DAN TOMBOL
// ============================================================

InputDecoration dekorInput(
  String label,
  IconData ikon, {
  Widget? akhir,
  String? hint,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(ikon, color: kMuted, size: 20),
    suffixIcon: akhir,
    filled: true,
    fillColor: const Color(0xFF222229),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 16,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: kBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: kBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(
        color: kPrimary,
        width: 1.5,
      ),
    ),
  );
}

Widget tombolUtama(String label, VoidCallback aksi) {
  return SizedBox(
    width: double.infinity,
    height: 54,
    child: FilledButton(
      onPressed: aksi,
      style: FilledButton.styleFrom(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),
  );
}

Widget pesanGalat(String? galat) {
  if (galat == null) {
    return const SizedBox(height: 10);
  }

  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 12, bottom: 4),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF351A20),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      galat,
      style: const TextStyle(
        color: kRed,
        fontSize: 13,
      ),
    ),
  );
}

const String kAppLogoHeroTag = 'todolist-app-logo';

Widget _logoArtwork({double size = 68}) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.28),
      boxShadow: [
        BoxShadow(
          color: kRed.withValues(alpha: 0.28),
          blurRadius: size * 0.30,
          spreadRadius: 2,
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Image.asset(
        'assets/icon/todolist_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: kSurface,
            alignment: Alignment.center,
            child: Icon(
              Icons.checklist_rounded,
              color: kRed,
              size: size * 0.58,
            ),
          );
        },
      ),
    ),
  );
}

Widget ikonAplikasi({double size = 68}) {
  return Hero(
    tag: kAppLogoHeroTag,
    child: _logoArtwork(size: size),
  );
}

// ============================================================
// ANIMATED SPLASH SCREEN
// ============================================================

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _iconScale;
  late final Animation<double> _iconOpacity;
  late final Animation<double> _titleOpacity;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _titleSlide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    );

    _iconScale = Tween<double>(
      begin: 0.58,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.0,
          0.58,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _iconOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.0,
        0.20,
        curve: Curves.easeOut,
      ),
    );

    _titleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.30,
        0.75,
        curve: Curves.easeOut,
      ),
    );

    _taglineOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.52,
        0.95,
        curve: Curves.easeOut,
      ),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.28,
          0.76,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _controller.forward();

    unawaited(_lanjutKeAplikasi());
  }

  Future<void> _lanjutKeAplikasi() async {
    await Future<void>.delayed(
      const Duration(milliseconds: 2700),
    );

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 900),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return const AuthGate();
        },
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.018),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      body: Stack(
        children: [
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: kRed.withValues(alpha: 0.11),
                    blurRadius: 120,
                    spreadRadius: 18,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -130,
            right: -100,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: kRed.withValues(alpha: 0.08),
                    blurRadius: 110,
                    spreadRadius: 15,
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Hero(
                    tag: kAppLogoHeroTag,
                    child: FadeTransition(
                      opacity: _iconOpacity,
                      child: ScaleTransition(
                        scale: _iconScale,
                        child: _logoArtwork(size: 124),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: _titleOpacity,
                    child: SlideTransition(
                      position: _titleSlide,
                      child: Column(
                        children: [
                          const Text(
                            'ToDoList',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.2,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'RUANG PRODUKTIF',
                            style: TextStyle(
                              color: Color(0xFFFF5364),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FadeTransition(
                    opacity: _taglineOpacity,
                    child: Column(
                      children: [
                        Container(
                          width: 42,
                          height: 3,
                          decoration: BoxDecoration(
                            color: kRed,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: kRed.withValues(alpha: 0.45),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'ATUR  •  KELOLA  •  SELESAIKAN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFA1A1AA),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 38,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _taglineOpacity,
              child: const Text(
                'PRODUCTIVITY STARTS HERE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF55555F),
                  fontSize: 9,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MAIN APP
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await muatAkun();

  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ToDoList',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimary,
          primary: kPrimary,
          surface: kSurface,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: kBackground,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: kBackground,
          foregroundColor: kText,
          elevation: 0,
          centerTitle: false,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: kSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return kPrimary;
            }

            return Colors.transparent;
          }),
          side: const BorderSide(
            color: Color(0xFF62626D),
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
      home: const SplashPage(),
    );
  }
}

// ============================================================
// AUTH GATE
// ============================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: kBackground,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ikonAplikasi(size: 88),
                  const SizedBox(height: 22),
                  const SizedBox(
                    width: 27,
                    height: 27,
                    child: CircularProgressIndicator(
                      color: kRed,
                      strokeWidth: 2.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: kBackground,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      color: kRed,
                      size: 42,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Tidak dapat memeriksa sesi login.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: kText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        FirebaseAuth.instance.currentUser?.reload();
                      },
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginPage();
        }

        return AuthProfileGate(
          key: ValueKey(user.uid),
          user: user,
        );
      },
    );
  }
}

// ============================================================
// AUTH PROFILE GATE
// ============================================================

class AuthProfileGate extends StatefulWidget {
  final User user;

  const AuthProfileGate({
    super.key,
    required this.user,
  });

  @override
  State<AuthProfileGate> createState() => _AuthProfileGateState();
}

class _AuthProfileGateState extends State<AuthProfileGate> {
  late Future<FirebaseUserProfile> _futureProfil;

  @override
  void initState() {
    super.initState();
    _futureProfil = FirebaseService.getProfile(widget.user);
  }

  void _cobaLagi() {
    setState(() {
      _futureProfil = FirebaseService.getProfile(widget.user);
    });
  }

  Future<void> _keluarDariError() async {
    try {
      await FirebaseService.logout();
    } catch (e) {
      debugPrint('Gagal logout: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FirebaseUserProfile>(
      future: _futureProfil,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: kBackground,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ikonAplikasi(size: 88),
                  const SizedBox(height: 22),
                  const SizedBox(
                    width: 27,
                    height: 27,
                    child: CircularProgressIndicator(
                      color: kRed,
                      strokeWidth: 2.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            backgroundColor: kBackground,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        color: kRed,
                        size: 44,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Profil gagal dimuat.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: kText,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Periksa koneksi internet dan coba lagi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: kMuted,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _cobaLagi,
                          child: const Text('Coba lagi'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _keluarDariError,
                        child: const Text('Keluar dari akun'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final profile = snapshot.data!;

        final akun = Akun(
          username: profile.username,
          email: profile.email,
          uid: profile.uid,
          nama: profile.nama,
        );

        if (profile.nama == null || profile.nama!.trim().isEmpty) {
          return NamaPage(akun: akun);
        }

        return DashboardPage(akun: akun);
      },
    );
  }
}

// ============================================================
// BINGKAI AUTH
// ============================================================

class BingkaiAuth extends StatelessWidget {
  final String judul;
  final String subjudul;
  final List<Widget> isi;

  const BingkaiAuth({
    super.key,
    required this.judul,
    required this.subjudul,
    required this.isi,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1015),
              Color(0xFF0D0D12),
              Color(0xFF1B1015),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(26, 30, 26, 24),
                  decoration: BoxDecoration(
                    color: kSurface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: kBorder),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x44100008),
                        blurRadius: 35,
                        offset: Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ikonAplikasi(size: 68),
                      const SizedBox(height: 22),
                      Text(
                        judul,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          color: kText,
                          letterSpacing: -0.7,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        subjudul,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: kMuted,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 28),
                      ...isi,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LOGIN FIREBASE
// ============================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _pass = TextEditingController();

  bool _sembunyi = true;
  bool _sedangMasuk = false;
  String? _galat;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _lupaPassword() async {
    final emailController = TextEditingController(text: _email.text.trim());

    try {
      final email = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reset password'),
          content: TextField(
            controller: emailController,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            decoration: dekorInput('Email akun', Icons.email_outlined),
            onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(
                dialogContext,
                emailController.text.trim(),
              ),
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('Kirim link'),
            ),
          ],
        ),
      );

      if (!mounted || email == null) return;

      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Masukkan alamat email yang valid.')),
        );
        return;
      }

      await FirebaseService.sendPasswordResetEmail(email: email);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Jika email terdaftar, link reset telah dikirim ke $email.',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(FirebaseService.resetPasswordErrorMessage(e))),
      );
    } catch (e) {
      debugPrint('Gagal mengirim reset password: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengirim email reset password.')),
      );
    } finally {
      emailController.dispose();
    }
  }

  Future<void> _masuk() async {
    if (_sedangMasuk) return;

    final email = _email.text.trim();
    final password = _pass.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _galat = 'Email dan password wajib diisi.';
      });
      return;
    }

    setState(() {
      _galat = null;
      _sedangMasuk = true;
    });

    try {
      await FirebaseService.login(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _galat = FirebaseService.authErrorMessage(e);
      });
    } catch (e) {
      debugPrint('Login gagal: $e');

      if (!mounted) return;

      setState(() {
        _galat = 'Gagal masuk. Periksa koneksi internetmu.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _sedangMasuk = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BingkaiAuth(
      judul: 'Selamat datang',
      subjudul: 'Atur aktivitasmu, selesaikan satu per satu.',
      isi: [
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          decoration: dekorInput(
            'Email',
            Icons.email_outlined,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _pass,
          obscureText: _sembunyi,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _masuk(),
          decoration: dekorInput(
            'Password',
            Icons.lock_outline,
            akhir: IconButton(
              onPressed: () {
                setState(() {
                  _sembunyi = !_sembunyi;
                });
              },
              icon: Icon(
                _sembunyi
                    ? Icons.visibility_off
                    : Icons.visibility,
                color: kMuted,
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _sedangMasuk ? null : _lupaPassword,
            icon: const Icon(Icons.lock_reset_rounded, size: 16),
            label: const Text('Lupa password?'),
            style: TextButton.styleFrom(
              foregroundColor: kPrimary,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
        pesanGalat(_galat),
        tombolUtama(
          _sedangMasuk ? 'Memeriksa akun...' : 'Masuk',
          _sedangMasuk ? () {} : _masuk,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _sedangMasuk
              ? null
              : () {
                  Navigator.of(context).push(
                    rutaGeser(const RegisterPage()),
                  );
                },
          child: const Text(
            'Belum punya akun? Daftar sekarang',
            style: TextStyle(
              color: kPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// REGISTRASI FIREBASE
// ============================================================

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _user = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _pass = TextEditingController();
  final TextEditingController _ulang = TextEditingController();

  bool _sembunyi = true;
  bool _sedangDaftar = false;
  String? _galat;

  @override
  void dispose() {
    _user.dispose();
    _email.dispose();
    _pass.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (_sedangDaftar) return;

    final username = _user.text.trim().toLowerCase();
    final email = _email.text.trim().toLowerCase();
    final password = _pass.text;

    String? galat;

    if (username.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        _ulang.text.isEmpty) {
      galat = 'Semua kolom wajib diisi.';
    } else if (username.length < 4) {
      galat = 'Username minimal 4 karakter.';
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      galat = 'Format email tidak valid.';
    } else if (password.length < 6) {
      galat = 'Password minimal 6 karakter.';
    } else if (password != _ulang.text) {
      galat = 'Konfirmasi password tidak sama.';
    } else if (kDaftarAkun.any(
      (a) => a.username == username && a.uid != null,
    )) {
      galat = 'Username sudah digunakan pada perangkat ini.';
    }

    if (galat != null) {
      setState(() => _galat = galat);
      return;
    }

    setState(() {
      _galat = null;
      _sedangDaftar = true;
    });

    try {
      final profile = await FirebaseService.register(
        email: email,
        username: username,
        password: password,
      );

      kDaftarAkun.removeWhere(
        (akun) =>
            akun.username == username &&
            (akun.uid == null || akun.uid == profile.uid),
      );

      final akunBaru = Akun(
        username: profile.username,
        email: profile.email,
        uid: profile.uid,
        nama: profile.nama,
      );

      kDaftarAkun.add(akunBaru);

      await simpanAkun();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registrasi berhasil. Lengkapi profilmu.'),
        ),
      );

      Navigator.of(context).pop();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _galat = FirebaseService.authErrorMessage(e);
      });
    } catch (e) {
      debugPrint('Registrasi gagal: $e');

      if (!mounted) return;

      setState(() {
        _galat = 'Registrasi gagal. Periksa koneksi internetmu.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _sedangDaftar = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BingkaiAuth(
      judul: 'Buat akun baru',
      subjudul: 'Mulai bangun kebiasaan produktif dari sekarang.',
      isi: [
        TextField(
          controller: _user,
          textInputAction: TextInputAction.next,
          decoration: dekorInput(
            'Username',
            Icons.person_outline,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: dekorInput(
            'Email',
            Icons.email_outlined,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _pass,
          obscureText: _sembunyi,
          textInputAction: TextInputAction.next,
          decoration: dekorInput(
            'Password (minimal 6 karakter)',
            Icons.lock_outline,
            akhir: IconButton(
              onPressed: () {
                setState(() => _sembunyi = !_sembunyi);
              },
              icon: Icon(
                _sembunyi
                    ? Icons.visibility_off
                    : Icons.visibility,
                color: kMuted,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _ulang,
          obscureText: _sembunyi,
          onSubmitted: (_) => _daftar(),
          decoration: dekorInput(
            'Ulangi password',
            Icons.lock_reset,
          ),
        ),
        pesanGalat(_galat),
        tombolUtama(
          _sedangDaftar ? 'Membuat akun...' : 'Buat akun',
          _sedangDaftar ? () {} : _daftar,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _sedangDaftar
              ? null
              : () => Navigator.of(context).pop(),
          child: const Text(
            'Sudah punya akun? Masuk',
            style: TextStyle(
              color: kPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// INPUT NAMA
// ============================================================

class NamaPage extends StatefulWidget {
  final Akun akun;

  const NamaPage({
    super.key,
    required this.akun,
  });

  @override
  State<NamaPage> createState() => _NamaPageState();
}

class _NamaPageState extends State<NamaPage> {
  final TextEditingController _nama = TextEditingController();

  String? _galat;
  bool _sedangMenyimpan = false;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _lanjut() async {
    if (_sedangMenyimpan) return;

    final nama = _nama.text.trim();

    if (nama.isEmpty) {
      setState(() {
        _galat = 'Nama tidak boleh kosong.';
      });
      return;
    }

    setState(() {
      _galat = null;
      _sedangMenyimpan = true;
    });

    try {
      if (widget.akun.uid != null) {
        await FirebaseService.updateName(
          uid: widget.akun.uid!,
          nama: nama,
        );
      }

      widget.akun.nama = nama;
      await simpanProfilLokal(widget.akun);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        rutaGeser(
          DashboardPage(akun: widget.akun),
        ),
      );
    } catch (e) {
      debugPrint('Gagal menyimpan nama: $e');

      if (!mounted) return;

      setState(() {
        _galat = 'Nama gagal disimpan. Periksa koneksi internetmu.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenyimpan = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BingkaiAuth(
      judul: 'Kenalan dulu, yuk!',
      subjudul: 'Nama ini akan digunakan untuk menyapamu di dashboard.',
      isi: [
        TextField(
          controller: _nama,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (_) => _lanjut(),
          decoration: dekorInput(
            'Nama kamu',
            Icons.badge_outlined,
          ),
        ),
        pesanGalat(_galat),
        tombolUtama(
          _sedangMenyimpan
              ? 'Menyimpan...'
              : 'Mulai menggunakan ToDoList',
          _sedangMenyimpan ? () {} : _lanjut,
        ),
      ],
    );
  }
}

// ============================================================
// EFEK HOVER PADA WEB
// ============================================================

class _HoverLift extends StatefulWidget {
  const _HoverLift({required this.child});

  final Widget child;

  @override
  State<_HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<_HoverLift> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover ? 1.025 : 1,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ============================================================
// DASHBOARD
// ============================================================

class DashboardPage extends StatefulWidget {
  final Akun akun;

  const DashboardPage({
    super.key,
    required this.akun,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final TextEditingController _pencarian = TextEditingController();

  final List<Tugas> _tugas = [];
  final List<Tugas> _sampah = [];

  StreamSubscription<List<Map<String, dynamic>>>? _langgananTugas;
  StreamSubscription<List<Map<String, dynamic>>>? _langgananSampah;

  final GamificationService _gamificationService =
      GamificationService();

  final ProductivityStatsService _statsService =
      ProductivityStatsService();

  final NotificationCenterService _notificationService =
      NotificationCenterService();

  late Stream<GamificationProgress> _streamGamifikasi;
  late Future<ProductivityStats> _futureStatistik;

  final List<String> _kategoriDasar = [
    'Tugas',
    'Kuliah',
    'Pribadi',
    'Pekerjaan',
  ];

  static const List<List<String>> _tipsProduktivitas = [
    ['Aturan 2 menit', 'Jika tugas bisa selesai dalam 2 menit, kerjakan sekarang.'],
    ['Satu tugas, satu fokus', 'Selesaikan satu hal sebelum berpindah ke tugas berikutnya.'],
    ['Pecah pekerjaan besar', 'Ubah tugas berat menjadi langkah kecil yang mudah dimulai.'],
    ['Mulai dari prioritas tinggi', 'Kerjakan hal terpenting saat fokusmu sedang penuh.'],
    ['Rencanakan hari esok', 'Pilih tiga target utama agar besok lebih terarah.'],
  ];

  bool _sedangMuat = true;
  bool _navigasiMaju = true;

  int _halaman = 0;
  int _indeksTip = 0;

  String? _kategoriAktif;

  String _cari = '';
  String _filterStatus = 'Semua';
  String _filterPrioritas = 'Semua';
  String _urutanTugas = 'Tanggal terdekat';

  DateTime _tanggalKalender = tanggalSaja(DateTime.now());

  String get _kunciTugas => 'tugas_${widget.akun.username}';
  String get _kunciSampah => 'sampah_${widget.akun.username}';

  String get _nama {
    final nama = (widget.akun.nama ?? widget.akun.username).trim();

    if (nama.isEmpty) return 'Pengguna';

    return nama[0].toUpperCase() + nama.substring(1);
  }

  List<String> get _semuaKategori {
    final hasil = <String>{..._kategoriDasar};

    for (final tugas in _tugas) {
      if (tugas.daftar.trim().isNotEmpty) {
        hasil.add(tugas.daftar);
      }
    }

    return hasil.toList();
  }

  @override
  void initState() {
    super.initState();

    _streamGamifikasi = _gamificationService.watchProgress();
    _futureStatistik = _statsService.loadStats(days: 7);

    _muatTugas();
  }

  @override
  void dispose() {
    _pencarian.dispose();
    unawaited(_langgananTugas?.cancel());
    unawaited(_langgananSampah?.cancel());
    super.dispose();
  }

  // ==========================================================
  // PENYIMPANAN LOKAL
  // ==========================================================

  Future<void> _simpanTugasLokal(List<Tugas> daftar) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final data = daftar.map((tugas) {
        return jsonEncode(tugas.keMap());
      }).toList();

      await prefs.setStringList(_kunciTugas, data);
    } catch (e) {
      debugPrint('Gagal menyimpan tugas lokal: $e');
    }
  }

  Future<void> _simpanSampahLokal(List<Tugas> daftar) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final data = daftar.map((tugas) {
        return jsonEncode(tugas.keMap());
      }).toList();

      await prefs.setStringList(_kunciSampah, data);
    } catch (e) {
      debugPrint('Gagal menyimpan sampah lokal: $e');
    }
  }

  // ==========================================================
  // MEMUAT TUGAS DAN MIGRASI KE FIRESTORE
  // ==========================================================

  Future<void> _muatTugas() async {
    final hasil = <Tugas>[];
    final hasilSampah = <Tugas>[];

    try {
      final prefs = await SharedPreferences.getInstance();

      final data = prefs.getStringList(_kunciTugas) ?? [];
      final dataSampah = prefs.getStringList(_kunciSampah) ?? [];

      for (final item in data) {
        try {
          final map = jsonDecode(item) as Map<String, dynamic>;
          hasil.add(Tugas.dariMap(map));
        } catch (e) {
          debugPrint('Data tugas tidak valid: $e');
        }
      }

      for (final item in dataSampah) {
        try {
          final map = jsonDecode(item) as Map<String, dynamic>;
          final tugas = Tugas.dariMap(map);
          tugas.waktuDihapus ??= DateTime.now();
          hasilSampah.add(tugas);
        } catch (e) {
          debugPrint('Data sampah tidak valid: $e');
        }
      }

      await _simpanTugasLokal(hasil);
      await _simpanSampahLokal(hasilSampah);

      final uid = widget.akun.uid;

      if (uid != null && uid.isNotEmpty) {
        try {
          await FirebaseService.migrateLegacyData(
            uid: uid,
            tasks: hasil.map((tugas) => tugas.keMap()).toList(),
            trash: hasilSampah.map((tugas) => tugas.keMap()).toList(),
          );

          final dataCloud = await FirebaseService.loadTasks(uid);
          final sampahCloud = await FirebaseService.loadTrash(uid);

          hasil
            ..clear()
            ..addAll(
              dataCloud.map((map) => Tugas.dariMap(map)),
            );

          hasilSampah
            ..clear()
            ..addAll(
              sampahCloud.map((map) => Tugas.dariMap(map)),
            );

          await _simpanTugasLokal(hasil);
          await _simpanSampahLokal(hasilSampah);
        } catch (e) {
          debugPrint('Sinkronisasi awal Firebase gagal: $e');
        }
      }

      if (!mounted) return;

      setState(() {
        _tugas
          ..clear()
          ..addAll(hasil);

        _sampah
          ..clear()
          ..addAll(hasilSampah);

        _sedangMuat = false;
      });

      unawaited(_sinkronkanPengingatAwal(hasil));

      if (uid != null && uid.isNotEmpty) {
        _pasangSinkronisasiRealtime(uid);
      }
    } catch (e) {
      debugPrint('Gagal memuat tugas: $e');

      if (!mounted) return;

      setState(() {
        _sedangMuat = false;
      });
    }
  }

  // ==========================================================
  // REALTIME FIRESTORE
  // ==========================================================

  void _pasangSinkronisasiRealtime(String uid) {
    _langgananTugas?.cancel();
    _langgananSampah?.cancel();

    _langgananTugas = FirebaseService.watchTasks(uid).listen(
      (data) async {
        final daftarBaru = data
            .map((map) => Tugas.dariMap(map))
            .toList();

        if (!mounted) return;

        setState(() {
          _tugas
            ..clear()
            ..addAll(daftarBaru);
        });

        await _simpanTugasLokal(daftarBaru);
      },
      onError: (Object error) {
        debugPrint('Realtime tugas gagal: $error');
      },
    );

    _langgananSampah = FirebaseService.watchTrash(uid).listen(
      (data) async {
        final daftarBaru = data
            .map((map) => Tugas.dariMap(map))
            .toList();

        if (!mounted) return;

        setState(() {
          _sampah
            ..clear()
            ..addAll(daftarBaru);
        });

        await _simpanSampahLokal(daftarBaru);
      },
      onError: (Object error) {
        debugPrint('Realtime sampah gagal: $error');
      },
    );
  }

  // ==========================================================
  // MENYIMPAN TUGAS KE LOKAL DAN FIRESTORE
  // ==========================================================

  Future<void> _simpanTugas() async {
    if (_sedangMuat) return;

    final daftarLokal = List<Tugas>.from(_tugas);

    await _simpanTugasLokal(daftarLokal);

    final uid = widget.akun.uid;
    if (uid == null || uid.isEmpty) return;

    try {
      final dataCloud = await FirebaseService.loadTasks(uid);

      final idLokal = daftarLokal.map((tugas) => tugas.id).toSet();

      for (final data in dataCloud) {
        final idCloud = data['id'] as String?;

        if (idCloud != null && !idLokal.contains(idCloud)) {
          await FirebaseService.deleteTask(
            uid: uid,
            id: idCloud,
          );
        }
      }

      for (final tugas in daftarLokal) {
        await FirebaseService.saveTask(
          uid: uid,
          id: tugas.id,
          data: tugas.keMap(),
        );
      }
    } catch (e) {
      debugPrint('Gagal menyinkronkan tugas ke Firebase: $e');
    }
  }

  // ==========================================================
  // MENYIMPAN SAMPAH KE LOKAL DAN FIRESTORE
  // ==========================================================

  Future<void> _simpanSampah() async {
    if (_sedangMuat) return;

    final daftarLokal = List<Tugas>.from(_sampah);

    await _simpanSampahLokal(daftarLokal);

    final uid = widget.akun.uid;
    if (uid == null || uid.isEmpty) return;

    try {
      final dataCloud = await FirebaseService.loadTrash(uid);

      final idLokal = daftarLokal.map((tugas) => tugas.id).toSet();

      for (final data in dataCloud) {
        final idCloud = data['id'] as String?;

        if (idCloud != null && !idLokal.contains(idCloud)) {
          await FirebaseService.deleteTrash(
            uid: uid,
            id: idCloud,
          );
        }
      }

      for (final tugas in daftarLokal) {
        await FirebaseService.saveTrash(
          uid: uid,
          id: tugas.id,
          data: tugas.keMap(),
        );
      }
    } catch (e) {
      debugPrint('Gagal menyinkronkan sampah ke Firebase: $e');
    }
  }

  DateTime _tanggalTugas(Tugas tugas) {
    return tanggalSaja(
      parseTanggal(tugas.tanggal) ??
          DateTime.now().add(
            Duration(days: tugas.waktu),
          ),
    );
  }

  int _waktuDariTanggal(DateTime tanggal) {
    final hariIni = tanggalSaja(DateTime.now());

    final selisih = tanggalSaja(tanggal)
        .difference(hariIni)
        .inDays;

    if (selisih <= 0) return 0;
    if (selisih == 1) return 1;

    return 2;
  }

  // ==========================================================
  // GAMIFICATION DAN STATISTIK
  // ==========================================================

  void _refreshStatistik() {
    if (!mounted) return;

    setState(() {
      _futureStatistik = _statsService.loadStats(days: 7);
    });
  }

  Future<void> _catatPenyelesaian(Tugas tugas) async {
    var xpBaru = false;
    var statistikBaru = false;

    try {
      xpBaru = await _gamificationService.awardTaskCompletion(
        tugas.id,
      );
    } catch (e) {
      debugPrint('Gagal memberikan XP: $e');
    }

    try {
      statistikBaru = await _statsService.recordTaskCompletion(
        tugas.id,
      );
    } catch (e) {
      debugPrint('Gagal mencatat statistik: $e');
    }

    if (xpBaru || statistikBaru) {
      try {
        await _notificationService.addNotification(
          title: 'Tugas selesai!',
          message: '${tugas.judul} berhasil diselesaikan. '
              'Kamu mendapatkan 10 XP.',
          type: 'task_completed',
        );
      } catch (e) {
        debugPrint('Gagal membuat notifikasi: $e');
      }
    }

    _refreshStatistik();
  }

  // ==========================================================
  // PENGINGAT OTOMATIS
  // ==========================================================

  bool get _pengingatDidukung {
    return !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
  }

  Future<void> _sinkronkanPengingatAwal(
    List<Tugas> daftar,
  ) async {
    if (!_pengingatDidukung) return;

    for (final tugas in daftar) {
      if (!tugas.selesai) {
        await _aturPengingatTugas(tugas);
      }
    }
  }

  Future<bool> _aturPengingatTugas(
    Tugas tugas, {
    bool buatNotifikasi = false,
  }) async {
    if (!_pengingatDidukung) return false;

    try {
      await TaskReminderService.instance.cancelReminder(tugas.id);

      if (tugas.selesai) return false;

      final tanggal = _tanggalTugas(tugas);

      final waktuPengingat = DateTime(
        tanggal.year,
        tanggal.month,
        tanggal.day,
        9,
        0,
      );

      if (!waktuPengingat.isAfter(DateTime.now())) {
        return false;
      }

      final berhasil =
          await TaskReminderService.instance.scheduleReminder(
        taskId: tugas.id,
        taskTitle: tugas.judul,
        reminderAt: waktuPengingat,
        message: 'Jangan lupa mengerjakan: ${tugas.judul}',
      );

      if (berhasil && buatNotifikasi) {
        await _notificationService.addNotification(
          title: 'Pengingat tugas dibuat',
          message: 'Pengingat untuk "${tugas.judul}" '
              'dijadwalkan pukul 09.00.',
          type: 'task_reminder',
        );
      }

      return berhasil;
    } catch (e) {
      debugPrint('Gagal mengatur pengingat: $e');
      return false;
    }
  }

  Future<void> _batalkanPengingat(Tugas tugas) async {
    if (!_pengingatDidukung) return;

    try {
      await TaskReminderService.instance.cancelReminder(tugas.id);
    } catch (e) {
      debugPrint('Gagal membatalkan pengingat: $e');
    }
  }

  // ==========================================================
  // NAVIGASI
  // ==========================================================

  void _gantiHalaman(int halaman) {
    if (_halaman == halaman && _kategoriAktif == null) return;

    setState(() {
      _navigasiMaju = halaman >= _halaman;
      _halaman = halaman;
      _kategoriAktif = null;
      _filterStatus = 'Semua';
      _filterPrioritas = 'Semua';
    });
  }

  void _pilihKategori(String kategori) {
    setState(() {
      _navigasiMaju = true;
      _kategoriAktif = kategori;
      _halaman = 1;
    });
  }

  void _bukaFocusMode() {
    Navigator.of(context).push(rutaGeser(const FocusModePage()));
  }

  void _bukaNotificationCenter() {
    Navigator.of(context).push(rutaGeser(const NotificationCenterPage()));
  }

  Future<void> _salinRingkasanHariIni() async {
    final daftar = _tugasHariIni();
    final belumSelesai = daftar.where((tugas) => !tugas.selesai);
    final selesai = daftar.where((tugas) => tugas.selesai);
    final isi = StringBuffer()
      ..writeln('Ringkasan tugas ${formatTanggal(DateTime.now())}')
      ..writeln('Selesai: ${selesai.length}/${daftar.length}');

    if (belumSelesai.isNotEmpty) {
      isi.writeln('Belum selesai:');
      for (final tugas in belumSelesai) {
        isi.writeln('- ${tugas.judul} (${tugas.prioritas})');
      }
    }

    try {
      await Clipboard.setData(ClipboardData(text: isi.toString().trim()));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ringkasan hari ini disalin.')),
      );
    } catch (e) {
      debugPrint('Gagal menyalin ringkasan: $e');
    }
  }

  String get _judulHalamanAktif {
    if (_kategoriAktif != null) return _kategoriAktif!;
    switch (_halaman) {
      case 1:
        return 'Semua tugas';
      case 2:
        return 'Kalender';
      case 3:
        return 'Catatan';
      case 4:
        return 'Sampah';
      default:
        return 'Ringkasan';
    }
  }

  Future<void> _keluar() async {
    await _simpanTugas();
    await _simpanSampah();

    try {
      await FirebaseService.logout();
    } catch (e) {
      debugPrint('Gagal keluar dari akun: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal keluar. Coba lagi.'),
        ),
      );
    }
  }

  Future<void> _ubahNama() async {
    final controller = TextEditingController(
      text: widget.akun.nama ?? '',
    );

    try {
      final nama = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ubah nama profil'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: dekorInput(
              'Nama',
              Icons.person_outline,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                ctx,
                controller.text.trim(),
              ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      );

      if (nama == null || nama.isEmpty) return;

      if (widget.akun.uid != null) {
        await FirebaseService.updateName(
          uid: widget.akun.uid!,
          nama: nama,
        );
      }

      widget.akun.nama = nama;
      await simpanProfilLokal(widget.akun);

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama profil berhasil diperbarui.'),
        ),
      );
    } catch (e) {
      debugPrint('Gagal mengubah nama: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama gagal diperbarui. Periksa koneksi internet.'),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  // ==========================================================
  // TOMBOL NOTIFIKASI DENGAN JUMLAH BELUM DIBACA
  // ==========================================================

  Widget _tombolNotifikasi({Color warna = kPrimary}) {
    return StreamBuilder<List<AppNotification>>(
      stream: _notificationService.watchNotifications(),
      builder: (context, snapshot) {
        final notifications = snapshot.data ?? [];

        final unread = notifications
            .where((item) => !item.isRead)
            .length;

        return IconButton(
          tooltip: 'Notifikasi',
          onPressed: _bukaNotificationCenter,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                color: warna,
              ),
              if (unread > 0)
                Positioned(
                  right: -7,
                  top: -7,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    decoration: const BoxDecoration(
                      color: kRed,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================
  // STATISTIK DASAR
  // ==========================================================

  int get _jumlahSelesai =>
      _tugas.where((t) => t.selesai).length;

  int get _jumlahAktif =>
      _tugas.where((t) => !t.selesai).length;

  int get _jumlahHariIni {
    final today = tanggalSaja(DateTime.now());

    return _tugas
        .where(
          (t) => !t.selesai && _tanggalTugas(t) == today,
        )
        .length;
  }

  double get _progress {
    if (_tugas.isEmpty) return 0;

    return _jumlahSelesai / _tugas.length;
  }

  // ==========================================================
  // FILTER TUGAS
  // ==========================================================

  List<Tugas> _tugasTerfilter({
    bool khususCatatan = false,
    DateTime? tanggal,
  }) {
    final hasil = _tugas.where((t) {
      final cocokKategori =
          _kategoriAktif == null || t.daftar == _kategoriAktif;

      final cocokCari =
          t.judul.toLowerCase().contains(_cari.toLowerCase()) ||
          t.catatan.toLowerCase().contains(_cari.toLowerCase());

      final cocokStatus = _filterStatus == 'Semua' ||
          (_filterStatus == 'Aktif' && !t.selesai) ||
          (_filterStatus == 'Selesai' && t.selesai);

      final cocokPrioritas =
          _filterPrioritas == 'Semua' ||
          t.prioritas == _filterPrioritas;

      final cocokCatatan =
          !khususCatatan || t.catatan.trim().isNotEmpty;

      final cocokTanggal =
          tanggal == null ||
          _tanggalTugas(t) == tanggalSaja(tanggal);

      return cocokKategori &&
          cocokCari &&
          cocokStatus &&
          cocokPrioritas &&
          cocokCatatan &&
          cocokTanggal;
    }).toList();

    hasil.sort((a, b) {
      if (a.selesai != b.selesai) {
        return a.selesai ? 1 : -1;
      }

      const urutanPrioritas = {
        'Tinggi': 0,
        'Sedang': 1,
        'Rendah': 2,
      };

      switch (_urutanTugas) {
        case 'Prioritas tertinggi':
          final byPriority = (urutanPrioritas[a.prioritas] ?? 1)
              .compareTo(urutanPrioritas[b.prioritas] ?? 1);

          if (byPriority != 0) return byPriority;

          return _tanggalTugas(a).compareTo(_tanggalTugas(b));

        case 'Nama A-Z':
          final byName = a.judul.toLowerCase().compareTo(
                b.judul.toLowerCase(),
              );

          if (byName != 0) return byName;

          return _tanggalTugas(a).compareTo(_tanggalTugas(b));

        case 'Tanggal terdekat':
        default:
          final byDate = _tanggalTugas(a).compareTo(
            _tanggalTugas(b),
          );

          if (byDate != 0) return byDate;

          return (urutanPrioritas[a.prioritas] ?? 1)
              .compareTo(urutanPrioritas[b.prioritas] ?? 1);
      }
    });

    return hasil;
  }

  bool get _adaFilterTugas =>
      _cari.isNotEmpty ||
      _filterStatus != 'Semua' ||
      _filterPrioritas != 'Semua' ||
      _urutanTugas != 'Tanggal terdekat' ||
      _kategoriAktif != null;

  void _aturUlangFilterTugas() {
    _pencarian.clear();

    setState(() {
      _cari = '';
      _filterStatus = 'Semua';
      _filterPrioritas = 'Semua';
      _urutanTugas = 'Tanggal terdekat';
      _kategoriAktif = null;
    });
  }

  List<Tugas> _tugasHariIni() {
    final today = tanggalSaja(DateTime.now());

    return _tugas
        .where(
          (t) => !t.selesai && _tanggalTugas(t) == today,
        )
        .toList()
      ..sort((a, b) => a.judul.compareTo(b.judul));
  }

  List<Tugas> _tugasMendatang() {
    final today = tanggalSaja(DateTime.now());

    return _tugas
        .where(
          (t) => !t.selesai && _tanggalTugas(t).isAfter(today),
        )
        .toList()
      ..sort(
        (a, b) => _tanggalTugas(a).compareTo(_tanggalTugas(b)),
      );
  }

  // ==========================================================
  // FORM TAMBAH DAN EDIT TUGAS + PENGINGAT
  // ==========================================================

  Future<void> _bukaFormTugas({Tugas? tugas}) async {
    final judulController = TextEditingController(
      text: tugas?.judul ?? '',
    );

    final catatanController = TextEditingController(
      text: tugas?.catatan ?? '',
    );

    String prioritas = tugas?.prioritas ?? 'Sedang';
    String kategori = tugas?.daftar ?? _kategoriAktif ?? 'Tugas';

    DateTime tanggal = tugas == null
        ? tanggalSaja(DateTime.now())
        : _tanggalTugas(tugas);

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (sheetContext, setSheetState) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    color: kSurface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xFF45454F),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          tugas == null ? 'Buat tugas baru' : 'Edit tugas',
                          style: const TextStyle(
                            color: kText,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Atur detail supaya pekerjaanmu lebih terarah.',
                          style: TextStyle(
                            color: kMuted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),
                        TextField(
                          controller: judulController,
                          autofocus: true,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: dekorInput(
                            'Nama tugas',
                            Icons.edit_note_rounded,
                            hint: 'Contoh: Selesaikan laporan kuliah',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: catatanController,
                          minLines: 2,
                          maxLines: 4,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: dekorInput(
                            'Catatan (opsional)',
                            Icons.notes_rounded,
                            hint: 'Tambahkan detail atau pengingat kecil...',
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Prioritas',
                          style: TextStyle(
                            color: kText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: prioritas,
                          decoration: dekorInput(
                            'Pilih prioritas',
                            Icons.flag_outlined,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Tinggi',
                              child: Text('Tinggi'),
                            ),
                            DropdownMenuItem(
                              value: 'Sedang',
                              child: Text('Sedang'),
                            ),
                            DropdownMenuItem(
                              value: 'Rendah',
                              child: Text('Rendah'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setSheetState(() {
                                prioritas = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Kategori',
                          style: TextStyle(
                            color: kText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _semuaKategori.contains(kategori)
                              ? kategori
                              : 'Tugas',
                          decoration: dekorInput(
                            'Pilih kategori',
                            Icons.folder_open_rounded,
                          ),
                          items: _semuaKategori.map((item) {
                            return DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setSheetState(() {
                                kategori = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Tanggal target',
                          style: TextStyle(
                            color: kText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: sheetContext,
                              initialDate: tanggal,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );

                            if (picked != null) {
                              setSheetState(() {
                                tanggal = tanggalSaja(picked);
                              });
                            }
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF222229),
                              border: Border.all(color: kBorder),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month_rounded,
                                  color: kPrimary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    formatTanggal(tanggal),
                                    style: const TextStyle(
                                      color: kText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: kMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.pop(sheetContext);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: kText,
                                  side: const BorderSide(color: kBorder),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                                child: const Text('Batal'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: FilledButton.icon(
                                onPressed: () async {
                                  final judul = judulController.text.trim();

                                  if (judul.isEmpty) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Nama tugas wajib diisi.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  late Tugas tugasDisimpan;
                                  final tugasBaru = tugas == null;

                                  setState(() {
                                    if (tugasBaru) {
                                      tugasDisimpan = Tugas(
                                        judul: judul,
                                        waktu: _waktuDariTanggal(tanggal),
                                        daftar: kategori,
                                        tanggal: tanggalIso(tanggal),
                                        prioritas: prioritas,
                                        catatan: catatanController.text.trim(),
                                      );

                                      _tugas.insert(0, tugasDisimpan);
                                    } else {
                                      tugas
                                        ..judul = judul
                                        ..waktu = _waktuDariTanggal(tanggal)
                                        ..daftar = kategori
                                        ..tanggal = tanggalIso(tanggal)
                                        ..prioritas = prioritas
                                        ..catatan = catatanController.text.trim();

                                      tugasDisimpan = tugas;
                                    }
                                  });

                                  Navigator.pop(sheetContext);

                                  await _simpanTugas();

                                  if (!mounted) return;

                                  final pengingatBerhasil =
                                      await _aturPengingatTugas(
                                    tugasDisimpan,
                                    buatNotifikasi: true,
                                  );

                                  if (!pengingatBerhasil &&
                                      _pengingatDidukung &&
                                      !tugasDisimpan.selesai) {
                                    debugPrint(
                                      'Pengingat tidak dijadwalkan. '
                                      'Periksa tanggal dan izin notifikasi.',
                                    );
                                  }

                                  try {
                                    await _notificationService.addNotification(
                                      title: tugasBaru
                                          ? 'Tugas baru ditambahkan'
                                          : 'Tugas diperbarui',
                                      message: tugasDisimpan.judul,
                                      type: 'system',
                                    );
                                  } catch (e) {
                                    debugPrint(
                                      'Gagal membuat notifikasi: $e',
                                    );
                                  }

                                  if (!mounted) return;

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        tugasBaru
                                            ? 'Tugas berhasil ditambahkan.'
                                            : 'Tugas berhasil diperbarui.',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.check_rounded),
                                label: Text(
                                  tugas == null
                                      ? 'Simpan tugas'
                                      : 'Simpan perubahan',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: kPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      judulController.dispose();
      catatanController.dispose();
    }
  }

  // ==========================================================
  // HAPUS SATU TUGAS
  // ==========================================================

  Future<void> _hapusTugas(Tugas tugas) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.delete_outline_rounded,
          color: kRed,
          size: 34,
        ),
        title: const Text('Pindahkan ke Sampah?'),
        content: Text(
          'Tugas "${tugas.judul}" akan dipindahkan ke Sampah. '
          'Kamu masih bisa memulihkannya nanti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Pindahkan'),
          ),
        ],
      ),
    );

    if (!mounted || yakin != true) return;

    setState(() {
      _tugas.remove(tugas);
      tugas.waktuDihapus = DateTime.now();
      _sampah.add(tugas);
    });

    await _batalkanPengingat(tugas);
    await _simpanSampah();
    await _simpanTugas();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tugas dipindahkan ke Sampah.'),
      ),
    );
  }

  // ==========================================================
  // DUPLIKAT TUGAS
  // ==========================================================

  Future<void> _duplikatTugas(Tugas tugas) async {
    final salinan = Tugas(
      judul: '${tugas.judul} (Salinan)',
      waktu: tugas.waktu,
      daftar: tugas.daftar,
      selesai: false,
      tanggal: tugas.tanggal,
      subtugas: tugas.subtugas,
      prioritas: tugas.prioritas,
      catatan: tugas.catatan,
    );

    setState(() {
      _tugas.insert(0, salinan);
    });

    await _simpanTugas();
    await _aturPengingatTugas(salinan);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tugas "${tugas.judul}" berhasil diduplikat.'),
      ),
    );
  }

  // ==========================================================
  // PULIHKAN TUGAS
  // ==========================================================

  Future<void> _pulihkanTugas(Tugas tugas) async {
    setState(() {
      _sampah.remove(tugas);
      tugas.waktuDihapus = null;
      _tugas.insert(0, tugas);
    });

    await _simpanTugas();
    await _simpanSampah();

    if (!tugas.selesai) {
      await _aturPengingatTugas(tugas);
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${tugas.judul}" berhasil dipulihkan.'),
      ),
    );
  }

  // ==========================================================
  // HAPUS PERMANEN
  // ==========================================================

  Future<void> _hapusPermanen(Tugas tugas) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.delete_forever_rounded,
          color: kRed,
          size: 36,
        ),
        title: const Text('Hapus permanen?'),
        content: Text(
          '"${tugas.judul}" akan dihapus selamanya dan tidak bisa dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus permanen'),
          ),
        ],
      ),
    );

    if (!mounted || yakin != true) return;

    await _batalkanPengingat(tugas);

    setState(() => _sampah.remove(tugas));

    await _simpanSampah();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tugas dihapus secara permanen.'),
      ),
    );
  }

  // ==========================================================
  // KOSONGKAN SAMPAH
  // ==========================================================

  Future<void> _kosongkanSampah() async {
    final jumlah = _sampah.length;
    if (jumlah == 0) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.delete_sweep_rounded,
          color: kRed,
          size: 36,
        ),
        title: const Text('Kosongkan Sampah?'),
        content: Text(
          'Sebanyak $jumlah tugas akan dihapus permanen. '
          'Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );

    if (!mounted || yakin != true) return;

    final daftarHapus = List<Tugas>.from(_sampah);

    for (final tugas in daftarHapus) {
      await _batalkanPengingat(tugas);
    }

    setState(_sampah.clear);

    await _simpanSampah();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$jumlah tugas dihapus permanen.'),
      ),
    );
  }

  // ==========================================================
  // PINDAHKAN SEMUA TUGAS SELESAI KE SAMPAH
  // ==========================================================

  Future<void> _hapusSemuaSelesai() async {
    final jumlah = _jumlahSelesai;
    if (jumlah == 0) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.delete_sweep_rounded,
          color: kRed,
          size: 36,
        ),
        title: const Text(
          'Pindahkan tugas selesai ke Sampah?',
          textAlign: TextAlign.center,
        ),
        content: Text(
          'Sebanyak $jumlah tugas selesai akan dipindahkan ke Sampah. '
          'Kamu masih bisa memulihkannya nanti.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Ya, pindahkan'),
          ),
        ],
      ),
    );

    if (!mounted || yakin != true) return;

    final daftarSelesai =
        _tugas.where((tugas) => tugas.selesai).toList();

    final waktuHapus = DateTime.now();

    setState(() {
      _tugas.removeWhere((tugas) => tugas.selesai);

      for (final tugas in daftarSelesai) {
        tugas.waktuDihapus = waktuHapus;
      }

      _sampah.addAll(daftarSelesai);
    });

    await _simpanSampah();
    await _simpanTugas();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$jumlah tugas selesai dipindahkan ke Sampah.'),
      ),
    );
  }

  // ==========================================================
  // SELESAIKAN SEMUA TUGAS AKTIF
  // ==========================================================

  Future<void> _selesaikanSemuaAktif(List<Tugas> target) async {
    final daftarAktif =
        target.where((tugas) => !tugas.selesai).toList();

    if (daftarAktif.isEmpty) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.task_alt_rounded,
          color: kGreen,
          size: 36,
        ),
        title: const Text(
          'Selesaikan semua tugas aktif?',
          textAlign: TextAlign.center,
        ),
        content: Text(
          'Sebanyak ${daftarAktif.length} tugas aktif yang sedang ditampilkan '
          'akan ditandai selesai. Kamu masih bisa mengaktifkannya kembali satu per satu.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: const Text('Ya, selesaikan'),
          ),
        ],
      ),
    );

    if (!mounted || yakin != true) return;

    final tugasYangDiselesaikan = daftarAktif
        .where((tugas) => !tugas.selesai)
        .toList();

    setState(() {
      for (final tugas in tugasYangDiselesaikan) {
        tugas.selesai = true;
      }
    });

    await _simpanTugas();

    for (final tugas in tugasYangDiselesaikan) {
      await _batalkanPengingat(tugas);
      await _catatPenyelesaian(tugas);
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${tugasYangDiselesaikan.length} tugas berhasil ditandai selesai.',
        ),
      ),
    );
  }

  // ==========================================================
  // UBAH STATUS TUGAS SATUAN
  // ==========================================================

  Future<void> _ubahStatus(Tugas tugas, bool selesai) async {
    final baruSelesai = selesai && !tugas.selesai;
    final dibukaKembali = !selesai && tugas.selesai;

    setState(() {
      tugas.selesai = selesai;
    });

    await _simpanTugas();

    if (baruSelesai) {
      await _batalkanPengingat(tugas);
      await _catatPenyelesaian(tugas);
    }

    if (dibukaKembali) {
      await _aturPengingatTugas(tugas);

      try {
        await _notificationService.addNotification(
          title: 'Tugas diaktifkan kembali',
          message: '${tugas.judul} kembali ke daftar tugas aktif.',
          type: 'system',
        );
      } catch (e) {
        debugPrint('Gagal membuat notifikasi: $e');
      }
    }
  }

  // ==========================================================
  // WIDGET BRAND
  // ==========================================================

  Widget _brandMark({double size = 42}) {
    return ikonAplikasi(size: size);
  }

  // ==========================================================
  // MENU SIDEBAR
  // ==========================================================

  Widget _menuItem({
    required IconData ikon,
    required String label,
    required int index,
    String? badge,
    VoidCallback? onTap,
  }) {
    final aktif =
        _halaman == index && _kategoriAktif == null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Material(
        color: aktif ? kPrimarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap ?? () => _gantiHalaman(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 13,
            ),
            child: Row(
              children: [
                Icon(
                  ikon,
                  color: aktif ? kPrimary : kMuted,
                  size: 21,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: aktif ? kPrimary : kText,
                      fontWeight: aktif
                          ? FontWeight.w800
                          : FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (badge != null)
                  Text(
                    badge,
                    style: TextStyle(
                      color: aktif ? kPrimary : kMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // SIDEBAR
  // ==========================================================

  Widget _sidebar() {
    return Container(
      decoration: const BoxDecoration(
        color: kSurface,
        border: Border(
          right: BorderSide(color: kBorder),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
              child: Row(
                children: [
                  _brandMark(size: 46),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ToDoList',
                        style: TextStyle(
                          color: kText,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'RUANG PRODUKTIF',
                        style: TextStyle(
                          color: kMuted,
                          fontSize: 9,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Text(
                      'RUANG KERJA',
                      style: TextStyle(
                        color: kMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  _menuItem(
                    ikon: Icons.space_dashboard_rounded,
                    label: 'Ringkasan',
                    index: 0,
                  ),
                  _menuItem(
                    ikon: Icons.checklist_rounded,
                    label: 'Semua tugas',
                    index: 1,
                    badge: '$_jumlahAktif',
                  ),
                  _menuItem(
                    ikon: Icons.calendar_month_rounded,
                    label: 'Kalender',
                    index: 2,
                  ),
                  _menuItem(
                    ikon: Icons.sticky_note_2_rounded,
                    label: 'Catatan',
                    index: 3,
                  ),
                  _menuItem(
                    ikon: Icons.timer_rounded,
                    label: 'Focus Mode',
                    index: 5,
                    onTap: _bukaFocusMode,
                  ),
                  _menuItem(
                    ikon: Icons.notifications_active_rounded,
                    label: 'Notifikasi',
                    index: 6,
                    onTap: _bukaNotificationCenter,
                  ),
                  const SizedBox(height: 18),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Text(
                      'PENGELOLAAN',
                      style: TextStyle(
                        color: kMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  _menuItem(
                    ikon: Icons.delete_outline_rounded,
                    label: 'Sampah',
                    index: 4,
                    badge: '${_sampah.length}',
                  ),
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Text(
                      'KATEGORI',
                      style: TextStyle(
                        color: kMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  ..._semuaKategori.map((kategori) {
                    final aktif = _kategoriAktif == kategori;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Material(
                        color: aktif
                            ? kPrimarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _pilihKategori(kategori),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.folder_rounded,
                                  size: 19,
                                  color: aktif ? kPrimary : kMuted,
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Text(
                                    kategori,
                                    style: TextStyle(
                                      color: aktif ? kPrimary : kText,
                                      fontWeight: aktif
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${_tugas.where((t) => t.daftar == kategori && !t.selesai).length}',
                                  style: const TextStyle(
                                    color: kMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.all(14),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFF202027),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kBorder),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: kPrimarySoft,
                    child: Text(
                      _nama.isNotEmpty ? _nama[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kText,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const Text(
                          'Ruang pribadi',
                          style: TextStyle(
                            color: kMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_horiz,
                      color: kMuted,
                    ),
                    onSelected: (value) {
                      if (value == 'profil') _ubahNama();
                      if (value == 'keluar') _keluar();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'profil',
                        child: Text('Ubah nama'),
                      ),
                      PopupMenuItem(
                        value: 'keluar',
                        child: Text('Keluar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // JUDUL HALAMAN
  // ==========================================================

  Widget _judulHalaman(String judul, String subjudul) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul,
            style: const TextStyle(
              color: kText,
              fontSize: 27,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subjudul,
            style: const TextStyle(
              color: kMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(
    String title, {
    String? action,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 13,
        top: 24,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: kText,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onTap,
              child: Text(
                action,
                style: const TextStyle(
                  color: kPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================================
  // KARTU STATISTIK
  // ==========================================================

  Widget _statCard(
    String label,
    String value,
    IconData icon,
    Color accent,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: accent,
                size: 19,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: const TextStyle(
                color: kText,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // KARTU GAMIFIKASI
  // ==========================================================

  Widget _kartuGamifikasi() {
    return StreamBuilder<GamificationProgress>(
      stream: _streamGamifikasi,
      builder: (context, snapshot) {
        final progress = snapshot.data ??
            const GamificationProgress();

        final achievementTerbuka = daftarAchievement
            .where(
              (item) => progress.unlockedAchievementIds
                  .contains(item.id),
            )
            .toList();

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 18),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Produktivitas & Achievement',
                style: TextStyle(
                  color: kText,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  _statCard(
                    'Total XP',
                    '${progress.xp}',
                    Icons.bolt_rounded,
                    kOrange,
                  ),
                  const SizedBox(width: 9),
                  _statCard(
                    'Tugas selesai',
                    '${progress.completedTasks}',
                    Icons.task_alt_rounded,
                    kGreen,
                  ),
                  const SizedBox(width: 9),
                  _statCard(
                    'Achievement',
                    '${achievementTerbuka.length}/${daftarAchievement.length}',
                    Icons.emoji_events_rounded,
                    kPurple,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              const Text(
                'Achievement terbuka',
                style: TextStyle(
                  color: kMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 9),
              if (achievementTerbuka.isEmpty)
                const Text(
                  'Selesaikan tugas untuk membuka achievement pertama.',
                  style: TextStyle(
                    color: kMuted,
                    fontSize: 11,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: achievementTerbuka.map((item) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: kPrimarySoft,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: kBorder),
                      ),
                      child: Text(
                        '${item.ikon} ${item.nama}',
                        style: const TextStyle(
                          color: kText,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================
  // KARTU STATISTIK PRODUKTIVITAS
  // ==========================================================

  Widget _kartuStatistikProduktivitas() {
    return FutureBuilder<ProductivityStats>(
      future: _futureStatistik,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Container(
            margin: const EdgeInsets.only(top: 18),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kBorder),
            ),
            child: const Text(
              'Statistik belum dapat dimuat.',
              style: TextStyle(color: kMuted),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(
                color: kPrimary,
              ),
            ),
          );
        }

        final stats = snapshot.data!;

        var nilaiMaksimum = 1;

        for (final day in stats.dailyStats) {
          if (day.completedTasks > nilaiMaksimum) {
            nilaiMaksimum = day.completedTasks;
          }
        }

        return Container(
          margin: const EdgeInsets.only(top: 18),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Statistik Produktivitas',
                style: TextStyle(
                  color: kText,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _statCard(
                    '7 hari terakhir',
                    '${stats.weeklyCompletedTasks}',
                    Icons.task_alt_rounded,
                    kGreen,
                  ),
                  const SizedBox(width: 9),
                  _statCard(
                    'Streak',
                    '${stats.currentStreak} hari',
                    Icons.local_fire_department_rounded,
                    kOrange,
                  ),
                  const SizedBox(width: 9),
                  _statCard(
                    'Rekor harian',
                    '${stats.bestDayCount}',
                    Icons.emoji_events_rounded,
                    kPurple,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Penyelesaian harian',
                style: TextStyle(
                  color: kMuted,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 110,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: stats.dailyStats.map((day) {
                    final tinggi = day.completedTasks == 0
                        ? 4.0
                        : 65.0 *
                            day.completedTasks /
                            nilaiMaksimum;

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${day.completedTasks}',
                              style: const TextStyle(
                                color: kMuted,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              height: tinggi,
                              decoration: BoxDecoration(
                                color: kPrimary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              '${day.date.day}',
                              style: const TextStyle(
                                color: kMuted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================
  // TIPS PRODUKTIVITAS HARI INI
  // ==========================================================

  Widget _kartuTipProduktivitas() {
    final hari = DateTime.now().difference(DateTime(2024, 1, 1)).inDays;
    final index = (hari + _indeksTip) % _tipsProduktivitas.length;
    final tip = _tipsProduktivitas[index];

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: kOrange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.lightbulb_outline_rounded, color: kOrange),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.04, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey('$index-$_indeksTip'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tip[0],
                    style: const TextStyle(
                      color: kText,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    tip[1],
                    style: const TextStyle(
                      color: kMuted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tips lain',
            onPressed: () => setState(() => _indeksTip++),
            icon: const Icon(Icons.refresh_rounded, color: kMuted, size: 19),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // KARTU PROGRES
  // ==========================================================

  Widget _progressHero() {
    final progress = _progress;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFEF3340),
            Color(0xFF7B111A),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33EF3340),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -35,
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 22,
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: kSurface.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'PENCAPAIAN KAMU',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${(_progress * 100).round()}% selesai',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _tugas.isEmpty
                          ? 'Tambahkan tugas pertamamu hari ini.'
                          : 'Kamu sudah menyelesaikan '
                              '$_jumlahSelesai dari ${_tugas.length} tugas.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 42,
                      child: FilledButton.icon(
                        onPressed: () => _bukaFormTugas(),
                        style: FilledButton.styleFrom(
                          backgroundColor: kSurface,
                          foregroundColor: kPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: const Icon(
                          Icons.add_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'Tambah tugas',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 82,
                height: 82,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 8,
                      backgroundColor:
                          Colors.white.withValues(alpha: 0.20),
                      valueColor:
                          const AlwaysStoppedAnimation(Colors.white),
                    ),
                    Center(
                      child: Text(
                        '${(_progress * 100).round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // TAMPILAN KOSONG
  // ==========================================================

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? aksi,
    String labelAksi = 'Tambah tugas',
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 30,
      ),
      decoration: BoxDecoration(
        color: kSurface,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: kPrimarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: kPrimary,
              size: 29,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: kText,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: kMuted,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          if (aksi != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: aksi,
              icon: const Icon(
                Icons.add_rounded,
                size: 18,
              ),
              label: Text(labelAksi),
              style: OutlinedButton.styleFrom(
                foregroundColor: kPrimary,
                side: const BorderSide(
                  color: Color(0xFF71313A),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // LABEL TUGAS
  // ==========================================================

  Widget _labelPill(
    String text,
    Color color, {
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // KARTU TUGAS + CHECKLIST SUBTUGAS
  // ==========================================================

  Widget _kartuTugas(Tugas tugas) {
    final date = _tanggalTugas(tugas);
    final priorityColor = warnaPrioritas(tugas.prioritas);

    return _HoverLift(
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x050D2C5A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Checkbox(
                value: tugas.selesai,
                onChanged: (value) {
                  _ubahStatus(tugas, value ?? false);
                },
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tugas.judul,
                    style: TextStyle(
                      color: tugas.selesai ? kMuted : kText,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      decoration: tugas.selesai
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                  if (tugas.catatan.trim().isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      tugas.catatan,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kMuted,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _labelPill(
                        tugas.prioritas,
                        priorityColor,
                        icon: Icons.flag_rounded,
                      ),
                      _labelPill(
                        tugas.daftar,
                        kPrimary,
                        icon: Icons.folder_rounded,
                      ),
                      _labelPill(
                        formatTanggal(date),
                        kMuted,
                        icon: Icons.calendar_today_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    initiallyExpanded: false,
                    leading: const Icon(
                      Icons.checklist_rounded,
                      color: kPrimary,
                    ),
                    title: const Text(
                      'Checklist subtugas',
                      style: TextStyle(
                        color: kText,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    children: [
                      SubtaskChecklist(taskId: tugas.id),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert_rounded,
                color: kMuted,
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  _bukaFormTugas(tugas: tugas);
                }

                if (value == 'duplikat') {
                  _duplikatTugas(tugas);
                }

                if (value == 'hapus') {
                  _hapusTugas(tugas);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Edit tugas'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'duplikat',
                  child: Row(
                    children: [
                      Icon(Icons.copy_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Duplikat tugas'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'hapus',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        color: kRed,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Text('Hapus tugas'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    );
  }

  // ==========================================================
  // FILTER CHIP
  // ==========================================================

  Widget _filterChip(
    String label,
    String selected,
    ValueChanged<String> onSelected,
  ) {
    final aktif = selected == label;

    return ChoiceChip(
      label: Text(label),
      selected: aktif,
      onSelected: (_) => onSelected(label),
      showCheckmark: false,
      selectedColor: kPrimary,
      backgroundColor: kSurface,
      side: BorderSide(
        color: aktif ? kPrimary : kBorder,
      ),
      labelStyle: TextStyle(
        color: aktif ? Colors.white : kMuted,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
      ),
    );
  }

  // ==========================================================
  // HALAMAN RINGKASAN
  // ==========================================================

  Widget _halamanRingkasan() {
    final todayTasks = _tugasHariIni();
    final upcoming = _tugasMendatang().take(3).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${sapaanWaktu()},',
                    style: const TextStyle(
                      color: kMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$_nama 👋',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kText,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Salin ringkasan hari ini',
              onPressed: _salinRingkasanHariIni,
              icon: const Icon(Icons.copy_all_rounded, color: kMuted),
            ),
            _tombolNotifikasi(warna: kText),
          ],
        ),
        const SizedBox(height: 22),
        _progressHero(),
        const SizedBox(height: 16),
        Row(
          children: [
            _statCard(
              'Tugas aktif',
              '$_jumlahAktif',
              Icons.bolt_rounded,
              kPrimary,
            ),
            const SizedBox(width: 9),
            _statCard(
              'Selesai',
              '$_jumlahSelesai',
              Icons.task_alt_rounded,
              kGreen,
            ),
            const SizedBox(width: 9),
            _statCard(
              'Hari ini',
              '$_jumlahHariIni',
              Icons.today_rounded,
              kPurple,
            ),
          ],
        ),
        _kartuGamifikasi(),
        _kartuStatistikProduktivitas(),
        _kartuTipProduktivitas(),
        _sectionTitle(
          'Fokus hari ini',
          action: 'Semua tugas',
          onTap: () => _gantiHalaman(1),
        ),
        if (todayTasks.isEmpty)
          _emptyState(
            icon: Icons.wb_sunny_outlined,
            title: 'Hari ini masih lega',
            subtitle:
                'Belum ada tugas untuk hari ini. Tambahkan satu target kecil.',
            aksi: () => _bukaFormTugas(),
          )
        else
          ...todayTasks.take(4).map(_kartuTugas),
        _sectionTitle(
          'Yang akan datang',
          action: 'Lihat kalender',
          onTap: () => _gantiHalaman(2),
        ),
        if (upcoming.isEmpty)
          _emptyState(
            icon: Icons.event_available_rounded,
            title: 'Belum ada agenda berikutnya',
            subtitle:
                'Tugas dengan tanggal mendatang akan muncul di sini.',
          )
        else
          ...upcoming.map(_kartuTugas),
      ],
    );
  }

  // ==========================================================
  // HALAMAN SEMUA TUGAS
  // ==========================================================

  Widget _halamanSemuaTugas() {
    final daftar = _tugasTerfilter();

    final tugasAktifTerlihat =
        daftar.where((tugas) => !tugas.selesai).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      children: [
        _judulHalaman(
          _kategoriAktif ?? 'Semua tugas',
          'Atur prioritas dan pantau semua pekerjaanmu.',
        ),
        TextField(
          controller: _pencarian,
          onChanged: (value) {
            setState(() => _cari = value);
          },
          decoration: dekorInput(
            'Cari tugas atau catatan',
            Icons.search_rounded,
            akhir: _cari.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _pencarian.clear();
                      setState(() => _cari = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 17),
        const Text(
          'Status',
          style: TextStyle(
            color: kText,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          children: [
            _filterChip('Semua', _filterStatus, (v) {
              setState(() => _filterStatus = v);
            }),
            _filterChip('Aktif', _filterStatus, (v) {
              setState(() => _filterStatus = v);
            }),
            _filterChip('Selesai', _filterStatus, (v) {
              setState(() => _filterStatus = v);
            }),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Prioritas',
          style: TextStyle(
            color: kText,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          children: [
            _filterChip('Semua', _filterPrioritas, (v) {
              setState(() => _filterPrioritas = v);
            }),
            _filterChip('Tinggi', _filterPrioritas, (v) {
              setState(() => _filterPrioritas = v);
            }),
            _filterChip('Sedang', _filterPrioritas, (v) {
              setState(() => _filterPrioritas = v);
            }),
            _filterChip('Rendah', _filterPrioritas, (v) {
              setState(() => _filterPrioritas = v);
            }),
          ],
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _urutanTugas,
          decoration: dekorInput(
            'Urutkan berdasarkan',
            Icons.sort_rounded,
          ),
          items: const [
            DropdownMenuItem(
              value: 'Tanggal terdekat',
              child: Text('Tanggal terdekat'),
            ),
            DropdownMenuItem(
              value: 'Prioritas tertinggi',
              child: Text('Prioritas tertinggi'),
            ),
            DropdownMenuItem(
              value: 'Nama A-Z',
              child: Text('Nama A-Z'),
            ),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => _urutanTugas = value);
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _kategoriAktif ?? 'Semua kategori',
          decoration: dekorInput(
            'Kategori',
            Icons.folder_open_rounded,
          ),
          items: [
            const DropdownMenuItem(
              value: 'Semua kategori',
              child: Text('Semua kategori'),
            ),
            ..._semuaKategori.map(
              (kategori) => DropdownMenuItem(
                value: kategori,
                child: Text(kategori),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _kategoriAktif =
                  value == 'Semua kategori' ? null : value;
            });
          },
        ),
        if (_adaFilterTugas)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _aturUlangFilterTugas,
              icon: const Icon(
                Icons.filter_alt_off_rounded,
                size: 18,
              ),
              label: const Text('Reset filter'),
            ),
          ),
        _sectionTitle(
          'Daftar tugas',
          action: '${daftar.length} item',
        ),
        if (_jumlahSelesai > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF2D181D),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFF5A2931),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.task_alt_rounded,
                  color: kRed,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$_jumlahSelesai tugas sudah selesai',
                    style: const TextStyle(
                      color: kText,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _hapusSemuaSelesai,
                  icon: const Icon(
                    Icons.delete_sweep_rounded,
                    size: 17,
                    color: kRed,
                  ),
                  label: const Text(
                    'Ke Sampah',
                    style: TextStyle(
                      color: kRed,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (tugasAktifTerlihat.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF142A23),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFF285B49),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.playlist_add_check_circle_rounded,
                  color: kGreen,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${tugasAktifTerlihat.length} tugas aktif',
                    style: const TextStyle(
                      color: kText,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      _selesaikanSemuaAktif(tugasAktifTerlihat),
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 17,
                    color: kGreen,
                  ),
                  label: const Text(
                    'Selesaikan',
                    style: TextStyle(
                      color: kGreen,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (daftar.isEmpty)
          _emptyState(
            icon: Icons.search_off_rounded,
            title: 'Tugas tidak ditemukan',
            subtitle:
                'Coba ubah pencarian atau filter yang kamu pilih.',
            aksi: _aturUlangFilterTugas,
            labelAksi: 'Atur ulang filter',
          )
        else
          ...daftar.map(_kartuTugas),
      ],
    );
  }

  // ==========================================================
  // KARTU SAMPAH
  // ==========================================================

  Widget _kartuSampah(Tugas tugas) {
    final waktuDihapus = tugas.waktuDihapus ?? DateTime.now();

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x050D2C5A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF351A20),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: kRed,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tugas.judul,
                      style: const TextStyle(
                        color: kText,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Dihapus ${formatTanggal(waktuDihapus)}',
                      style: const TextStyle(
                        color: kMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (tugas.catatan.trim().isNotEmpty) ...[
            const SizedBox(height: 11),
            Text(
              tugas.catatan,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kMuted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 11),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _labelPill(
                tugas.daftar,
                kPrimary,
                icon: Icons.folder_rounded,
              ),
              _labelPill(
                formatTanggal(_tanggalTugas(tugas)),
                kMuted,
                icon: Icons.calendar_today_rounded,
              ),
              _labelPill(
                tugas.selesai ? 'Selesai' : 'Aktif',
                tugas.selesai ? kGreen : kOrange,
                icon: tugas.selesai
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pulihkanTugas(tugas),
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: const Text('Pulihkan'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kGreen,
                    side: const BorderSide(color: Color(0xFF285B49)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _hapusPermanen(tugas),
                  icon: const Icon(
                    Icons.delete_forever_rounded,
                    size: 18,
                  ),
                  label: const Text('Hapus permanen'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed,
                    side: const BorderSide(color: Color(0xFF69303A)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // HALAMAN SAMPAH
  // ==========================================================

  Widget _halamanSampah() {
    final daftar = _sampah.reversed.toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      children: [
        _judulHalaman(
          'Sampah',
          'Tugas yang dihapus disimpan di sini agar bisa dipulihkan.',
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kPrimarySoft,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFF47252C)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: kPrimary,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pulihkan tugas untuk mengembalikannya ke daftar utama. '
                  'Hapus permanen hanya jika kamu yakin tidak membutuhkannya lagi.',
                  style: TextStyle(
                    color: kText,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _sectionTitle(
                'Isi Sampah',
                action: '${_sampah.length} item',
              ),
            ),
            if (_sampah.isNotEmpty)
              TextButton.icon(
                onPressed: _kosongkanSampah,
                icon: const Icon(
                  Icons.delete_sweep_rounded,
                  color: kRed,
                  size: 18,
                ),
                label: const Text(
                  'Kosongkan',
                  style: TextStyle(
                    color: kRed,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
        if (daftar.isEmpty)
          _emptyState(
            icon: Icons.delete_outline_rounded,
            title: 'Sampah masih kosong',
            subtitle:
                'Tugas yang kamu hapus akan muncul di halaman ini.',
          )
        else
          ...daftar.map(_kartuSampah),
      ],
    );
  }

  // ==========================================================
  // HALAMAN KALENDER
  // ==========================================================

  Widget _halamanKalender() {
    final daftar = _tugasTerfilter(
      tanggal: _tanggalKalender,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      children: [
        _judulHalaman(
          'Kalender',
          'Pilih tanggal untuk melihat agenda yang sudah kamu susun.',
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: kBorder),
          ),
          child: CalendarDatePicker(
            initialDate: _tanggalKalender,
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
            onDateChanged: (date) {
              setState(() {
                _tanggalKalender = tanggalSaja(date);
              });
            },
          ),
        ),
        _sectionTitle(
          formatTanggal(_tanggalKalender),
          action: '${daftar.length} tugas',
        ),
        if (daftar.isEmpty)
          _emptyState(
            icon: Icons.event_busy_rounded,
            title: 'Tidak ada tugas pada tanggal ini',
            subtitle:
                'Tambahkan agenda agar jadwalmu lebih teratur.',
            aksi: () => _bukaFormTugas(),
          )
        else
          ...daftar.map(_kartuTugas),
      ],
    );
  }

  // ==========================================================
  // HALAMAN CATATAN
  // ==========================================================

  Widget _halamanCatatan() {
    final daftar = _tugas
        .where((t) => t.catatan.trim().isNotEmpty)
        .toList()
      ..sort(
        (a, b) => _tanggalTugas(a).compareTo(_tanggalTugas(b)),
      );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      children: [
        _judulHalaman(
          'Papan catatan',
          'Semua detail dan ide kecil tersimpan bersama tugasmu.',
        ),
        if (daftar.isEmpty)
          _emptyState(
            icon: Icons.sticky_note_2_outlined,
            title: 'Belum ada catatan',
            subtitle:
                'Tambahkan catatan saat membuat atau mengedit tugas.',
            aksi: () => _bukaFormTugas(),
          )
        else
          ...daftar.map((tugas) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: kSurface,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tugas.judul,
                          style: const TextStyle(
                            color: kText,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          _bukaFormTugas(tugas: tugas);
                        },
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: kPrimary,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    tugas.catatan,
                    style: const TextStyle(
                      color: kMuted,
                      height: 1.5,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _labelPill(
                        tugas.daftar,
                        kPrimary,
                        icon: Icons.folder_rounded,
                      ),
                      const SizedBox(width: 7),
                      _labelPill(
                        formatTanggal(_tanggalTugas(tugas)),
                        kMuted,
                        icon: Icons.calendar_today_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  // ==========================================================
  // KONTEN HALAMAN
  // ==========================================================

  Widget _halamanSaatIni() {
    if (_sedangMuat) {
      return const Center(
        key: ValueKey('memuat'),
        child: CircularProgressIndicator(color: kPrimary),
      );
    }

    switch (_halaman) {
      case 1:
        return _halamanSemuaTugas();
      case 2:
        return _halamanKalender();
      case 3:
        return _halamanCatatan();
      case 4:
        return _halamanSampah();
      default:
        return _halamanRingkasan();
    }
  }

  Widget _kontenHalaman() {
    final slide = _navigasiMaju ? 0.18 : -0.18;

    return TweenAnimationBuilder<double>(
      key: ValueKey('$_halaman-${_kategoriAktif ?? ''}-$_sedangMuat'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) {
        final sisaAnimasi = 1 - progress;

        return Opacity(
          opacity: progress,
          child: FractionalTranslation(
            translation: Offset(slide * sisaAnimasi, 0),
            child: Transform.scale(
              scale: 0.96 + (0.04 * progress),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        );
      },
      child: _halamanSaatIni(),
    );
  }

  // ==========================================================
  // TAMPILAN UTAMA
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 960;

        if (desktop) {
          return Scaffold(
            body: Row(
              children: [
                SizedBox(
                  width: 270,
                  child: _sidebar(),
                ),
                Expanded(
                  child: Container(
                    color: kBackground,
                    child: Column(
                      children: [
                        Container(
                          height: 76,
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: kBorder)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _judulHalamanAktif,
                                      style: const TextStyle(
                                        color: kText,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${sapaanWaktu()}, $_nama',
                                      style: const TextStyle(
                                        color: kMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Salin ringkasan hari ini',
                                onPressed: _salinRingkasanHariIni,
                                icon: const Icon(Icons.copy_all_rounded),
                              ),
                              IconButton(
                                tooltip: 'Focus Mode',
                                onPressed: _bukaFocusMode,
                                icon: const Icon(Icons.timer_rounded, color: kPrimary),
                              ),
                              _tombolNotifikasi(),
                              const SizedBox(width: 8),
                              PopupMenuButton<String>(
                                tooltip: 'Menu akun',
                                onSelected: (value) {
                                  if (value == 'profil') _ubahNama();
                                  if (value == 'keluar') _keluar();
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'profil', child: Text('Ubah nama')),
                                  PopupMenuItem(value: 'keluar', child: Text('Keluar')),
                                ],
                                child: CircleAvatar(
                                  radius: 18,
                                  backgroundColor: kPrimarySoft,
                                  child: Text(
                                    _nama.isEmpty ? 'U' : _nama[0].toUpperCase(),
                                    style: const TextStyle(
                                      color: kPrimary,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1220),
                              child: _kontenHalaman(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            floatingActionButton: _halaman == 4
                ? null
                : FloatingActionButton.extended(
                    onPressed: () => _bukaFormTugas(),
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Tugas baru'),
                  ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 18,
            toolbarHeight: 66,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            title: Row(
              children: [
                _brandMark(size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.12),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(
                      _judulHalamanAktif,
                      key: ValueKey(_judulHalamanAktif),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kText,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Focus Mode',
                onPressed: _bukaFocusMode,
                icon: const Icon(
                  Icons.timer_rounded,
                  color: kPrimary,
                ),
              ),
              _tombolNotifikasi(),
              PopupMenuButton<String>(
                tooltip: 'Menu akun',
                onSelected: (value) {
                  if (value == 'profil') _ubahNama();
                  if (value == 'keluar') _keluar();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'profil',
                    child: Row(
                      children: [
                        Icon(Icons.person_outline, size: 19),
                        SizedBox(width: 10),
                        Text('Ubah nama'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'keluar',
                    child: Row(
                      children: [
                        Icon(
                          Icons.logout_rounded,
                          color: kRed,
                          size: 19,
                        ),
                        SizedBox(width: 10),
                        Text('Keluar'),
                      ],
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.only(right: 17),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: kPrimarySoft,
                    child: Text(
                      _nama.isEmpty ? 'U' : _nama[0].toUpperCase(),
                      style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: _kontenHalaman(),
          bottomNavigationBar: NavigationBar(
            height: 72,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            selectedIndex: _halaman,
            backgroundColor: kSurface,
            indicatorColor: kPrimarySoft,
            indicatorShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            animationDuration: const Duration(milliseconds: 320),
            onDestinationSelected: _gantiHalaman,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.space_dashboard_outlined),
                selectedIcon: Icon(Icons.space_dashboard_rounded),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist_outlined),
                selectedIcon: Icon(Icons.checklist_rounded),
                label: 'Tugas',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month_rounded),
                label: 'Kalender',
              ),
              NavigationDestination(
                icon: Icon(Icons.sticky_note_2_outlined),
                selectedIcon: Icon(Icons.sticky_note_2_rounded),
                label: 'Catatan',
              ),
              NavigationDestination(
                icon: Icon(Icons.delete_outline_rounded),
                selectedIcon: Icon(Icons.delete_rounded),
                label: 'Sampah',
              ),
            ],
          ),
          floatingActionButton: _halaman == 4
              ? null
              : FloatingActionButton(
                  onPressed: () => _bukaFormTugas(),
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  elevation: 3,
                  child: const Icon(
                    Icons.add_rounded,
                    size: 28,
                  ),
                ),
        );
      },
    );
  }
}
