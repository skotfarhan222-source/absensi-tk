<?php
require_once __DIR__ . '/../../config/bootstrap.php';

header('Content-Type: application/json; charset=utf-8');

echo json_encode([
    'success' => true,
    'message' => 'Endpoint auth_debug berhasil diakses',
    'authorization_exists' => isset($_SERVER['HTTP_AUTHORIZATION']),
    'redirect_authorization_exists' => isset($_SERVER['REDIRECT_HTTP_AUTHORIZATION']),
    'apache_headers_available' => function_exists('apache_request_headers')
], JSON_PRETTY_PRINT);