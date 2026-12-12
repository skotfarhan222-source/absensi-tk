
<?php
require_once __DIR__ . '/../../config/bootstrap.php';

$user = current_user($pdo);
require_role($user, 'admin');

$method = $_SERVER['REQUEST_METHOD'];

// GET: Menampilkan semua data guru
if ($method === 'GET') {
    $stmt = $pdo->query(
        "SELECT
            g.id_guru,
            g.id_user,
            g.nama_guru,
            g.no_hp,
            g.alamat,
            u.email
         FROM guru g
         JOIN users u ON u.id_user = g.id_user
         ORDER BY g.id_guru DESC"
    );

    respond([
        'success' => true,
        'data' => $stmt->fetchAll()
    ]);
}

// POST: Menambahkan akun dan profil guru
if ($method === 'POST') {
    $d = json_input();

    $nama = trim((string)($d['nama_guru'] ?? ''));
    $email = strtolower(trim((string)($d['email'] ?? '')));
    $password = (string)($d['password'] ?? '');
    $noHp = trim((string)($d['no_hp'] ?? ''));
    $alamat = trim((string)($d['alamat'] ?? ''));

    if (
        $nama === '' ||
        strlen($nama) > 100 ||
        !filter_var($email, FILTER_VALIDATE_EMAIL) ||
        strlen($email) > 120 ||
        strlen($password) < 8 ||
        strlen($noHp) > 20
    ) {
        respond([
            'success' => false,
            'message' => 'Data guru tidak valid. Periksa nama, email, password minimal 8 karakter, dan nomor HP.'
        ], 422);
    }

    try {
        $pdo->beginTransaction();

        $stmt = $pdo->prepare(
            "INSERT INTO users (nama, email, password, role)
             VALUES (?, ?, ?, 'guru')"
        );

        $stmt->execute([
            $nama,
            $email,
            password_hash($password, PASSWORD_DEFAULT)
        ]);

        $idUser = (int)$pdo->lastInsertId();

        $stmt = $pdo->prepare(
            "INSERT INTO guru (id_user, nama_guru, no_hp, alamat)
             VALUES (?, ?, ?, ?)"
        );

        $stmt->execute([
            $idUser,
            $nama,
            $noHp !== '' ? $noHp : null,
            $alamat !== '' ? $alamat : null
        ]);

        $pdo->commit();

        respond([
            'success' => true,
            'message' => 'Guru berhasil ditambahkan',
            'id_guru' => (int)$pdo->lastInsertId()
        ]);

    } catch (PDOException $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }

        error_log('Tambah guru gagal: ' . $e->getMessage());

        if ($e->getCode() === '23000') {
            respond([
                'success' => false,
                'message' => 'Email sudah digunakan atau data melanggar aturan database'
            ], 409);
        }

        respond([
            'success' => false,
            'message' => 'Terjadi kesalahan saat menambahkan guru'
        ], 500);
    }
}

// PUT: Memperbarui data guru
if ($method === 'PUT') {
    $d = json_input();

    $id = positive_int($d['id_guru'] ?? 0);
    $nama = trim((string)($d['nama_guru'] ?? ''));
    $noHp = trim((string)($d['no_hp'] ?? ''));
    $alamat = trim((string)($d['alamat'] ?? ''));

    if (
        !$id ||
        $nama === '' ||
        strlen($nama) > 100 ||
        strlen($noHp) > 20
    ) {
        respond([
            'success' => false,
            'message' => 'Data guru tidak valid'
        ], 422);
    }

    $stmt = $pdo->prepare(
        'SELECT id_user FROM guru WHERE id_guru = ?'
    );
    $stmt->execute([$id]);
    $guru = $stmt->fetch();

    if (!$guru) {
        respond([
            'success' => false,
            'message' => 'Guru tidak ditemukan'
        ], 404);
    }

    try {
        $pdo->beginTransaction();

        $stmt = $pdo->prepare(
            'UPDATE guru
             SET nama_guru = ?, no_hp = ?, alamat = ?
             WHERE id_guru = ?'
        );

        $stmt->execute([
            $nama,
            $noHp !== '' ? $noHp : null,
            $alamat !== '' ? $alamat : null,
            $id
        ]);

        $stmt = $pdo->prepare(
            'UPDATE users SET nama = ? WHERE id_user = ?'
        );

        $stmt->execute([
            $nama,
            $guru['id_user']
        ]);

        $pdo->commit();

        respond([
            'success' => true,
            'message' => 'Data guru berhasil diperbarui'
        ]);

    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }

        error_log('Update guru gagal: ' . $e->getMessage());

        respond([
            'success' => false,
            'message' => 'Data guru gagal diperbarui'
        ], 500);
    }
}

// DELETE: Menghapus guru
if ($method === 'DELETE') {
    $id = positive_int($_GET['id'] ?? 0);

    if (!$id) {
        respond([
            'success' => false,
            'message' => 'ID guru tidak valid'
        ], 422);
    }

    $stmt = $pdo->prepare(
        'SELECT id_user FROM guru WHERE id_guru = ?'
    );
    $stmt->execute([$id]);
    $guru = $stmt->fetch();

    if (!$guru) {
        respond([
            'success' => false,
            'message' => 'Guru tidak ditemukan'
        ], 404);
    }

    // Cegah penghapusan jika guru masih memiliki kegiatan
    $stmt = $pdo->prepare(
        'SELECT COUNT(*) FROM kegiatan_harian WHERE id_guru = ?'
    );
    $stmt->execute([$id]);

    if ((int)$stmt->fetchColumn() > 0) {
        respond([
            'success' => false,
            'message' => 'Guru masih memiliki riwayat kegiatan dan tidak dapat dihapus'
        ], 409);
    }

    try {
        $stmt = $pdo->prepare(
            'DELETE FROM users WHERE id_user = ?'
        );

        $stmt->execute([$guru['id_user']]);

        respond([
            'success' => true,
            'message' => 'Guru berhasil dihapus'
        ]);

    } catch (Throwable $e) {
        error_log('Hapus guru gagal: ' . $e->getMessage());

        respond([
            'success' => false,
            'message' => 'Guru tidak dapat dihapus karena masih memiliki relasi data'
        ], 409);
    }
}

respond([
    'success' => false,
    'message' => 'Method tidak diizinkan'
], 405);
