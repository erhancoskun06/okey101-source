-- ============================================================
-- Okey 101 Yazboz – User & Group System Migration
-- Run once against the production database.
-- Safe to re-run: all DDL uses IF NOT EXISTS / IF EXISTS guards.
-- ============================================================

-- 1. USERS -------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  nickname     VARCHAR(80)  NOT NULL,
  device_token VARCHAR(255) NOT NULL UNIQUE,
  server_token VARCHAR(255) NOT NULL UNIQUE,
  created_at   DATETIME     NOT NULL,
  updated_at   DATETIME     NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. GROUPS ------------------------------------------------
-- "groups" is a reserved word in MySQL, so we use backticks.
CREATE TABLE IF NOT EXISTS `groups` (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(100) NOT NULL,
  invite_code CHAR(8)      NOT NULL UNIQUE,
  owner_id    INT          NOT NULL,
  created_at  DATETIME     NOT NULL,
  FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. GROUP MEMBERS -----------------------------------------
CREATE TABLE IF NOT EXISTS group_members (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  group_id   INT      NOT NULL,
  user_id    INT      NOT NULL,
  joined_at  DATETIME NOT NULL,
  UNIQUE KEY uq_group_user (group_id, user_id),
  FOREIGN KEY (group_id) REFERENCES `groups`(id) ON DELETE CASCADE,
  FOREIGN KEY (user_id)  REFERENCES users(id)    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 4. ACTION LOG --------------------------------------------
CREATE TABLE IF NOT EXISTS action_log (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  group_id   INT          NOT NULL,
  user_id    INT          NOT NULL,
  action     VARCHAR(100) NOT NULL,
  detail     TEXT         NULL,
  created_at DATETIME     NOT NULL,
  INDEX idx_action_log_group (group_id),
  INDEX idx_action_log_user  (user_id),
  FOREIGN KEY (group_id) REFERENCES `groups`(id) ON DELETE CASCADE,
  FOREIGN KEY (user_id)  REFERENCES users(id)    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 5. ALTER games – add group_id ----------------------------
-- Guard: only add the column if it does not already exist.
SET @col_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME   = 'games'
    AND COLUMN_NAME  = 'group_id'
);
SET @sql = IF(@col_exists = 0,
  'ALTER TABLE games ADD COLUMN group_id INT NULL',
  'SELECT ''games.group_id already exists'' AS info'
);
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- FK for games.group_id (add only if column was just created)
SET @fk_exists = (
  SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
  WHERE TABLE_SCHEMA   = DATABASE()
    AND TABLE_NAME     = 'games'
    AND CONSTRAINT_NAME = 'fk_games_group_id'
);
SET @sql2 = IF(@fk_exists = 0,
  'ALTER TABLE games ADD CONSTRAINT fk_games_group_id FOREIGN KEY (group_id) REFERENCES `groups`(id) ON DELETE SET NULL',
  'SELECT ''FK fk_games_group_id already exists'' AS info'
);
PREPARE stmt FROM @sql2; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 6. ALTER hands – add entered_by --------------------------
SET @col_exists2 = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME   = 'hands'
    AND COLUMN_NAME  = 'entered_by'
);
SET @sql3 = IF(@col_exists2 = 0,
  'ALTER TABLE hands ADD COLUMN entered_by INT NULL',
  'SELECT ''hands.entered_by already exists'' AS info'
);
PREPARE stmt FROM @sql3; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @fk_exists2 = (
  SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
  WHERE TABLE_SCHEMA   = DATABASE()
    AND TABLE_NAME     = 'hands'
    AND CONSTRAINT_NAME = 'fk_hands_entered_by'
);
SET @sql4 = IF(@fk_exists2 = 0,
  'ALTER TABLE hands ADD CONSTRAINT fk_hands_entered_by FOREIGN KEY (entered_by) REFERENCES users(id) ON DELETE SET NULL',
  'SELECT ''FK fk_hands_entered_by already exists'' AS info'
);
PREPARE stmt FROM @sql4; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 7. ALTER hands – add entered_by_name ---------------------
SET @col_exists3 = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME   = 'hands'
    AND COLUMN_NAME  = 'entered_by_name'
);
SET @sql5 = IF(@col_exists3 = 0,
  'ALTER TABLE hands ADD COLUMN entered_by_name VARCHAR(80) NULL',
  'SELECT ''hands.entered_by_name already exists'' AS info'
);
PREPARE stmt FROM @sql5; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ============================================================
-- Migration complete.
-- ============================================================
