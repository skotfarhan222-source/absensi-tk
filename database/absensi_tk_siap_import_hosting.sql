-- =====================================================================
-- FILE SQL GABUNGAN SIAP IMPORT (HOSTING CPANEL / PHPMYADMIN)
-- Aplikasi E-ABSENSI TK - RA. Darussaadah
-- Cara pakai:
-- 1. Buat database kosong di cPanel -> buka phpMyAdmin -> klik database tersebut.
-- 2. Klik tab "Import" -> pilih file ini -> klik "Import / Go".
-- =====================================================================

SET NAMES utf8mb4;

-- 1. Tabel Users (Akun Kepala Sekolah / Admin & Guru)
CREATE TABLE IF NOT EXISTS users (
    id_user INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('admin', 'guru') NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Tabel API Tokens (Sesi Autentikasi Bearer Token)
CREATE TABLE IF NOT EXISTS api_tokens (
    id_token INT AUTO_INCREMENT PRIMARY KEY,
    id_user INT NOT NULL,
    token_hash CHAR(64) NOT NULL UNIQUE,
    expires_at DATETIME NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Tabel Guru
CREATE TABLE IF NOT EXISTS guru (
    id_guru INT AUTO_INCREMENT PRIMARY KEY,
    id_user INT NOT NULL UNIQUE,
    nama_guru VARCHAR(100) NOT NULL,
    no_hp VARCHAR(20),
    alamat TEXT,
    FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Tabel Kelas
CREATE TABLE IF NOT EXISTS kelas (
    id_kelas INT AUTO_INCREMENT PRIMARY KEY,
    nama_kelas VARCHAR(60) NOT NULL,
    id_guru INT NULL,
    keterangan TEXT,
    FOREIGN KEY (id_guru) REFERENCES guru(id_guru) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Tabel Siswa
CREATE TABLE IF NOT EXISTS siswa (
    id_siswa INT AUTO_INCREMENT PRIMARY KEY,
    nis VARCHAR(30) NOT NULL UNIQUE,
    nama_siswa VARCHAR(100) NOT NULL,
    jenis_kelamin ENUM('Laki-laki', 'Perempuan') NOT NULL,
    tanggal_lahir DATE NULL,
    nama_orang_tua VARCHAR(100),
    no_hp_orang_tua VARCHAR(20),
    id_kelas INT NOT NULL,
    INDEX idx_siswa_kelas (id_kelas),
    FOREIGN KEY (id_kelas) REFERENCES kelas(id_kelas)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Tabel Absensi Harian
CREATE TABLE IF NOT EXISTS absensi (
    id_absensi INT AUTO_INCREMENT PRIMARY KEY,
    id_kelas INT NOT NULL,
    tanggal DATE NOT NULL,
    id_user INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_absensi_kelas_tanggal (id_kelas, tanggal),
    INDEX idx_absensi_tanggal (tanggal),
    FOREIGN KEY (id_kelas) REFERENCES kelas(id_kelas),
    FOREIGN KEY (id_user) REFERENCES users(id_user)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Tabel Detail Absensi Siswa
CREATE TABLE IF NOT EXISTS detail_absensi (
    id_detail INT AUTO_INCREMENT PRIMARY KEY,
    id_absensi INT NOT NULL,
    id_siswa INT NOT NULL,
    status ENUM('Hadir', 'Izin', 'Sakit', 'Alpha') NOT NULL,
    keterangan TEXT,
    UNIQUE KEY uq_detail_siswa (id_absensi, id_siswa),
    FOREIGN KEY (id_absensi) REFERENCES absensi(id_absensi) ON DELETE CASCADE,
    FOREIGN KEY (id_siswa) REFERENCES siswa(id_siswa)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Tabel Kegiatan Harian
CREATE TABLE IF NOT EXISTS kegiatan_harian (
    id_kegiatan INT AUTO_INCREMENT PRIMARY KEY,
    id_kelas INT NOT NULL,
    id_guru INT NOT NULL,
    tanggal DATE NOT NULL,
    judul_kegiatan VARCHAR(150) NOT NULL,
    deskripsi TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_kegiatan_tanggal (tanggal),
    FOREIGN KEY (id_kelas) REFERENCES kelas(id_kelas),
    FOREIGN KEY (id_guru) REFERENCES guru(id_guru)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Tabel Dokumentasi Foto Kegiatan
CREATE TABLE IF NOT EXISTS dokumentasi (
    id_dokumentasi INT AUTO_INCREMENT PRIMARY KEY,
    id_kegiatan INT NOT NULL,
    nama_file VARCHAR(255) NOT NULL,
    deskripsi TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_kegiatan) REFERENCES kegiatan_harian(id_kegiatan) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Akun Kepala Sekolah (Admin) awal: admin123@gmail.com | Password: 12345678
INSERT IGNORE INTO users (nama, email, password, role)
VALUES (
    'Kepala Sekolah',
    'admin123@gmail.com',
    '$2y$10$HlaamD8BO6UybIms5K/XxuzNzvQXcKO715XyG8CAOo1jR.AzQN1Yq',
    'admin'
);
