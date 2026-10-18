<?php
// One-shot migration: add email auth fields. Safe to re-run.
require_once __DIR__ . '/db.php';
require_once __DIR__ . '/config.php';

header('Content-Type: text/plain; charset=utf-8');

// Simple guard so it can't be run by random visitors
$secret = $_GET['key'] ?? '';
if ($secret !== 'okey101_mig_2026_email_auth') {
    http_response_code(403);
    echo "forbidden";
    exit;
}

$pdo = db();
$out = [];

function step(PDO $pdo, string $label, string $sql, array &$out): void {
    try {
        $pdo->exec($sql);
        $out[] = "[OK] $label";
    } catch (Throwable $e) {
        $out[] = "[SKIP] $label — " . $e->getMessage();
    }
}

// 1. Add email + verified_at columns
step($pdo, 'add users.email', "ALTER TABLE users ADD COLUMN email VARCHAR(190) NULL AFTER nickname", $out);
step($pdo, 'add users.email_verified_at', "ALTER TABLE users ADD COLUMN email_verified_at DATETIME NULL AFTER email", $out);

// 2. Make nickname unique (case-insensitive via collation default utf8mb4_unicode_ci)
step($pdo, 'unique nickname', "ALTER TABLE users ADD UNIQUE KEY uniq_nickname (nickname)", $out);

// 3. Make email unique (only when present — MySQL allows multiple NULLs in UNIQUE)
step($pdo, 'unique email', "ALTER TABLE users ADD UNIQUE KEY uniq_email (email)", $out);

// 4. device_token now optional (legacy users may not have one)
step($pdo, 'device_token nullable', "ALTER TABLE users MODIFY device_token VARCHAR(255) NULL", $out);

// 5. Verifications table
step($pdo, 'create email_verifications', "
    CREATE TABLE IF NOT EXISTS email_verifications (
        id            INT AUTO_INCREMENT PRIMARY KEY,
        email         VARCHAR(190) NOT NULL,
        code          CHAR(6)      NOT NULL,
        nickname      VARCHAR(80)  NOT NULL,
        password_hash VARCHAR(255) NULL,
        purpose       VARCHAR(20)  NOT NULL DEFAULT 'signup',
        device_id     VARCHAR(255) NULL,
        attempts      INT          NOT NULL DEFAULT 0,
        expires_at    DATETIME     NOT NULL,
        created_at    DATETIME     NOT NULL,
        INDEX idx_email (email),
        INDEX idx_expires (expires_at)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
", $out);
// 5b. add columns if table already existed
step($pdo, 'add email_verifications.password_hash', "ALTER TABLE email_verifications ADD COLUMN password_hash VARCHAR(255) NULL", $out);
step($pdo, 'add email_verifications.purpose', "ALTER TABLE email_verifications ADD COLUMN purpose VARCHAR(20) NOT NULL DEFAULT 'signup'", $out);

// 6. password on users
step($pdo, 'add users.password_hash', "ALTER TABLE users ADD COLUMN password_hash VARCHAR(255) NULL AFTER email_verified_at", $out);

echo implode("\n", $out) . "\n\nDONE\n";
