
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