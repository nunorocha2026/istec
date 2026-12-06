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