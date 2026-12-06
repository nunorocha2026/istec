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