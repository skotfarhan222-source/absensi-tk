<?php
require_once __DIR__ . '/../../config/bootstrap.php';
require_method('POST');
$data = json_input();
$email = trim((string)($data['email'] ?? ''));
$password = (string)($data['password'] ?? '');
if (!filter_var($email, FILTER_VALIDATE_EMAIL) || $password === '') respond(['success'=>false,'message'=>'Email dan password wajib diisi'],400);
$stmt = $pdo->prepare('SELECT id_user,nama,email,password,role FROM users WHERE email=?');
$stmt->execute([$email]);
$user = $stmt->fetch();
if (!$user || !password_verify($password, $user['password'])) respond(['success'=>false,'message'=>'Email atau password salah'],401);
$token = bin2hex(random_bytes(32));
$ins = $pdo->prepare('INSERT INTO api_tokens(id_user,token_hash,expires_at) VALUES(?,?,DATE_ADD(NOW(), INTERVAL 7 DAY))');
$ins->execute([$user['id_user'],hash('sha256',$token)]);
unset($user['password']);
respond(['success'=>true,'message'=>'Login berhasil','token'=>$token,'data'=>$user]);
