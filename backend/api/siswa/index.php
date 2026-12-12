
<?php
require_once __DIR__ . '/../../config/bootstrap.php';

$user = current_user($pdo);
require_role($user, 'admin', 'guru');

$method = $_SERVER['REQUEST_METHOD'];

// Validasi tanggal lahir.
function valid_student_date($date): bool
{
    if (!is_string($date)) {
        return false;
    }

    $parsed = DateTimeImmutable::createFromFormat('!Y-m-d', $date);

    return $parsed !== false
        && $parsed->format('Y-m-d') === $date;
}

// =========================
// GET: MELIHAT DATA SISWA
// =========================

if ($method === 'GET') {

    $sql = "
        SELECT
            s.*,
            k.nama_kelas
        FROM siswa s
        INNER JOIN kelas k
            ON k.id_kelas = s.id_kelas
    ";

    $params = [];

    // Guru hanya melihat siswa kelas tugasnya.
    if ($user['role'] === 'guru') {

        $stmt = $pdo->prepare(
            'SELECT id_guru FROM guru WHERE id_user = ?'
        );

        $stmt->execute([$user['id_user']]);

        $teacher = $stmt->fetch();

        if (!$teacher) {
            respond([
                'success' => true,
                'data' => []
            ]);
        }

        $sql .= " WHERE k.id_guru = ?";
        $params[] = $teacher['id_guru'];
    }

    $sql .= " ORDER BY s.nama_siswa";

    try {

        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);

        respond([
            'success' => true,
            'data' => $stmt->fetchAll()
        ]);

    } catch (Throwable $e) {

        error_log('API SISWA GET: ' . $e->getMessage());

        respond([
            'success' => false,
            'message' => 'Gagal mengambil data siswa.'
        ], 500);
    }
}

// Selain GET, hanya Admin yang boleh mengelola siswa.
require_role($user, 'admin');

if (!in_array($method, ['POST', 'PUT', 'DELETE'], true)) {
    respond([
        'success' => false,
        'message' => 'Method tidak diizinkan.'
    ], 405);
}

// =========================
// DELETE: MENGHAPUS SISWA
// =========================

if ($method === 'DELETE') {

    $id = positive_int($_GET['id'] ?? 0);

    if (!$id) {
        respond([
            'success' => false,
            'message' => 'ID siswa tidak valid.'
        ], 422);
    }

    try {

        $check = $pdo->prepare(
            'SELECT id_siswa FROM siswa WHERE id_siswa = ?'
        );

        $check->execute([$id]);

        if (!$check->fetch()) {
            respond([
                'success' => false,
                'message' => 'Siswa tidak ditemukan.'
            ], 404);
        }

        $delete = $pdo->prepare(
            'DELETE FROM siswa WHERE id_siswa = ?'
        );

        $delete->execute([$id]);

        respond([
            'success' => true,
            'message' => 'Siswa berhasil dihapus.'
        ]);

    } catch (PDOException $e) {

        error_log('API SISWA DELETE: ' . $e->getMessage());

        if ($e->getCode() === '23000') {
            respond([
                'success' => false,
                'message' => 'Siswa tidak dapat dihapus karena masih memiliki riwayat absensi atau data terkait.'
            ], 409);
        }

        respond([
            'success' => false,
            'message' => 'Gagal menghapus siswa.'
        ], 500);

    } catch (Throwable $e) {

        error_log('API SISWA DELETE: ' . $e->getMessage());

        respond([
            'success' => false,
            'message' => 'Terjadi kesalahan saat menghapus siswa.'
        ], 500);
    }
}

// =========================
// POST / PUT: SIMPAN SISWA
// =========================

$data = json_input();

$nis = trim($data['nis'] ?? '');
$nama = trim($data['nama_siswa'] ?? '');
$jenisKelamin = $data['jenis_kelamin'] ?? '';
$kelas = positive_int($data['id_kelas'] ?? 0);

$tanggalLahir = $data['tanggal_lahir'] ?? null;
$namaOrangTua = $data['nama_orang_tua'] ?? null;
$noHpOrangTua = $data['no_hp_orang_tua'] ?? null;

// Validasi data utama.
if (
    $nis === '' ||
    $nama === '' ||
    !$kelas ||
    !in_array($jenisKelamin, ['Laki-laki', 'Perempuan'], true)
) {
    respond([
        'success' => false,
        'message' => 'NIS, nama, jenis kelamin, dan kelas wajib diisi.'
    ], 422);
}

// Validasi tanggal lahir.
if (
    $tanggalLahir !== null &&
    $tanggalLahir !== '' &&
    !valid_student_date($tanggalLahir)
) {
    respond([
        'success' => false,
        'message' => 'Format tanggal lahir tidak valid.'
    ], 422);
}

if ($tanggalLahir === '') {
    $tanggalLahir = null;
}

// Validasi data opsional.
if (
    ($namaOrangTua !== null && !is_string($namaOrangTua)) ||
    ($noHpOrangTua !== null && !is_string($noHpOrangTua))
) {
    respond([
        'success' => false,
        'message' => 'Data orang tua tidak valid.'
    ], 422);
}

$namaOrangTua = $namaOrangTua !== null
    ? trim($namaOrangTua)
    : null;

$noHpOrangTua = $noHpOrangTua !== null
    ? trim($noHpOrangTua)
    : null;

try {

    // Pastikan kelas tersedia.
    $classCheck = $pdo->prepare(
        'SELECT id_kelas FROM kelas WHERE id_kelas = ?'
    );

    $classCheck->execute([$kelas]);

    if (!$classCheck->fetch()) {
        respond([
            'success' => false,
            'message' => 'Kelas tidak ditemukan.'
        ], 404);
    }

    // Periksa ID siswa ketika melakukan update.
    $id = 0;

    if ($method === 'PUT') {

        $id = positive_int($data['id_siswa'] ?? 0);

        if (!$id) {
            respond([
                'success' => false,
                'message' => 'ID siswa tidak valid.'
            ], 422);
        }

        $check = $pdo->prepare(
            'SELECT id_siswa FROM siswa WHERE id_siswa = ?'
        );

        $check->execute([$id]);

        if (!$check->fetch()) {
            respond([
                'success' => false,
                'message' => 'Siswa tidak ditemukan.'
            ], 404);
        }
    }

    // Periksa NIS agar tidak digunakan siswa lain.
    $nisCheck = $pdo->prepare(
        'SELECT id_siswa FROM siswa WHERE nis = ?'
    );

    $nisCheck->execute([$nis]);

    $existing = $nisCheck->fetch();

    if (
        $existing &&
        ($method === 'POST' || (int) $existing['id_siswa'] !== $id)
    ) {
        respond([
            'success' => false,
            'message' => 'NIS sudah digunakan oleh siswa lain.'
        ], 409);
    }

    $values = [
        $nis,
        $nama,
        $jenisKelamin,
        $tanggalLahir,
        $namaOrangTua,
        $noHpOrangTua,
        $kelas
    ];

    if ($method === 'POST') {

        $stmt = $pdo->prepare("
            INSERT INTO siswa (
                nis,
                nama_siswa,
                jenis_kelamin,
                tanggal_lahir,
                nama_orang_tua,
                no_hp_orang_tua,
                id_kelas
            )
            VALUES (?, ?, ?, ?, ?, ?, ?)
        ");

        $stmt->execute($values);

        respond([
            'success' => true,
            'message' => 'Data siswa berhasil ditambahkan.',
            'id_siswa' => (int) $pdo->lastInsertId()
        ]);
    }

    if ($method === 'PUT') {

        $values[] = $id;

        $stmt = $pdo->prepare("
            UPDATE siswa SET
                nis = ?,
                nama_siswa = ?,
                jenis_kelamin = ?,
                tanggal_lahir = ?,
                nama_orang_tua = ?,
                no_hp_orang_tua = ?,
                id_kelas = ?
            WHERE id_siswa = ?
        ");

        $stmt->execute($values);

        respond([
            'success' => true,
            'message' => 'Data siswa berhasil diperbarui.'
        ]);
    }

} catch (PDOException $e) {

    error_log('API SISWA SAVE: ' . $e->getMessage());

    if ($e->getCode() === '23000') {
        respond([
            'success' => false,
            'message' => 'Data bertentangan dengan data yang sudah tersimpan.'
        ], 409);
    }

    respond([
        'success' => false,
        'message' => 'Gagal menyimpan data siswa.'
    ], 500);

} catch (Throwable $e) {

    error_log('API SISWA: ' . $e->getMessage());

    respond([
        'success' => false,
        'message' => 'Terjadi kesalahan saat memproses data siswa.'
    ], 500);
}
