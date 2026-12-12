
<?php
require_once __DIR__ . '/../../config/bootstrap.php';

$user = current_user($pdo);
$method = $_SERVER['REQUEST_METHOD'];

// GET: daftar kegiatan
if ($method === 'GET') {
    $sql = "SELECT kh.*, k.nama_kelas, g.nama_guru
            FROM kegiatan_harian kh
            JOIN kelas k ON k.id_kelas = kh.id_kelas
            JOIN guru g ON g.id_guru = kh.id_guru";

    $params = [];

    if ($user['role'] === 'guru') {
        $q = $pdo->prepare(
            'SELECT id_guru FROM guru WHERE id_user = ?'
        );
        $q->execute([$user['id_user']]);
        $guru = $q->fetch();

        if (!$guru) {
            respond(['success' => true, 'data' => []]);
        }

        $sql .= " WHERE kh.id_guru = ?";
        $params[] = $guru['id_guru'];
    }

    $sql .= " ORDER BY kh.tanggal DESC, kh.id_kegiatan DESC";

    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $rows = $stmt->fetchAll();

    if (!empty($rows)) {
        $docStmt = $pdo->prepare(
            'SELECT id_dokumentasi, nama_file, deskripsi, created_at
             FROM dokumentasi
             WHERE id_kegiatan = ?
             ORDER BY id_dokumentasi ASC'
        );
        foreach ($rows as &$row) {
            $docStmt->execute([$row['id_kegiatan']]);
            $docs = $docStmt->fetchAll();
            $formattedDocs = [];
            foreach ($docs as $d) {
                $formattedDocs[] = [
                    'id_dokumentasi' => $d['id_dokumentasi'],
                    'nama_file' => $d['nama_file'],
                    'file' => 'uploads/kegiatan/' . $d['nama_file'],
                    'deskripsi' => $d['deskripsi'],
                    'created_at' => $d['created_at'],
                ];
            }
            $row['dokumentasi'] = $formattedDocs;
            if (!empty($docs)) {
                $row['nama_file'] = $docs[0]['nama_file'];
            }
        }
        unset($row);
    }

    respond([
        'success' => true,
        'data' => $rows
    ]);
}

// Hanya admin dan guru yang boleh mengelola kegiatan
require_role($user, 'admin', 'guru');

if ($method === 'POST') {
    $d = json_input();

    $kelas = positive_int($d['id_kelas'] ?? 0);
    $judul = trim((string)($d['judul_kegiatan'] ?? ''));
    $desc = trim((string)($d['deskripsi'] ?? ''));
    $tanggal = trim((string)($d['tanggal'] ?? date('Y-m-d')));

    if (
        !$kelas ||
        $judul === '' ||
        strlen($judul) > 150 ||
        $desc === ''
    ) {
        respond([
            'success' => false,
            'message' => 'Data kegiatan belum lengkap atau tidak valid'
        ], 422);
    }

    // Validasi tanggal
    $date = DateTime::createFromFormat('!Y-m-d', $tanggal);

    if (!$date || $date->format('Y-m-d') !== $tanggal) {
        respond([
            'success' => false,
            'message' => 'Format tanggal harus YYYY-MM-DD'
        ], 422);
    }

    // Tentukan guru berdasarkan akun
    if ($user['role'] === 'guru') {
        $q = $pdo->prepare(
            'SELECT id_guru FROM guru WHERE id_user = ?'
        );
        $q->execute([$user['id_user']]);
        $guru = $q->fetch();

        if (!$guru) {
            respond([
                'success' => false,
                'message' => 'Profil guru tidak ditemukan'
            ], 403);
        }

        $gid = (int)$guru['id_guru'];

        // Guru hanya dapat membuat kegiatan di kelas tugasnya
        $check = $pdo->prepare(
            'SELECT id_kelas FROM kelas
             WHERE id_kelas = ? AND id_guru = ?'
        );
        $check->execute([$kelas, $gid]);

        if (!$check->fetch()) {
            respond([
                'success' => false,
                'message' => 'Bukan kelas tugas Anda'
            ], 403);
        }

    } else {
        $gid = positive_int($d['id_guru'] ?? 0);

        if (!$gid) {
            respond([
                'success' => false,
                'message' => 'Guru wajib dipilih'
            ], 422);
        }

        $check = $pdo->prepare(
            'SELECT id_guru FROM guru WHERE id_guru = ?'
        );
        $check->execute([$gid]);

        if (!$check->fetch()) {
            respond([
                'success' => false,
                'message' => 'Guru tidak ditemukan'
            ], 404);
        }
    }

    // Pastikan kelas tersedia
    $check = $pdo->prepare(
        'SELECT id_kelas FROM kelas WHERE id_kelas = ?'
    );
    $check->execute([$kelas]);

    if (!$check->fetch()) {
        respond([
            'success' => false,
            'message' => 'Kelas tidak ditemukan'
        ], 404);
    }

    // Simpan kegiatan
    $stmt = $pdo->prepare(
        'INSERT INTO kegiatan_harian
        (id_kelas, id_guru, tanggal, judul_kegiatan, deskripsi)
        VALUES (?, ?, ?, ?, ?)'
    );

    $stmt->execute([
        $kelas,
        $gid,
        $tanggal,
        $judul,
        $desc
    ]);

    respond([
        'success' => true,
        'message' => 'Kegiatan berhasil disimpan',
        'id_kegiatan' => (int)$pdo->lastInsertId()
    ]);
}

respond([
    'success' => false,
    'message' => 'Method tidak diizinkan'
], 405);
