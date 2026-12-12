
<?php
require_once __DIR__ . '/../../config/bootstrap.php';

require_method('POST');

// Ambil token
$token = bearer_token();

if ($token === '') {
    respond([
        'success' => false,
        'message' => 'Token tidak ditemukan'
    ], 401);
}

// Hapus token dari database
$stmt = $pdo->prepare(
    'DELETE FROM api_tokens WHERE token_hash = ?'
);

$stmt->execute([
    hash('sha256', $token)
]);

if ($stmt->rowCount() === 0) {
    respond([
        'success' => false,
        'message' => 'Token tidak valid atau sudah logout'
    ], 401);
}

respond([
    'success' => true,
    'message' => 'Logout berhasil'
]);
