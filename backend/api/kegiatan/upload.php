
<?php
require_once __DIR__ . '/../../config/bootstrap.php';

$user = current_user($pdo);
require_role($user, 'admin', 'guru');
require_method('POST');

$id = positive_int($_POST['id_kegiatan'] ?? 0);

if (!$id || !isset($_FILES['foto'])) {
    respond([
        'success' => false,
        'message' => 'Kegiatan dan foto wajib diisi.'
    ], 422);
}

// Periksa kegiatan.
$stmt = $pdo->prepare(
    'SELECT id_kegiatan, id_guru
     FROM kegiatan_harian
     WHERE id_kegiatan = ?'
);
$stmt->execute([$id]);

$activity = $stmt->fetch();

if (!$activity) {
    respond([
        'success' => false,
        'message' => 'Kegiatan tidak ditemukan.'
    ], 404);
}

// Guru hanya boleh mengunggah dokumentasi kegiatan miliknya.
if ($user['role'] === 'guru') {

    $stmt = $pdo->prepare(
        'SELECT id_guru FROM guru WHERE id_user = ?'
    );
    $stmt->execute([$user['id_user']]);

    $teacher = $stmt->fetch();

    if (!$teacher) {
        respond([
            'success' => false,
            'message' => 'Profil guru tidak ditemukan.'
        ], 403);
    }

    if ((int) $teacher['id_guru'] !== (int) $activity['id_guru']) {
        respond([
            'success' => false,
            'message' => 'Anda tidak memiliki akses ke kegiatan ini.'
        ], 403);
    }
}

// Periksa error upload.
$file = $_FILES['foto'];

if (!is_array($file) || !isset($file['error'], $file['tmp_name'], $file['size'])) {
    respond([
        'success' => false,
        'message' => 'Data file tidak valid.'
    ], 422);
}

if ($file['error'] !== UPLOAD_ERR_OK) {
    respond([
        'success' => false,
        'message' => 'Upload foto gagal.'
    ], 422);
}

if (!is_uploaded_file($file['tmp_name'])) {
    respond([
        'success' => false,
        'message' => 'File upload tidak valid.'
    ], 422);
}

if ($file['size'] <= 0 || $file['size'] > 5 * 1024 * 1024) {
    respond([
        'success' => false,
        'message' => 'Ukuran foto harus maksimal 5 MB.'
    ], 422);
}

// Periksa MIME berdasarkan isi file.
$finfo = new finfo(FILEINFO_MIME_TYPE);
$mime = $finfo->file($file['tmp_name']);

$allowed = [
    'image/jpeg' => 'jpg',
    'image/png' => 'png',
    'image/webp' => 'webp'
];

if (!isset($allowed[$mime])) {
    respond([
        'success' => false,
        'message' => 'Format foto harus JPG, PNG, atau WEBP.'
    ], 422);
}

// Pastikan file benar-benar merupakan gambar.
$imageInfo = @getimagesize($file['tmp_name']);

if ($imageInfo === false) {
    respond([
        'success' => false,
        'message' => 'File bukan gambar yang valid.'
    ], 422);
}

// Batasi dimensi gambar.
if (
    $imageInfo[0] < 1 ||
    $imageInfo[1] < 1 ||
    $imageInfo[0] > 8000 ||
    $imageInfo[1] > 8000
) {
    respond([
        'success' => false,
        'message' => 'Dimensi gambar tidak valid atau terlalu besar.'
    ], 422);
}

// Siapkan direktori upload.
$directory = __DIR__ . '/../../uploads/kegiatan';

if (!is_dir($directory)) {
    if (!mkdir($directory, 0755, true) && !is_dir($directory)) {
        respond([
            'success' => false,
            'message' => 'Direktori upload tidak dapat dibuat.'
        ], 500);
    }
}

if (!is_writable($directory)) {
    respond([
        'success' => false,
        'message' => 'Direktori upload tidak dapat ditulisi.'
    ], 500);
}

// Buat nama file acak.
$filename = bin2hex(random_bytes(16)) . '.' . $allowed[$mime];
$destination = $directory . DIRECTORY_SEPARATOR . $filename;

if (!move_uploaded_file($file['tmp_name'], $destination)) {
    respond([
        'success' => false,
        'message' => 'Foto gagal disimpan.'
    ], 500);
}

// Simpan informasi file ke database.
try {

    $description = trim($_POST['deskripsi'] ?? '');

    $stmt = $pdo->prepare(
        'INSERT INTO dokumentasi
            (id_kegiatan, nama_file, deskripsi)
         VALUES (?, ?, ?)'
    );

    $stmt->execute([
        $id,
        $filename,
        $description
    ]);

    respond([
        'success' => true,
        'message' => 'Foto berhasil diunggah.',
        'file' => 'uploads/kegiatan/' . $filename
    ]);

} catch (Throwable $e) {

    // Hapus file jika penyimpanan database gagal.
    if (is_file($destination)) {
        unlink($destination);
    }

    error_log('KEGIATAN UPLOAD: ' . $e->getMessage());

    respond([
        'success' => false,
        'message' => 'Gagal menyimpan dokumentasi.'
    ], 500);
}
