<?php
function now_dt(): string { return date('Y-m-d H:i:s'); }

function json_out($data, int $code = 200): void {
  http_response_code($code);
  header('Content-Type: application/json; charset=utf-8');
  header('Cache-Control: no-store');
  echo json_encode($data, JSON_UNESCAPED_UNICODE);
  exit;
}

function read_json_body(): array {
  $raw = file_get_contents('php://input') ?: '';
  $trim = trim($raw);

  // If no JSON body, but a form POST was sent, accept it.
  if ($trim === '') {
    if (!empty($_POST) && is_array($_POST)) return $_POST;
    return [];
  }

  $j = json_decode($raw, true);

  // Double-encoded JSON? Try decode twice.
  if (is_string($j)) {
    $j2 = json_decode($j, true);
    if (is_array($j2)) return $j2;
  }

  if (!is_array($j)) json_out(['error'=>'bad_json'], 400);
  return $j;
}

function str_safe($v, int $max=255): string {
  $s = trim((string)($v ?? ''));
  if (mb_strlen($s) > $max) $s = mb_substr($s, 0, $max);
  return $s;
}

function int_safe($v, int $min=0, int $max=999999999): int {
  $n = (int)($v ?? 0);
  if ($n < $min) $n = $min;
  if ($n > $max) $n = $max;
  return $n;
}

function csrf_token(): string {
  if (session_status() !== PHP_SESSION_ACTIVE) session_start();
  if (empty($_SESSION['csrf'])) $_SESSION['csrf'] = bin2hex(random_bytes(16));
  return $_SESSION['csrf'];
}

function csrf_check(): void {
  if (session_status() !== PHP_SESSION_ACTIVE) session_start();
  $hdr = $_SERVER['HTTP_X_CSRF_TOKEN'] ?? '';
  if (!$hdr || empty($_SESSION['csrf']) || !hash_equals($_SESSION['csrf'], $hdr)) {
    json_out(['error'=>'csrf'], 403);
  }
}
