<?php
require_once __DIR__ . '/../../config/bootstrap.php';
$user = current_user($pdo);
$m = $_SERVER['REQUEST_METHOD'];
if ($m === 'GET') {
 require_role($user, 'admin', 'guru');
 if ($user['role'] === 'guru') {
  $st = $pdo->prepare("SELECT k.*, g.nama_guru FROM kelas k JOIN guru g ON g.id_guru = k.id_guru WHERE g.id_user = ? ORDER BY k.id_kelas DESC");
  $st->execute([$user['id_user']]);
  respond(['success' => true, 'data' => $st->fetchAll()]);
 }
 $rows = $pdo->query("SELECT k.*,g.nama_guru FROM kelas k LEFT JOIN guru g ON g.id_guru=k.id_guru ORDER BY k.id_kelas DESC")->fetchAll();
 respond(['success' => true, 'data' => $rows]);
}
require_role($user, 'admin');
$d=json_input();
if($m==='POST'||$m==='PUT'){
 $nama=trim($d['nama_kelas']??''); if($nama==='')respond(['success'=>false,'message'=>'Nama kelas wajib diisi'],422);
 $gid=positive_int($d['id_guru']??0) ?: null;
 if($m==='POST'){$s=$pdo->prepare('INSERT INTO kelas(nama_kelas,id_guru,keterangan) VALUES(?,?,?)');$s->execute([$nama,$gid,$d['keterangan']??null]);}
 else{$id=positive_int($d['id_kelas']??0);if(!$id)respond(['success'=>false,'message'=>'ID kelas tidak valid'],422);$s=$pdo->prepare('UPDATE kelas SET nama_kelas=?,id_guru=?,keterangan=? WHERE id_kelas=?');$s->execute([$nama,$gid,$d['keterangan']??null,$id]);}
 respond(['success'=>true,'message'=>'Data kelas disimpan']);
}
if($m==='DELETE'){$id=positive_int($_GET['id']??0);$s=$pdo->prepare('DELETE FROM kelas WHERE id_kelas=?');$s->execute([$id]);respond(['success'=>true,'message'=>'Kelas dihapus']);}
respond(['success'=>false,'message'=>'Method tidak diizinkan'],405);
