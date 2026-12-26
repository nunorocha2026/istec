DROP DATABASE IF EXISTS learnup_db; -- acrescentado pelo IA
CREATE DATABASE IF NOT EXISTS learnup_db;
USE learnup_db;

-- 1. Papéis / Perfis de utilizador (ex.: ADMIN, TRAINER, STUDENT)
CREATE TABLE roles (
    role_id   TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, -- TINYINT UNSIGNED acrescentado pelo IA
    role_name VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB; -- acrescentado pelo IA

-- 2. Utilizadores (administradores, formadores e estudantes)
CREATE TABLE users (
    user_id       INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    username      VARCHAR(50)  NOT NULL UNIQUE,
    email         VARCHAR(120) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role_id       TINYINT UNSIGNED NOT NULL,
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_users_role FOREIGN KEY (role_id)
        REFERENCES roles (role_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 3. Cursos (criados por um formador; estado rascunho ou publicado)
CREATE TABLE courses (
    course_id  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    trainer_id INT UNSIGNED NOT NULL,
    title      VARCHAR(150) NOT NULL,
    status     ENUM('RASCUNHO', 'PUBLICADO') NOT NULL DEFAULT 'RASCUNHO',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_courses_trainer FOREIGN KEY (trainer_id)
        REFERENCES users (user_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 4. Módulos de cada curso
CREATE TABLE modules (
    module_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    course_id    INT UNSIGNED NOT NULL,
    title        VARCHAR(150) NOT NULL,
    content      TEXT NOT NULL,
    duration     SMALLINT UNSIGNED NOT NULL,
    module_order SMALLINT UNSIGNED NOT NULL,

    CONSTRAINT fk_modules_course FOREIGN KEY (course_id)
        REFERENCES courses (course_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT uq_modules_course_order
        UNIQUE (course_id, module_order),
    CONSTRAINT chk_modules_duration
        CHECK (duration > 0),
    CONSTRAINT chk_modules_order
        CHECK (module_order > 0)
) ENGINE=InnoDB;

-- 5. Inscrições e progresso dos estudantes nos cursos
CREATE TABLE enrollments (
    enrollment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    student_id    INT UNSIGNED NOT NULL,
    course_id     INT UNSIGNED NOT NULL,
    status        ENUM('ACTIVO', 'COMPLETO', 'CANCELADO') NOT NULL DEFAULT 'ACTIVO',
    progress_pct  DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    enrolled_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_enrollments_student
        FOREIGN KEY (student_id) REFERENCES users(user_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_enrollments_course
        FOREIGN KEY (course_id) REFERENCES courses(course_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT uq_enrollments_student_course
        UNIQUE (student_id, course_id),
    CONSTRAINT chk_enrollments_progress
        CHECK (progress_pct >= 0.00 AND progress_pct <= 100.00)
) ENGINE=InnoDB;

-- 6. Quizzes (avaliações) por módulo
CREATE TABLE quizzes (
    quiz_id       INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    module_id     INT UNSIGNED NOT NULL,
    title         VARCHAR(150) NOT NULL,
    max_attempts  TINYINT UNSIGNED NOT NULL DEFAULT 3,
    passing_score DECIMAL(5,2) NOT NULL DEFAULT 50.00,

    CONSTRAINT fk_quizzes_module
        FOREIGN KEY (module_id) REFERENCES modules(module_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT chk_quizzes_max_attempts
        CHECK (max_attempts >= 1),
    CONSTRAINT chk_quizzes_passing_score
        CHECK (passing_score >= 0.00 AND passing_score <= 100.00)
) ENGINE=InnoDB;

-- 7. Tentativas de quizzes realizadas pelos estudantes
CREATE TABLE quiz_attempts (
    attempt_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    quiz_id      INT UNSIGNED NOT NULL,
    student_id   INT UNSIGNED NOT NULL,
    score        DECIMAL(5,2) NOT NULL,
    status       ENUM('PASSOU', 'FALHOU') NOT NULL,
    attempted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_attempts_quiz
        FOREIGN KEY (quiz_id) REFERENCES quizzes(quiz_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_attempts_student
        FOREIGN KEY (student_id) REFERENCES users(user_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_attempts_score
        CHECK (score >= 0.00 AND score <= 100.00)
) ENGINE=InnoDB;

-- 8. Certificados emitidos por inscrição concluída
CREATE TABLE certificates (
    certificate_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    enrollment_id  INT UNSIGNED NOT NULL UNIQUE,
    issued_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_certificates_enrollment
        FOREIGN KEY (enrollment_id) REFERENCES enrollments(enrollment_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 9. Notificações do sistema
CREATE TABLE notifications (
    notification_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id         INT UNSIGNED NOT NULL,
    message         VARCHAR(255) NOT NULL,
    created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_notifications_user FOREIGN KEY (user_id)
        REFERENCES users (user_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
) ENGINE=InnoDB;