CREATE TABLE IF NOT EXISTS `af_squads` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(64) NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_af_squads_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `af_squad_members` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `squad_id` INT UNSIGNED NOT NULL,
  `citizenid` VARCHAR(64) NOT NULL,
  `player_name` VARCHAR(128) NULL,
  `is_owner` TINYINT(1) NOT NULL DEFAULT 0,
  `role` VARCHAR(32) NOT NULL DEFAULT 'member',
  `joined_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_af_squad_member` (`squad_id`, `citizenid`),
  KEY `idx_af_squad_members_citizenid` (`citizenid`),
  CONSTRAINT `fk_af_squad_members_squad`
    FOREIGN KEY (`squad_id`) REFERENCES `af_squads` (`id`)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `af_squad_waypoints` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `squad_id` INT UNSIGNED NOT NULL,
  `label` VARCHAR(96) NOT NULL,
  `icon_key` VARCHAR(32) NOT NULL DEFAULT 'danger',
  `color` VARCHAR(16) NOT NULL DEFAULT '#cd412b',
  `nx` DECIMAL(8,6) NOT NULL,
  `ny` DECIMAL(8,6) NOT NULL,
  `created_by` VARCHAR(64) NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_af_squad_waypoints_squad` (`squad_id`),
  CONSTRAINT `fk_af_squad_waypoints_squad`
    FOREIGN KEY (`squad_id`) REFERENCES `af_squads` (`id`)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `af_player_avatars` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `citizenid` VARCHAR(64) NOT NULL,
  `avatar_base64` LONGTEXT NOT NULL,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_af_player_avatars_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

