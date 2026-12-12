
CREATE DATABASE IF NOT EXISTS absensi_tk_release
CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE absensi_tk_release;

CREATE TABLE IF NOT EXISTS users (
    id_user INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('admin','guru') NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS guru (
    id_guru INT AUTO_INCREMENT PRIMARY KEY,
    id_user INT NOT NULL UNIQUE,
    nama_guru VARCHAR(100) NOT NULL,
    no_hp VARCHAR(20),
    alamat TEXT,
    FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS kelas (
    id_kelas INT AUTO_INCREMENT PRIMARY KEY,
    nama_kelas VARCHAR(60) NOT NULL,
    id_guru INT NULL,
    keterangan TEXT,
    FOREIGN KEY (id_guru) REFERENCES guru(id_guru) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS siswa (
    id_siswa INT AUTO_INCREMENT PRIMARY KEY,
    nis VARCHAR(30) NOT NULL UNIQUE,
    nama_siswa VARCHAR(100) NOT NULL,
    jenis_kelamin ENUM('Laki-laki','Perempuan') NOT NULL,
    tanggal_lahir DATE NULL,
    nama_orang_tua VARCHAR(100),
    no_hp_orang_tua VARCHAR(20),
    id_kelas INT NOT NULL,
    FOREIGN KEY (id_kelas) REFERENCES kelas(id_kelas)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS absensi (
    id_absensi INT AUTO_INCREMENT PRIMARY KEY,
    id_kelas INT NOT NULL,
    tanggal DATE NOT NULL,
    id_user INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_absensi_kelas_tanggal (id_kelas,tanggal),
    FOREIGN KEY (id_kelas) REFERENCES kelas(id_kelas),
    FOREIGN KEY (id_user) REFERENCES users(id_user)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS detail_absensi (
    id_detail INT AUTO_INCREMENT PRIMARY KEY,
    id_absensi INT NOT NULL,
    id_siswa INT NOT NULL,
    status ENUM('Hadir','Izin','Sakit','Alpha') NOT NULL,
    keterangan TEXT,
    UNIQUE KEY uq_detail_siswa (id_absensi,id_siswa),
    FOREIGN KEY (id_absensi) REFERENCES absensi(id_absensi) ON DELETE CASCADE,
    FOREIGN KEY (id_siswa) REFERENCES siswa(id_siswa)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS kegiatan_harian (
    id_kegiatan INT AUTO_INCREMENT PRIMARY KEY,
    id_kelas INT NOT NULL,
    id_guru INT NOT NULL,
    tanggal DATE NOT NULL,
    judul_kegiatan VARCHAR(150) NOT NULL,
    deskripsi TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_kelas) REFERENCES kelas(id_kelas),
    FOREIGN KEY (id_guru) REFERENCES guru(id_guru)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dokumentasi (
    id_dokumentasi INT AUTO_INCREMENT PRIMARY KEY,
    id_kegiatan INT NOT NULL,
    nama_file VARCHAR(255) NOT NULL,
    deskripsi TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_kegiatan) REFERENCES kegiatan_harian(id_kegiatan) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_siswa_kelas ON siswa(id_kelas);
CREATE INDEX idx_absensi_tanggal ON absensi(tanggal);
CREATE INDEX idx_kegiatan_tanggal ON kegiatan_harian(tanggal);
