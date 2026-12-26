-- ============================================================================
-- PROJETO: Plataforma de Formação Online LearnUp
-- SGBD: MySQL 8.0+
-- OBJETIVO: Esquema normalizado (3FN/BCNF), restrições, vistas, procedimentos,
--           funções, triggers, transações ACID e dados de teste realistas.
-- ============================================================================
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
-- ============================================================================
--						Funções
-- ============================================================================
DELIMITER //
-- Como Administrador, pretendo uma função que devolva o progresso médio de um curso
CREATE FUNCTION fn_course_average_progress(p_course_id INT UNSIGNED)
RETURNS DECIMAL(5,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_avg_progress DECIMAL(5,2);

    SELECT COALESCE(ROUND(AVG(progress_pct), 2), 0.00)
    INTO v_avg_progress
    FROM enrollments
    WHERE course_id = p_course_id
      AND status <> 'CANCELADO';

    RETURN v_avg_progress;
END //

DELIMITER ;

-- ============================================================================
--						Triggers
-- ============================================================================
DELIMITER //
-- evita que um aluno realize mais tentativas do que o permitido 
-- através de um trigger BEFORE INSERT.
CREATE TRIGGER trg_quiz_attempts_before_insert
BEFORE INSERT ON quiz_attempts
FOR EACH ROW
BEGIN
    DECLARE v_max_attempts TINYINT UNSIGNED;
    DECLARE v_current_attempts INT UNSIGNED;

    SELECT max_attempts
    INTO v_max_attempts
    FROM quizzes
    WHERE quiz_id = NEW.quiz_id;

    SELECT COUNT(*)
    INTO v_current_attempts
    FROM quiz_attempts
    WHERE quiz_id = NEW.quiz_id
      AND student_id = NEW.student_id;

    IF v_current_attempts >= v_max_attempts THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Número máximo de tentativas de quiz atingido para este estudante.';
    END IF;
END //

DELIMITER ;
--------------------------------------------------------------------
DELIMITER //
-- O sistema regista notificações (em tabela própria) sempre que:
-- Um estudante se inscreve num curso;
CREATE TRIGGER trg_enrollments_after_insert
AFTER INSERT ON enrollments
FOR EACH ROW
BEGIN
    DECLARE v_trainer_id INT UNSIGNED;
    DECLARE v_course_title VARCHAR(150);
    DECLARE v_student_username VARCHAR(50);

    SELECT c.trainer_id, c.title
    INTO v_trainer_id, v_course_title
    FROM courses c
    WHERE c.course_id = NEW.course_id;

    SELECT username
    INTO v_student_username
    FROM users
    WHERE user_id = NEW.student_id;

    INSERT INTO notifications (user_id, message)
    VALUES (
        v_trainer_id,
        LEFT( -- mensagem truncada, ajuda IA
        CONCAT('Nova inscrição de ', v_student_username, ' no curso "', v_course_title, '".'),
            255
        )
    );
END //

DELIMITER ;
--------------------------------------------------------------------
DELIMITER //
-- O sistema regista notificações (em tabela própria) sempre que:
-- Um novo curso é publicado;
CREATE TRIGGER trg_courses_after_insert_publish
AFTER INSERT ON courses
FOR EACH ROW
BEGIN
    IF NEW.status = 'PUBLICADO' THEN
        INSERT INTO notifications (user_id, message)
        VALUES (
            NEW.trainer_id,
            LEFT(CONCAT('Curso "', NEW.title, '" foi publicado.'), 255)
        );
    END IF;
END //

CREATE TRIGGER trg_courses_after_update_publish
AFTER UPDATE ON courses
FOR EACH ROW
BEGIN
    IF OLD.status <> 'PUBLICADO' AND NEW.status = 'PUBLICADO' THEN
        INSERT INTO notifications (user_id, message)
        VALUES (
            NEW.trainer_id,
            LEFT(CONCAT('Curso "', NEW.title, '" foi publicado.'), 255)
        );
    END IF;
END //

DELIMITER ;
--------------------------------------------------------------------
DELIMITER //
-- O sistema regista notificações (em tabela própria) sempre que:
-- Um estudante reprova num quiz.
CREATE TRIGGER trg_quiz_attempts_after_insert
AFTER INSERT ON quiz_attempts
FOR EACH ROW
BEGIN
    DECLARE v_quiz_title VARCHAR(150);

    IF NEW.status = 'FALHOU' THEN
        SELECT title
        INTO v_quiz_title
        FROM quizzes
        WHERE quiz_id = NEW.quiz_id;

        INSERT INTO notifications (user_id, message)
        VALUES (
            NEW.student_id,
            LEFT(
                CONCAT('Reprovaste no quiz "', v_quiz_title, '" com pontuação ', NEW.score, '.'),
                255
            )
        );
    END IF;
END //

DELIMITER ;

-- ============================================================================
--						Stored Procedures
-- ============================================================================
DELIMITER //
-- atualizar o estado (ativo/inativo) de um utilizador através de um procedimento armazenado.
CREATE PROCEDURE sp_set_user_active_status(
    IN p_user_id INT UNSIGNED,
    IN p_is_active BOOLEAN
)
BEGIN
    UPDATE users
    SET is_active = p_is_active
    WHERE user_id = p_user_id;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Utilizador não encontrado.';
    END IF;
END //

DELIMITER ;
--------------------------------------------------------------------
DELIMITER //
-- Quando um estudante conclui todos os módulos de um curso e obtém aprovação em todos os 
-- quizzes, é gerado automaticamente um certificado.
CREATE PROCEDURE sp_issue_certificate_if_eligible(
    IN p_enrollment_id INT UNSIGNED
)
BEGIN
    DECLARE v_student_id INT UNSIGNED;
    DECLARE v_course_id INT UNSIGNED;
    DECLARE v_total_modules INT UNSIGNED DEFAULT 0;
    DECLARE v_total_quizzes INT UNSIGNED DEFAULT 0;
    DECLARE v_passed_quizzes INT UNSIGNED DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT student_id, course_id
    INTO v_student_id, v_course_id
    FROM enrollments
    WHERE enrollment_id = p_enrollment_id
    FOR UPDATE;

    IF v_student_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Inscrição não encontrada.';
    END IF;

    SELECT COUNT(*)
    INTO v_total_modules
    FROM modules
    WHERE course_id = v_course_id;

    SELECT COUNT(*)
    INTO v_total_quizzes
    FROM quizzes q
    INNER JOIN modules m ON q.module_id = m.module_id
    WHERE m.course_id = v_course_id;

    SELECT COUNT(DISTINCT q.quiz_id)
    INTO v_passed_quizzes
    FROM quizzes q
    INNER JOIN modules m ON q.module_id = m.module_id
    INNER JOIN quiz_attempts qa ON q.quiz_id = qa.quiz_id
    WHERE m.course_id = v_course_id
      AND qa.student_id = v_student_id
      AND qa.status = 'PASSOU';

    IF v_total_modules > 0 AND v_passed_quizzes >= v_total_quizzes THEN
        UPDATE enrollments
        SET status = 'COMPLETO',
            progress_pct = 100.00
        WHERE enrollment_id = p_enrollment_id;

        INSERT IGNORE INTO certificates (enrollment_id)
        VALUES (p_enrollment_id);
    END IF;

    COMMIT;
END //

DELIMITER ;

-- ============================================================================
--						Views
-- ============================================================================
-- mostra todos os users registados e os seus roles
CREATE OR REPLACE VIEW v_users_with_roles AS
SELECT
    u.user_id,
    u.username,
    u.email,
    r.role_name,
    u.is_active,
    u.created_at
FROM users u
INNER JOIN roles r ON u.role_id = r.role_id;
--------------------------------------------------------------------
-- mostra a média dos quizzes dos estudantes, por professor e curso
CREATE OR REPLACE VIEW v_trainer_course_quiz_averages AS
SELECT
    c.trainer_id,
    u.username AS trainer_username,
    c.course_id,
    c.title AS course_title,
    COUNT(qa.attempt_id) AS total_attempts,
    ROUND(AVG(qa.score), 2) AS avg_quiz_score
FROM courses c
INNER JOIN users u ON c.trainer_id = u.user_id
LEFT JOIN modules m ON c.course_id = m.course_id
LEFT JOIN quizzes q ON m.module_id = q.module_id
LEFT JOIN quiz_attempts qa ON q.quiz_id = qa.quiz_id
GROUP BY
    c.trainer_id,
    u.username,
    c.course_id,
    c.title;
    --------------------------------------------------------------------
    -- mostra o progresso de cada estudante por curso.
    CREATE OR REPLACE VIEW v_student_course_progress AS
SELECT
    e.student_id,
    u.username AS student_username,
    e.course_id,
    c.title AS course_title,
    e.status AS enrollment_status,
    e.progress_pct,
    e.enrolled_at
FROM enrollments e
INNER JOIN users u ON e.student_id = u.user_id
INNER JOIN courses c ON e.course_id = c.course_id;
-- ============================================================================
--						Seed Data
-- ============================================================================
-- utilizada IA para seed_data.
USE learnup_db;

-- 1. Papéis / Perfis de utilizador
INSERT INTO roles (role_id, role_name) VALUES
(1, 'ADMIN'),
(2, 'TRAINER'),
(3, 'STUDENT');

-- 2. Utilizadores (Administradores, Formadores e Estudantes)
INSERT INTO users (user_id, username, email, password_hash, role_id, is_active) VALUES
(1, 'admin_ana',      'ana.admin@learnup.pt',     '$2y$10$hash_admin_ana_001',   1, TRUE),
(2, 'prof_carlos',    'carlos.silva@learnup.pt',  '$2y$10$hash_prof_carlos_002', 2, TRUE),
(3, 'prof_marta',     'marta.costa@learnup.pt',   '$2y$10$hash_prof_marta_003',  2, TRUE),
(4, 'joao_almeida',   'joao.almeida@student.pt',  '$2y$10$hash_joao_004',        3, TRUE),
(5, 'beatriz_lopes',  'beatriz.lopes@student.pt', '$2y$10$hash_beatriz_005',     3, TRUE),
(6, 'tiago_ferreira', 'tiago.f@student.pt',       '$2y$10$hash_tiago_006',       3, FALSE);

-- 3. Cursos (Nota: cursos com estado 'PUBLICADO' disparam notificações via trg_courses_after_insert_publish)
INSERT INTO courses (course_id, trainer_id, title, status) VALUES
(1, 2, 'Bases de Dados Relacionais e SQL',   'PUBLICADO'),
(2, 2, 'Segurança em Redes Informáticas',    'PUBLICADO'),
(3, 3, 'Desenvolvimento Backend com Python', 'RASCUNHO');

-- 4. Módulos
INSERT INTO modules (module_id, course_id, title, content, duration, module_order) VALUES
(1, 1, 'Modelo E-R e Relacional',        'Entidades, atributos, cardinalidades e conversão para tabelas.', 60, 1),
(2, 1, 'Normalização (1NF, 2NF, 3NF)',   'Dependências funcionais e eliminação de anomalias.',             75, 2),
(3, 1, 'SQL Avançado: Views e Triggers', 'Implementação de regras de negócio no motor MySQL.',           90, 3),
(4, 2, 'Arquitetura TCP/IP e Firewalls', 'Filtragem de pacotes, stateful inspection e regras iptables.',   80, 1);

-- 5. Inscrições (Disparam notificações ao formador via trg_enrollments_after_insert)
INSERT INTO enrollments (enrollment_id, student_id, course_id, status, progress_pct) VALUES
(1, 4, 1, 'ACTIVO',    66.67),
(2, 4, 2, 'ACTIVO',    50.00),
(3, 5, 1, 'ACTIVO',   100.00),
(4, 6, 2, 'CANCELADO', 25.00);

-- 6. Quizzes
INSERT INTO quizzes (quiz_id, module_id, title, max_attempts, passing_score) VALUES
(1, 1, 'Quiz 1: Modelação Conceitual',    2, 50.00),
(2, 2, 'Quiz 2: Formas Normais',          3, 60.00),
(3, 3, 'Quiz 3: Triggers e Procedures',   2, 50.00),
(4, 4, 'Quiz 1: Fundamentos de Firewall', 2, 50.00);

-- 7. Tentativas de Quizzes (Tentativas com 'FALHOU' notificam o estudante via trg_quiz_attempts_after_insert)
INSERT INTO quiz_attempts (attempt_id, quiz_id, student_id, score, status) VALUES
(1, 1, 4, 40.00, 'FALHOU'),
(2, 1, 4, 85.00, 'PASSOU'),
(3, 2, 4, 75.00, 'PASSOU'),
(4, 1, 5, 90.00, 'PASSOU'),
(5, 2, 5, 88.00, 'PASSOU'),
(6, 3, 5, 95.00, 'PASSOU');

-- ============================================================================
--						Querys
-- ============================================================================

-- Como Programador Backend, pretendo criar uma 
-- query que devolva o número total de utilizadores registados e ativos.
SELECT COUNT(*) AS total_active_users
FROM users
WHERE is_active = TRUE;

--------------------------------------------------------------------
-- Como Programador Backend, pretendo criar uma query que 
-- devolva o número total de cursos publicados.
SELECT COUNT(*) AS total_published_courses
FROM courses
WHERE status = 'PUBLICADO';

--------------------------------------------------------------------

-- Como Programador Backend, pretendo criar uma query que 
-- devolva o número de cursos em que um utilizador específico está inscrito.
SELECT
    u.user_id,
    u.username,
    COUNT(e.enrollment_id) AS total_enrolled_courses
FROM users u
LEFT JOIN enrollments e
    ON u.user_id = e.student_id
    AND e.status <> 'CANCELADO'
WHERE u.user_id = 4
GROUP BY u.user_id, u.username;

-- ============================================================================
--						Testes
-- ============================================================================

USE learnup_db;

-- 1. Consultar Views
SELECT * FROM v_users_with_roles;
SELECT * FROM v_trainer_course_quiz_averages WHERE trainer_id = 2;
SELECT * FROM v_student_course_progress WHERE student_id = 4;

-- 2. Chamar Função: Progresso médio do curso 1
SELECT fn_course_average_progress(1) AS avg_course_progress;

-- 3. Chamar Procedure: Reativar utilizador 6 (tiago_ferreira)
SELECT user_id, username, is_active FROM users WHERE user_id = 6;
CALL sp_set_user_active_status(6, TRUE);
SELECT user_id, username, is_active FROM users WHERE user_id = 6;

-- 4. Chamar Procedure: Emitir certificado para a inscrição 3 (beatriz_lopes aprovada em todos os quizzes do curso 1)
CALL sp_issue_certificate_if_eligible(3);
SELECT * FROM certificates;
SELECT enrollment_id, status, progress_pct FROM enrollments WHERE enrollment_id = 3;

-- 5. Consultar notificações geradas
SELECT * FROM notifications ORDER BY notification_id DESC;

-- 6. Testar trigger BEFORE INSERT (estudante 4 já usou 2/2 tentativas no quiz 1 -> deve lançar SQLSTATE 45000)
INSERT INTO quiz_attempts (quiz_id, student_id, score, status) VALUES (1, 4, 90.00, 'PASSOU');

-- ============================================================================
--						Testes
-- ============================================================================
USE learnup_db;

-- Desativa temporariamente a verificação de chaves estrangeiras
-- para evitar bloqueios devido ao TRUNCATE massivo no InnoDB.
SET FOREIGN_KEY_CHECKS = 0;

-- Limpa todas as tabelas e reinicia os IDs (AUTO_INCREMENT = 1)
TRUNCATE TABLE notifications;
TRUNCATE TABLE certificates;
TRUNCATE TABLE quiz_attempts;
TRUNCATE TABLE quizzes;
TRUNCATE TABLE enrollments;
TRUNCATE TABLE modules;
TRUNCATE TABLE courses;
TRUNCATE TABLE users;
TRUNCATE TABLE roles;

-- Reativa a verificação de chaves estrangeiras
SET FOREIGN_KEY_CHECKS = 1;