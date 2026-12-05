<?php
// ============================================================
// api_mobile.php – Okey 101 Yazboz – Mobile API
// Separate from the web API (api.php) so mobile code stays
// isolated and the web admin is never disturbed.
// ============================================================

ini_set('display_errors', '0');
ini_set('log_errors', '1');
error_reporting(E_ALL);

// CORS – iOS app needs these
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Authorization, Content-Type");
header("Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS");
header("Content-Type: application/json; charset=utf-8");
header("Cache-Control: no-store");

// Pre-flight
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// ------------------------------------------------------------------
// Bootstrap
// ------------------------------------------------------------------
require_once __DIR__ . '/db.php';     // db() → PDO singleton
require_once __DIR__ . '/config.php'; // constants

// We use the same PDO singleton exposed by db.php.
// A module-level helper so code below can call get_pdo() or db()
// interchangeably.
function get_pdo(): PDO { return db(); }

// ------------------------------------------------------------------
// Error / exception handling
// ------------------------------------------------------------------
set_error_handler(function ($sev, $msg, $file, $line) {
    throw new ErrorException($msg, 0, $sev, $file, $line);
});
set_exception_handler(function ($e) {
    mob_json(['error' => 'exception', 'message' => $e->getMessage()], 500);
});
register_shutdown_function(function () {
    $err = error_get_last();
    if ($err && in_array($err['type'], [E_ERROR, E_PARSE, E_CORE_ERROR, E_COMPILE_ERROR], true)) {
        http_response_code(500);
        echo json_encode(['error' => 'fatal', 'message' => $err['message']], JSON_UNESCAPED_UNICODE);
        exit;
    }
});

// ------------------------------------------------------------------
// Request parsing
// ------------------------------------------------------------------
$route  = $_GET['r'] ?? '';
$method = $_SERVER['REQUEST_METHOD'];
$body   = json_decode(file_get_contents('php://input'), true) ?? [];

// ------------------------------------------------------------------
// Router
// ------------------------------------------------------------------
switch ($route) {

    // ----- AUTH -----
    case 'users/register':     mob_users_register($body);   break;
    case 'users/request-code': mob_users_request_code($body); break;
    case 'users/verify-code':  mob_users_verify_code($body);  break;
    case 'users/login':        mob_users_login($body);        break;
    case 'users/forgot':       mob_users_forgot($body);       break;
    case 'users/reset':        mob_users_reset($body);        break;
    case 'users/check-nickname': mob_users_check_nickname(); break;
    case 'users/me':           mob_users_me();               break;
    case 'users/update-nickname': mob_users_update_nickname($body); break;
    case 'users/delete':       mob_users_delete();           break;

    // ----- GROUPS -----
    case 'groups/create':      mob_groups_create($body);    break;
    case 'groups/join':        mob_groups_join($body);       break;
    case 'groups/list':        mob_groups_list();            break;
    case 'groups/detail':      mob_groups_detail();          break;
    case 'groups/leave':       mob_groups_leave($body);      break;
    case 'groups/delete':      mob_groups_delete($body);     break;
    case 'groups/members':     mob_groups_members();         break;
    case 'groups/kick':        mob_groups_kick($body);       break;
    case 'groups/add-guest':   mob_groups_add_guest($body);  break;
    case 'groups/remove-guest': mob_groups_remove_guest($body); break;

    // ----- GAMES -----
    case 'games/list':         mob_games_list();             break;
    case 'games/get':          mob_games_get();              break;
    case 'games/create':       mob_games_create($body);      break;
    case 'games/since':        mob_games_since();            break;
    case 'games/delete':       mob_games_delete($body);      break;
    case 'games/photo':        mob_games_photo_put($body);   break;
    case 'games/photo-get':    mob_games_photo_get();        break;
    case 'games/photo-delete': mob_games_photo_delete($body); break;
    case 'games/notify-complete': mob_games_notify_complete($body); break;

    // ----- HANDS -----
    case 'hands/create':       mob_hands_create($body);      break;
    case 'hands/update':       mob_hands_update($body);      break;
    case 'hands/delete':       mob_hands_delete($body);      break;

    // ----- PUSH -----
    case 'push/register':      mob_push_register($body);     break;
    case 'push/unregister':    mob_push_unregister($body);   break;
    case 'live-activity/register':   mob_live_register($body);   break;
    case 'live-activity/unregister': mob_live_unregister($body); break;

    // ----- TEAMS -----
    case 'teams/list':         mob_teams_list();             break;

    // ----- RULES -----
    case 'rules/list':         mob_rules_list();             break;

    // ----- STATS -----
    case 'stats/players':      mob_stats_players();          break;

    default:
        mob_json(['error' => 'not_found', 'message' => 'Endpoint bulunamadı'], 404);
}

// ==================================================================
// HELPERS
// ==================================================================

function mob_json($data, int $code = 200): void
{
    http_response_code($code);
    echo json_encode($data, JSON_UNESCAPED_UNICODE);
    exit;
}

function now_mob(): string
{
    return date('Y-m-d H:i:s');
}

function mob_str($v, int $max = 255): string
{
    $s = trim((string)($v ?? ''));
    if (mb_strlen($s) > $max) $s = mb_substr($s, 0, $max);
    return $s;
}

function mob_int($v, int $min = 0, int $max = 999999999): int
{
    $n = (int)($v ?? 0);
    if ($n < $min) $n = $min;
    if ($n > $max) $n = $max;
    return $n;
}

/**
 * Extract Bearer token from Authorization header.
 */
function mob_bearer_token(): ?string
{
    $hdr = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if (!$hdr) {
        // Some PHP setups strip the header; try the Apache-specific key
        $hdr = $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    }
    if (preg_match('/^Bearer\s+(.+)$/i', trim($hdr), $m)) {
        return $m[1];
    }
    return null;
}

/**
 * Look up user by server_token (Bearer header).
 * Returns the user row or null.
 */
function get_user_from_token(PDO $pdo, string $token): ?array
{
    $st = $pdo->prepare("SELECT id, nickname, device_token, server_token, created_at, updated_at FROM users WHERE server_token = ? LIMIT 1");
    $st->execute([$token]);
    $row = $st->fetch();
    return $row ?: null;
}

/**
 * Require a valid Bearer token. Returns the user row or sends 401.
 */
function require_auth(PDO $pdo): array
{
    $token = mob_bearer_token();
    if (!$token) {
        mob_json(['error' => 'unauthenticated', 'message' => 'Giriş yapmanız gerekiyor'], 401);
    }
    $user = get_user_from_token($pdo, $token);
    if (!$user) {
        mob_json(['error' => 'invalid_token', 'message' => 'Geçersiz veya süresi dolmuş token'], 401);
    }
    return $user;
}

/**
 * Verify the user is a member of the given group. Sends 403 on failure.
 */
function require_group_member(PDO $pdo, int $user_id, int $group_id): void
{
    $st = $pdo->prepare("SELECT 1 FROM group_members WHERE group_id = ? AND user_id = ? LIMIT 1");
    $st->execute([$group_id, $user_id]);
    if (!$st->fetch()) {
        mob_json(['error' => 'forbidden', 'message' => 'Bu grubun üyesi değilsiniz'], 403);
    }
}

/**
 * Generate a random 8-character uppercase alphanumeric invite code.
 */
function generate_invite_code(): string
{
    $chars  = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    $len    = strlen($chars);
    $result = '';
    for ($i = 0; $i < 8; $i++) {
        $result .= $chars[random_int(0, $len - 1)];
    }
    return $result;
}

/**
 * Write an entry to the action_log table.
 */
function write_action_log(PDO $pdo, int $group_id, int $user_id, string $action, ?string $detail = null): void
{
    $st = $pdo->prepare("INSERT INTO action_log (group_id, user_id, action, detail, created_at) VALUES (?,?,?,?,?)");
    $st->execute([$group_id, $user_id, $action, $detail, now_mob()]);
}

/**
 * Return column names for a table (cached per request).
 */
function mob_table_cols(PDO $pdo, string $table, bool $refresh = false): array
{
    static $cache = [];
    if (!$refresh && isset($cache[$table])) return $cache[$table];
    $st   = $pdo->query("DESCRIBE `$table`");
    $cols = [];
    foreach ($st->fetchAll() as $r) $cols[] = (string)$r['Field'];
    $cache[$table] = $cols;
    return $cols;
}

/**
 * Idempotently add the columns used by the "çift" (double) feature and the dealer direction.
 */
function mob_ensure_schema(PDO $pdo): void
{
    static $done = false;
    if ($done) return;
    $done = true;
    try {
        $hc = mob_table_cols($pdo, 'hands');
        $add = [];
        for ($i = 1; $i <= 4; $i++) {
            if (!in_array("double_p{$i}", $hc, true)) $add[] = "ADD COLUMN double_p{$i} TINYINT NOT NULL DEFAULT 0";
        }
        if ($add) { $pdo->exec("ALTER TABLE hands " . implode(', ', $add)); mob_table_cols($pdo, 'hands', true); }
        $gc = mob_table_cols($pdo, 'games');
        if (!in_array('dealer_dir', $gc, true)) {
            $pdo->exec("ALTER TABLE games ADD COLUMN dealer_dir VARCHAR(3) NOT NULL DEFAULT 'ccw'");
            mob_table_cols($pdo, 'games', true);
        }
        if (!in_array('game_over_notified', mob_table_cols($pdo, 'games'), true)) {
            $pdo->exec("ALTER TABLE games ADD COLUMN game_over_notified TINYINT NOT NULL DEFAULT 0");
            mob_table_cols($pdo, 'games', true);
        }
        if (!in_array('seat_order', mob_table_cols($pdo, 'games'), true)) {
            $pdo->exec("ALTER TABLE games ADD COLUMN seat_order VARCHAR(15) DEFAULT NULL");
            mob_table_cols($pdo, 'games', true);
        }
    } catch (Throwable $e) {
        // columns are optional: writes skip columns that do not exist
    }
}

/**
 * Score multiplier (1, 2 or 4) for player $i (1-4) in a team hand.
 * - A "çift" player who did NOT finish pays double on their own points.
 * - If an opponent went "çift" and finished, this player's points are doubled as well.
 * $h: array with double_p{i}, finished_p{i}.
 */
function mob_team_mult(array $h, int $i): int
{
    $dbl = function ($k) use ($h) { return (int)($h["double_p{$k}"] ?? 0) === 1; };
    $fin = function ($k) use ($h) { return (int)($h["finished_p{$k}"] ?? 0) === 1; };
    $mult = ($dbl($i) && !$fin($i)) ? 2 : 1;
    $opp  = ($i <= 2) ? [3, 4] : [1, 2];
    foreach ($opp as $j) {
        if ($dbl($j) && $fin($j)) { $mult *= 2; break; }
    }
    return $mult;
}

/**
 * Team totals for a hand from raw input: returns [A, B, teamA_finished, teamB_finished].
 * A team counts as finished if its flag is set or one of its players finished.
 */
function mob_team_points(array $b, bool $team): array
{
    $n  = function ($k) use ($b) { return (int)($b[$k] ?? 0); };
    if (!$team) return [0, 0, $n('teamA_finished'), $n('teamB_finished')];
    $fa = ($n('teamA_finished') || $n('finished_p1') || $n('finished_p2')) ? 1 : 0;
    $fb = ($n('teamB_finished') || $n('finished_p3') || $n('finished_p4')) ? 1 : 0;
    $pts = [];
    for ($i = 1; $i <= 4; $i++) $pts[$i] = $n("p{$i}_points") * mob_team_mult($b, $i);
    $A = ($pts[1] + $pts[2]) - 100 * ($n('baraj_p1') + $n('baraj_p2')) - 100 * $fa;
    $B = ($pts[3] + $pts[4]) - 100 * ($n('baraj_p3') + $n('baraj_p4')) - 100 * $fb;
    return [$A, $B, $fa, $fb];
}

// ==================================================================
// PUSH NOTIFICATIONS (APNs)
// ==================================================================

/**
 * Finish the HTTP response right away, then run $after (e.g. slow push sending) in the background.
 */
function mob_json_then(array $data, callable $after): void
{
    ignore_user_abort(true);
    $out = json_encode($data, JSON_UNESCAPED_UNICODE);
    http_response_code(200);
    header('Content-Length: ' . strlen($out));
    header('Connection: close');
    echo $out;
    if (function_exists('litespeed_finish_request')) {
        litespeed_finish_request();
    } elseif (function_exists('fastcgi_finish_request')) {
        fastcgi_finish_request();
    } else {
        @ob_end_flush();
        @flush();
    }
    try {
        $after();
    } catch (Throwable $e) {
        error_log('[okey101] push after-response failed: ' . $e->getMessage());
    }
    exit;
}

function mob_ensure_push_schema(PDO $pdo): void
{
    static $done = false;
    if ($done) return;
    $done = true;
    $pdo->exec(
        "CREATE TABLE IF NOT EXISTS push_tokens (
           id INT AUTO_INCREMENT PRIMARY KEY,
           user_id INT NOT NULL,
           token VARCHAR(200) NOT NULL,
           env VARCHAR(12) NOT NULL DEFAULT 'production',
           updated_at DATETIME NOT NULL,
           UNIQUE KEY uq_token (token),
           KEY idx_user (user_id)
         ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4"
    );
}

/** POST push/register  { token, env: sandbox|production } */
function mob_push_register(array $body): void
{
    $pdo  = get_pdo();
    $user = require_auth($pdo);
    $token = preg_replace('/[^0-9a-fA-F]/', '', (string)($body['token'] ?? ''));
    if (strlen($token) < 32 || strlen($token) > 200) {
        mob_json(['error' => 'bad_token', 'message' => 'Geçersiz cihaz tokenı'], 400);
    }
    $env = (($body['env'] ?? '') === 'sandbox') ? 'sandbox' : 'production';
    mob_ensure_push_schema($pdo);
    // A device token belongs to whoever logged in last on that device
    $pdo->prepare(
        "INSERT INTO push_tokens (user_id, token, env, updated_at) VALUES (?,?,?,?)
         ON DUPLICATE KEY UPDATE user_id = VALUES(user_id), env = VALUES(env), updated_at = VALUES(updated_at)"
    )->execute([(int)$user['id'], strtolower($token), $env, now_mob()]);
    mob_json(['ok' => true]);
}

/** POST push/unregister  { token } */
function mob_push_unregister(array $body): void
{
    $pdo  = get_pdo();
    $user = require_auth($pdo);
    $token = strtolower(preg_replace('/[^0-9a-fA-F]/', '', (string)($body['token'] ?? '')));
    mob_ensure_push_schema($pdo);
    $pdo->prepare("DELETE FROM push_tokens WHERE token = ? AND user_id = ?")->execute([$token, (int)$user['id']]);
    mob_json(['ok' => true]);
}

/**
 * APNs settings live in push_config.php next to this file (never overwritten by deploys):
 *   <?php return ['key_id' => 'XXXXXXXXXX', 'team_id' => 'PDHF7UYVUA',
 *                 'bundle_id' => 'com.okey101.app', 'key_file' => '/home/orhanai/okey101_private/AuthKey_XXXXXXXXXX.p8'];
 */
function mob_apns_config(): ?array
{
    static $cfg = false;
    if ($cfg !== false) return $cfg;
    $cfg = null;
    $file = __DIR__ . '/push_config.php';
    if (is_file($file)) {
        $c = include $file;
        if (is_array($c) && !empty($c['key_id']) && !empty($c['team_id']) && !empty($c['bundle_id'])
            && !empty($c['key_file']) && is_readable($c['key_file'])) {
            $cfg = $c;
        }
    }
    return $cfg;
}

function mob_b64url(string $x): string
{
    return rtrim(strtr(base64_encode($x), '+/', '-_'), '=');
}

/** ES256 provider token for APNs (valid up to 1h; one per request is plenty). */
function mob_apns_jwt(array $cfg): ?string
{
    static $jwt = null;
    if ($jwt) return $jwt;
    $pkey = openssl_pkey_get_private(file_get_contents($cfg['key_file']));
    if (!$pkey) return null;
    $input = mob_b64url(json_encode(['alg' => 'ES256', 'kid' => $cfg['key_id']]))
           . '.' . mob_b64url(json_encode(['iss' => $cfg['team_id'], 'iat' => time()]));
    if (!openssl_sign($input, $der, $pkey, OPENSSL_ALGO_SHA256)) return null;
    // DER (30 len 02 rlen r 02 slen s) -> raw 64-byte R||S
    $off = 3; $rl = ord($der[$off]); $r = substr($der, $off + 1, $rl);
    $off = $off + 1 + $rl + 1; $sl = ord($der[$off]); $sv = substr($der, $off + 1, $sl);
    $r  = str_pad(ltrim($r, "\0"), 32, "\0", STR_PAD_LEFT);
    $sv = str_pad(ltrim($sv, "\0"), 32, "\0", STR_PAD_LEFT);
    $jwt = $input . '.' . mob_b64url($r . $sv);
    return $jwt;
}

/** Send one alert push. Returns [httpCode, reason]. */
function mob_apns_send(array $cfg, string $token, string $env, string $title, string $body, array $custom = [], array $apsExtra = []): array
{
    return mob_apns_request($cfg, $token, $env, 'alert', 10, array_merge($custom, [
        'aps' => array_merge(['alert' => ['title' => $title, 'body' => $body], 'sound' => 'default'], $apsExtra),
    ]));
}

function mob_apns_request(array $cfg, string $token, string $env, string $type, int $priority, array $body): array
{
    $jwt = mob_apns_jwt($cfg);
    if (!$jwt) return [0, 'jwt_failed'];
    $host = $env === 'sandbox' ? 'api.sandbox.push.apple.com' : 'api.push.apple.com';
    $topic = $cfg['bundle_id'] . ($type === 'liveactivity' ? '.push-type.liveactivity' : '');
    $payload = json_encode($body, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
    $ch = curl_init("https://$host/3/device/$token");
    curl_setopt_array($ch, [
        CURLOPT_HTTP_VERSION   => CURL_HTTP_VERSION_2_0,
        CURLOPT_POST           => true,
        CURLOPT_POSTFIELDS     => $payload,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT        => 10,
        CURLOPT_HTTPHEADER     => [
            "authorization: bearer $jwt",
            "apns-topic: $topic",
            "apns-push-type: $type",
            "apns-priority: $priority",
            'content-type: application/json',
        ],
    ]);
    $resp = curl_exec($ch);
    $code = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
    $err  = curl_error($ch);
    curl_close($ch);
    $reason = '';
    if ($resp) { $j = json_decode($resp, true); $reason = (string)($j['reason'] ?? ''); }
    return [$code, $reason ?: $err];
}

function mob_live_ensure_schema(PDO $pdo): void
{
    $pdo->exec(
        "CREATE TABLE IF NOT EXISTS live_game_activities (
            activity_id VARCHAR(128) CHARACTER SET ascii COLLATE ascii_bin PRIMARY KEY,
            game_id INT NOT NULL,
            user_id INT NOT NULL,
            token VARCHAR(256) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            env ENUM('sandbox', 'production') NOT NULL,
            seats VARCHAR(15) NOT NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            INDEX live_game (game_id),
            INDEX live_expiry (created_at)
        ) ENGINE=InnoDB"
    );
}

function mob_live_register(array $body): void
{
    $pdo = get_pdo();
    $user = require_auth($pdo);
    $userId = (int)$user['id'];
    $activity = (string)($body['activity_id'] ?? '');
    $token = (string)($body['token'] ?? '');
    $env = (string)($body['env'] ?? '');
    $gameId = (int)($body['game_id'] ?? 0);
    if (!preg_match('/^[a-zA-Z0-9-]{1,128}$/D', $activity)
        || !preg_match('/^(?:[a-f0-9]{2}){16,128}$/D', $token)
        || !in_array($env, ['sandbox', 'production'], true)
        || $gameId <= 0) {
        mob_json(['error' => 'invalid_activity'], 400);
    }

    $query = $pdo->prepare("SELECT * FROM games WHERE id = ?");
    $query->execute([$gameId]);
    $game = $query->fetch();
    if (!$game || !$game['group_id']) mob_json(['error' => 'not_found'], 404);
    require_group_member($pdo, $userId, (int)$game['group_id']);

    $count = $game['mode'] === 'team' ? 4 : max(2, min(4, (int)$game['players_count']));
    $seats = !empty($game['seat_order'])
        ? array_map('intval', explode(',', $game['seat_order']))
        : ($body['seats'] ?? null);
    if (!is_array($seats)) mob_json(['error' => 'invalid_seats'], 400);
    $sorted = $seats;
    sort($sorted);
    if ($sorted !== range(1, $count)) mob_json(['error' => 'invalid_seats'], 400);

    mob_live_ensure_schema($pdo);
    $pdo->exec("DELETE FROM live_game_activities WHERE created_at < DATE_SUB(NOW(), INTERVAL 9 HOUR)");
    $pdo->prepare(
        "INSERT INTO live_game_activities (activity_id, game_id, user_id, token, env, seats)
         VALUES (?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
            token = IF(user_id = VALUES(user_id) AND game_id = VALUES(game_id), VALUES(token), token),
            env = IF(user_id = VALUES(user_id) AND game_id = VALUES(game_id), VALUES(env), env),
            seats = IF(user_id = VALUES(user_id) AND game_id = VALUES(game_id), VALUES(seats), seats)"
    )->execute([$activity, $gameId, $userId, $token, $env, implode(',', $seats)]);

    mob_json_then(['ok' => true], function () use ($pdo, $gameId, $activity) {
        mob_live_publish($pdo, $gameId, $activity);
    });
}

function mob_live_unregister(array $body): void
{
    $pdo = get_pdo();
    $user = require_auth($pdo);
    mob_live_ensure_schema($pdo);
    $pdo->prepare("DELETE FROM live_game_activities WHERE user_id = ? AND token = ?")
        ->execute([(int)$user['id'], (string)($body['token'] ?? '')]);
    mob_json(['ok' => true]);
}

function mob_live_state(array $game, int $hands, array $seats): array
{
    $team = $game['mode'] === 'team';
    $count = count($seats);
    $start = (int)$game['dealer_start'];
    $step = ($game['dealer_dir'] ?? null) === 'cw' ? $hands : -$hands;
    $index = $team ? (int)array_search($start, $seats, true) : $start - 1;
    $next = (($index + $step) % $count + $count) % $count;
    $players = [];
    $scores = [];
    for ($i = 1; $i <= $count; $i++) {
        $players[] = (string)($game["p$i"] ?: "Oyuncu $i");
        $scores[] = (int)$game["total$i"];
    }
    $completed = $game['status'] === 'completed';
    return [
        'players' => $players,
        'seats' => $seats,
        'dealer' => $completed ? 0 : ($team ? $seats[$next] : $next + 1),
        'difference' => $team ? abs((int)$game['totalA'] - (int)$game['totalB']) : max($scores) - min($scores),
        'remainingHands' => max(0, (int)$game['hand_limit'] - $hands),
        'completed' => $completed,
    ];
}

function mob_live_publish(PDO $pdo, int $gameId, ?string $activity = null): void
{
    $cfg = mob_apns_config();
    if (!$cfg) return;
    mob_live_ensure_schema($pdo);
    $lock = "okey101_live_game_$gameId";
    $lockQuery = $pdo->prepare("SELECT GET_LOCK(?, 10)");
    $lockQuery->execute([$lock]);
    if ((int)$lockQuery->fetchColumn() !== 1) return;

    try {
        $query = $pdo->prepare(
            "SELECT g.*, (SELECT COUNT(*) FROM hands h WHERE h.game_id = g.id) AS hands_played
             FROM games g WHERE g.id = ?"
        );
        $query->execute([$gameId]);
        $game = $query->fetch();

        $sql = "SELECT a.*, gm.user_id AS member FROM live_game_activities a
                LEFT JOIN games g ON g.id = a.game_id
                LEFT JOIN group_members gm ON gm.group_id = g.group_id AND gm.user_id = a.user_id
                WHERE a.game_id = ? AND a.created_at >= DATE_SUB(NOW(), INTERVAL 9 HOUR)";
        $args = [$gameId];
        if ($activity !== null) {
            $sql .= " AND a.activity_id = ?";
            $args[] = $activity;
        }
        $subscriptions = $pdo->prepare($sql);
        $subscriptions->execute($args);
        $remove = $pdo->prepare("DELETE FROM live_game_activities WHERE activity_id = ? AND token = ?");

        foreach ($subscriptions->fetchAll() as $row) {
            $now = time();
            $allowed = $game && $row['member'] !== null;
            $state = $allowed
                ? mob_live_state($game, (int)$game['hands_played'], array_map('intval', explode(',', $row['seats'])))
                : ['players' => [], 'seats' => [], 'dealer' => 0, 'difference' => 0, 'remainingHands' => 0, 'completed' => true];
            $end = $state['completed'];
            $aps = ['timestamp' => $now, 'event' => $end ? 'end' : 'update', 'content-state' => $state];
            if ($end) {
                $aps['dismissal-date'] = $allowed ? $now + 600 : $now - 1;
            } else {
                $aps['stale-date'] = $now + 3600;
            }

            [$code, $reason] = mob_apns_request($cfg, $row['token'], $row['env'], 'liveactivity', 10, ['aps' => $aps]);
            if (($end && $code === 200) || $code === 410 || in_array($reason, ['BadDeviceToken', 'DeviceTokenNotForTopic'], true)) {
                $remove->execute([$row['activity_id'], $row['token']]);
            } elseif ($code !== 200) {
                error_log("[okey101] live activity push failed: HTTP $code $reason");
            }
        }
    } finally {
        $pdo->prepare("SELECT RELEASE_LOCK(?)")->execute([$lock]);
    }
}

/**
 * A hand was finished ("bitirdi"): tell the other group members who finished, what each player got
 * in that hand and the running team / player totals.
 */
function mob_notify_hand_finished(PDO $pdo, array $g, int $handNo, array $b, int $actorId): void
{
    if (!$g['group_id']) return;
    $cfg = mob_apns_config();
    if (!$cfg) { error_log('[okey101] push skipped: push_config.php missing or incomplete'); return; }

    mob_ensure_push_schema($pdo);
    $st = $pdo->prepare(
        "SELECT t.token, t.env FROM push_tokens t
         JOIN group_members m ON m.user_id = t.user_id
         WHERE m.group_id = ? AND t.user_id <> ?"
    );
    $st->execute([(int)$g['group_id'], $actorId]);
    $recipients = $st->fetchAll();
    if (!$recipients) return;

    // fresh totals after recompute
    $gs = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $gs->execute([(int)$g['id']]);
    $g = $gs->fetch() ?: $g;

    $team = ($g['mode'] ?? '') === 'team';
    $n    = function ($k) use ($b) { return (int)($b[$k] ?? 0); };
    $count = $team ? 4 : (int)$g['players_count'];
    $names = [];
    $nets  = [];
    $finisher = null;
    for ($i = 1; $i <= $count; $i++) {
        $nm = trim((string)($g["p{$i}"] ?? '')) ?: "Oyuncu $i";
        $names[$i] = $nm;
        $mult = $team ? mob_team_mult($b, $i) : 1;
        $nets[$i] = $n("p{$i}_points") * $mult - 100 * $n("baraj_p{$i}") - 100 * $n("finished_p{$i}");
        if ($n("finished_p{$i}") && $finisher === null) $finisher = $i;
    }

    $title = '🏁 ' . ($finisher ? $names[$finisher] : 'Bir oyuncu') . ' bitirdi! · El ' . $handNo;
    $parts = [];
    foreach ($names as $i => $nm) $parts[] = $nm . ' ' . $nets[$i];
    $lines = [implode(' · ', $parts)];
    if ($team) {
        $an = trim((string)($g['teamA_name'] ?? '')) ?: 'Takım A';
        $bn = trim((string)($g['teamB_name'] ?? '')) ?: 'Takım B';
        $lines[] = "Toplam: $an " . (int)$g['totalA'] . " – $bn " . (int)$g['totalB'];
    } else {
        $tp = [];
        for ($i = 1; $i <= $count; $i++) $tp[] = $names[$i] . ' ' . (int)$g["total{$i}"];
        $lines[] = 'Toplam: ' . implode(' · ', $tp);
    }
    $text = implode("\n", $lines);
    $custom = ['game_id' => (int)$g['id'], 'group_id' => (int)$g['group_id'], 'hand_no' => $handNo,
               'type' => 'hand_finished'];

    foreach ($recipients as $r) {
        [$code, $reason] = mob_apns_send($cfg, $r['token'], $r['env'], $title, $text, $custom);
        if ($code === 410 || ($code === 400 && in_array($reason, ['BadDeviceToken', 'DeviceTokenNotForTopic'], true))) {
            $pdo->prepare("DELETE FROM push_tokens WHERE token = ?")->execute([$r['token']]);
        } elseif ($code !== 200) {
            error_log("[okey101] apns $code $reason");
        }
    }
}

// ==================================================================
// SCORE COMPUTATION
// (Identical logic to api.php – keep in sync if api.php changes)
// ==================================================================

/**
 * Recompute totals and completion status for a game.
 * @param PDO   $pdo
 * @param array $g   Full game row from the database
 */
function mob_recompute_game(PDO $pdo, array $g): void
{
    $gameId = (int)$g['id'];
    $st     = $pdo->prepare("SELECT * FROM hands WHERE game_id = ? ORDER BY hand_no ASC");
    $st->execute([$gameId]);
    $hands = $st->fetchAll();

    $mode      = $g['mode'];
    $pc        = (int)$g['players_count'];
    $handLimit = (int)$g['hand_limit'];

    $colsHands = mob_table_cols($pdo, 'hands');

    $totalA  = 0;
    $totalB  = 0;
    $totals  = [0, 0, 0, 0];

    foreach ($hands as $h) {
        if ($mode === 'team') {
            if (in_array('teamA_points', $colsHands, true) && in_array('teamB_points', $colsHands, true)) {
                $totalA += (int)$h['teamA_points'];
                $totalB += (int)$h['teamB_points'];
            } else {
                // Fallback: compute on the fly
                $p1 = (int)($h['p1_points'] ?? 0); $p2 = (int)($h['p2_points'] ?? 0);
                $p3 = (int)($h['p3_points'] ?? 0); $p4 = (int)($h['p4_points'] ?? 0);
                $b1 = (int)($h['baraj_p1']  ?? 0); $b2 = (int)($h['baraj_p2']  ?? 0);
                $b3 = (int)($h['baraj_p3']  ?? 0); $b4 = (int)($h['baraj_p4']  ?? 0);
                $ta = (int)($h['teamA_finished'] ?? 0);
                $tb = (int)($h['teamB_finished'] ?? 0);
                $totalA += ($p1 + $p2) - 100 * ($b1 + $b2) - 100 * ($ta ? 1 : 0);
                $totalB += ($p3 + $p4) - 100 * ($b3 + $b4) - 100 * ($tb ? 1 : 0);
            }
        } else {
            for ($i = 1; $i <= 4; $i++) {
                $pts = (int)($h["p{$i}_points"] ?? 0);
                $bar = (int)($h["baraj_p{$i}"]  ?? 0);
                $fin = (int)($h["finished_p{$i}"] ?? 0);
                $totals[$i - 1] += ($pts - 100 * $bar - 100 * $fin);
            }
        }
    }

    $completed    = (count($hands) >= $handLimit);
    $winner       = null;
    $winnerPlayer = null;

    if ($completed) {
        if ($mode === 'team') {
            // tie: nobody gets a win
            $winner = ($totalA === $totalB) ? null : (($totalA < $totalB) ? 'A' : 'B');
        } else {
            $activeTotals = array_slice($totals, 0, $pc);
            $min          = min($activeTotals);
            $winnerPlayer = (count(array_keys($activeTotals, $min)) > 1) ? null : array_search($min, $activeTotals) + 1;
        }
    }

    $st2 = $pdo->prepare(
        "UPDATE games
         SET totalA=?, totalB=?,
             total1=?, total2=?, total3=?, total4=?,
             status=?,
             winner=?, winner_player=?
         WHERE id=?"
    );
    $st2->execute([
        $totalA, $totalB,
        $totals[0], $totals[1], $totals[2], $totals[3],
        $completed ? 'completed' : 'open',
        $winner, $winnerPlayer,
        $gameId,
    ]);
}

// ==================================================================
// AUTH ENDPOINTS
// ==================================================================

/**
 * POST users/register
 * Body: { nickname, device_id }
 * Returns: { ok, user_id, token, nickname }
 *
 * If device_id already exists → refresh server_token, return user.
 * If new → create user, return.
 */
function mob_users_register(array $body): void
{
    $nickname  = mob_str($body['nickname']  ?? '', 80);
    $device_id = mob_str($body['device_id'] ?? '', 255);

    if (!$nickname || !$device_id) {
        mob_json(['error' => 'missing_fields', 'message' => 'nickname ve device_id zorunludur'], 400);
    }

    $pdo   = get_pdo();
    $token = bin2hex(random_bytes(32));
    $now   = now_mob();

    // Check if device already registered
    $st = $pdo->prepare("SELECT id, nickname FROM users WHERE device_token = ? LIMIT 1");
    $st->execute([$device_id]);
    $existing = $st->fetch();

    if ($existing) {
        // Refresh token and update nickname
        $up = $pdo->prepare("UPDATE users SET server_token = ?, nickname = ?, updated_at = ? WHERE id = ?");
        $up->execute([$token, $nickname, $now, (int)$existing['id']]);
        mob_json([
            'ok'       => true,
            'user_id'  => (int)$existing['id'],
            'token'    => $token,
            'nickname' => $nickname,
        ]);
    }

    // New user
    $ins = $pdo->prepare("INSERT INTO users (nickname, device_token, server_token, created_at, updated_at) VALUES (?,?,?,?,?)");
    $ins->execute([$nickname, $device_id, $token, $now, $now]);
    $userId = (int)$pdo->lastInsertId();

    mob_json([
        'ok'       => true,
        'user_id'  => $userId,
        'token'    => $token,
        'nickname' => $nickname,
    ]);
}

/**
 * GET users/check-nickname?nickname=X
 * Returns: { ok, available: bool }
 */
function mob_users_check_nickname(): void
{
    $nickname = mob_str($_GET['nickname'] ?? '', 80);
    if ($nickname === '' || mb_strlen($nickname) < 2) {
        mob_json(['ok' => true, 'available' => false]);
    }
    $pdo = get_pdo();
    $st  = $pdo->prepare("SELECT 1 FROM users WHERE LOWER(nickname) = LOWER(?) LIMIT 1");
    $st->execute([$nickname]);
    mob_json(['ok' => true, 'available' => !$st->fetch()]);
}

/**
 * POST users/request-code
 * Body: { nickname, email, device_id }
 * Sends a 6-digit verification code to the email.
 * If nickname is taken by ANOTHER verified user → error (unique).
 * If email is taken by ANOTHER verified user → error (different account exists).
 */
function mob_users_request_code(array $body): void
{
    $nickname  = mob_str($body['nickname']  ?? '', 80);
    $email     = mb_strtolower(trim((string)($body['email'] ?? '')));
    $password  = (string)($body['password'] ?? '');
    $device_id = mob_str($body['device_id'] ?? '', 255);

    if ($nickname === '' || mb_strlen($nickname) < 2) {
        mob_json(['error' => 'invalid_nickname', 'message' => 'Takma ad en az 2 karakter olmalı'], 400);
    }
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        mob_json(['error' => 'invalid_email', 'message' => 'Geçerli bir e-posta gir'], 400);
    }
    if (strlen($password) < 6) {
        mob_json(['error' => 'invalid_password', 'message' => 'Şifre en az 6 karakter olmalı'], 400);
    }

    $pdo = get_pdo();

    // Nickname uniqueness — if it's taken by a verified user with a DIFFERENT email, reject.
    $st = $pdo->prepare("SELECT id, email, email_verified_at FROM users WHERE LOWER(nickname) = LOWER(?) LIMIT 1");
    $st->execute([$nickname]);
    $byNick = $st->fetch();
    if ($byNick && $byNick['email_verified_at'] !== null) {
        $existingEmail = mb_strtolower((string)$byNick['email']);
        if ($existingEmail !== '' && $existingEmail !== $email) {
            mob_json([
                'error' => 'nickname_taken',
                'message' => 'Bu takma ad başka bir kullanıcı tarafından alınmış'
            ], 409);
        }
    }

    // Email uniqueness — if email is verified for a DIFFERENT nickname, reject.
    $st = $pdo->prepare("SELECT id, nickname, email_verified_at FROM users WHERE LOWER(email) = ? LIMIT 1");
    $st->execute([$email]);
    $byEmail = $st->fetch();
    if ($byEmail && $byEmail['email_verified_at'] !== null) {
        $existingNick = mb_strtolower((string)$byEmail['nickname']);
        if ($existingNick !== mb_strtolower($nickname)) {
            mob_json([
                'error' => 'email_taken',
                'message' => 'Bu e-posta farklı bir takma adla zaten kayıtlı: ' . $byEmail['nickname']
            ], 409);
        }
    }

    // Generate code
    $code = str_pad((string)random_int(0, 999999), 6, '0', STR_PAD_LEFT);
    $now  = now_mob();
    $exp  = date('Y-m-d H:i:s', strtotime($now) + 15 * 60);

    // Clean old codes for this email
    $pdo->prepare("DELETE FROM email_verifications WHERE email = ? OR expires_at < ?")
        ->execute([$email, $now]);

    $hash = password_hash($password, PASSWORD_DEFAULT);
    $ins = $pdo->prepare(
        "INSERT INTO email_verifications (email, code, nickname, password_hash, purpose, device_id, attempts, expires_at, created_at)
         VALUES (?,?,?,?,'signup',?,0,?,?)"
    );
    $ins->execute([$email, $code, $nickname, $hash, $device_id, $exp, $now]);

    mob_send_verification_email($email, $nickname, $code);

    mob_json(['ok' => true, 'message' => 'Doğrulama kodu e-postana gönderildi']);
}

/**
 * Send 6-digit verification email via direct SMTP (mail() is disabled on host).
 */
function mob_send_verification_email(string $email, string $nickname, string $code): void
{
    $subject = "Okey 101 — Doğrulama kodu: $code";
    $body    = "Merhaba $nickname,\r\n\r\n"
             . "Okey 101 Yazboz hesabını doğrulamak için aşağıdaki kodu uygulamaya gir:\r\n\r\n"
             . "    $code\r\n\r\n"
             . "Bu kod 15 dakika geçerli. Sen istemediysen bu maili yok say.\r\n\r\n"
             . "— Okey 101 Yazboz";

    try {
        smtp_send_simple(
            'mail.orhanai.com.tr', 465, true,
            'noreply@orhanai.com.tr', (string) getenv('OKEY_SMTP_PASSWORD'),
            'noreply@orhanai.com.tr', 'Okey 101 Yazboz',
            $email, $subject, $body
        );
    } catch (Throwable $e) {
        // Keep SMTP details out of the app; log them for the server owner
        error_log('[okey101] verification mail failed: ' . $e->getMessage());
        mob_json(['error' => 'mail_failed', 'message' => 'Doğrulama e-postası şu an gönderilemiyor. Lütfen biraz sonra tekrar dene.'], 503);
    }
}

/**
 * Minimal SMTP sender. Throws on failure. SSL on port 465.
 */
function smtp_send_simple(
    string $host, int $port, bool $ssl,
    string $authUser, string $authPass,
    string $fromEmail, string $fromName,
    string $toEmail, string $subject, string $body
): void {
    $proto = $ssl ? "ssl://$host" : "tcp://$host";
    $errno = 0; $errstr = '';
    $sock = @stream_socket_client("$proto:$port", $errno, $errstr, 20, STREAM_CLIENT_CONNECT);
    if (!$sock) throw new RuntimeException("SMTP connect failed: $errstr");
    stream_set_timeout($sock, 20);

    $read = function() use ($sock): string {
        $out = '';
        while (!feof($sock)) {
            $line = fgets($sock, 8192);
            if ($line === false) break;
            $out .= $line;
            if (strlen($line) >= 4 && $line[3] === ' ') break;
        }
        return $out;
    };
    $cmd = function(string $line, string $expect) use ($sock, $read): void {
        fwrite($sock, $line . "\r\n");
        $resp = $read();
        if (strpos($resp, $expect) !== 0) {
            throw new RuntimeException("SMTP error after [$line]: " . trim($resp));
        }
    };

    $read();                                    // banner 220
    $cmd("EHLO orhanai.com.tr",      '250');
    $cmd("AUTH LOGIN",               '334');
    $cmd(base64_encode($authUser),   '334');
    $cmd(base64_encode($authPass),   '235');
    $cmd("MAIL FROM:<$fromEmail>",   '250');
    $cmd("RCPT TO:<$toEmail>",       '250');
    $cmd("DATA",                     '354');

    $headers  = "From: =?UTF-8?B?" . base64_encode($fromName) . "?= <$fromEmail>\r\n";
    $headers .= "To: <$toEmail>\r\n";
    $headers .= "Subject: =?UTF-8?B?" . base64_encode($subject) . "?=\r\n";
    $headers .= "MIME-Version: 1.0\r\n";
    $headers .= "Content-Type: text/plain; charset=UTF-8\r\n";
    $headers .= "Content-Transfer-Encoding: 8bit\r\n";
    $headers .= "Date: " . date('r') . "\r\n";
    $headers .= "Message-ID: <" . bin2hex(random_bytes(8)) . "@orhanai.com.tr>\r\n";

    // Dot-stuff body
    $bodyOut = preg_replace('/^\./m', '..', $body);
    fwrite($sock, $headers . "\r\n" . $bodyOut . "\r\n.\r\n");
    $resp = $read();
    if (strpos($resp, '250') !== 0) throw new RuntimeException("SMTP DATA failed: " . trim($resp));

    fwrite($sock, "QUIT\r\n");
    fclose($sock);
}

/**
 * POST users/verify-code
 * Body: { email, code, device_id }
 * Returns: { ok, user_id, token, nickname, claimed_groups: [int] }
 *
 * On success:
 *   - Creates or refreshes the user (nickname taken from verification record).
 *   - Marks email_verified_at.
 *   - Adds user to any group where their nickname appears in past games (legacy claim).
 */
function mob_users_verify_code(array $body): void
{
    $email     = mb_strtolower(trim((string)($body['email'] ?? '')));
    $code      = preg_replace('/\D/', '', (string)($body['code'] ?? ''));
    $device_id = mob_str($body['device_id'] ?? '', 255);

    if (!filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($code) !== 6) {
        mob_json(['error' => 'invalid_input', 'message' => 'E-posta veya kod geçersiz'], 400);
    }

    $pdo = get_pdo();
    $now = now_mob();

    $st = $pdo->prepare(
        "SELECT * FROM email_verifications WHERE email = ? AND expires_at >= ? ORDER BY id DESC LIMIT 1"
    );
    $st->execute([$email, $now]);
    $row = $st->fetch();

    if (!$row) {
        mob_json(['error' => 'no_pending', 'message' => 'Doğrulama isteği bulunamadı, yeniden kod iste'], 400);
    }
    if ((int)$row['attempts'] >= 5) {
        mob_json(['error' => 'too_many_attempts', 'message' => 'Çok fazla yanlış deneme, yeniden kod iste'], 429);
    }

    if (!hash_equals((string)$row['code'], $code)) {
        $pdo->prepare("UPDATE email_verifications SET attempts = attempts + 1 WHERE id = ?")
            ->execute([(int)$row['id']]);
        mob_json(['error' => 'wrong_code', 'message' => 'Kod hatalı'], 400);
    }

    $nickname = (string)$row['nickname'];
    $token    = bin2hex(random_bytes(32));

    // Find existing user — prefer email match, fall back to nickname (case-insensitive).
    $stU = $pdo->prepare("SELECT id FROM users WHERE LOWER(email) = ? LIMIT 1");
    $stU->execute([$email]);
    $userRow = $stU->fetch();

    if (!$userRow) {
        $stU = $pdo->prepare("SELECT id FROM users WHERE LOWER(nickname) = LOWER(?) LIMIT 1");
        $stU->execute([$nickname]);
        $userRow = $stU->fetch();
    }

    $passwordHash = (string)($row['password_hash'] ?? '');
    $purpose      = (string)($row['purpose'] ?? 'signup');

    if ($userRow) {
        $userId = (int)$userRow['id'];
        if ($purpose === 'reset') {
            $pdo->prepare(
                "UPDATE users
                    SET email = ?, email_verified_at = ?, password_hash = ?,
                        device_token = ?, server_token = ?, updated_at = ?
                  WHERE id = ?"
            )->execute([$email, $now, $passwordHash, ($device_id ?: null), $token, $now, $userId]);
        } else {
            $pdo->prepare(
                "UPDATE users
                    SET nickname = ?, email = ?, email_verified_at = ?, password_hash = ?,
                        device_token = ?, server_token = ?, updated_at = ?
                  WHERE id = ?"
            )->execute([$nickname, $email, $now, $passwordHash, ($device_id ?: null), $token, $now, $userId]);
        }
    } else {
        $ins = $pdo->prepare(
            "INSERT INTO users (nickname, email, email_verified_at, password_hash, device_token, server_token, created_at, updated_at)
             VALUES (?,?,?,?,?,?,?,?)"
        );
        $ins->execute([$nickname, $email, $now, $passwordHash, ($device_id ?: null), $token, $now, $now]);
        $userId = (int)$pdo->lastInsertId();
    }

    // Consume verification record
    $pdo->prepare("DELETE FROM email_verifications WHERE email = ?")->execute([$email]);

    // Legacy claim: find groups where this nickname appeared in past games
    $claimed = mob_claim_legacy_memberships($pdo, $userId, $nickname);

    mob_json([
        'ok'             => true,
        'user_id'        => $userId,
        'token'          => $token,
        'nickname'       => $nickname,
        'claimed_groups' => $claimed,
    ]);
}

/**
 * POST users/login
 * Body: { identifier (email or nickname), password, device_id }
 * Returns: { ok, user_id, token, nickname }
 */
function mob_users_login(array $body): void
{
    $id        = trim((string)($body['identifier'] ?? ''));
    $password  = (string)($body['password'] ?? '');
    $device_id = mob_str($body['device_id'] ?? '', 255);

    if ($id === '' || $password === '') {
        mob_json(['error' => 'missing_fields', 'message' => 'Kullanıcı ve şifre gerekli'], 400);
    }

    $pdo = get_pdo();
    $isEmail = filter_var($id, FILTER_VALIDATE_EMAIL) !== false;
    $sql = $isEmail
        ? "SELECT * FROM users WHERE LOWER(email) = LOWER(?) LIMIT 1"
        : "SELECT * FROM users WHERE LOWER(nickname) = LOWER(?) LIMIT 1";
    $st = $pdo->prepare($sql);
    $st->execute([$id]);
    $u = $st->fetch();

    if (!$u || empty($u['password_hash']) || !password_verify($password, (string)$u['password_hash'])) {
        mob_json(['error' => 'invalid_credentials', 'message' => 'Bilgiler hatalı'], 401);
    }
    if (empty($u['email_verified_at'])) {
        mob_json(['error' => 'not_verified', 'message' => 'E-postanı doğrulaman gerekiyor'], 403);
    }

    // Reuse the existing session token so logging in on another device does not sign out the others.
    // (Password reset still issues a new token.)
    $token = !empty($u['server_token']) ? (string)$u['server_token'] : bin2hex(random_bytes(32));
    $now   = now_mob();
    $pdo->prepare("UPDATE users SET server_token = ?, device_token = ?, updated_at = ? WHERE id = ?")
        ->execute([$token, ($device_id ?: $u['device_token']), $now, (int)$u['id']]);

    // Also re-run legacy claim in case nicknames aligned later
    $claimed = mob_claim_legacy_memberships($pdo, (int)$u['id'], (string)$u['nickname']);

    mob_json([
        'ok'             => true,
        'user_id'        => (int)$u['id'],
        'token'          => $token,
        'nickname'       => $u['nickname'],
        'claimed_groups' => $claimed,
    ]);
}

/**
 * POST users/forgot
 * Body: { email, password (new) }
 * Sends a code to confirm email; on verify-code, password is reset.
 */
function mob_users_forgot(array $body): void
{
    $email    = mb_strtolower(trim((string)($body['email'] ?? '')));
    $password = (string)($body['password'] ?? '');
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        mob_json(['error' => 'invalid_email', 'message' => 'Geçerli bir e-posta gir'], 400);
    }
    if (strlen($password) < 6) {
        mob_json(['error' => 'invalid_password', 'message' => 'Şifre en az 6 karakter olmalı'], 400);
    }

    $pdo = get_pdo();
    $st  = $pdo->prepare("SELECT id, nickname FROM users WHERE LOWER(email) = ? LIMIT 1");
    $st->execute([$email]);
    $u = $st->fetch();
    if (!$u) {
        // To avoid enumeration, respond ok without sending if user not found
        mob_json(['ok' => true, 'message' => 'Eğer e-posta kayıtlıysa kod gönderildi']);
    }

    $code = str_pad((string)random_int(0, 999999), 6, '0', STR_PAD_LEFT);
    $now  = now_mob();
    $exp  = date('Y-m-d H:i:s', strtotime($now) + 15 * 60);
    $pdo->prepare("DELETE FROM email_verifications WHERE email = ? OR expires_at < ?")
        ->execute([$email, $now]);

    $hash = password_hash($password, PASSWORD_DEFAULT);
    $pdo->prepare(
        "INSERT INTO email_verifications (email, code, nickname, password_hash, purpose, device_id, attempts, expires_at, created_at)
         VALUES (?,?,?,?,'reset',NULL,0,?,?)"
    )->execute([$email, $code, $u['nickname'], $hash, $exp, $now]);

    mob_send_verification_email($email, (string)$u['nickname'], $code);
    mob_json(['ok' => true, 'message' => 'Şifre sıfırlama kodu gönderildi']);
}

/** Alias for verify-code; handles reset purpose automatically. */
function mob_users_reset(array $body): void { mob_users_verify_code($body); }

/**
 * Look up groups whose past games contain this nickname (case-insensitive)
 * and ensure user is in group_members for each. Returns added group ids.
 */
function mob_claim_legacy_memberships(PDO $pdo, int $userId, string $nickname): array
{
    $st = $pdo->prepare(
        "SELECT DISTINCT group_id FROM games
          WHERE group_id IS NOT NULL
            AND (LOWER(p1) = LOWER(?) OR LOWER(p2) = LOWER(?)
              OR LOWER(p3) = LOWER(?) OR LOWER(p4) = LOWER(?))"
    );
    $st->execute([$nickname, $nickname, $nickname, $nickname]);
    $groupIds = array_map('intval', array_column($st->fetchAll(), 'group_id'));
    if (!$groupIds) return [];

    $now = now_mob();
    $added = [];
    foreach ($groupIds as $gid) {
        $chk = $pdo->prepare("SELECT 1 FROM group_members WHERE group_id = ? AND user_id = ? LIMIT 1");
        $chk->execute([$gid, $userId]);
        if ($chk->fetch()) continue;
        try {
            $pdo->prepare("INSERT INTO group_members (group_id, user_id, joined_at) VALUES (?,?,?)")
                ->execute([$gid, $userId, $now]);
            $added[] = $gid;
        } catch (Throwable $e) { /* group may not exist anymore */ }
    }
    return $added;
}

/**
 * GET users/me
 * Auth required.
 * Returns: { ok, user_id, nickname }
 */
function mob_users_me(): void
{
    $pdo  = get_pdo();
    $user = require_auth($pdo);
    mob_json([
        'ok'       => true,
        'user_id'  => (int)$user['id'],
        'nickname' => $user['nickname'],
    ]);
}

/**
 * POST users/update-nickname
 * Auth required. Body: { nickname }
 */
function mob_users_update_nickname(array $body): void
{
    $pdo      = get_pdo();
    $user     = require_auth($pdo);
    $nickname = mob_str($body['nickname'] ?? '', 80);

    if (!$nickname) {
        mob_json(['error' => 'missing_fields', 'message' => 'nickname zorunludur'], 400);
    }

    $st = $pdo->prepare("UPDATE users SET nickname = ?, updated_at = ? WHERE id = ?");
    $st->execute([$nickname, now_mob(), (int)$user['id']]);
    mob_json(['ok' => true, 'nickname' => $nickname]);
}

/**
 * DELETE users/delete
 * Auth required. Deletes user and all their group memberships.
 * Groups they own are also deleted (cascades via FK).
 */
function mob_users_delete(): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $userId = (int)$user['id'];

    mob_ensure_push_schema($pdo);   // DDL must run outside the transaction
    $pdo->beginTransaction();
    try {
        // Delete group memberships
        $st = $pdo->prepare("DELETE FROM group_members WHERE user_id = ?");
        $st->execute([$userId]);

        // Push notification device tokens
        $pdo->prepare("DELETE FROM push_tokens WHERE user_id = ?")->execute([$userId]);

        // Delete the user (FKs on groups.owner_id and action_log cascade)
        $st2 = $pdo->prepare("DELETE FROM users WHERE id = ?");
        $st2->execute([$userId]);

        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        throw $e;
    }

    mob_json(['ok' => true]);
}

// ==================================================================
// GROUP ENDPOINTS
// ==================================================================

/**
 * POST groups/create
 * Auth required. Body: { name }
 * Returns: { ok, id, name, invite_code }
 */
function mob_ensure_group_team_cols(PDO $pdo): void
{
    static $checked = false;
    if ($checked) return;
    try {
        $col = $pdo->query("SHOW COLUMNS FROM `groups` LIKE 'team_a_name'")->fetch();
        if (!$col) {
            $pdo->exec("ALTER TABLE `groups` ADD COLUMN team_a_name VARCHAR(50) DEFAULT NULL, ADD COLUMN team_b_name VARCHAR(50) DEFAULT NULL");
        }
        $col2 = $pdo->query("SHOW COLUMNS FROM `groups` LIKE 'mode'")->fetch();
        if (!$col2) {
            $pdo->exec("ALTER TABLE `groups` ADD COLUMN mode VARCHAR(10) DEFAULT NULL");
        }
    } catch (Throwable $e) { /* ignore */ }
    $checked = true;
}

function mob_groups_create(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $userId = (int)$user['id'];
    $name   = mob_str($body['name'] ?? '', 100);
    $teamA  = mob_str($body['team_a_name'] ?? '', 50);
    $teamB  = mob_str($body['team_b_name'] ?? '', 50);
    $mode   = in_array($body['mode'] ?? '', ['team', 'solo3', 'solo4']) ? $body['mode'] : null;

    if (!$name) {
        mob_json(['error' => 'missing_fields', 'message' => 'Grup adı zorunludur'], 400);
    }

    mob_ensure_group_team_cols($pdo);

    // Generate a unique invite code
    $code = '';
    for ($attempt = 0; $attempt < 10; $attempt++) {
        $candidate = generate_invite_code();
        $chk = $pdo->prepare("SELECT 1 FROM `groups` WHERE invite_code = ? LIMIT 1");
        $chk->execute([$candidate]);
        if (!$chk->fetch()) { $code = $candidate; break; }
    }
    if (!$code) {
        mob_json(['error' => 'server_error', 'message' => 'Davet kodu üretilemedi, tekrar deneyin'], 500);
    }

    $now = now_mob();
    $pdo->beginTransaction();
    try {
        $ins = $pdo->prepare("INSERT INTO `groups` (name, invite_code, owner_id, created_at, team_a_name, team_b_name, mode) VALUES (?,?,?,?,?,?,?)");
        $ins->execute([$name, $code, $userId, $now, $teamA ?: null, $teamB ?: null, $mode]);
        $groupId = (int)$pdo->lastInsertId();

        // Owner is automatically a member
        $mem = $pdo->prepare("INSERT INTO group_members (group_id, user_id, joined_at) VALUES (?,?,?)");
        $mem->execute([$groupId, $userId, $now]);

        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        throw $e;
    }

    mob_json([
        'ok'          => true,
        'id'          => $groupId,
        'name'        => $name,
        'invite_code' => $code,
        'team_a_name' => $teamA ?: null,
        'team_b_name' => $teamB ?: null,
        'mode'        => $mode,
    ]);
}

/**
 * POST groups/join
 * Auth required. Body: { invite_code }
 * Returns: { ok, group: { id, name, invite_code, members: [] } }
 */
function mob_groups_join(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $userId = (int)$user['id'];
    $code   = strtoupper(mob_str($body['invite_code'] ?? '', 8));

    if (!$code) {
        mob_json(['error' => 'missing_fields', 'message' => 'Davet kodu zorunludur'], 400);
    }

    $st = $pdo->prepare("SELECT * FROM `groups` WHERE invite_code = ? LIMIT 1");
    $st->execute([$code]);
    $group = $st->fetch();
    if (!$group) {
        mob_json(['error' => 'not_found', 'message' => 'Geçersiz davet kodu'], 404);
    }

    $groupId = (int)$group['id'];

    // Already a member?
    $chk = $pdo->prepare("SELECT 1 FROM group_members WHERE group_id = ? AND user_id = ? LIMIT 1");
    $chk->execute([$groupId, $userId]);
    if (!$chk->fetch()) {
        $mem = $pdo->prepare("INSERT INTO group_members (group_id, user_id, joined_at) VALUES (?,?,?)");
        $mem->execute([$groupId, $userId, now_mob()]);
    }

    mob_json([
        'ok'    => true,
        'group' => mob_group_detail_data($pdo, $groupId),
    ]);
}

/**
 * GET groups/list
 * Auth required.
 * Returns user's groups with member_count and last_game_at.
 */
function mob_groups_list(): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $userId = (int)$user['id'];

    mob_ensure_group_team_cols($pdo);
    $st = $pdo->prepare(
        "SELECT g.id, g.name, g.invite_code, g.owner_id, g.created_at,
                g.team_a_name, g.team_b_name, g.mode,
                (g.owner_id = ?) AS is_owner,
                (SELECT COUNT(*) FROM group_members gm2
                   INNER JOIN users u2 ON u2.id = gm2.user_id
                  WHERE gm2.group_id = g.id) AS member_count,
                (SELECT MAX(ga.created_at) FROM games ga WHERE ga.group_id = g.id) AS last_game_at
         FROM `groups` g
         INNER JOIN group_members gm ON gm.group_id = g.id AND gm.user_id = ?
         ORDER BY g.created_at DESC"
    );
    $st->execute([$userId, $userId]);
    $groups = $st->fetchAll();
    foreach ($groups as &$g) { $g['is_owner'] = (bool)$g['is_owner']; }
    unset($g);

    mob_json(['ok' => true, 'groups' => $groups]);
}

/**
 * GET groups/detail?group_id=X
 * Auth required. Returns group + members list.
 */
function mob_groups_detail(): void
{
    $pdo     = get_pdo();
    $user    = require_auth($pdo);
    $groupId = (int)($_GET['group_id'] ?? 0);

    if (!$groupId) {
        mob_json(['error' => 'missing_params', 'message' => 'group_id zorunludur'], 400);
    }

    require_group_member($pdo, (int)$user['id'], $groupId);
    mob_json(['ok' => true, 'group' => mob_group_detail_data($pdo, $groupId)]);
}

/**
 * POST groups/leave
 * Auth required. Body: { group_id }
 * Owner cannot leave if other members exist (must transfer ownership or delete the group).
 */
function mob_groups_leave(array $body): void
{
    $pdo     = get_pdo();
    $user    = require_auth($pdo);
    $userId  = (int)$user['id'];
    $groupId = (int)($body['group_id'] ?? 0);

    if (!$groupId) {
        mob_json(['error' => 'missing_fields', 'message' => 'group_id zorunludur'], 400);
    }

    require_group_member($pdo, $userId, $groupId);

    // Fetch group
    $st = $pdo->prepare("SELECT * FROM `groups` WHERE id = ? LIMIT 1");
    $st->execute([$groupId]);
    $group = $st->fetch();
    if (!$group) {
        mob_json(['error' => 'not_found', 'message' => 'Grup bulunamadı'], 404);
    }

    // Check ownership + other members
    if ((int)$group['owner_id'] === $userId) {
        $cntSt = $pdo->prepare("SELECT COUNT(*) FROM group_members WHERE group_id = ? AND user_id != ?");
        $cntSt->execute([$groupId, $userId]);
        $otherCount = (int)$cntSt->fetchColumn();
        if ($otherCount > 0) {
            mob_json([
                'error'   => 'owner_cannot_leave',
                'message' => 'Grup sahibi, başka üyeler varken gruptan ayrılamaz. Önce grubu silin veya sahipliği devredin.',
            ], 400);
        }
        // If sole member, leaving = deleting the group
        $pdo->beginTransaction();
        try {
            $pdo->prepare("DELETE FROM group_members WHERE group_id = ?")->execute([$groupId]);
            $pdo->prepare("DELETE FROM `groups` WHERE id = ?")->execute([$groupId]);
            $pdo->commit();
        } catch (Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }
        mob_json(['ok' => true, 'deleted' => true]);
    }

    // Regular member leaves
    $del = $pdo->prepare("DELETE FROM group_members WHERE group_id = ? AND user_id = ?");
    $del->execute([$groupId, $userId]);
    mob_json(['ok' => true]);
}

/**
 * DELETE groups/delete
 * Auth required (owner only). Body: { group_id }
 */
function mob_groups_delete(array $body): void
{
    $pdo     = get_pdo();
    $user    = require_auth($pdo);
    $userId  = (int)$user['id'];
    $groupId = (int)($body['group_id'] ?? 0);

    if (!$groupId) {
        mob_json(['error' => 'missing_fields', 'message' => 'group_id zorunludur'], 400);
    }

    $st = $pdo->prepare("SELECT * FROM `groups` WHERE id = ? LIMIT 1");
    $st->execute([$groupId]);
    $group = $st->fetch();

    if (!$group) {
        mob_json(['error' => 'not_found', 'message' => 'Grup bulunamadı'], 404);
    }
    if ((int)$group['owner_id'] !== $userId) {
        mob_json(['error' => 'forbidden', 'message' => 'Yalnızca grup sahibi grubu silebilir'], 403);
    }

    // Cascade handled by FK; we just delete the group row.
    // (group_members and action_log have ON DELETE CASCADE)
    $pdo->beginTransaction();
    try {
        // Detach games from this group (FK is ON DELETE SET NULL)
        $pdo->prepare("UPDATE games SET group_id = NULL WHERE group_id = ?")->execute([$groupId]);
        $pdo->prepare("DELETE FROM `groups` WHERE id = ?")->execute([$groupId]);
        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        throw $e;
    }

    mob_json(['ok' => true]);
}

/**
 * GET groups/members?group_id=X
 * Auth required (must be a member). Returns the same members array as groups/detail.
 */
function mob_groups_members(): void
{
    $pdo     = get_pdo();
    $user    = require_auth($pdo);
    $groupId = (int)($_GET['group_id'] ?? 0);

    if (!$groupId) {
        mob_json(['error' => 'missing_params', 'message' => 'group_id zorunludur'], 400);
    }

    require_group_member($pdo, (int)$user['id'], $groupId);

    $detail  = mob_group_detail_data($pdo, $groupId);
    $members = $detail['members'] ?? [];
    mob_json(['ok' => true, 'members' => $members, 'owner_id' => $detail['owner_id'] ?? 0]);
}

/**
 * POST groups/kick
 * Auth required (owner only). Body: { group_id, user_id }
 * Removes a member from the group. Owner cannot kick themselves.
 */
function mob_groups_kick(array $body): void
{
    $pdo       = get_pdo();
    $user      = require_auth($pdo);
    $actorId   = (int)$user['id'];
    $groupId   = (int)($body['group_id'] ?? 0);
    $targetId  = (int)($body['user_id']  ?? 0);

    if (!$groupId || !$targetId) {
        mob_json(['error' => 'missing_fields', 'message' => 'group_id ve user_id zorunludur'], 400);
    }

    $st = $pdo->prepare("SELECT owner_id FROM `groups` WHERE id = ? LIMIT 1");
    $st->execute([$groupId]);
    $row = $st->fetch();
    if (!$row) {
        mob_json(['error' => 'not_found', 'message' => 'Grup bulunamadı'], 404);
    }
    if ((int)$row['owner_id'] !== $actorId) {
        mob_json(['error' => 'forbidden', 'message' => 'Yalnızca grup sahibi üye çıkarabilir'], 403);
    }
    if ($targetId === $actorId) {
        mob_json(['error' => 'cannot_kick_self', 'message' => 'Kendinizi çıkaramazsınız'], 400);
    }

    $del = $pdo->prepare("DELETE FROM group_members WHERE group_id = ? AND user_id = ?");
    $del->execute([$groupId, $targetId]);

    if ($del->rowCount() === 0) {
        mob_json(['error' => 'not_member', 'message' => 'Kullanıcı bu grubun üyesi değil'], 404);
    }
    mob_json(['ok' => true]);
}

/**
 * Auto-creates the group_guests table if it doesn't exist.
 */
function mob_ensure_group_guests_table(PDO $pdo): void
{
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS group_guests (
            id INT AUTO_INCREMENT PRIMARY KEY,
            group_id INT NOT NULL,
            nickname VARCHAR(64) NOT NULL,
            added_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY uk_group_guest (group_id, nickname)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ");
}

/**
 * POST groups/add-guest
 * Adds a guest (name-only, no account) to a group so they appear in the member picker.
 * Body: { group_id, nickname }
 */
function mob_groups_add_guest(array $body): void
{
    $pdo      = get_pdo();
    $user     = require_auth($pdo);
    $groupId  = (int)($body['group_id'] ?? 0);
    $nickname = trim((string)($body['nickname'] ?? ''));

    if (!$groupId || $nickname === '') {
        mob_json(['error' => 'missing_params', 'message' => 'group_id ve nickname zorunludur'], 400);
    }
    if (mb_strlen($nickname) > 64) {
        mob_json(['error' => 'too_long', 'message' => 'İsim en fazla 64 karakter olabilir'], 400);
    }

    require_group_member($pdo, (int)$user['id'], $groupId);
    mob_ensure_group_guests_table($pdo);

    // Reject if a registered member with this name already exists
    $check = $pdo->prepare(
        "SELECT u.id FROM group_members gm
         JOIN users u ON u.id = gm.user_id
         WHERE gm.group_id = ? AND LOWER(u.nickname) = LOWER(?)"
    );
    $check->execute([$groupId, $nickname]);
    if ($check->fetch()) {
        mob_json(['error' => 'already_member', 'message' => 'Bu isimde kayıtlı bir üye zaten var'], 409);
    }

    $st = $pdo->prepare(
        "INSERT IGNORE INTO group_guests (group_id, nickname) VALUES (?, ?)"
    );
    $st->execute([$groupId, $nickname]);

    mob_json(['ok' => true]);
}

/**
 * POST groups/remove-guest
 * Removes an explicitly added guest from a group.
 * Body: { group_id, nickname }
 */
function mob_groups_remove_guest(array $body): void
{
    $pdo      = get_pdo();
    $user     = require_auth($pdo);
    $groupId  = (int)($body['group_id'] ?? 0);
    $nickname = trim((string)($body['nickname'] ?? ''));

    if (!$groupId || $nickname === '') {
        mob_json(['error' => 'missing_params', 'message' => 'group_id ve nickname zorunludur'], 400);
    }

    require_group_member($pdo, (int)$user['id'], $groupId);
    mob_ensure_group_guests_table($pdo);

    $st = $pdo->prepare(
        "DELETE FROM group_guests WHERE group_id = ? AND nickname = ?"
    );
    $st->execute([$groupId, $nickname]);

    mob_json(['ok' => true]);
}

/**
 * Internal helper: build group detail array (group metadata + members).
 */
function mob_group_detail_data(PDO $pdo, int $groupId): array
{
    mob_ensure_group_team_cols($pdo);
    $st = $pdo->prepare("SELECT * FROM `groups` WHERE id = ? LIMIT 1");
    $st->execute([$groupId]);
    $group = $st->fetch();
    if (!$group) return [];

    $mSt = $pdo->prepare(
        "SELECT u.id, u.nickname, gm.joined_at,
                (g.owner_id = u.id) AS is_owner
         FROM group_members gm
         INNER JOIN users u ON u.id = gm.user_id
         INNER JOIN `groups` g ON g.id = gm.group_id
         WHERE gm.group_id = ?
         ORDER BY gm.joined_at ASC"
    );
    $mSt->execute([$groupId]);
    $members = $mSt->fetchAll();

    // Cast types
    foreach ($members as &$m) {
        $m['id']        = (int)$m['id'];
        $m['is_owner']  = (bool)$m['is_owner'];
        $m['is_legacy'] = false;
    }
    unset($m);

    // Append legacy players (names from past games not in group_members)
    $existingNames = array_map('mb_strtolower', array_column($members, 'nickname'));
    $hSt = $pdo->prepare(
        "SELECT DISTINCT name FROM (
            SELECT p1 AS name FROM games WHERE group_id = :g1 AND p1 <> ''
            UNION SELECT p2 FROM games WHERE group_id = :g2 AND p2 <> ''
            UNION SELECT p3 FROM games WHERE group_id = :g3 AND p3 <> ''
            UNION SELECT p4 FROM games WHERE group_id = :g4 AND p4 <> ''
         ) t
         ORDER BY name"
    );
    $hSt->execute([
        ':g1' => $groupId, ':g2' => $groupId,
        ':g3' => $groupId, ':g4' => $groupId,
    ]);
    $legacyId = -1;
    foreach ($hSt->fetchAll() as $row) {
        $name = trim((string)$row['name']);
        if ($name === '') continue;
        if (in_array(mb_strtolower($name), $existingNames, true)) continue;
        $members[] = [
            'id'        => $legacyId--,
            'nickname'  => $name,
            'joined_at' => '',
            'is_owner'  => false,
            'is_legacy' => true,
            'is_guest'  => false,
        ];
        $existingNames[] = mb_strtolower($name);
    }

    // Append explicitly added guest players
    mob_ensure_group_guests_table($pdo);
    $gSt = $pdo->prepare(
        "SELECT nickname FROM group_guests WHERE group_id = ? ORDER BY nickname"
    );
    $gSt->execute([$groupId]);
    foreach ($gSt->fetchAll() as $row) {
        $name = trim((string)$row['nickname']);
        if ($name === '') continue;
        if (in_array(mb_strtolower($name), $existingNames, true)) continue;
        $members[] = [
            'id'        => $legacyId--,
            'nickname'  => $name,
            'joined_at' => '',
            'is_owner'  => false,
            'is_legacy' => true,
            'is_guest'  => true,
        ];
        $existingNames[] = mb_strtolower($name);
    }

    return [
        'id'          => (int)$group['id'],
        'name'        => $group['name'],
        'invite_code' => $group['invite_code'],
        'owner_id'    => (int)$group['owner_id'],
        'created_at'  => $group['created_at'],
        'team_a_name' => $group['team_a_name'] ?? null,
        'team_b_name' => $group['team_b_name'] ?? null,
        'members'     => $members,
    ];
}

// ==================================================================
// GAMES ENDPOINTS (mobile)
// ==================================================================

/**
 * GET games/list?group_id=X
 * Auth + group member check.
 */
function mob_games_list(): void
{
    $pdo     = get_pdo();
    $user    = require_auth($pdo);
    $groupId = (int)($_GET['group_id'] ?? 0);

    if (!$groupId) {
        mob_json(['error' => 'missing_params', 'message' => 'group_id zorunludur'], 400);
    }

    require_group_member($pdo, (int)$user['id'], $groupId);

    $st = $pdo->prepare(
        "SELECT id, created_at, mode, players_count,
                teamA_name, teamB_name, teamA_id, teamB_id,
                p1, p2, p3, p4,
                hand_limit, dealer_start, status,
                totalA, totalB, total1, total2, total3, total4,
                winner, winner_player, group_id
         FROM games
         WHERE group_id = ?
         ORDER BY id DESC
         LIMIT 500"
    );
    $st->execute([$groupId]);
    mob_json(['ok' => true, 'games' => $st->fetchAll()]);
}

/**
 * GET games/get?id=X
 * Auth + group member check. Returns game + hands (with entered_by_name).
 */
function mob_games_get(): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $gameId = (int)($_GET['id'] ?? 0);

    if (!$gameId) {
        mob_json(['error' => 'missing_params', 'message' => 'id zorunludur'], 400);
    }

    $st = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $st->execute([$gameId]);
    $game = $st->fetch();
    if (!$game) {
        mob_json(['error' => 'not_found', 'message' => 'Oyun bulunamadı'], 404);
    }

    // Group check (if the game belongs to a group)
    if ($game['group_id']) {
        require_group_member($pdo, (int)$user['id'], (int)$game['group_id']);
    }

    $hSt = $pdo->prepare("SELECT * FROM hands WHERE game_id = ? ORDER BY hand_no ASC");
    $hSt->execute([$gameId]);
    $hands = $hSt->fetchAll();
    mob_add_timing($pdo, $game, $hands);

    mob_json(['ok' => true, 'game' => $game, 'hands' => $hands]);
}

/**
 * POST games/create
 * Auth + group member check.
 * Body: same as existing api.php games/create + group_id
 */
function mob_set_game_seating(PDO $pdo, int $gameId, string $dir, string $seatOrder, int $count): void
{
    mob_ensure_schema($pdo);
    if (in_array('dealer_dir', mob_table_cols($pdo, 'games'), true)) {
        $pdo->prepare("UPDATE games SET dealer_dir = ? WHERE id = ?")->execute([$dir, $gameId]);
    }
    $seats = array_map('intval', explode(',', $seatOrder));
    $seats = array_values(array_filter($seats, fn($seat) => $seat >= 1 && $seat <= $count));
    $sorted = $seats;
    sort($sorted);
    if ($sorted === range(1, $count) && in_array('seat_order', mob_table_cols($pdo, 'games'), true)) {
        $pdo->prepare("UPDATE games SET seat_order = ? WHERE id = ?")->execute([implode(',', $seats), $gameId]);
    }
}

function mob_games_create(array $body): void
{
    $pdo     = get_pdo();
    $user    = require_auth($pdo);
    $userId  = (int)$user['id'];
    $groupId = (int)($body['group_id'] ?? 0);

    if (!$groupId) {
        mob_json(['error' => 'missing_fields', 'message' => 'group_id zorunludur'], 400);
    }

    require_group_member($pdo, $userId, $groupId);

    $mode       = mob_str($body['mode'] ?? 'team', 10);
    $handLimit  = mob_int($body['hand_limit']  ?? 11, 1, 99);
    $dealerStart = mob_int($body['dealer_start'] ?? 1, 1, 4);
    $dealerDir   = (($body['dealer_dir'] ?? 'ccw') === 'cw') ? 'cw' : 'ccw';

    if ($mode === 'team') {
        $teamA_id = isset($body['teamA_id']) ? (int)$body['teamA_id'] : (isset($body['teamA_sel']) ? (int)$body['teamA_sel'] : null);
        $teamB_id = isset($body['teamB_id']) ? (int)$body['teamB_id'] : (isset($body['teamB_sel']) ? (int)$body['teamB_sel'] : null);

        $teamA_name = mob_str($body['teamA_name'] ?? '', 100);
        $teamB_name = mob_str($body['teamB_name'] ?? '', 100);
        $p1 = mob_str($body['p1'] ?? '', 80);
        $p2 = mob_str($body['p2'] ?? '', 80);
        $p3 = mob_str($body['p3'] ?? '', 80);
        $p4 = mob_str($body['p4'] ?? '', 80);

        // Autofill from saved teams
        if ($teamA_id) {
            $tSt = $pdo->prepare("SELECT name,p1,p2 FROM teams WHERE id = ? LIMIT 1");
            $tSt->execute([$teamA_id]);
            if ($t = $tSt->fetch()) {
                if (!$teamA_name) $teamA_name = (string)$t['name'];
                if (!$p1) $p1 = (string)$t['p1'];
                if (!$p2) $p2 = (string)$t['p2'];
            }
        }
        if ($teamB_id) {
            $tSt = $pdo->prepare("SELECT name,p1,p2 FROM teams WHERE id = ? LIMIT 1");
            $tSt->execute([$teamB_id]);
            if ($t = $tSt->fetch()) {
                if (!$teamB_name) $teamB_name = (string)$t['name'];
                if (!$p3) $p3 = (string)$t['p1'];
                if (!$p4) $p4 = (string)$t['p2'];
            }
        }

        $missing = [];
        foreach (['teamA_name' => $teamA_name, 'teamB_name' => $teamB_name, 'p1' => $p1, 'p2' => $p2, 'p3' => $p3, 'p4' => $p4] as $k => $v) {
            if (!$v) $missing[] = $k;
        }
        if ($missing) {
            mob_json(['error' => 'missing_fields', 'missing' => $missing], 400);
        }

        $ins = $pdo->prepare(
            "INSERT INTO games
             (created_at, mode, players_count, teamA_id, teamB_id, teamA_name, teamB_name,
              p1, p2, p3, p4, hand_limit, dealer_start, status, group_id)
             VALUES (NOW(),'team',4,?,?,?,?,?,?,?,?,?,?,'open',?)"
        );
        $ins->execute([$teamA_id, $teamB_id, $teamA_name, $teamB_name, $p1, $p2, $p3, $p4, $handLimit, $dealerStart, $groupId]);
        $newId = (int)$pdo->lastInsertId();

        mob_set_game_seating($pdo, $newId, $dealerDir, (string)($body['seat_order'] ?? ''), 4);
        write_action_log($pdo, $groupId, $userId, 'game_create', "game_id=$newId mode=team");
        mob_json(['ok' => true, 'id' => $newId]);
    }

    if ($mode === 'solo') {
        $playersCount = mob_int($body['players_count'] ?? 3, 3, 4);
        $p1 = mob_str($body['p1'] ?? '', 80);
        $p2 = mob_str($body['p2'] ?? '', 80);
        $p3 = mob_str($body['p3'] ?? '', 80);
        $p4 = mob_str($body['p4'] ?? '', 80);

        $missing = [];
        if (!$p1) $missing[] = 'p1';
        if (!$p2) $missing[] = 'p2';
        if (!$p3) $missing[] = 'p3';
        if ($playersCount === 4 && !$p4) $missing[] = 'p4';
        if ($missing) {
            mob_json(['error' => 'missing_fields', 'missing' => $missing], 400);
        }

        $ins = $pdo->prepare(
            "INSERT INTO games
             (created_at, mode, players_count, teamA_name, teamB_name,
              p1, p2, p3, p4, hand_limit, dealer_start, status, group_id)
             VALUES (NOW(),'solo',?,'','',?,?,?,?,?,?,'open',?)"
        );
        $ins->execute([$playersCount, $p1, $p2, $p3, ($playersCount === 4 ? $p4 : ''), $handLimit, $dealerStart, $groupId]);
        $newId = (int)$pdo->lastInsertId();

        mob_set_game_seating($pdo, $newId, $dealerDir, (string)($body['seat_order'] ?? ''), $playersCount);
        write_action_log($pdo, $groupId, $userId, 'game_create', "game_id=$newId mode=solo");
        mob_json(['ok' => true, 'id' => $newId]);
    }

    mob_json(['error' => 'invalid_mode', 'message' => 'Geçersiz oyun modu'], 400);
}

/**
 * Add epoch timestamps used for game / hand durations.
 * games.created_at is written by MySQL NOW() (server time zone) while hands.created_at is written
 * by PHP (UTC), so both are converted to epoch seconds here to make them comparable.
 */
function mob_add_timing(PDO $pdo, array &$game, array &$hands): void
{
    $st = $pdo->prepare("SELECT UNIX_TIMESTAMP(created_at) FROM games WHERE id = ?");
    $st->execute([(int)$game['id']]);
    $ts = $st->fetchColumn();
    $game['started_ts'] = $ts === false || $ts === null ? null : (int)$ts;
    $pp = mob_photo_path((int)$game['id']);
    $game['photo_ts'] = is_file($pp) ? (int)filemtime($pp) : null;
    foreach ($hands as &$h) {
        $t = isset($h['created_at']) ? strtotime($h['created_at'] . ' UTC') : false;
        $h['created_ts'] = $t === false ? null : $t;
    }
    unset($h);
}

/**
 * GET games/since?game_id=X&since=TIMESTAMP
 * Auth + group member. Polls for changes since a timestamp.
 * Returns: { ok, changed: bool, game: {}, hands: [] }
 */
function mob_games_since(): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $gameId = (int)($_GET['game_id'] ?? 0);
    $since  = mob_str($_GET['since'] ?? '', 30);

    if (!$gameId) {
        mob_json(['error' => 'missing_params', 'message' => 'game_id zorunludur'], 400);
    }

    $st = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $st->execute([$gameId]);
    $game = $st->fetch();
    if (!$game) {
        mob_json(['error' => 'not_found', 'message' => 'Oyun bulunamadı'], 404);
    }

    if ($game['group_id']) {
        require_group_member($pdo, (int)$user['id'], (int)$game['group_id']);
    }

    $hSt = $pdo->prepare("SELECT * FROM hands WHERE game_id = ? ORDER BY hand_no ASC");
    $hSt->execute([$gameId]);
    $hands = $hSt->fetchAll();
    mob_add_timing($pdo, $game, $hands);

    // Determine if anything changed since the given timestamp
    $changed = false;
    if ($since) {
        // Check for any hand created_at or updated_at after $since
        foreach ($hands as $h) {
            if (isset($h['created_at']) && $h['created_at'] > $since) {
                $changed = true;
                break;
            }
        }
        // Also check the game row itself
        if (!$changed && isset($game['updated_at']) && $game['updated_at'] > $since) {
            $changed = true;
        }
        // Fallback: if no updated_at on game, check status changes via created_at
        if (!$changed && (!isset($game['updated_at']) || !$game['updated_at'])) {
            $changed = true; // Cannot determine, assume changed
        }
    } else {
        $changed = true; // No since param → return everything
    }

    mob_json([
        'ok'      => true,
        'changed' => $changed,
        'game'    => $game,
        'hands'   => $hands,
    ]);
}

// ==================================================================
// HANDS ENDPOINTS (mobile)
// ==================================================================

/**
 * POST hands/create
 * Auth + group member. Saves entered_by / entered_by_name. Writes action_log.
 */
function mob_hands_create(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $userId = (int)$user['id'];

    $gameId = (int)($body['game_id'] ?? 0);
    $handNo = (int)($body['hand_no'] ?? 0);
    if (!$gameId || !$handNo) {
        mob_json(['error' => 'missing_fields', 'message' => 'game_id ve hand_no zorunludur'], 400);
    }

    $gSt = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $gSt->execute([$gameId]);
    $g = $gSt->fetch();
    if (!$g) {
        mob_json(['error' => 'not_found', 'message' => 'Oyun bulunamadı'], 404);
    }
    if (($g['status'] ?? '') === 'completed') {
        mob_json(['error' => 'game_completed', 'message' => 'Tamamlanmış oyuna el eklenemez'], 400);
    }

    // Group membership check
    if ($g['group_id']) {
        require_group_member($pdo, $userId, (int)$g['group_id']);
    }

    // Duplicate hand check
    $chk = $pdo->prepare("SELECT id FROM hands WHERE game_id = ? AND hand_no = ? LIMIT 1");
    $chk->execute([$gameId, $handNo]);
    if ($chk->fetch()) {
        mob_json(['error' => 'hand_exists', 'message' => 'Bu el zaten kayıtlı'], 409);
    }

    mob_ensure_schema($pdo);
    $cols = mob_table_cols($pdo, 'hands');

    $fields = [];
    $vals   = [];
    $args   = [];

    $put = function (string $col, $val) use (&$fields, &$vals, &$args, $cols) {
        if (!in_array($col, $cols, true)) return;
        $fields[] = $col;
        $vals[]   = '?';
        $args[]   = $val;
    };

    $put('game_id', $gameId);
    $put('hand_no', $handNo);

    for ($i = 1; $i <= 4; $i++) $put("p{$i}_points",   (int)($body["p{$i}_points"]   ?? 0));
    for ($i = 1; $i <= 4; $i++) $put("baraj_p{$i}",     (int)($body["baraj_p{$i}"]    ?? 0));
    for ($i = 1; $i <= 4; $i++) $put("finished_p{$i}",  (int)($body["finished_p{$i}"] ?? 0));

    for ($i = 1; $i <= 4; $i++) $put("double_p{$i}", (int)($body["double_p{$i}"] ?? 0) ? 1 : 0);

    [$A, $B, $teamA_finished, $teamB_finished] = mob_team_points($body, ($g['mode'] ?? '') === 'team');
    $put('teamA_finished', $teamA_finished);
    $put('teamB_finished', $teamB_finished);

    // Compute team points if applicable
    if (($g['mode'] ?? '') === 'team') {
        $put('teamA_points', $A);
        $put('teamB_points', $B);
    }

    // Mobile-only metadata
    $put('entered_by',      $userId);
    $put('entered_by_name', $user['nickname']);
    $put('created_at',      now_mob());

    $sql = "INSERT INTO hands (" . implode(',', $fields) . ") VALUES (" . implode(',', $vals) . ")";
    $ins = $pdo->prepare($sql);
    $ins->execute($args);
    $handId = (int)$pdo->lastInsertId();

    mob_recompute_game($pdo, $g);

    if ($g['group_id']) {
        write_action_log($pdo, (int)$g['group_id'], $userId, 'hand_create', "game_id=$gameId hand_no=$handNo hand_id=$handId");
    }

    $hasFinisher = false;
    for ($i = 1; $i <= 4; $i++) if ((int)($body["finished_p{$i}"] ?? 0)) $hasFinisher = true;
    // Keep the existing alert and Live Activity updates independent.
    mob_json_then(['ok' => true, 'id' => $handId], function () use ($pdo, $g, $gameId, $handNo, $body, $userId, $hasFinisher) {
        try {
            if ($hasFinisher && $g['group_id']) {
                mob_notify_hand_finished($pdo, $g, $handNo, $body, $userId);
            }
        } finally {
            mob_live_publish($pdo, $gameId);
        }
    });
}

/**
 * POST hands/update
 * Auth + group member. Updates hand, writes action_log.
 */
function mob_hands_update(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $userId = (int)$user['id'];

    $id     = (int)($body['id']      ?? 0);
    $gameId = (int)($body['game_id'] ?? 0);
    $handNo = (int)($body['hand_no'] ?? 0);
    if (!$id || !$gameId || !$handNo) {
        mob_json(['error' => 'missing_fields', 'message' => 'id, game_id ve hand_no zorunludur'], 400);
    }

    $gSt = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $gSt->execute([$gameId]);
    $g = $gSt->fetch();
    if (!$g) {
        mob_json(['error' => 'not_found', 'message' => 'Oyun bulunamadı'], 404);
    }

    if ($g['group_id']) {
        require_group_member($pdo, $userId, (int)$g['group_id']);
    }

    mob_ensure_schema($pdo);
    $cols = mob_table_cols($pdo, 'hands');

    $sets = [];
    $args = [];
    $set  = function (string $col, $val) use (&$sets, &$args, $cols) {
        if (!in_array($col, $cols, true)) return;
        $sets[] = "$col=?";
        $args[] = $val;
    };

    $set('hand_no', $handNo);
    for ($i = 1; $i <= 4; $i++) $set("p{$i}_points",   (int)($body["p{$i}_points"]   ?? 0));
    for ($i = 1; $i <= 4; $i++) $set("baraj_p{$i}",     (int)($body["baraj_p{$i}"]    ?? 0));
    for ($i = 1; $i <= 4; $i++) $set("finished_p{$i}",  (int)($body["finished_p{$i}"] ?? 0));

    for ($i = 1; $i <= 4; $i++) $set("double_p{$i}", (int)($body["double_p{$i}"] ?? 0) ? 1 : 0);

    [$A, $B, $teamA_finished, $teamB_finished] = mob_team_points($body, ($g['mode'] ?? '') === 'team');
    $set('teamA_finished', $teamA_finished);
    $set('teamB_finished', $teamB_finished);

    if (($g['mode'] ?? '') === 'team') {
        $set('teamA_points', $A);
        $set('teamB_points', $B);
    }

    $sql    = "UPDATE hands SET " . implode(',', $sets) . " WHERE id=? AND game_id=?";
    $args[] = $id;
    $args[] = $gameId;
    $upSt   = $pdo->prepare($sql);
    $upSt->execute($args);

    mob_recompute_game($pdo, $g);

    if ($g['group_id']) {
        write_action_log($pdo, (int)$g['group_id'], $userId, 'hand_update', "game_id=$gameId hand_id=$id hand_no=$handNo");
    }

    mob_json_then(['ok' => true], function () use ($pdo, $gameId) {
        mob_live_publish($pdo, $gameId);
    });
}

/**
 * DELETE hands/delete
 * Auth + group member. Body: { id, game_id }
 */
function mob_hands_delete(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $userId = (int)$user['id'];

    $id     = (int)($body['id']      ?? 0);
    $gameId = (int)($body['game_id'] ?? 0);
    if (!$id || !$gameId) {
        mob_json(['error' => 'missing_fields', 'message' => 'id ve game_id zorunludur'], 400);
    }

    $gSt = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $gSt->execute([$gameId]);
    $g = $gSt->fetch();
    if (!$g) {
        mob_json(['error' => 'not_found', 'message' => 'Oyun bulunamadı'], 404);
    }

    if ($g['group_id']) {
        require_group_member($pdo, $userId, (int)$g['group_id']);
    }

    $del = $pdo->prepare("DELETE FROM hands WHERE id = ? AND game_id = ?");
    $del->execute([$id, $gameId]);

    mob_recompute_game($pdo, $g);

    if ($g['group_id']) {
        write_action_log($pdo, (int)$g['group_id'], $userId, 'hand_delete', "game_id=$gameId hand_id=$id");
    }

    mob_json_then(['ok' => true], function () use ($pdo, $gameId) {
        mob_live_publish($pdo, $gameId);
    });
}

/**
 * DELETE games/delete
 * Auth + group member. Body: { id }
 * Removes the game and its hands.
 */
function mob_games_delete(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $userId = (int)$user['id'];

    $id = (int)($body['id'] ?? 0);
    if (!$id) {
        mob_json(['error' => 'missing_fields', 'message' => 'id zorunludur'], 400);
    }

    $gSt = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $gSt->execute([$id]);
    $g = $gSt->fetch();
    if (!$g) {
        mob_json(['error' => 'not_found', 'message' => 'Oyun bulunamadı'], 404);
    }

    if ($g['group_id']) {
        require_group_member($pdo, $userId, (int)$g['group_id']);
    }

    $pdo->prepare("DELETE FROM hands WHERE game_id = ?")->execute([$id]);
    $pdo->prepare("DELETE FROM games WHERE id = ?")->execute([$id]);
    @unlink(mob_photo_path($id));

    if ($g['group_id']) {
        write_action_log($pdo, (int)$g['group_id'], $userId, 'game_delete', "game_id=$id");
    }

    mob_json_then(['ok' => true], function () use ($pdo, $id) {
        mob_live_publish($pdo, $id);
    });
}

// ==================================================================
// GAME PHOTO (winners' photo, visible to everyone in the group)
// ==================================================================

function mob_photo_dir(): string
{
    // /home/<user>/okey101_private/photos  (outside public_html, served only through photo-get)
    return dirname(__DIR__, 2) . '/okey101_private/photos';
}

function mob_photo_path(int $gameId): string
{
    return mob_photo_dir() . '/game_' . $gameId . '.jpg';
}

function mob_photo_game_for_member(PDO $pdo, int $userId, int $gameId): array
{
    $st = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $st->execute([$gameId]);
    $g = $st->fetch();
    if (!$g) mob_json(['error' => 'not_found', 'message' => 'Oyun bulunamadı'], 404);
    if ($g['group_id']) require_group_member($pdo, $userId, (int)$g['group_id']);
    return $g;
}

/** POST games/photo  { game_id, image: base64 jpeg/png } -> stored as a resized JPEG (max 1080px, no EXIF) */
function mob_games_photo_put(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $gameId = (int)($body['game_id'] ?? 0);
    $g = mob_photo_game_for_member($pdo, (int)$user['id'], $gameId);

    $raw = base64_decode((string)($body['image'] ?? ''), true);
    if ($raw === false || strlen($raw) < 100 || strlen($raw) > 6 * 1024 * 1024) {
        mob_json(['error' => 'bad_image', 'message' => 'Geçersiz ya da çok büyük fotoğraf'], 400);
    }
    $info = @getimagesizefromstring($raw);
    if (!$info || !in_array($info[2], [IMAGETYPE_JPEG, IMAGETYPE_PNG], true)) {
        mob_json(['error' => 'bad_image', 'message' => 'Sadece JPEG/PNG kabul edilir'], 400);
    }

    $out = $raw;
    if (function_exists('imagecreatefromstring')) {
        $img = @imagecreatefromstring($raw);
        if ($img) {
            $w = imagesx($img); $h = imagesy($img);
            $max = 1080;
            if (max($w, $h) > $max) {
                $k  = $max / max($w, $h);
                $nw = (int)round($w * $k); $nh = (int)round($h * $k);
                $dst = imagecreatetruecolor($nw, $nh);
                imagecopyresampled($dst, $img, 0, 0, 0, 0, $nw, $nh, $w, $h);
                imagedestroy($img);
                $img = $dst;
            }
            ob_start();
            imagejpeg($img, null, 78);
            $out = ob_get_clean();
            imagedestroy($img);
        }
    }

    $dir = mob_photo_dir();
    if (!is_dir($dir) && !@mkdir($dir, 0700, true)) {
        mob_json(['error' => 'server_error', 'message' => 'Fotoğraf kaydedilemedi'], 500);
    }
    if (@file_put_contents(mob_photo_path($gameId), $out) === false) {
        mob_json(['error' => 'server_error', 'message' => 'Fotoğraf kaydedilemedi'], 500);
    }
    if ($g['group_id']) {
        write_action_log($pdo, (int)$g['group_id'], (int)$user['id'], 'game_photo', "game_id=$gameId bytes=" . strlen($out));
    }
    mob_json(['ok' => true, 'photo_ts' => (int)filemtime(mob_photo_path($gameId))]);
}

/** POST games/photo-delete  { game_id } -> any group member can remove the photo */
function mob_games_photo_delete(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $gameId = (int)($body['game_id'] ?? 0);
    $g = mob_photo_game_for_member($pdo, (int)$user['id'], $gameId);
    @unlink(mob_photo_path($gameId));
    if ($g['group_id']) {
        write_action_log($pdo, (int)$g['group_id'], (int)$user['id'], 'game_photo_delete', "game_id=$gameId");
    }
    mob_json(['ok' => true]);
}

/**
 * POST games/notify-complete { game_id }
 * Called by the app of the person who finished the game once the winners' photo was taken and the
 * game-over screen was closed. Sends the game-over push (with the photo) to the other group members.
 * Sent at most once per game.
 */
function mob_games_notify_complete(array $body): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $gameId = (int)($body['game_id'] ?? 0);
    $g = mob_photo_game_for_member($pdo, (int)$user['id'], $gameId);
    mob_ensure_schema($pdo);

    if (($g['status'] ?? '') !== 'completed') {
        mob_json(['ok' => true, 'sent' => false, 'reason' => 'not_completed']);
    }
    // claim: only the first caller sends
    $claim = $pdo->prepare("UPDATE games SET game_over_notified = 1 WHERE id = ? AND game_over_notified = 0");
    $claim->execute([$gameId]);
    if ($claim->rowCount() !== 1 || !$g['group_id']) {
        mob_json(['ok' => true, 'sent' => false, 'reason' => 'already_sent']);
    }
    mob_json_then(['ok' => true, 'sent' => true], function () use ($pdo, $g, $user) {
        mob_send_game_over_push($pdo, $g, (int)$user['id']);
    });
}

function mob_send_game_over_push(PDO $pdo, array $g, int $actorId): void
{
    $cfg = mob_apns_config();
    if (!$cfg) { error_log('[okey101] push skipped: push_config.php missing or incomplete'); return; }

    mob_ensure_push_schema($pdo);
    $st = $pdo->prepare(
        "SELECT t.token, t.env FROM push_tokens t
         JOIN group_members m ON m.user_id = t.user_id
         WHERE m.group_id = ? AND t.user_id <> ?"
    );
    $st->execute([(int)$g['group_id'], $actorId]);
    $recipients = $st->fetchAll();
    if (!$recipients) return;

    $gs = $pdo->prepare("SELECT * FROM games WHERE id = ? LIMIT 1");
    $gs->execute([(int)$g['id']]);
    $g = $gs->fetch() ?: $g;

    $team  = ($g['mode'] ?? '') === 'team';
    $count = $team ? 4 : (int)$g['players_count'];
    $names = [];
    for ($i = 1; $i <= $count; $i++) $names[$i] = trim((string)($g["p{$i}"] ?? '')) ?: "Oyuncu $i";

    if ($team) {
        $an = trim((string)($g['teamA_name'] ?? '')) ?: 'Takım A';
        $bn = trim((string)($g['teamB_name'] ?? '')) ?: 'Takım B';
        $w = $g['winner'] ?? null;
        $winnerName = $w === 'A' ? $an : ($w === 'B' ? $bn : null);
        $scores = "Skor: $an " . (int)$g['totalA'] . " – $bn " . (int)$g['totalB'];
    } else {
        $wp = (int)($g['winner_player'] ?? 0);
        $winnerName = ($wp >= 1 && isset($names[$wp])) ? $names[$wp] : null;
        $tp = [];
        for ($i = 1; $i <= $count; $i++) $tp[] = $names[$i] . ' ' . (int)$g["total{$i}"];
        $scores = 'Skor: ' . implode(' · ', $tp);
    }
    $title = $winnerName ? "🏆 Oyun bitti! Kazanan: $winnerName" : '🤝 Oyun bitti! Berabere';
    $text  = $scores . "\nFotoğrafı görmek ve paylaşmak için dokun";

    $custom = ['game_id' => (int)$g['id'], 'group_id' => (int)$g['group_id'], 'type' => 'game_over'];

    foreach ($recipients as $r) {
        [$code, $reason] = mob_apns_send($cfg, $r['token'], $r['env'], $title, $text, $custom);
        if ($code === 410 || ($code === 400 && in_array($reason, ['BadDeviceToken', 'DeviceTokenNotForTopic'], true))) {
            $pdo->prepare("DELETE FROM push_tokens WHERE token = ?")->execute([$r['token']]);
        } elseif ($code !== 200) {
            error_log("[okey101] apns $code $reason");
        }
    }
}

/** GET games/photo-get?id=X -> image/jpeg (group members only) */
function mob_games_photo_get(): void
{
    $pdo    = get_pdo();
    $user   = require_auth($pdo);
    $gameId = (int)($_GET['id'] ?? 0);
    mob_photo_game_for_member($pdo, (int)$user['id'], $gameId);
    $path = mob_photo_path($gameId);
    if (!is_file($path)) mob_json(['error' => 'not_found', 'message' => 'Fotoğraf yok'], 404);
    header('Content-Type: image/jpeg');
    header('Content-Length: ' . filesize($path));
    header('Cache-Control: private, max-age=86400');
    readfile($path);
    exit;
}

// ==================================================================
// TEAMS (pass-through)
// ==================================================================

/**
 * GET teams/list
 * Auth required.
 */
function mob_teams_list(): void
{
    $pdo  = get_pdo();
    require_auth($pdo);
    $st = $pdo->query("SELECT id, name, p1, p2, created_at FROM teams ORDER BY id DESC");
    mob_json(['ok' => true, 'teams' => $st->fetchAll()]);
}

// ==================================================================
// RULES (pass-through, no auth)
// ==================================================================

/**
 * GET rules/list
 * No auth needed.
 */
function mob_rules_list(): void
{
    $pdo = get_pdo();

    // Ensure rules table exists (mirrors api.php logic)
    try {
        $pdo->query("SELECT 1 FROM rules LIMIT 1");
    } catch (Throwable $e) {
        $msg = $e->getMessage();
        if (strpos($msg, '42S02') !== false || strpos($msg, '1146') !== false) {
            mob_json(['ok' => true, 'rules' => []]);
        }
        throw $e;
    }

    $st = $pdo->query("SELECT id, text, sort_order FROM rules ORDER BY sort_order ASC, id ASC");
    mob_json(['ok' => true, 'rules' => $st->fetchAll()]);
}

// ==================================================================
// STATS
// ==================================================================

/**
 * GET stats/players?group_id=X&range=all/year/month
 * Auth + group member.
 */
function mob_stats_players(): void
{
    $pdo     = get_pdo();
    $user    = require_auth($pdo);
    $groupId = (int)($_GET['group_id'] ?? 0);
    $range   = mob_str($_GET['range'] ?? 'all', 10);

    if (!$groupId) {
        mob_json(['error' => 'missing_params', 'message' => 'group_id zorunludur'], 400);
    }

    require_group_member($pdo, (int)$user['id'], $groupId);

    // Fetch games for this group only
    $gSt = $pdo->prepare(
        "SELECT id, created_at, mode, players_count,
                teamA_name, teamB_name, p1, p2, p3, p4,
                hand_limit, status, winner, winner_player
         FROM games
         WHERE group_id = ?
         ORDER BY id DESC
         LIMIT 500"
    );
    $gSt->execute([$groupId]);
    $games = $gSt->fetchAll();

    // Range filter
    $now    = new DateTime('now', new DateTimeZone('UTC'));
    $filter = function ($created_at) use ($range, $now): bool {
        if ($range === 'all' || !$created_at) return true;
        try {
            $dt = new DateTime(str_replace(' ', 'T', $created_at), new DateTimeZone('UTC'));
        } catch (Throwable $e) {
            return true;
        }
        if ($range === 'year')  return $dt->format('Y')   === $now->format('Y');
        if ($range === 'month') return $dt->format('Y-m') === $now->format('Y-m');
        return true;
    };

    $gameIds = [];
    $gmap    = [];
    foreach ($games as $g) {
        if (!$filter($g['created_at'] ?? null)) continue;
        $id          = (int)$g['id'];
        $gameIds[]   = $id;
        $gmap[$id]   = $g;
    }

    // Fetch hands in chunks
    $handsByGame = [];
    if ($gameIds) {
        foreach (array_chunk($gameIds, 200) as $ch) {
            $in  = implode(',', array_fill(0, count($ch), '?'));
            $hSt = $pdo->prepare("SELECT * FROM hands WHERE game_id IN ($in)");
            $hSt->execute($ch);
            foreach ($hSt->fetchAll() as $h) {
                $gid = (int)$h['game_id'];
                if (!isset($handsByGame[$gid])) $handsByGame[$gid] = [];
                $handsByGame[$gid][] = $h;
            }
        }
    }

    $colsHands = [];
    try { $colsHands = mob_table_cols($pdo, 'hands'); } catch (Throwable $e) { $colsHands = []; }

    $players = [];

    $ensure = function (string $name) use (&$players) {
        $n = trim($name);
        if ($n === '') return null;
        if (!isset($players[$n])) {
            $players[$n] = [
                'name'                => $n,
                'games_total'         => 0,
                'games_completed'     => 0,
                'games_open'          => 0,
                'wins'                => 0,
                'team_games'          => 0,
                'solo_games'          => 0,
                'team_wins'           => 0,
                'solo_wins'           => 0,
                'hands_total'         => 0,
                'raw_points'          => 0,
                'net_points'          => 0,
                'baraj_count'         => 0,
                'finished_count'      => 0,
                'team_finished_hands' => 0,
            ];
        }
        return $n;
    };

    foreach ($gmap as $gid => $g) {
        // Exclude in-progress games entirely from stats
        if (($g['status'] ?? '') !== 'completed') continue;

        $mode  = $g['mode'] ?? 'team';
        $pc    = (int)($g['players_count'] ?? 4);
        $names = [
            trim((string)$g['p1']),
            trim((string)$g['p2']),
            trim((string)$g['p3']),
            trim((string)$g['p4']),
        ];
        if ($mode === 'solo') $names = array_slice($names, 0, max(3, min(4, $pc)));

        $isCompleted  = true;
        $winnerNames  = [];
        if ($isCompleted) {
            if ($mode === 'team') {
                if (($g['winner'] ?? null) === 'A') $winnerNames = array_slice($names, 0, 2);
                if (($g['winner'] ?? null) === 'B') $winnerNames = array_slice($names, 2, 2);
            } else {
                $wp = (int)($g['winner_player'] ?? 0);
                if ($wp >= 1 && $wp <= count($names)) $winnerNames = [$names[$wp - 1]];
            }
        }

        foreach ($names as $nm) {
            $pn = $ensure($nm);
            if (!$pn) continue;
            $players[$pn]['games_total']++;
            if ($isCompleted) $players[$pn]['games_completed']++; else $players[$pn]['games_open']++;
            if ($mode === 'team') $players[$pn]['team_games']++; else $players[$pn]['solo_games']++;
            if ($isCompleted && in_array($nm, $winnerNames, true)) {
                $players[$pn]['wins']++;
                if ($mode === 'team') $players[$pn]['team_wins']++; else $players[$pn]['solo_wins']++;
            }
        }

        $hands = $handsByGame[$gid] ?? [];
        foreach ($hands as $h) {
            for ($i = 1; $i <= 4; $i++) {
                if ($mode === 'solo' && $i > count($names)) continue;
                $nm = $names[$i - 1] ?? '';
                $pn = $ensure($nm);
                if (!$pn) continue;

                $pts = (int)($h["p{$i}_points"]   ?? 0);
                if ($mode === 'team') $pts *= mob_team_mult($h, $i);
                $bar = (int)($h["baraj_p{$i}"]    ?? 0);
                $fin = (int)($h["finished_p{$i}"] ?? 0);

                $players[$pn]['hands_total']++;
                $players[$pn]['raw_points']    += $pts;
                $players[$pn]['net_points']    += ($pts - 100 * $bar - 100 * $fin);
                $players[$pn]['baraj_count']   += $bar;
                $players[$pn]['finished_count'] += $fin;
            }

            if ($mode === 'team') {
                $ta = (int)($h['teamA_finished'] ?? 0);
                $tb = (int)($h['teamB_finished'] ?? 0);
                if ($ta) {
                    for ($i = 0; $i < 2; $i++) {
                        $pn = $ensure($names[$i] ?? '');
                        if ($pn) $players[$pn]['team_finished_hands']++;
                    }
                }
                if ($tb) {
                    for ($i = 2; $i < 4; $i++) {
                        $pn = $ensure($names[$i] ?? '');
                        if ($pn) $players[$pn]['team_finished_hands']++;
                    }
                }
            }
        }
    }

    // Derived metrics
    $out = array_values($players);
    foreach ($out as &$p) {
        $p['win_rate']      = ($p['games_completed'] > 0) ? round(($p['wins'] / $p['games_completed']) * 100, 1) : 0.0;
        $p['avg_hand_raw']  = ($p['hands_total'] > 0) ? round($p['raw_points'] / $p['hands_total'], 2) : 0.0;
        $p['avg_hand_net']  = ($p['hands_total'] > 0) ? round($p['net_points'] / $p['hands_total'], 2) : 0.0;
    }
    unset($p);

    usort($out, function ($a, $b) {
        if ($b['wins'] !== $a['wins']) return $b['wins'] <=> $a['wins'];
        if ($b['games_completed'] !== $a['games_completed']) return $b['games_completed'] <=> $a['games_completed'];
        return strcmp($a['name'], $b['name']);
    });

    $completedCount = 0;
    foreach ($gmap as $g) {
        if (($g['status'] ?? '') === 'completed') $completedCount++;
    }

    // Team pair aggregation (completed team-mode games only)
    $teamPairsMap = [];
    foreach ($gmap as $gid => $g) {
        if (($g['status'] ?? '') !== 'completed') continue;
        if (($g['mode'] ?? '') !== 'team') continue;
        $a1 = trim((string)$g['p1']); $a2 = trim((string)$g['p2']);
        $b1 = trim((string)$g['p3']); $b2 = trim((string)$g['p4']);
        $w  = $g['winner'] ?? null;
        $pairs = [
            ['p1' => $a1, 'p2' => $a2, 'win' => ($w === 'A' ? 1 : 0), 'name' => trim((string)($g['teamA_name'] ?? ''))],
            ['p1' => $b1, 'p2' => $b2, 'win' => ($w === 'B' ? 1 : 0), 'name' => trim((string)($g['teamB_name'] ?? ''))],
        ];
        foreach ($pairs as $pair) {
            if ($pair['p1'] === '' || $pair['p2'] === '') continue;
            $sorted = [$pair['p1'], $pair['p2']];
            sort($sorted, SORT_STRING | SORT_FLAG_CASE);
            $key = $sorted[0] . '|' . $sorted[1];
            if (!isset($teamPairsMap[$key])) {
                $teamPairsMap[$key] = [
                    'p1'    => $sorted[0],
                    'p2'    => $sorted[1],
                    'games' => 0,
                    'wins'  => 0,
                    'last_name' => $pair['name'],
                ];
            }
            $teamPairsMap[$key]['games']++;
            $teamPairsMap[$key]['wins'] += $pair['win'];
            if ($pair['name'] !== '') $teamPairsMap[$key]['last_name'] = $pair['name'];
        }
    }
    $teamPairs = array_values($teamPairsMap);
    foreach ($teamPairs as &$tp) {
        $tp['win_rate'] = $tp['games'] > 0 ? round(($tp['wins'] / $tp['games']) * 100, 1) : 0.0;
    }
    unset($tp);
    usort($teamPairs, function ($a, $b) {
        if ($b['wins'] !== $a['wins']) return $b['wins'] <=> $a['wins'];
        if ($b['games'] !== $a['games']) return $b['games'] <=> $a['games'];
        return strcmp($a['p1'], $b['p1']);
    });

    mob_json([
        'ok'               => true,
        'range'            => $range,
        'players'          => $out,
        'stats'            => $out,
        'team_pairs'       => $teamPairs,
        'games_considered' => count($gmap),
        'total_games'      => $completedCount,
        'completed_games'  => $completedCount,
    ]);
}
