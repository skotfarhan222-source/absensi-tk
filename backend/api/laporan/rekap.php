
<?php
require_once __DIR__ . '/../../config/bootstrap.php';

$user = current_user($pdo);
require_role($user, 'admin', 'guru');
require_method('GET');

$awal = $_GET['awal'] ?? date('Y-m-01');
$akhir = $_GET['akhir'] ?? date('Y-m-d');

function valid_report_date($date): bool
{
    if (!is_string($date)) {
        return false;
    }

    $parsed = DateTimeImmutable::createFromFormat('!Y-m-d', $date);

    return $parsed !== false
        && $parsed->format('Y-m-d') === $date;
}

if (!valid_report_date($awal) || !valid_report_date($akhir)) {
    respond([
        'success' => false,
        'message' => 'Format tanggal tidak valid. Gunakan YYYY-MM-DD.'
    ], 422);
}

if ($awal > $akhir) {
    respond([
        'success' => false,
        'message' => 'Tanggal awal tidak boleh melewati tanggal akhir.'
    ], 422);
}

// Batasi periode laporan maksimal satu tahun.
$startDate = new DateTimeImmutable($awal);
$endDate = new DateTimeImmutable($akhir);

if ($startDate->diff($endDate)->days > 366) {
    respond([
        'success' => false,
        'message' => 'Rentang laporan maksimal 366 hari.'
    ], 422);
}

$sql = "
    SELECT
        k.id_kelas,
        k.nama_kelas,
        COALESCE(SUM(d.status = 'Hadir'), 0) AS hadir,
        COALESCE(SUM(d.status = 'Izin'), 0) AS izin,
        COALESCE(SUM(d.status = 'Sakit'), 0) AS sakit,
        COALESCE(SUM(d.status = 'Alpha'), 0) AS alpha,
        COUNT(d.id_detail) AS total
    FROM detail_absensi d
    INNER JOIN absensi a
        ON a.id_absensi = d.id_absensi
    INNER JOIN kelas k
        ON k.id_kelas = a.id_kelas
    WHERE a.tanggal BETWEEN ? AND ?
";

$params = [$awal, $akhir];

// Guru hanya dapat melihat laporan kelas tugasnya.
if ($user['role'] === 'guru') {

    $stmt = $pdo->prepare(
        'SELECT id_guru FROM guru WHERE id_user = ?'
    );

    $stmt->execute([$user['id_user']]);

    $teacher = $stmt->fetch();

    if (!$teacher) {
        respond([
            'success' => true,
            'periode' => [
                'awal' => $awal,
                'akhir' => $akhir
            ],
            'data' => []
        ]);
    }

    $sql .= " AND k.id_guru = ?";
    $params[] = $teacher['id_guru'];
}

$sql .= "
    GROUP BY k.id_kelas, k.nama_kelas
    ORDER BY k.nama_kelas
";

try {

    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);

    respond([
        'success' => true,
        'periode' => [
            'awal' => $awal,
            'akhir' => $akhir
        ],
        'data' => $stmt->fetchAll()
    ]);

} catch (Throwable $e) {

    error_log('API LAPORAN REKAP: ' . $e->getMessage());

    respond([
        'success' => false,
        'message' => 'Gagal mengambil laporan absensi.'
    ], 500);
}
