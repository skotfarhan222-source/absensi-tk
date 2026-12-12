
<?php
require_once __DIR__ . '/../../config/bootstrap.php';

$user = current_user($pdo);

// Hanya admin dan guru yang boleh menggunakan API absensi.
require_role($user, 'admin', 'guru');

$method = $_SERVER['REQUEST_METHOD'];

/**
 * Memastikan tanggal menggunakan format YYYY-MM-DD
 * dan merupakan tanggal kalender yang valid.
 */
function valid_date($date): bool
{
    if (!is_string($date)) {
        return false;
    }

    $parsed = DateTimeImmutable::createFromFormat('!Y-m-d', $date);

    return $parsed !== false
        && $parsed->format('Y-m-d') === $date;
}

/**
 * Mengambil ID guru berdasarkan akun yang sedang login.
 */
function get_teacher_id(PDO $pdo, int $userId): ?int
{
    $stmt = $pdo->prepare(
        'SELECT id_guru FROM guru WHERE id_user = ?'
    );

    $stmt->execute([$userId]);

    $result = $stmt->fetch();

    return $result ? (int) $result['id_guru'] : null;
}

/**
 * Memastikan guru memiliki akses ke kelas tersebut.
 */
function teacher_can_access_class(
    PDO $pdo,
    int $teacherId,
    int $classId
): bool {
    $stmt = $pdo->prepare(
        'SELECT id_kelas
         FROM kelas
         WHERE id_kelas = ? AND id_guru = ?'
    );

    $stmt->execute([$classId, $teacherId]);

    return (bool) $stmt->fetch();
}

// =========================
// GET: MELIHAT DATA ABSENSI
// =========================

if ($method === 'GET') {

    $tanggal = $_GET['tanggal'] ?? date('Y-m-d');

    if (!valid_date($tanggal)) {
        respond([
            'success' => false,
            'message' => 'Format tanggal tidak valid. Gunakan YYYY-MM-DD.'
        ], 422);
    }

    $kelas = 0;

    if (isset($_GET['id_kelas']) && $_GET['id_kelas'] !== '') {
        $kelas = positive_int($_GET['id_kelas']);

        if (!$kelas) {
            respond([
                'success' => false,
                'message' => 'ID kelas tidak valid.'
            ], 422);
        }
    }

    $sql = "
        SELECT
            a.id_absensi,
            a.tanggal,
            a.id_kelas,
            k.nama_kelas,
            COALESCE(SUM(d.status = 'Hadir'), 0) AS hadir,
            COALESCE(SUM(d.status = 'Izin'), 0) AS izin,
            COALESCE(SUM(d.status = 'Sakit'), 0) AS sakit,
            COALESCE(SUM(d.status = 'Alpha'), 0) AS alpha
        FROM absensi a
        INNER JOIN kelas k
            ON k.id_kelas = a.id_kelas
        LEFT JOIN detail_absensi d
            ON d.id_absensi = a.id_absensi
        WHERE a.tanggal = ?
    ";

    $params = [$tanggal];

    // Filter kelas jika diminta.
    if ($kelas) {
        $sql .= " AND a.id_kelas = ?";
        $params[] = $kelas;
    }

    // Guru hanya dapat melihat kelas tugasnya.
    if ($user['role'] === 'guru') {

        $teacherId = get_teacher_id(
            $pdo,
            (int) $user['id_user']
        );

        if (!$teacherId) {
            respond([
                'success' => true,
                'data' => []
            ]);
        }

        $sql .= " AND k.id_guru = ?";
        $params[] = $teacherId;
    }

    $sql .= "
        GROUP BY
            a.id_absensi,
            a.tanggal,
            a.id_kelas,
            k.nama_kelas
        ORDER BY k.nama_kelas
    ";

    try {
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);

        respond([
            'success' => true,
            'data' => $stmt->fetchAll()
        ]);

    } catch (Throwable $e) {

        error_log('API ABSENSI GET: ' . $e->getMessage());

        respond([
            'success' => false,
            'message' => 'Gagal mengambil data absensi.'
        ], 500);
    }
}

// =========================
// POST: MENYIMPAN ABSENSI
// =========================

if ($method === 'POST') {

    $data = json_input();

    $kelas = positive_int($data['id_kelas'] ?? 0);
    $tanggal = $data['tanggal'] ?? date('Y-m-d');
    $items = $data['siswa'] ?? [];

    if (!$kelas) {
        respond([
            'success' => false,
            'message' => 'ID kelas wajib diisi.'
        ], 422);
    }

    if (!valid_date($tanggal)) {
        respond([
            'success' => false,
            'message' => 'Format tanggal tidak valid.'
        ], 422);
    }

    $todayStr = date('Y-m-d');
    $minDateStr = date('Y-m-d', strtotime('-1 year'));
    if ($tanggal > $todayStr || $tanggal < $minDateStr) {
        respond([
            'success' => false,
            'message' => 'Tanggal absensi tidak boleh lebih dari 1 tahun ke belakang atau melebihi hari ini.'
        ], 422);
    }

    if (!is_array($items) || count($items) === 0) {
        respond([
            'success' => false,
            'message' => 'Daftar absensi siswa wajib diisi.'
        ], 422);
    }

    // Guru harus memiliki profil guru.
    $teacherId = null;

    if ($user['role'] === 'guru') {

        $teacherId = get_teacher_id(
            $pdo,
            (int) $user['id_user']
        );

        if (!$teacherId) {
            respond([
                'success' => false,
                'message' => 'Profil guru tidak ditemukan.'
            ], 403);
        }

        // Guru hanya boleh mengisi absensi kelas tugasnya.
        if (!teacher_can_access_class(
            $pdo,
            $teacherId,
            $kelas
        )) {
            respond([
                'success' => false,
                'message' => 'Anda tidak memiliki akses ke kelas ini.'
            ], 403);
        }
    }

    // Validasi semua data siswa sebelum transaksi.
    $allowedStatuses = [
        'Hadir',
        'Izin',
        'Sakit',
        'Alpha'
    ];

    $validatedItems = [];
    $seenStudents = [];

    foreach ($items as $item) {

        if (!is_array($item)) {
            respond([
                'success' => false,
                'message' => 'Format data siswa tidak valid.'
            ], 422);
        }

        $studentId = positive_int($item['id_siswa'] ?? 0);
        $status = $item['status'] ?? '';

        if (!$studentId) {
            respond([
                'success' => false,
                'message' => 'ID siswa tidak valid.'
            ], 422);
        }

        if (!in_array($status, $allowedStatuses, true)) {
            respond([
                'success' => false,
                'message' => 'Status absensi tidak valid.'
            ], 422);
        }

        // Mencegah satu siswa dikirim lebih dari sekali.
        if (isset($seenStudents[$studentId])) {
            respond([
                'success' => false,
                'message' => 'Terdapat ID siswa duplikat.'
            ], 422);
        }

        $seenStudents[$studentId] = true;

        $keterangan = $item['keterangan'] ?? null;

        if ($keterangan !== null && !is_string($keterangan)) {
            respond([
                'success' => false,
                'message' => 'Keterangan absensi tidak valid.'
            ], 422);
        }

        $validatedItems[] = [
            'id_siswa' => $studentId,
            'status' => $status,
            'keterangan' => $keterangan !== null
                ? trim($keterangan)
                : null
        ];
    }

    try {

        $pdo->beginTransaction();

        // Pastikan kelas tersedia.
        $classCheck = $pdo->prepare(
            'SELECT id_kelas FROM kelas WHERE id_kelas = ?'
        );

        $classCheck->execute([$kelas]);

        if (!$classCheck->fetch()) {
            $pdo->rollBack();

            respond([
                'success' => false,
                'message' => 'Kelas tidak ditemukan.'
            ], 404);
        }

        // Buat absensi baru atau gunakan absensi yang sudah ada.
        $attendance = $pdo->prepare("
            INSERT INTO absensi (id_kelas, tanggal, id_user)
            VALUES (?, ?, ?)
            ON DUPLICATE KEY UPDATE
                id_absensi = LAST_INSERT_ID(id_absensi),
                id_user = VALUES(id_user)
        ");

        $attendance->execute([
            $kelas,
            $tanggal,
            $user['id_user']
        ]);

        $attendanceId = (int) $pdo->lastInsertId();

        // Pastikan siswa benar-benar anggota kelas tersebut.
        $studentCheck = $pdo->prepare(
            'SELECT id_siswa
             FROM siswa
             WHERE id_siswa = ? AND id_kelas = ?'
        );

        $saveDetail = $pdo->prepare("
            INSERT INTO detail_absensi
                (id_absensi, id_siswa, status, keterangan)
            VALUES (?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE
                status = VALUES(status),
                keterangan = VALUES(keterangan)
        ");

        foreach ($validatedItems as $item) {

            $studentCheck->execute([
                $item['id_siswa'],
                $kelas
            ]);

            if (!$studentCheck->fetch()) {
                throw new InvalidArgumentException(
                    'Siswa bukan anggota kelas yang dipilih.'
                );
            }

            $saveDetail->execute([
                $attendanceId,
                $item['id_siswa'],
                $item['status'],
                $item['keterangan']
            ]);
        }

        $pdo->commit();

        respond([
            'success' => true,
            'message' => 'Absensi berhasil disimpan.'
        ]);

    } catch (InvalidArgumentException $e) {

        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }

        respond([
            'success' => false,
            'message' => $e->getMessage()
        ], 422);

    } catch (Throwable $e) {

        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }

        error_log('API ABSENSI POST: ' . $e->getMessage());

        respond([
            'success' => false,
            'message' => 'Terjadi kesalahan saat menyimpan absensi.'
        ], 500);
    }
}

// Method selain GET dan POST ditolak.
respond([
    'success' => false,
    'message' => 'Method tidak diizinkan.'
], 405);
