-- ============================================================
-- SCHÉMA SQL COMPLET — École Tayamana
-- ============================================================

CREATE DATABASE IF NOT EXISTS tayamana_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE tayamana_db;

-- ── ANNÉES SCOLAIRES ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS school_years (
  id         INT          AUTO_INCREMENT PRIMARY KEY,
  label      VARCHAR(20)  NOT NULL,
  start_date DATE         NOT NULL,
  end_date   DATE         NOT NULL,
  is_active  TINYINT(1)   NOT NULL DEFAULT 1,
  created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO school_years (label, start_date, end_date, is_active)
VALUES ('2024-2025', '2024-10-01', '2025-06-30', 1);

-- ── UTILISATEURS ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
  id                INT           AUTO_INCREMENT PRIMARY KEY,
  full_name         VARCHAR(100)  NOT NULL,
  phone             VARCHAR(20)   NOT NULL UNIQUE,
  email             VARCHAR(100)  NULL,
  role              ENUM('admin','teacher','parent','student') NOT NULL,
  password_hash     VARCHAR(255)  NULL,
  unique_code       VARCHAR(10)   NULL UNIQUE,
  is_first_login    TINYINT(1)    NOT NULL DEFAULT 1,
  biometric_enabled TINYINT(1)    NOT NULL DEFAULT 0,
  refresh_token     TEXT          NULL,
  last_login        DATETIME      NULL,
  is_active         TINYINT(1)    NOT NULL DEFAULT 1,
  subject           VARCHAR(100)  NULL,
  created_at        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_role  (role),
  INDEX idx_phone (phone),
  INDEX idx_code  (unique_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Compte admin par défaut
-- Téléphone : 0000000001 | Mot de passe : Admin123!
INSERT INTO users (full_name, phone, role, password_hash, is_first_login, is_active)
VALUES (
  'Directeur Tayamana',
  '0000000001',
  'admin',
  '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY4gVv.5TkITOu2',
  0,
  1
);

-- ── CLASSES ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS classes (
  id             INT          AUTO_INCREMENT PRIMARY KEY,
  name           VARCHAR(50)  NOT NULL,
  level          ENUM(
                   'maternelle',
                   'primaire',
                   'college_6',
                   'college_5',
                   'college_4',
                   'college_3',
                   'lycee_seconde',
                   'lycee_premiere',
                   'lycee_terminale'
                 ) NOT NULL,
  section        VARCHAR(10)  NULL,
  teacher_id     INT          NULL,
  school_year_id INT          NOT NULL,
  is_active      TINYINT(1)   NOT NULL DEFAULT 1,
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (teacher_id)     REFERENCES users(id)         ON DELETE SET NULL,
  FOREIGN KEY (school_year_id) REFERENCES school_years(id)  ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO classes (name, level, section, school_year_id) VALUES
  ('PS',           'maternelle',      'A', 1),
  ('MS',           'maternelle',      'B', 1),
  ('GS',           'maternelle',      'A', 1),
  ('CP',           'primaire',        'A', 1),
  ('CE1',          'primaire',        'A', 1),
  ('CE2',          'primaire',        'B', 1),
  ('CM1',          'primaire',        'A', 1),
  ('CM2',          'primaire',        'A', 1),
  ('6ème A',       'college_6',       'A', 1),
  ('5ème A',       'college_5',       'A', 1),
  ('5ème B',       'college_5',       'B', 1),
  ('4ème A',       'college_4',       'A', 1),
  ('3ème A',       'college_3',       'A', 1),
  ('3ème B',       'college_3',       'B', 1),
  ('Seconde A',    'lycee_seconde',   'A', 1),
  ('Première A',   'lycee_premiere',  'A', 1),
  ('Terminale A',  'lycee_terminale', 'A', 1);

-- ── ÉLÈVES ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS students (
  id              INT          AUTO_INCREMENT PRIMARY KEY,
  first_name      VARCHAR(60)  NOT NULL,
  last_name       VARCHAR(60)  NOT NULL,
  birth_date      DATE         NULL,
  gender          ENUM('M','F') NULL,
  class_id        INT          NOT NULL,
  parent_id       INT          NULL,
  student_user_id INT          NULL,
  is_active       TINYINT(1)   NOT NULL DEFAULT 1,
  created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (class_id)        REFERENCES classes(id) ON DELETE RESTRICT,
  FOREIGN KEY (parent_id)       REFERENCES users(id)   ON DELETE SET NULL,
  FOREIGN KEY (student_user_id) REFERENCES users(id)   ON DELETE SET NULL,
  INDEX idx_class  (class_id),
  INDEX idx_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── HISTORIQUE ÉLÈVES ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS student_history (
  id             INT      AUTO_INCREMENT PRIMARY KEY,
  student_id     INT      NOT NULL,
  class_id       INT      NOT NULL,
  school_year_id INT      NOT NULL,
  status         ENUM('promoted','repeat','transferred') NOT NULL DEFAULT 'promoted',
  recorded_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (student_id)     REFERENCES students(id)     ON DELETE CASCADE,
  FOREIGN KEY (class_id)       REFERENCES classes(id)      ON DELETE RESTRICT,
  FOREIGN KEY (school_year_id) REFERENCES school_years(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── PROFS PAR CLASSE ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS class_teachers (
  id         INT          AUTO_INCREMENT PRIMARY KEY,
  class_id   INT          NOT NULL,
  teacher_id INT          NOT NULL,
  subject    VARCHAR(100) NOT NULL,
  FOREIGN KEY (class_id)   REFERENCES classes(id) ON DELETE CASCADE,
  FOREIGN KEY (teacher_id) REFERENCES users(id)   ON DELETE CASCADE,
  UNIQUE KEY uq_class_teacher_subject (class_id, teacher_id, subject)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── NOTES ─────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS grades (
  id             INT            AUTO_INCREMENT PRIMARY KEY,
  student_id     INT            NOT NULL,
  class_id       INT            NOT NULL,
  school_year_id INT            NOT NULL,
  teacher_id     INT            NOT NULL,
  subject        VARCHAR(100)   NOT NULL,
  label          VARCHAR(100)   NOT NULL,
  value          DECIMAL(5,2)   NOT NULL,
  coefficient    DECIMAL(4,2)   NOT NULL DEFAULT 1.00,
  trimester      TINYINT(1)     NOT NULL DEFAULT 1,
  graded_at      DATE           NOT NULL DEFAULT (CURRENT_DATE),
  created_at     DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (student_id)     REFERENCES students(id)     ON DELETE CASCADE,
  FOREIGN KEY (class_id)       REFERENCES classes(id)      ON DELETE RESTRICT,
  FOREIGN KEY (school_year_id) REFERENCES school_years(id) ON DELETE RESTRICT,
  FOREIGN KEY (teacher_id)     REFERENCES users(id)        ON DELETE RESTRICT,
  INDEX idx_student_subject (student_id, subject),
  INDEX idx_class_subject   (class_id,   subject)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── PRÉSENCES ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS attendance (
  id         INT      AUTO_INCREMENT PRIMARY KEY,
  student_id INT      NOT NULL,
  class_id   INT      NOT NULL,
  date       DATE     NOT NULL,
  status     ENUM('present','absent','late','excused') NOT NULL DEFAULT 'present',
  reason     VARCHAR(255) NULL,
  marked_by  INT      NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
  FOREIGN KEY (class_id)   REFERENCES classes(id)  ON DELETE RESTRICT,
  FOREIGN KEY (marked_by)  REFERENCES users(id)    ON DELETE RESTRICT,
  UNIQUE KEY uq_attendance (student_id, class_id, date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── DEVOIRS ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS homework (
  id          INT           AUTO_INCREMENT PRIMARY KEY,
  class_id    INT           NOT NULL,
  teacher_id  INT           NOT NULL,
  subject     VARCHAR(100)  NOT NULL,
  description TEXT          NOT NULL,
  due_date    DATE          NOT NULL,
  created_at  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (class_id)   REFERENCES classes(id) ON DELETE CASCADE,
  FOREIGN KEY (teacher_id) REFERENCES users(id)   ON DELETE RESTRICT,
  INDEX idx_class_due (class_id, due_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── PAIEMENTS ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS payments (
  id             INT           AUTO_INCREMENT PRIMARY KEY,
  student_id     INT           NOT NULL,
  school_year_id INT           NOT NULL,
  amount         DECIMAL(12,2) NOT NULL,
  tranche        TINYINT(1)    NOT NULL,
  payment_date   DATE          NOT NULL DEFAULT (CURRENT_DATE),
  payment_method ENUM('cash','mobile_money','bank') NOT NULL DEFAULT 'cash',
  notes          VARCHAR(255)  NULL,
  recorded_by    INT           NOT NULL,
  created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (student_id)     REFERENCES students(id)     ON DELETE RESTRICT,
  FOREIGN KEY (school_year_id) REFERENCES school_years(id) ON DELETE RESTRICT,
  FOREIGN KEY (recorded_by)    REFERENCES users(id)        ON DELETE RESTRICT,
  INDEX idx_student_year (student_id, school_year_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── EMPLOI DU TEMPS ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS schedules (
  id             INT           AUTO_INCREMENT PRIMARY KEY,
  class_id       INT           NOT NULL,
  teacher_id     INT           NOT NULL,
  subject        VARCHAR(100)  NOT NULL,
  day_of_week    ENUM('lundi','mardi','mercredi','jeudi','vendredi','samedi') NOT NULL,
  start_time     TIME          NOT NULL,
  end_time       TIME          NOT NULL,
  room           VARCHAR(50)   NULL,
  school_year_id INT           NOT NULL,
  FOREIGN KEY (class_id)       REFERENCES classes(id)      ON DELETE CASCADE,
  FOREIGN KEY (teacher_id)     REFERENCES users(id)        ON DELETE RESTRICT,
  FOREIGN KEY (school_year_id) REFERENCES school_years(id) ON DELETE RESTRICT,
  INDEX idx_class_day (class_id, day_of_week)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── ANNONCES ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS notices (
  id           INT           AUTO_INCREMENT PRIMARY KEY,
  title        VARCHAR(150)  NOT NULL,
  content      TEXT          NOT NULL,
  type         ENUM('info','warning','event') NOT NULL DEFAULT 'info',
  target_role  ENUM('all','parent','student','teacher') NOT NULL DEFAULT 'all',
  published_by INT           NOT NULL,
  is_active    TINYINT(1)    NOT NULL DEFAULT 1,
  created_at   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (published_by) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── INDEX SUPPLÉMENTAIRES ─────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_grades_trimester ON grades(student_id, trimester, school_year_id);
CREATE INDEX IF NOT EXISTS idx_attendance_date  ON attendance(date, class_id);
CREATE INDEX IF NOT EXISTS idx_homework_due     ON homework(due_date, class_id);
CREATE INDEX IF NOT EXISTS idx_payments_tranche ON payments(student_id, tranche, school_year_id);