<?php
// Always return JSON; avoid HTML warnings breaking the frontend.
ini_set('display_errors', '0');
ini_set('log_errors', '1');
error_reporting(E_ALL);

require_once __DIR__ . '/db.php';
require_once __DIR__ . '/utils.php';
require_once __DIR__ . '/auth_admin.php';

set_error_handler(function($sev,$msg,$file,$line){ throw new ErrorException($msg,0,$sev,$file,$line); });
set_exception_handler(function($e){ json_out(['error'=>'exception','message'=>$e->getMessage()], 500); });
register_shutdown_function(function(){
  $err = error_get_last();
  if ($err && in_array($err['type'], [E_ERROR,E_PARSE,E_CORE_ERROR,E_COMPILE_ERROR], true)) {
    http_response_code(500);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode(['error'=>'fatal','message'=>$err['message']], JSON_UNESCAPED_UNICODE);
    exit;
  }
});

$r = $_GET['r'] ?? '';
switch ($r) {
  // --- admin ---
  case 'admin/login': admin_route_login(); break;
  case 'admin/logout': admin_route_logout(); break;
  case 'admin/me': admin_route_me(); break;

  // --- teams ---
  case 'teams/list': route_teams_list(); break;
  case 'teams/create': route_teams_create(); break;

  // --- games & hands ---
  case 'games/create': route_games_create(); break;
  case 'games/get': route_games_get(); break;
  case 'games/list': route_games_list(); break;

  case 'hands/create': route_hands_create(); break;
  case 'hands/update': route_hands_update(); break;

  // --- rules ---
  case 'rules/list': route_rules_list(); break;
  case 'admin/rules/create': admin_rules_create(); break;
  case 'admin/rules/update': admin_rules_update(); break;
  case 'admin/rules/delete': admin_rules_delete(); break;

  // --- admin delete tools ---
  case 'admin/games/delete': admin_games_delete(); break;
  case 'admin/hands/delete': admin_hands_delete(); break;

  // --- stats ---
  case 'stats/players': route_stats_players(); break;

  default: json_out(['error'=>'not_found'], 404);
}

// ----------------- helpers -----------------
function table_cols(PDO $pdo, string $table): array {
  static $cache = [];
  if (isset($cache[$table])) return $cache[$table];
  $st = $pdo->query("DESCRIBE `$table`");
  $cols = [];
  foreach ($st->fetchAll() as $r) $cols[] = (string)$r['Field'];
  $cache[$table] = $cols;
  return $cols;
}

// ----------------- admin -----------------
function admin_route_login(): void {
  $j = read_json_body();
  $u = str_safe($j['user'] ?? '', 80);
  $p = (string)($j['pass'] ?? '');
  if (!$u || $p==='') json_out(['error'=>'missing_fields'], 400);

  $res = admin_login($u, $p);
  if (empty($res['ok'])) json_out(['error'=>'invalid'], 401);

  json_out(['ok'=>true,'token'=>$res['token'],'csrf'=>$res['csrf']]);
}
function admin_route_logout(): void { admin_logout(); json_out(['ok'=>true]); }
function admin_route_me(): void {
  $ok = admin_logged_in();
  $csrf = $ok ? csrf_token() : null;
  json_out(['ok'=>$ok,'csrf'=>$csrf]);
}

// ----------------- teams -----------------
function route_teams_list(): void {
  $st = db()->query("SELECT id,name,p1,p2,created_at FROM teams ORDER BY id DESC");
  json_out(['ok'=>true,'teams'=>$st->fetchAll()]);
}
function route_teams_create(): void {
  require_admin(); csrf_check_admin();
  $j = read_json_body();
  $name = str_safe($j['name'] ?? '', 100);
  $p1 = str_safe($j['p1'] ?? '', 80);
  $p2 = str_safe($j['p2'] ?? '', 80);
  if (!$name || !$p1 || !$p2) json_out(['error'=>'missing_fields'], 400);

  $pdo = db();
  $st = $pdo->prepare("INSERT INTO teams (name,p1,p2,created_at) VALUES (?,?,?,?)");
  $st->execute([$name,$p1,$p2,now_dt()]);
  json_out(['ok'=>true,'id'=>(int)$pdo->lastInsertId()]);
}

// ----------------- games -----------------
function route_games_list(): void {
  $st = db()->query("SELECT id,created_at,mode,players_count,teamA_name,teamB_name,teamA_id,teamB_id,p1,p2,p3,p4,hand_limit,dealer_start,status,totalA,totalB,total1,total2,total3,total4,winner,winner_player
                     FROM games ORDER BY id DESC LIMIT 500");
  json_out(['ok'=>true,'games'=>$st->fetchAll()]);
}

function route_games_create(): void {
  $j = read_json_body();
  $mode = str_safe($j['mode'] ?? 'team', 10);
  $handLimit = int_safe($j['hand_limit'] ?? 11, 1, 99);
  $dealerStart = int_safe($j['dealer_start'] ?? 1, 1, 4);

  $pdo = db();
  if ($mode === 'team') {
    $teamA_id = isset($j['teamA_id']) ? (int)$j['teamA_id'] : (isset($j['teamA_sel']) ? (int)$j['teamA_sel'] : null);
    $teamB_id = isset($j['teamB_id']) ? (int)$j['teamB_id'] : (isset($j['teamB_sel']) ? (int)$j['teamB_sel'] : null);

    $teamA_name = str_safe($j['teamA_name'] ?? '', 100);
    $teamB_name = str_safe($j['teamB_name'] ?? '', 100);
    $p1 = str_safe($j['p1'] ?? '', 80);
    $p2 = str_safe($j['p2'] ?? '', 80);
    $p3 = str_safe($j['p3'] ?? '', 80);
    $p4 = str_safe($j['p4'] ?? '', 80);

    // Autofill from saved teams if ids exist but fields are missing
    if ($teamA_id) {
      $stT = $pdo->prepare("SELECT name,p1,p2 FROM teams WHERE id=? LIMIT 1");
      $stT->execute([$teamA_id]);
      if ($t = $stT->fetch()) {
        if (!$teamA_name) $teamA_name = (string)$t['name'];
        if (!$p1) $p1 = (string)$t['p1'];
        if (!$p2) $p2 = (string)$t['p2'];
      }
    }
    if ($teamB_id) {
      $stT = $pdo->prepare("SELECT name,p1,p2 FROM teams WHERE id=? LIMIT 1");
      $stT->execute([$teamB_id]);
      if ($t = $stT->fetch()) {
        if (!$teamB_name) $teamB_name = (string)$t['name'];
        if (!$p3) $p3 = (string)$t['p1'];
        if (!$p4) $p4 = (string)$t['p2'];
      }
    }

    $missing = [];
    foreach (['teamA_name'=>$teamA_name,'teamB_name'=>$teamB_name,'p1'=>$p1,'p2'=>$p2,'p3'=>$p3,'p4'=>$p4] as $k=>$v){
      if (!$v) $missing[] = $k;
    }
    if ($missing) json_out(['error'=>'missing_fields','missing'=>$missing], 400);

    $st = $pdo->prepare("INSERT INTO games
      (created_at, mode, players_count, teamA_id, teamB_id, teamA_name, teamB_name, p1,p2,p3,p4, hand_limit, dealer_start, status)
      VALUES (NOW(),'team',4,?,?,?,?,?,?,?,?,?,?,'open')");
    $st->execute([$teamA_id,$teamB_id,$teamA_name,$teamB_name,$p1,$p2,$p3,$p4,$handLimit,$dealerStart]);
    json_out(['ok'=>true,'id'=>(int)$pdo->lastInsertId()]);
  }

  if ($mode === 'solo') {
    $playersCount = int_safe($j['players_count'] ?? 3, 3, 4);
    $p1 = str_safe($j['p1'] ?? '', 80);
    $p2 = str_safe($j['p2'] ?? '', 80);
    $p3 = str_safe($j['p3'] ?? '', 80);
    $p4 = str_safe($j['p4'] ?? '', 80);

    $missing=[];
    if (!$p1) $missing[]='p1';
    if (!$p2) $missing[]='p2';
    if (!$p3) $missing[]='p3';
    if ($playersCount===4 && !$p4) $missing[]='p4';
    if ($missing) json_out(['error'=>'missing_fields','missing'=>$missing], 400);

    $st = $pdo->prepare("INSERT INTO games
      (created_at, mode, players_count, teamA_name, teamB_name, p1,p2,p3,p4, hand_limit, dealer_start, status)
      VALUES (NOW(),'solo',?,'','',?,?,?,?,?,?,?,'open')");
    $st->execute([$playersCount,$p1,$p2,$p3, ($playersCount===4?$p4:''), $handLimit, $dealerStart]);
    json_out(['ok'=>true,'id'=>(int)$pdo->lastInsertId()]);
  }

  json_out(['error'=>'invalid_mode'], 400);
}

function route_games_get(): void {
  $id = (int)($_GET['id'] ?? 0);
  if (!$id) json_out(['error'=>'missing_id'], 400);

  $pdo = db();
  $st = $pdo->prepare("SELECT * FROM games WHERE id=? LIMIT 1");
  $st->execute([$id]);
  $g = $st->fetch();
  if (!$g) json_out(['error'=>'not_found'], 404);

  $st2 = $pdo->prepare("SELECT * FROM hands WHERE game_id=? ORDER BY hand_no ASC");
  $st2->execute([$id]);
  json_out(['ok'=>true,'game'=>$g,'hands'=>$st2->fetchAll()]);
}

// ----------------- hands (dynamic cols) -----------------
function route_hands_create(): void {
  $j = read_json_body();
  $gameId = (int)($j['game_id'] ?? 0);
  $handNo = (int)($j['hand_no'] ?? 0);
  if (!$gameId || !$handNo) json_out(['error'=>'missing_fields'], 400);

  $pdo = db();
  $gSt = $pdo->prepare("SELECT * FROM games WHERE id=? LIMIT 1");
  $gSt->execute([$gameId]);
  $g = $gSt->fetch();
  if (!$g) json_out(['error'=>'not_found'], 404);
  if (($g['status'] ?? '') === 'completed') json_out(['error'=>'game_completed'], 400);

  $chk = $pdo->prepare("SELECT id FROM hands WHERE game_id=? AND hand_no=? LIMIT 1");
  $chk->execute([$gameId, $handNo]);
  if ($chk->fetch()) json_out(['error'=>'hand_exists'], 409);

  $cols = table_cols($pdo, 'hands');

  // Collect fields to insert based on existing columns
  $fields = [];
  $vals = [];
  $args = [];

  $put = function(string $col, $val) use (&$fields,&$vals,&$args,$cols){
    if (!in_array($col, $cols, true)) return;
    $fields[] = $col; $vals[]='?'; $args[]=$val;
  };

  $put('game_id', $gameId);
  $put('hand_no', $handNo);

  // points & flags
  for ($i=1;$i<=4;$i++){
    $put("p{$i}_points", (int)($j["p{$i}_points"] ?? 0));
  }
  for ($i=1;$i<=4;$i++){
    $put("baraj_p{$i}", (int)($j["baraj_p{$i}"] ?? 0));
  }
  for ($i=1;$i<=4;$i++){
    $put("finished_p{$i}", (int)($j["finished_p{$i}"] ?? 0));
  }

  $teamA_finished = (int)($j['teamA_finished'] ?? 0);
  $teamB_finished = (int)($j['teamB_finished'] ?? 0);
  $put('teamA_finished', $teamA_finished);
  $put('teamB_finished', $teamB_finished);

  // compute team points if columns exist
  if (($g['mode'] ?? '') === 'team') {
    $p1=(int)($j['p1_points']??0); $p2=(int)($j['p2_points']??0); $p3=(int)($j['p3_points']??0); $p4=(int)($j['p4_points']??0);
    $b1=(int)($j['baraj_p1']??0); $b2=(int)($j['baraj_p2']??0); $b3=(int)($j['baraj_p3']??0); $b4=(int)($j['baraj_p4']??0);
    $A = ($p1+$p2) - 100*($b1+$b2) - 100*($teamA_finished?1:0);
    $B = ($p3+$p4) - 100*($b3+$b4) - 100*($teamB_finished?1:0);
    $put('teamA_points', $A);
    $put('teamB_points', $B);
  }

  $put('created_at', now_dt());

  $sql = "INSERT INTO hands (" . implode(',', $fields) . ") VALUES (" . implode(',', $vals) . ")";
  $ins = $pdo->prepare($sql);
  $ins->execute($args);

  recompute_game($pdo, $g);
  json_out(['ok'=>true]);
}

function route_hands_update(): void {
  $j = read_json_body();
  $id = (int)($j['id'] ?? 0);
  $gameId = (int)($j['game_id'] ?? 0);
  $handNo = (int)($j['hand_no'] ?? 0);
  if (!$id || !$gameId || !$handNo) json_out(['error'=>'missing_fields'], 400);

  $pdo = db();
  $gSt = $pdo->prepare("SELECT * FROM games WHERE id=? LIMIT 1");
  $gSt->execute([$gameId]);
  $g = $gSt->fetch();
  if (!$g) json_out(['error'=>'not_found'], 404);

  $cols = table_cols($pdo, 'hands');

  $sets = [];
  $args = [];
  $set = function(string $col, $val) use (&$sets,&$args,$cols){
    if (!in_array($col, $cols, true)) return;
    $sets[] = "$col=?"; $args[]=$val;
  };

  $set('hand_no', $handNo);
  for ($i=1;$i<=4;$i++){
    $set("p{$i}_points", (int)($j["p{$i}_points"] ?? 0));
  }
  for ($i=1;$i<=4;$i++){
    $set("baraj_p{$i}", (int)($j["baraj_p{$i}"] ?? 0));
  }
  for ($i=1;$i<=4;$i++){
    $set("finished_p{$i}", (int)($j["finished_p{$i}"] ?? 0));
  }

  $teamA_finished = (int)($j['teamA_finished'] ?? 0);
  $teamB_finished = (int)($j['teamB_finished'] ?? 0);
  $set('teamA_finished', $teamA_finished);
  $set('teamB_finished', $teamB_finished);

  if (($g['mode'] ?? '') === 'team') {
    $p1=(int)($j['p1_points']??0); $p2=(int)($j['p2_points']??0); $p3=(int)($j['p3_points']??0); $p4=(int)($j['p4_points']??0);
    $b1=(int)($j['baraj_p1']??0); $b2=(int)($j['baraj_p2']??0); $b3=(int)($j['baraj_p3']??0); $b4=(int)($j['baraj_p4']??0);
    $A = ($p1+$p2) - 100*($b1+$b2) - 100*($teamA_finished?1:0);
    $B = ($p3+$p4) - 100*($b3+$b4) - 100*($teamB_finished?1:0);
    $set('teamA_points', $A);
    $set('teamB_points', $B);
  }

  $sql = "UPDATE hands SET " . implode(',', $sets) . " WHERE id=? AND game_id=?";
  $args[] = $id;
  $args[] = $gameId;
  $up = $pdo->prepare($sql);
  $up->execute($args);

  recompute_game($pdo, $g);
  json_out(['ok'=>true]);
}

function recompute_game(PDO $pdo, array $g): void {
  $gameId = (int)$g['id'];
  $st = $pdo->prepare("SELECT * FROM hands WHERE game_id=? ORDER BY hand_no ASC");
  $st->execute([$gameId]);
  $hands = $st->fetchAll();

  $mode = $g['mode'];
  $pc = (int)$g['players_count'];
  $handLimit = (int)$g['hand_limit'];

  $colsHands = table_cols($pdo, 'hands');

  $totalA = 0; $totalB = 0;
  $totals = [0,0,0,0];

  foreach ($hands as $h) {
    if ($mode === 'team') {
      if (in_array('teamA_points', $colsHands, true) && in_array('teamB_points', $colsHands, true)) {
        $totalA += (int)$h['teamA_points'];
        $totalB += (int)$h['teamB_points'];
      } else {
        // fallback compute
        $p1=(int)($h['p1_points']??0); $p2=(int)($h['p2_points']??0); $p3=(int)($h['p3_points']??0); $p4=(int)($h['p4_points']??0);
        $b1=(int)($h['baraj_p1']??0); $b2=(int)($h['baraj_p2']??0); $b3=(int)($h['baraj_p3']??0); $b4=(int)($h['baraj_p4']??0);
        $ta=(int)($h['teamA_finished']??0); $tb=(int)($h['teamB_finished']??0);
        $totalA += ($p1+$p2) - 100*($b1+$b2) - 100*($ta?1:0);
        $totalB += ($p3+$p4) - 100*($b3+$b4) - 100*($tb?1:0);
      }
    } else {
      for ($i=1;$i<=4;$i++){
        $pts = (int)($h["p{$i}_points"] ?? 0);
        $bar = (int)($h["baraj_p{$i}"] ?? 0);
        $fin = (int)($h["finished_p{$i}"] ?? 0);
        $totals[$i-1] += ($pts - 100*$bar - 100*$fin);
      }
    }
  }

  $completed = (count($hands) >= $handLimit);
  $winner = null; $winnerPlayer = null;
  if ($completed) {
    if ($mode === 'team') {
      // tie: nobody gets a win
      $winner = ($totalA === $totalB) ? null : (($totalA < $totalB) ? 'A' : 'B');
    } else {
      $activeTotals = array_slice($totals, 0, $pc);
      $min = min($activeTotals);
      $winnerPlayer = (count(array_keys($activeTotals, $min)) > 1) ? null : array_search($min, $activeTotals) + 1;
    }
  }

  $st2 = $pdo->prepare("UPDATE games SET
    totalA=?, totalB=?,
    total1=?, total2=?, total3=?, total4=?,
    status=?,
    winner=?, winner_player=?
    WHERE id=?");
  $st2->execute([
    $totalA, $totalB,
    $totals[0],$totals[1],$totals[2],$totals[3],
    $completed ? 'completed' : 'open',
    $winner, $winnerPlayer,
    $gameId
  ]);
}

// ----------------- rules (auto-create) -----------------
function ensure_rules_table(PDO $pdo): void {
  try { $pdo->query("SELECT 1 FROM rules LIMIT 1"); return; }
  catch (Throwable $e) {
    $msg = $e->getMessage();
    if (strpos($msg, "42S02") === false && strpos($msg, "1146") === false) throw $e;
  }
  $sql = "CREATE TABLE IF NOT EXISTS rules (
    id INT AUTO_INCREMENT PRIMARY KEY,
    sort_order INT NOT NULL DEFAULT 0,
    text VARCHAR(500) NOT NULL,
    created_at DATETIME NULL,
    updated_at DATETIME NULL
  ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4";
  $pdo->exec($sql);
}
function rules_cols(PDO $pdo): array { ensure_rules_table($pdo); return table_cols($pdo,'rules'); }
function rules_pick_text_col(array $cols): string { foreach (['text','rule_text','content','body','rule','description','name'] as $c) if (in_array($c,$cols,true)) return $c; return ''; }
function rules_pick_sort_col(array $cols): string { foreach (['sort_order','sort','order_no','position','ord','rank'] as $c) if (in_array($c,$cols,true)) return $c; return ''; }

function route_rules_list(): void {
  $pdo = db(); ensure_rules_table($pdo);
  $cols = rules_cols($pdo);
  $tcol = rules_pick_text_col($cols);
  if (!$tcol) json_out(['error'=>'rules_schema','message'=>'rules tablosunda metin kolonu bulunamadı'], 500);
  $scol = rules_pick_sort_col($cols);
  $order = $scol ? "$scol ASC, id ASC" : "id ASC";
  $sel = "id, $tcol AS text" . ($scol ? ", $scol AS sort_order" : ", 0 AS sort_order");
  $st = $pdo->query("SELECT $sel FROM rules ORDER BY $order");
  json_out(['ok'=>true,'rules'=>$st->fetchAll()]);
}
function admin_rules_create(): void {
  require_admin(); csrf_check_admin();
  $j = read_json_body();
  $text = str_safe($j['text'] ?? '', 500);
  $sort_order = int_safe($j['sort_order'] ?? 0, 0, 9999);
  if (!$text) json_out(['error'=>'missing_fields'], 400);

  $pdo = db(); ensure_rules_table($pdo);
  $cols = rules_cols($pdo);
  $tcol = rules_pick_text_col($cols);
  if (!$tcol) json_out(['error'=>'rules_schema','message'=>'rules tablosunda metin kolonu bulunamadı'], 500);
  $scol = rules_pick_sort_col($cols);

  $fields = []; $vals=[]; $args=[];
  if ($scol) { $fields[]=$scol; $vals[]='?'; $args[]=$sort_order; }
  $fields[]=$tcol; $vals[]='?'; $args[]=$text;

  $now = now_dt();
  if (in_array('created_at',$cols,true)) { $fields[]='created_at'; $vals[]='?'; $args[]=$now; }
  if (in_array('updated_at',$cols,true)) { $fields[]='updated_at'; $vals[]='?'; $args[]=$now; }

  $sql = "INSERT INTO rules (" . implode(',', $fields) . ") VALUES (" . implode(',', $vals) . ")";
  $st = $pdo->prepare($sql);
  $st->execute($args);
  json_out(['ok'=>true,'id'=>(int)$pdo->lastInsertId()]);
}
function admin_rules_update(): void {
  require_admin(); csrf_check_admin();
  $j = read_json_body();
  $id = (int)($j['id'] ?? 0);
  $text = str_safe($j['text'] ?? '', 500);
  $sort_order = int_safe($j['sort_order'] ?? 0, 0, 9999);
  if (!$id || !$text) json_out(['error'=>'missing_fields'], 400);

  $pdo = db(); ensure_rules_table($pdo);
  $cols = rules_cols($pdo);
  $tcol = rules_pick_text_col($cols);
  if (!$tcol) json_out(['error'=>'rules_schema','message'=>'rules tablosunda metin kolonu bulunamadı'], 500);
  $scol = rules_pick_sort_col($cols);

  $sets=[]; $args=[];
  if ($scol) { $sets[]="$scol=?"; $args[]=$sort_order; }
  $sets[]="$tcol=?"; $args[]=$text;
  if (in_array('updated_at',$cols,true)) { $sets[]="updated_at=?"; $args[]=now_dt(); }
  $args[]=$id;

  $sql = "UPDATE rules SET " . implode(',', $sets) . " WHERE id=?";
  $st = $pdo->prepare($sql);
  $st->execute($args);
  json_out(['ok'=>true]);
}
function admin_rules_delete(): void {
  require_admin(); csrf_check_admin();
  $j = read_json_body();
  $id = (int)($j['id'] ?? 0);
  if (!$id) json_out(['error'=>'missing_fields'], 400);
  $pdo = db(); ensure_rules_table($pdo);
  $st = $pdo->prepare("DELETE FROM rules WHERE id=?");
  $st->execute([$id]);
  json_out(['ok'=>true]);
}

// ----------------- admin delete tools -----------------
function admin_games_delete(): void {
  require_admin(); csrf_check_admin();
  $j = read_json_body();
  $id = (int)($j['id'] ?? 0);
  if (!$id) json_out(['error'=>'missing_fields'], 400);

  $pdo = db();
  $pdo->beginTransaction();
  try {
    $st = $pdo->prepare("DELETE FROM hands WHERE game_id=?");
    $st->execute([$id]);
    $st2 = $pdo->prepare("DELETE FROM games WHERE id=?");
    $st2->execute([$id]);
    $pdo->commit();
  } catch (Throwable $e) {
    $pdo->rollBack();
    throw $e;
  }
  json_out(['ok'=>true]);
}

function admin_hands_delete(): void {
  require_admin(); csrf_check_admin();
  $j = read_json_body();
  $id = (int)($j['id'] ?? 0);
  $gameId = (int)($j['game_id'] ?? 0);
  if (!$id || !$gameId) json_out(['error'=>'missing_fields'], 400);

  $pdo = db();
  $st = $pdo->prepare("SELECT * FROM games WHERE id=? LIMIT 1");
  $st->execute([$gameId]);
  $g = $st->fetch();
  if (!$g) json_out(['error'=>'not_found'], 404);

  $del = $pdo->prepare("DELETE FROM hands WHERE id=? AND game_id=?");
  $del->execute([$id,$gameId]);

  recompute_game($pdo, $g);
  json_out(['ok'=>true]);
}

// ----------------- stats (player details) -----------------
function route_stats_players(): void {
  $range = str_safe($_GET['range'] ?? 'all', 10);
  $includeOpen = true; // include open games in participation stats

  $pdo = db();
  $games = $pdo->query("SELECT id,created_at,mode,players_count,teamA_name,teamB_name,p1,p2,p3,p4,hand_limit,status,winner,winner_player FROM games ORDER BY id DESC LIMIT 500")->fetchAll();

  // range filter
  $now = new DateTime('now', new DateTimeZone('UTC'));
  $filter = function($created_at) use ($range, $now): bool {
    if ($range === 'all') return true;
    if (!$created_at) return true;
    try { $dt = new DateTime(str_replace(' ', 'T', $created_at), new DateTimeZone('UTC')); }
    catch (Throwable $e) { return true; }
    if ($range === 'year') return $dt->format('Y') === $now->format('Y');
    if ($range === 'month') return $dt->format('Y-m') === $now->format('Y-m');
    return true;
  };

  $gameIds = [];
  $gmap = [];
  foreach ($games as $g){
    if (!$filter($g['created_at'] ?? null)) continue;
    if (!$includeOpen && ($g['status'] ?? '') !== 'completed') continue;
    $id = (int)$g['id'];
    $gameIds[] = $id;
    $gmap[$id] = $g;
  }

  // fetch hands for selected games
  $handsByGame = [];
  if ($gameIds) {
    $chunks = array_chunk($gameIds, 200);
    foreach ($chunks as $ch){
      $in = implode(',', array_fill(0, count($ch), '?'));
      $st = $pdo->prepare("SELECT * FROM hands WHERE game_id IN ($in)");
      $st->execute($ch);
      foreach ($st->fetchAll() as $h){
        $gid = (int)$h['game_id'];
        if (!isset($handsByGame[$gid])) $handsByGame[$gid] = [];
        $handsByGame[$gid][] = $h;
      }
    }
  }

  $colsHands = [];
  try { $colsHands = table_cols($pdo, 'hands'); } catch(Throwable $e){ $colsHands=[]; }

  $players = []; // name => stats

  $ensure = function(string $name) use (&$players){
    $n = trim($name);
    if ($n === '') return null;
    if (!isset($players[$n])) {
      $players[$n] = [
        'name'=>$n,
        'games_total'=>0,
        'games_completed'=>0,
        'games_open'=>0,
        'wins'=>0,
        'team_games'=>0,
        'solo_games'=>0,
        'team_wins'=>0,
        'solo_wins'=>0,
        'hands_total'=>0,
        'raw_points'=>0,
        'net_points'=>0,
        'baraj_count'=>0,
        'finished_count'=>0,
        'team_finished_hands'=>0
      ];
    }
    return $n;
  };

  foreach ($gmap as $gid=>$g){
    $mode = $g['mode'] ?? 'team';
    $pc = (int)($g['players_count'] ?? 4);

    $names = [trim((string)$g['p1']), trim((string)$g['p2']), trim((string)$g['p3']), trim((string)$g['p4'])];
    if ($mode === 'solo') $names = array_slice($names, 0, max(3, min(4, $pc)));

    $isCompleted = (($g['status'] ?? '') === 'completed');

    // winner set
    $winnerNames = [];
    if ($isCompleted) {
      if ($mode === 'team') {
        if (($g['winner'] ?? null) === 'A') $winnerNames = array_slice($names, 0, 2);
        if (($g['winner'] ?? null) === 'B') $winnerNames = array_slice($names, 2, 2);
      } else {
        $wp = (int)($g['winner_player'] ?? 0);
        if ($wp >= 1 && $wp <= count($names)) $winnerNames = [$names[$wp-1]];
      }
    }

    // participation
    foreach ($names as $idx=>$nm){
      $pn = $ensure($nm); if (!$pn) continue;
      $players[$pn]['games_total']++;
      if ($isCompleted) $players[$pn]['games_completed']++; else $players[$pn]['games_open']++;
      if ($mode === 'team') $players[$pn]['team_games']++; else $players[$pn]['solo_games']++;
      if ($isCompleted && in_array($nm, $winnerNames, true)) {
        $players[$pn]['wins']++;
        if ($mode === 'team') $players[$pn]['team_wins']++; else $players[$pn]['solo_wins']++;
      }
    }

    // hands aggregation
    $hands = $handsByGame[$gid] ?? [];
    foreach ($hands as $h){
      // per-player points
      for ($i=1;$i<=4;$i++){
        if ($mode==='solo' && $i > count($names)) continue;
        $nm = $names[$i-1] ?? '';
        $pn = $ensure($nm); if (!$pn) continue;

        $pts = (int)($h["p{$i}_points"] ?? 0);
        $bar = (int)($h["baraj_p{$i}"] ?? 0);
        $fin = (int)($h["finished_p{$i}"] ?? 0);

        $players[$pn]['hands_total']++;
        $players[$pn]['raw_points'] += $pts;
        $players[$pn]['net_points'] += ($pts - 100*$bar - 100*$fin);
        $players[$pn]['baraj_count'] += $bar;
        $players[$pn]['finished_count'] += $fin;
      }

      // team finished hands count (assign to both players of that team)
      if ($mode === 'team') {
        $ta = (int)($h['teamA_finished'] ?? 0);
        $tb = (int)($h['teamB_finished'] ?? 0);
        if ($ta) {
          for ($i=0;$i<2;$i++){ $pn=$ensure($names[$i]??''); if($pn) $players[$pn]['team_finished_hands']++; }
        }
        if ($tb) {
          for ($i=2;$i<4;$i++){ $pn=$ensure($names[$i]??''); if($pn) $players[$pn]['team_finished_hands']++; }
        }
      }
    }
  }

  // derived metrics
  $out = array_values($players);
  foreach ($out as &$p){
    $p['win_rate'] = ($p['games_completed']>0) ? round(($p['wins']/$p['games_completed'])*100,1) : 0.0;
    $p['avg_hand_raw'] = ($p['hands_total']>0) ? round(($p['raw_points']/$p['hands_total']),2) : 0.0;
    $p['avg_hand_net'] = ($p['hands_total']>0) ? round(($p['net_points']/$p['hands_total']),2) : 0.0;
  }
  unset($p);

  // sort: wins desc then games_completed desc
  usort($out, function($a,$b){
    if ($b['wins'] !== $a['wins']) return $b['wins'] <=> $a['wins'];
    if ($b['games_completed'] !== $a['games_completed']) return $b['games_completed'] <=> $a['games_completed'];
    return strcmp($a['name'], $b['name']);
  });

  json_out(['ok'=>true,'range'=>$range,'players'=>$out,'games_considered'=>count($gmap)]);
}
