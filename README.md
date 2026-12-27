# ToDoList

Nama:Ananda Raehan Permana
NIM:701240116
Kelas:5D Sistem Informasi

Aplikasi manajemen tugas berbasis Flutter yang dirancang untuk membantu pengguna
mengelola aktivitas sehari-hari.

## Fitur
- Login dan registrasi pengguna
- Lupa password / reset password melalui email
- Dashboard produktivitas
- Tambah, edit, dan hapus tugas
- Kategori tugas
- Prioritas tugas
- Kalender aktivitas
- Papan catatan
- Subtask / checklist
- Focus Mode (Pomodoro)
- Notifikasi dan pengingat tugas
- Statistik produktivitas dan gamifikasi
- Tips produktivitas harian
- Salin ringkasan tugas hari ini
- Navigasi dan kartu dengan animasi interaktif
- Tampilan responsif untuk Android dan web
- Recycle Bin (Sampah)

## Teknologi
- Flutter
- Dart
- Firebase Authentication
- Cloud Firestore
- SharedPreferences (penyimpanan lokal)
- flutter_local_notifications

## Pengembang
Ananda Raehan Permana
701240116

## Fitur Recycle Bin
Aplikasi ToDoList menyediakan fitur Recycle Bin untuk mengelola tugas yang dihapus.

Fitur yang tersedia:
- Memindahkan tugas yang dihapus ke Sampah.
- Memulihkan tugas yang sudah dihapus.
- Menghapus tugas secara permanen.
- Mengosongkan seluruh isi Sampah.

## Screenshot Aplikasi

| Beranda | Catatan | Focus Mode |
|---|---|---|
| <img src="screenshots/beranda.jpeg" width="250"> | <img src="screenshots/catatan.jpeg" width="250"> | <img src="screenshots/focus_mode.jpeg" width="250"> |

| Kalender | Login | Register |
|---|---|---|
| <img src="screenshots/kalender.jpeg" width="250"> | <img src="screenshots/login.jpeg" width="250"> | <img src="screenshots/register.jpeg" width="250"> |

| Sampah | Splash Screen | Tambah Tugas |
|---|---|---|
| <img src="screenshots/sampah.jpeg" width="250"> | <img src="screenshots/splashscreen.jpeg" width="250"> | <img src="screenshots/tambah_tugas.jpeg" width="250"> |

| Tugas | | |
|---|---|---|
| <img src="screenshots/tugas.jpeg" width="250"> | | |

## Cara Menjalankan Aplikasi
Pastikan Flutter SDK sudah terpasang di komputer.

1. Clone repository:
   git clone https://github.com/anandaraehanpermana-tech/my_todolist.git

2. Masuk ke folder proyek:
   cd my_todolist

3. Instal dependensi:
   flutter pub get

4. Jalankan aplikasi:
   flutter run

Pastikan perangkat Android atau emulator sudah terhubung sebelum menjalankan aplikasi.

## Hasil Pengujian
Fitur aplikasi telah diuji secara manual pada perangkat Android dan browser Chrome.

Pemeriksaan kode menggunakan `flutter analyze` menghasilkan `No issues found!`.

## Panduan Penggunaan
Berikut langkah-langkah menggunakan aplikasi ToDoList:

1. Registrasi akun menggunakan email, username, dan password.
2. Login menggunakan akun yang telah dibuat.
3. Tambahkan tugas melalui tombol tambah tugas.
4. Isi judul, kategori, prioritas, tanggal target, dan catatan.
5. Edit tugas apabila terdapat perubahan informasi.
6. Tandai tugas sebagai selesai setelah dikerjakan.
7. Hapus tugas untuk memindahkannya ke Recycle Bin.
8. Pulihkan tugas atau hapus secara permanen melalui menu Sampah.

git clone [link repository]
cd [nama folder]
flutter pub get
flutter run

### Penyimpanan Data
Aplikasi menggunakan Firebase Authentication dan Cloud Firestore untuk data akun
serta tugas. Data lokal seperti profil dan pengaturan aplikasi disimpan menggunakan
SharedPreferences. Data akun dan tugas tersinkronisasi melalui Firebase.
