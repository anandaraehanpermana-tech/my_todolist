import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
// TODO LIST PREMIUM - WHITE & BLUE
// ============================================================

const Color kPrimary = Color(0xFF2563EB);
const Color kPrimaryDark = Color(0xFF1746A2);
const Color kPrimarySoft = Color(0xFFEAF2FF);
const Color kBackground = Color(0xFFF5F8FE);
const Color kSurface = Colors.white;
const Color kText = Color(0xFF172B4D);
const Color kMuted = Color(0xFF8492A6);
const Color kBorder = Color(0xFFE7EDF5);
const Color kGreen = Color(0xFF18A874);
const Color kOrange = Color(0xFFF59E0B);
const Color kRed = Color(0xFFEF5361);
const Color kPurple = Color(0xFF8065D8);

const List<String> kBulan = [
  'Januari', 'Februari', 'Maret', 'April',
  'Mei', 'Juni', 'Juli', 'Agustus',
  'September', 'Oktober', 'November', 'Desember',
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
// MODEL AKUN
// ============================================================

class Akun {
  final String username;
  final String password;
  String? nama;

  Akun({
    required this.username,
    required this.password,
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
      final map = jsonDecode(item) as Map<String, dynamic>;

      kDaftarAkun.add(
        Akun(
          username: map['username'] as String,
          password: map['password'] as String,
          nama: map['nama'] as String?,
        ),
      );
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
        'password': akun.password,
        'nama': akun.nama,
      });
    }).toList();

    await prefs.setStringList('akun', data);
  } catch (e) {
    debugPrint('Gagal menyimpan akun: $e');
  }
}

// ============================================================
// MODEL TUGAS
// Kompatibel dengan data tugas versi sebelumnya.
// ============================================================

class Tugas {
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
    required this.judul,
    required this.waktu,
    required this.daftar,
    this.selesai = false,
    this.tanggal,
    this.subtugas = 0,
    this.prioritas = 'Sedang',
    this.catatan = '',
    this.waktuDihapus,
  });

  factory Tugas.dariMap(Map<String, dynamic> map) {
    return Tugas(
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
    fillColor: const Color(0xFFF8FAFD),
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
      color: const Color(0xFFFFF0F1),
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

// ============================================================
// MAIN APP
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
          backgroundColor: kText,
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
            color: Color(0xFFB8C5D6),
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
      home: const LoginPage(),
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
              Color(0xFFEAF2FF),
              Color(0xFFF7FAFF),
              Color(0xFFEFF6FF),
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
                  padding: const EdgeInsets.fromLTRB(
                    26, 30, 26, 24,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14284B85),
                        blurRadius: 35,
                        offset: Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF4D8DFF),
                              kPrimaryDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x332563EB),
                              blurRadius: 18,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.checklist_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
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
// LOGIN
// ============================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _user = TextEditingController();
  final TextEditingController _pass = TextEditingController();

  bool _sembunyi = true;
  String? _galat;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _masuk() {
    final username = _user.text.trim().toLowerCase();
    final password = _pass.text;

    Akun? ketemu;

    for (final akun in kDaftarAkun) {
      if (akun.username == username &&
          akun.password == password) {
        ketemu = akun;
        break;
      }
    }

    if (ketemu == null) {
      setState(() {
        _galat = 'Username atau password salah.';
      });
      return;
    }

    final halaman = ketemu.nama == null
        ? NamaPage(akun: ketemu)
        : DashboardPage(akun: ketemu);

    Navigator.of(context).pushReplacement(
      rutaGeser(halaman),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BingkaiAuth(
      judul: 'Selamat datang',
      subjudul: 'Atur aktivitasmu, selesaikan satu per satu.',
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
          controller: _pass,
          obscureText: _sembunyi,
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
        pesanGalat(_galat),
        tombolUtama('Masuk', _masuk),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () {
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
// REGISTRASI
// ============================================================

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _user = TextEditingController();
  final TextEditingController _pass = TextEditingController();
  final TextEditingController _ulang = TextEditingController();

  bool _sembunyi = true;
  String? _galat;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    final username = _user.text.trim().toLowerCase();
    final password = _pass.text;

    String? galat;

    if (username.isEmpty || password.isEmpty) {
      galat = 'Username dan password wajib diisi.';
    } else if (username.length < 4) {
      galat = 'Username minimal 4 karakter.';
    } else if (password.length < 6) {
      galat = 'Password minimal 6 karakter.';
    } else if (password != _ulang.text) {
      galat = 'Konfirmasi password tidak sama.';
    } else if (kDaftarAkun.any(
      (a) => a.username == username,
    )) {
      galat = 'Username sudah digunakan.';
    }

    if (galat != null) {
      setState(() => _galat = galat);
      return;
    }

    kDaftarAkun.add(
      Akun(
        username: username,
        password: password,
      ),
    );

    await simpanAkun();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Registrasi berhasil. Silakan masuk.'),
      ),
    );

    Navigator.of(context).pop();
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
        tombolUtama('Buat akun', _daftar),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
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

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _lanjut() async {
    final nama = _nama.text.trim();

    if (nama.isEmpty) {
      setState(() {
        _galat = 'Nama tidak boleh kosong.';
      });
      return;
    }

    widget.akun.nama = nama;

    await simpanAkun();

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      rutaGeser(
        DashboardPage(akun: widget.akun),
      ),
    );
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
        tombolUtama('Mulai menggunakan ToDoList', _lanjut),
      ],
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

  final List<String> _kategoriDasar = [
    'Tugas',
    'Kuliah',
    'Pribadi',
    'Pekerjaan',
  ];

  bool _sedangMuat = true;

  int _halaman = 0;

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
    _muatTugas();
  }

  @override
  void dispose() {
    _pencarian.dispose();
    super.dispose();
  }

  // ==========================================================
  // MEMUAT TUGAS
  // ==========================================================

  Future<void> _muatTugas() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final data = prefs.getStringList(_kunciTugas) ?? [];
      final dataSampah = prefs.getStringList(_kunciSampah) ?? [];

      final hasil = <Tugas>[];
      final hasilSampah = <Tugas>[];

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
    } catch (e) {
      debugPrint('Gagal memuat tugas: $e');

      if (!mounted) return;

      setState(() => _sedangMuat = false);
    }
  }

  // ==========================================================
  // MENYIMPAN TUGAS
  // ==========================================================

  Future<void> _simpanTugas() async {
    if (_sedangMuat) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      final data = _tugas.map((t) {
        return jsonEncode(t.keMap());
      }).toList();

      await prefs.setStringList(_kunciTugas, data);
    } catch (e) {
      debugPrint('Gagal menyimpan tugas: $e');
    }
  }

  Future<void> _simpanSampah() async {
    if (_sedangMuat) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final data = _sampah.map((tugas) {
        return jsonEncode(tugas.keMap());
      }).toList();
      await prefs.setStringList(_kunciSampah, data);
    } catch (e) {
      debugPrint('Gagal menyimpan sampah: $e');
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
  // NAVIGASI
  // ==========================================================

  void _gantiHalaman(int halaman) {
    setState(() {
      _halaman = halaman;
      _kategoriAktif = null;
      _filterStatus = 'Semua';
      _filterPrioritas = 'Semua';
    });
  }

  void _pilihKategori(String kategori) {
    setState(() {
      _kategoriAktif = kategori;
      _halaman = 1;
    });
  }

  Future<void> _keluar() async {
    await _simpanTugas();
    await _simpanSampah();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      rutaGeser(const LoginPage()),
      (route) => false,
    );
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

      setState(() => widget.akun.nama = nama);

      await simpanAkun();
    } finally {
      controller.dispose();
    }
  }

  // ==========================================================
  // STATISTIK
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

      final cocokPrioritas = _filterPrioritas == 'Semua' ||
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
      // Tugas aktif tetap ditampilkan sebelum tugas yang selesai.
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

  // Memeriksa apakah ada filter atau pengurutan non-default yang aktif.
  bool get _adaFilterTugas =>
      _cari.isNotEmpty ||
      _filterStatus != 'Semua' ||
      _filterPrioritas != 'Semua' ||
      _urutanTugas != 'Tanggal terdekat' ||
      _kategoriAktif != null;

  // Mengembalikan pencarian, filter, kategori, dan urutan ke kondisi awal.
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
  // TAMBAH DAN EDIT TUGAS
  // ==========================================================

  Future<void> _bukaFormTugas({Tugas? tugas}) async {
    final judulController = TextEditingController(
      text: tugas?.judul ?? '',
    );

    final catatanController = TextEditingController(
      text: tugas?.catatan ?? '',
    );

    String prioritas = tugas?.prioritas ?? 'Sedang';

    String kategori =
        tugas?.daftar ?? _kategoriAktif ?? 'Tugas';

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
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      22, 12, 22, 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCE3ED),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          tugas == null
                              ? 'Buat tugas baru'
                              : 'Edit tugas',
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
                          textCapitalization:
                              TextCapitalization.sentences,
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
                          textCapitalization:
                              TextCapitalization.sentences,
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
                              color: const Color(0xFFF8FAFD),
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
                                  final judul =
                                      judulController.text.trim();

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

                                  setState(() {
                                    if (tugas == null) {
                                      _tugas.insert(
                                        0,
                                        Tugas(
                                          judul: judul,
                                          waktu: _waktuDariTanggal(tanggal),
                                          daftar: kategori,
                                          tanggal: tanggalIso(tanggal),
                                          prioritas: prioritas,
                                          catatan:
                                              catatanController.text.trim(),
                                        ),
                                      );
                                    } else {
                                      tugas
                                        ..judul = judul
                                        ..waktu =
                                            _waktuDariTanggal(tanggal)
                                        ..daftar = kategori
                                        ..tanggal = tanggalIso(tanggal)
                                        ..prioritas = prioritas
                                        ..catatan =
                                            catatanController.text.trim();
                                    }
                                  });

                                  Navigator.pop(sheetContext);

                                  await _simpanTugas();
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
            style: FilledButton.styleFrom(
              backgroundColor: kRed,
            ),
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

    // Simpan tujuan terlebih dahulu agar data tidak hilang bila proses terhenti.
    await _simpanSampah();
    await _simpanTugas();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tugas dipindahkan ke Sampah.')),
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

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tugas "${tugas.judul}" berhasil diduplikat.'),
      ),
    );
  }

  Future<void> _pulihkanTugas(Tugas tugas) async {
    setState(() {
      _sampah.remove(tugas);
      tugas.waktuDihapus = null;
      _tugas.insert(0, tugas);
    });

    // Simpan di daftar aktif sebelum menghapus salinan dari Sampah.
    await _simpanTugas();
    await _simpanSampah();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${tugas.judul}" berhasil dipulihkan.')),
    );
  }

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

    setState(() => _sampah.remove(tugas));
    await _simpanSampah();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tugas dihapus secara permanen.')),
    );
  }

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

    setState(_sampah.clear);
    await _simpanSampah();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$jumlah tugas dihapus permanen.')),
    );
  }

  // ==========================================================
  // FITUR: PINDAHKAN SEMUA TUGAS SELESAI KE SAMPAH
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

    final daftarSelesai = _tugas.where((tugas) => tugas.selesai).toList();
    final waktuHapus = DateTime.now();

    setState(() {
      _tugas.removeWhere((tugas) => tugas.selesai);
      for (final tugas in daftarSelesai) {
        tugas.waktuDihapus = waktuHapus;
      }
      _sampah.addAll(daftarSelesai);
    });

    // Simpan salinan di Sampah terlebih dahulu agar data tetap aman.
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
  // SELESAIKAN SEMUA TUGAS AKTIF YANG SEDANG DITAMPILKAN
  // ==========================================================

  Future<void> _selesaikanSemuaAktif(List<Tugas> target) async {
    final daftarAktif = target.where((tugas) => !tugas.selesai).toList();
    final jumlah = daftarAktif.length;

    if (jumlah == 0) return;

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
          'Sebanyak $jumlah tugas aktif yang sedang ditampilkan akan '
          'ditandai selesai. Kamu masih bisa mengaktifkannya kembali satu per satu.',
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

    setState(() {
      for (final tugas in daftarAktif) {
        tugas.selesai = true;
      }
    });

    await _simpanTugas();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$jumlah tugas berhasil ditandai selesai.'),
      ),
    );
  }

  // ==========================================================
  // UBAH STATUS TUGAS
  // ==========================================================

  Future<void> _ubahStatus(Tugas tugas, bool selesai) async {
    setState(() {
      tugas.selesai = selesai;
    });

    await _simpanTugas();
  }

  // ==========================================================
  // WIDGET BRAND
  // ==========================================================

  Widget _brandMark({double size = 42}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF5B9BFF),
            kPrimaryDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332563EB),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Icon(
        Icons.checklist_rounded,
        color: Colors.white,
        size: size * 0.58,
      ),
    );
  }

  // ==========================================================
  // MENU SIDEBAR
  // ==========================================================

  Widget _menuItem({
    required IconData ikon,
    required String label,
    required int index,
    String? badge,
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
          onTap: () => _gantiHalaman(index),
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
        color: Colors.white,
        border: Border(
          right: BorderSide(color: kBorder),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                22, 24, 22, 26,
              ),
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
                color: const Color(0xFFF6F9FE),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kBorder),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: kPrimarySoft,
                    child: Text(
                      _nama.isNotEmpty
                          ? _nama[0].toUpperCase()
                          : 'U',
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
          color: Colors.white,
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
            Color(0xFF3984F7),
            Color(0xFF1746A2),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332563EB),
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
                        color: Colors.white.withValues(alpha: 0.16),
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
                          backgroundColor: Colors.white,
                          foregroundColor: kPrimaryDark,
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
        color: Colors.white,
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
                  color: Color(0xFFBBD2FF),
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
  // KARTU TUGAS
  // ==========================================================

  Widget _kartuTugas(Tugas tugas) {
    final date = _tanggalTugas(tugas);
    final priorityColor = warnaPrioritas(tugas.prioritas);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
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
                      Icon(
                        Icons.edit_outlined,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Text('Edit tugas'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'duplikat',
                  child: Row(
                    children: [
                      Icon(
                        Icons.copy_rounded,
                        size: 18,
                      ),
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
      backgroundColor: Colors.white,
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
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: kBorder),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: kText,
              ),
            ),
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

        // ------------------------------------------------------
        // TOMBOL HAPUS MASSAL
        // Hanya muncul saat terdapat tugas yang sudah selesai.
        // ------------------------------------------------------

        if (_jumlahSelesai > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3F3),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFFFDCDD),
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

        // ------------------------------------------------------
        // TOMBOL SELESAIKAN SEMUA TUGAS AKTIF YANG TERLIHAT
        // Hanya memengaruhi hasil pencarian dan filter saat ini.
        // ------------------------------------------------------

        if (tugasAktifTerlihat.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFBDE8D7),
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
        color: Colors.white,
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
                  color: const Color(0xFFFFF0F1),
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
                    side: const BorderSide(color: Color(0xFFBDE8D7)),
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
                  icon: const Icon(Icons.delete_forever_rounded, size: 18),
                  label: const Text('Hapus permanen'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed,
                    side: const BorderSide(color: Color(0xFFFFC9CD)),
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
            border: Border.all(color: const Color(0xFFD8E6FF)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: kPrimary, size: 20),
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
            subtitle: 'Tugas yang kamu hapus akan muncul di halaman ini.',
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
            color: Colors.white,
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
                color: Colors.white,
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

  Widget _kontenHalaman() {
    if (_sedangMuat) {
      return const Center(
        child: CircularProgressIndicator(
          color: kPrimary,
        ),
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
                    child: _kontenHalaman(),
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
            title: Row(
              children: [
                _brandMark(size: 36),
                const SizedBox(width: 10),
                const Text(
                  'ToDoList',
                  style: TextStyle(
                    color: kText,
                    fontWeight: FontWeight.w900,
                    fontSize: 19,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 17),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: kPrimarySoft,
                  child: Text(
                    _nama.isEmpty
                        ? 'U'
                        : _nama[0].toUpperCase(),
                    style: const TextStyle(
                      color: kPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: _kontenHalaman(),
          bottomNavigationBar: NavigationBar(
            height: 68,
            selectedIndex: _halaman,
            backgroundColor: Colors.white,
            indicatorColor: kPrimarySoft,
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