<?php
// ==========================================
// CORS - PENGEMBANGAN LOKAL
// ==========================================

$origin = $_SERVER['HTTP_ORIGIN'] ?? '';

$allowedHost = false;

if ($origin !== '') {
    $originInfo = parse_url($origin);

    $scheme = $originInfo['scheme'] ?? '';
    $host = strtolower($originInfo['host'] ?? '');

    // Hanya izinkan HTTP lokal.
    if (
        $scheme === 'http' &&
        in_array($host, [
            'localhost',
            '127.0.0.1'
        ], true)
    ) {
        $allowedHost = true;
    }
}

if ($allowedHost) {
    header("Access-Control-Allow-Origin: $origin");
    header('Vary: Origin');
}

header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Access-Control-Max-Age: 86400');

// ==========================================
// PREFLIGHT
// ==========================================

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

header('Content-Type: application/json; charset=utf-8');

require_once __DIR__ . '/database.php';

function respond(array $data, int $status = 200): void {
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE);
    exit;
}

function require_method(string $method): void {
    if (($_SERVER['REQUEST_METHOD'] ?? '') !== strtoupper($method)) {
        respond(['success' => false, 'message' => 'Method tidak diizinkan'], 405);
    }
}

function json_input(): array {
    $raw = file_get_contents('php://input');
    if ($raw === false || $raw === '') {
        return [];
    }
    $decoded = json_decode($raw, true);
    return is_array($decoded) ? $decoded : [];
}

function bearer_token(): string {
    $header = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if ($header === '' && function_exists('getallheaders')) {
        foreach (getallheaders() as $key => $value) {
            if (strtolower((string)$key) === 'authorization') {
                $header = (string)$value;
                break;
            }
        }
    }
    if (preg_match('/^Bearer\s+(.+)$/i', trim($header), $m)) {
        return trim($m[1]);
    }
    return '';
}

function current_user(PDO $pdo): array {
    $token = bearer_token();
    if ($token === '') {
        respond(['success' => false, 'message' => 'Token tidak ditemukan'], 401);
    }

    $stmt = $pdo->prepare(
        'SELECT u.id_user, u.nama, u.email, u.role
         FROM api_tokens t
         JOIN users u ON u.id_user = t.id_user
         WHERE t.token_hash = ? AND t.expires_at > NOW()
         LIMIT 1'
    );
    $stmt->execute([hash('sha256', $token)]);
    $user = $stmt->fetch();

    if (!$user) {
        respond(['success' => false, 'message' => 'Token tidak valid atau kedaluwarsa'], 401);
    }
    return $user;
}

function require_role(array $user, string ...$roles): void {
    $role = $user['role'] ?? '';
    if (!in_array($role, $roles, true)) {
        respond(['success' => false, 'message' => 'Akses ditolak'], 403);
    }
}

function positive_int(mixed $value): int {
    $int = filter_var($value, FILTER_VALIDATE_INT);
    return ($int !== false && $int > 0) ? $int : 0;
}
