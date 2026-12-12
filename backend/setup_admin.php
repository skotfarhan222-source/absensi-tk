<?php
require_once __DIR__ . '/config/database.php';
header('Content-Type: text/plain; charset=utf-8');
$check = $pdo->prepare('SELECT id_user FROM users WHERE email=?');
$check->execute(['admin@absensitk.com']);
if ($check->fetch()) { exit("Admin sudah ada. Hapus file setup_admin.php."); }
$stmt = $pdo->prepare('INSERT INTO users(nama,email,password,role) VALUES(?,?,?,?)');
$stmt->execute(['Administrator','admin@absensitk.com',password_hash('Admin123!', PASSWORD_DEFAULT),'admin']);
echo "Admin berhasil dibuat. Email: admin@absensitk.com | Password: Admin123!\\nHapus file setup_admin.php sekarang.";
