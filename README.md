# ToDoList

Aplikasi manajemen tugas berbasis Flutter
yang dirancang untuk membantu pengguna
mengelola aktivitas sehari-hari.

## Fitur
- Login dan registrasi pengguna
- Dashboard produktivitas
- Tambah, edit, dan hapus tugas
- Kategori tugas
- Prioritas tugas
- Kalender aktivitas
- Papan catatan
- Penyimpanan lokal menggunakan SharedPreferences

## Teknologi
- Flutter
- Dart
- SharedPreferences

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
- Menyimpan data Sampah menggunakan SharedPreferences.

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

Fitur Recycle Bin telah diuji secara manual pada perangkat Android dan browser Chrome.

Pengujian meliputi:
- Memindahkan tugas ke Sampah.
- Memulihkan tugas yang dihapus.
- Menghapus tugas secara permanen.
- Mengosongkan seluruh isi Sampah.

Pemeriksaan kode menggunakan flutter analyze menghasilkan No issues found!
## Panduan Penggunaan

Berikut langkah-langkah menggunakan aplikasi ToDoList:

1. Registrasi akun menggunakan username dan password.
2. Login menggunakan akun yang telah dibuat.
3. Tambahkan tugas melalui tombol tambah tugas.
4. Isi judul, kategori, prioritas, tanggal target, dan catatan.
5. Edit tugas apabila terdapat perubahan informasi.
6. Tandai tugas sebagai selesai setelah dikerjakan.
7. Hapus tugas untuk memindahkannya ke Recycle Bin.
8. Pulihkan tugas atau hapus secara permanen melalui menu Sampah.

### Penyimpanan Data

Aplikasi menggunakan SharedPreferences untuk menyimpan data secara lokal.
Data akun dan tugas tersimpan pada perangkat atau lingkungan aplikasi yang digunakan.
Data belum tersinkronisasi secara otomatis antarperangkat.
