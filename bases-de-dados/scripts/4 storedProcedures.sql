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