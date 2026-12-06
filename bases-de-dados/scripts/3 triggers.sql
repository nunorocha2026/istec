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