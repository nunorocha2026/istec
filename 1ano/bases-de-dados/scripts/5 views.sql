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