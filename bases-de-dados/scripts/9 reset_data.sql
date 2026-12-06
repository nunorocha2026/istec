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