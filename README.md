# ABSENSI-TK

Starter project aplikasi absensi dan laporan kegiatan harian siswa TK.

## Teknologi
- Flutter (Android)
- PHP Native + PDO
- MySQL / XAMPP
- REST API JSON

## 1. Backend
Salin folder `backend` ke:
`C:\xampp\htdocs\ABSENSI-TK\backend`

Aktifkan Apache dan MySQL dari XAMPP. Import `database/absensi_tk.sql` melalui phpMyAdmin.

Sesuaikan `backend/config/database.php` jika username/password MySQL berbeda.

Buka:
`http://localhost/ABSENSI-TK/backend/`

Buat akun admin satu kali dengan membuka:
`http://localhost/ABSENSI-TK/backend/setup_admin.php`

Akun awal:
- Email: admin@absensitk.com
- Password: Admin123!

Setelah berhasil, hapus `setup_admin.php`.

## 2. Flutter
Folder `flutter_app` berisi source Flutter. Jika ingin membuat folder platform Android lengkap:
```bash
cd flutter_app
flutter create .
flutter pub get
```

Periksa `lib/config/api_config.dart`.
- Android Emulator: `http://10.0.2.2/ABSENSI-TK/backend`
- HP fisik: gunakan IP LAN komputer, misalnya `http://192.168.1.10/ABSENSI-TK/backend`

Untuk pengujian HTTP lokal Android, template ini mengaktifkan cleartext traffic melalui `android/app/src/main/AndroidManifest.xml` setelah menjalankan `flutter create .`. Jangan gunakan HTTP tanpa TLS untuk deployment publik.

Jalankan:
```bash
flutter run
```

## Fitur yang tersedia dalam starter
- Login admin/guru dengan password hash dan token bearer
- CRUD guru, kelas, siswa (endpoint backend)
- Pencatatan absensi per kelas/tanggal
- Laporan kegiatan dan upload dokumentasi
- Rekap absensi
- Flutter: login, dashboard, daftar data siswa, form absensi, kegiatan, dan rekap sederhana

## Catatan keamanan dan pengembangan
Ini starter untuk pembelajaran/prototipe. Sebelum dipakai di sekolah:
- Pasang HTTPS.
- Ganti secret token dan kredensial database.
- Batasi CORS ke domain aplikasi yang benar.
- Terapkan kebijakan backup, privasi data anak, dan izin orang tua untuk foto.
- Tambahkan pagination, audit log, validasi lebih ketat, dan pengujian.
