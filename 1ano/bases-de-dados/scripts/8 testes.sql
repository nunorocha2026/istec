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