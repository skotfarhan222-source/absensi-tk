<?php
require_once __DIR__ . '/../../config/bootstrap.php';
$user = current_user($pdo);
respond(['success'=>true,'data'=>$user]);
