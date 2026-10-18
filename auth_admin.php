<?php
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/utils.php';

function _get_auth_header(): string {
  $h = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
  if (!$h && isset($_SERVER['REDIRECT_HTTP_AUTHORIZATION'])) $h = $_SERVER['REDIRECT_HTTP_AUTHORIZATION'];
  return (string)$h;
}
function admin_bearer_token(): string {
  $h = _get_auth_header();
  if (!$h) return '';
  if (stripos($h, 'Bearer ') === 0) return trim(substr($h, 7));
  return '';
}

function admin_token_issue(): string {
  $exp = time() + 60*60*24*30; // 30 days
  $payload = ADMIN_USER . '|' . $exp;
  $sig = hash_hmac('sha256', $payload, (string)APP_SECRET);
  return rtrim(strtr(base64_encode($payload . '|' . $sig), '+/', '-_'), '=');
}
function admin_token_valid(string $token): bool {
  if (!$token) return false;
  $b64 = strtr($token, '-_', '+/');
  $pad = strlen($b64) % 4;
  if ($pad) $b64 .= str_repeat('=', 4-$pad);
  $raw = base64_decode($b64, true);
  if ($raw === false) return false;
  $parts = explode('|', $raw);
  if (count($parts) !== 3) return false;
  [$user,$exp,$sig] = $parts;
  if ($user !== ADMIN_USER) return false;
  if (!ctype_digit((string)$exp) || (int)$exp < time()) return false;
  $payload = $user . '|' . $exp;
  $want = hash_hmac('sha256', $payload, (string)APP_SECRET);
  return hash_equals($want, (string)$sig);
}

function admin_logged_in(): bool {
  if (session_status() !== PHP_SESSION_ACTIVE) @session_start();
  if (!empty($_SESSION['admin_ok'])) return true;
  return admin_token_valid(admin_bearer_token());
}
function require_admin(): void {
  if (!admin_logged_in()) json_out(['error'=>'unauthorized'], 401);
}

function admin_login(string $user, string $pass): array {
  if (session_status() !== PHP_SESSION_ACTIVE) @session_start();
  if ($user === ADMIN_USER && hash_equals((string)ADMIN_PASS, (string)$pass)) {
    $_SESSION['admin_ok'] = 1;
    csrf_token();
    return ['ok'=>true, 'token'=>admin_token_issue(), 'csrf'=>csrf_token()];
  }
  return ['ok'=>false];
}
function admin_logout(): void {
  if (session_status() !== PHP_SESSION_ACTIVE) @session_start();
  $_SESSION = [];
  @session_destroy();
}

// Admin write routes: allow either CSRF(session) OR Bearer token
function csrf_check_admin(): void {
  if (admin_token_valid(admin_bearer_token())) return;
  csrf_check();
}
