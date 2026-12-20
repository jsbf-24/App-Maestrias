-- ============================================================================
-- datosUso.sql - Datos de uso realistas para la Plataforma de Cursos
-- Preparatorios de Maestrías (PostgreSQL 16+)
-- Basado en: db/schema.sql y app/models.py
--
-- Contenido:
--   - 37 usuarios:
--       * 4 usuarios base del sistema (admin, coordinator, tutor, applicant)
--       * 5 usuarios nombrados: Juan Baez (admin), Anthony Romo (coordinator),
--         Nicolas Velasco (tutor), Steven Cazar (applicant) y Daniel Icaza (applicant)
--       * 28 postulantes adicionales (30 postulantes agregados; 31 en total con Ana Pérez)
--   - 3 programas de maestría, 3 convocatorias, 4 cursos preparatorios, 12 actividades
--   - 31 inscripciones distribuidas en 3 programas y 2 tutores
--   - Evidencias (approved, pending, rejected) consistentes con el motor de riesgo
--   - Seguimientos en múltiples canales, alertas históricas, notificaciones y auditoría
--
-- Nota de contraseñas:
--   Se utiliza la extensión nativa pgcrypto de PostgreSQL con gen_salt('bf', 10)
--   para generar hashes bcrypt compatibles con passlib[bcrypt] (app/security.py).
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

BEGIN;

-- Limpiar datos previos (incluyendo el seed automático de FastAPI si ya corrió)
-- y reiniciar secuencias para garantizar IDs consistentes.
TRUNCATE TABLE
    audit_logs,
    notification_logs,
    alert_dispatches,
    follow_ups,
    evidence_submissions,
    enrollments,
    activities,
    prep_courses,
    calls,
    programs,
    users
RESTART IDENTITY CASCADE;

-- ============================================================================
-- 1. USUARIOS (37 registros)
-- ============================================================================
INSERT INTO users (id, full_name, email, password_hash, role, phone, is_active, created_at) VALUES
-- Usuarios base del sistema (mantenidos exactamente según especificación)
(1,  'Administrador General',     'admin@uide.edu.ec',            crypt('Admin123!',      gen_salt('bf', 10)), 'admin',       '0990000001', TRUE, CURRENT_TIMESTAMP - INTERVAL '30 days'),
(2,  'Coordinador de Maestría',   'coordinador@uide.edu.ec',      crypt('Coord123!',      gen_salt('bf', 10)), 'coordinator', '0990000002', TRUE, CURRENT_TIMESTAMP - INTERVAL '30 days'),
(3,  'Carlos Gómez',              'tutor@uide.edu.ec',            crypt('Tutor123!',      gen_salt('bf', 10)), 'tutor',       '0990000003', TRUE, CURRENT_TIMESTAMP - INTERVAL '29 days'),
(4,  'Ana Pérez',                 'postulante@uide.edu.ec',       crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0990000004', TRUE, CURRENT_TIMESTAMP - INTERVAL '20 days'),

-- Usuarios nombrados (equipo / perfiles adicionales)
(5,  'Juan Baez',                 'juan.baez@uide.edu.ec',        crypt('Juan123!',       gen_salt('bf', 10)), 'admin',       '0991000001', TRUE, CURRENT_TIMESTAMP - INTERVAL '28 days'),
(6,  'Anthony Romo',              'anthony.romo@uide.edu.ec',     crypt('Anthony123!',    gen_salt('bf', 10)), 'coordinator', '0991000002', TRUE, CURRENT_TIMESTAMP - INTERVAL '28 days'),
(7,  'Nicolas Velasco',           'nicolas.velasco@uide.edu.ec',  crypt('Nicolas123!',    gen_salt('bf', 10)), 'tutor',       '0991000003', TRUE, CURRENT_TIMESTAMP - INTERVAL '27 days'),
(8,  'Steven Cazar',              'steven.cazar@uide.edu.ec',     crypt('Steven123!',     gen_salt('bf', 10)), 'applicant',   '0991000004', TRUE, CURRENT_TIMESTAMP - INTERVAL '19 days'),
(9,  'Daniel Icaza',              'daniel.icaza@uide.edu.ec',     crypt('Daniel123!',     gen_salt('bf', 10)), 'applicant',   '0991000005', TRUE, CURRENT_TIMESTAMP - INTERVAL '19 days'),

-- 28 Postulantes adicionales (junto con Steven Cazar y Daniel Icaza = 30 postulantes agregados)
(10, 'Diego Fernando Andrade',    'diego.andrade@uide.edu.ec',    crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000002', TRUE, CURRENT_TIMESTAMP - INTERVAL '19 days'),
(11, 'Camila Alejandra Torres',   'camila.torres@uide.edu.ec',    crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000003', TRUE, CURRENT_TIMESTAMP - INTERVAL '18 days'),
(12, 'Sebastián David Paredes',   'sebastian.paredes@uide.edu.ec',crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000004', TRUE, CURRENT_TIMESTAMP - INTERVAL '18 days'),
(13, 'Valeria Sofía Castillo',    'valeria.castillo@uide.edu.ec', crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000005', TRUE, CURRENT_TIMESTAMP - INTERVAL '18 days'),
(14, 'Andrés Felipe Herrera',     'andres.herrera@uide.edu.ec',   crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000006', TRUE, CURRENT_TIMESTAMP - INTERVAL '17 days'),
(15, 'Gabriela Estefanía León',   'gabriela.leon@uide.edu.ec',    crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000007', TRUE, CURRENT_TIMESTAMP - INTERVAL '17 days'),
(16, 'Mateo Alejandro Vargas',    'mateo.vargas@uide.edu.ec',     crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000008', TRUE, CURRENT_TIMESTAMP - INTERVAL '17 days'),
(17, 'Paula Andrea Mendoza',      'paula.mendoza@uide.edu.ec',    crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000009', TRUE, CURRENT_TIMESTAMP - INTERVAL '16 days'),
(18, 'Jorge Luis Benítez',        'jorge.benitez@uide.edu.ec',    crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000010', TRUE, CURRENT_TIMESTAMP - INTERVAL '16 days'),
(19, 'Sofía Carolina Salazar',    'sofia.salazar@uide.edu.ec',    crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000011', TRUE, CURRENT_TIMESTAMP - INTERVAL '15 days'),
(20, 'Luis Fernando Ortiz',       'luis.ortiz@uide.edu.ec',       crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000012', TRUE, CURRENT_TIMESTAMP - INTERVAL '15 days'),
(21, 'Daniela Belén Ríos',        'daniela.rios@uide.edu.ec',     crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000013', TRUE, CURRENT_TIMESTAMP - INTERVAL '15 days'),
(22, 'Ricardo Javier Espinoza',   'ricardo.espinoza@uide.edu.ec', crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000014', TRUE, CURRENT_TIMESTAMP - INTERVAL '14 days'),
(23, 'Andrea Patricia Zambrano',  'andrea.zambrano@uide.edu.ec',  crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000015', TRUE, CURRENT_TIMESTAMP - INTERVAL '14 days'),
(24, 'Esteban Patricio Molina',   'esteban.molina@uide.edu.ec',   crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000016', TRUE, CURRENT_TIMESTAMP - INTERVAL '14 days'),
(25, 'Natalia Cristina Cordero',  'natalia.cordero@uide.edu.ec',  crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000017', TRUE, CURRENT_TIMESTAMP - INTERVAL '14 days'),
(26, 'Kevin Alexander Suárez',    'kevin.suarez@uide.edu.ec',     crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000018', TRUE, CURRENT_TIMESTAMP - INTERVAL '13 days'),
(27, 'Melissa Fernanda Navarro',  'melissa.navarro@uide.edu.ec',  crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000019', TRUE, CURRENT_TIMESTAMP - INTERVAL '13 days'),
(28, 'Cristian Eduardo Peña',     'cristian.pena@uide.edu.ec',    crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000020', TRUE, CURRENT_TIMESTAMP - INTERVAL '13 days'),
(29, 'Carolina Isabel Aguirre',   'carolina.aguirre@uide.edu.ec', crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000021', TRUE, CURRENT_TIMESTAMP - INTERVAL '16 days'),
(30, 'Fernando José Cevallos',    'fernando.cevallos@uide.edu.ec',crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000022', TRUE, CURRENT_TIMESTAMP - INTERVAL '16 days'),
(31, 'Karla Gabriela Proaño',     'karla.proano@uide.edu.ec',     crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000023', TRUE, CURRENT_TIMESTAMP - INTERVAL '15 days'),
(32, 'David Alejandro Jaramillo', 'david.jaramillo@uide.edu.ec',  crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000024', TRUE, CURRENT_TIMESTAMP - INTERVAL '15 days'),
(33, 'Verónica Lucía Delgado',    'veronica.delgado@uide.edu.ec', crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000025', TRUE, CURRENT_TIMESTAMP - INTERVAL '14 days'),
(34, 'Pablo Andrés Guerrero',     'pablo.guerrero@uide.edu.ec',   crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000026', TRUE, CURRENT_TIMESTAMP - INTERVAL '14 days'),
(35, 'Adriana Raquel Maldonado',  'adriana.maldonado@uide.edu.ec',crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000027', TRUE, CURRENT_TIMESTAMP - INTERVAL '13 days'),
(36, 'Jonathan Mauricio Cabrera', 'jonathan.cabrera@uide.edu.ec', crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000028', TRUE, CURRENT_TIMESTAMP - INTERVAL '13 days'),
(37, 'Lorena Beatriz Villacís',   'lorena.villacis@uide.edu.ec',  crypt('Postulante123!', gen_salt('bf', 10)), 'applicant',   '0992000029', TRUE, CURRENT_TIMESTAMP - INTERVAL '12 days');

-- ============================================================================
-- 2. PROGRAMAS DE MAESTRÍA (3 registros)
-- ============================================================================
INSERT INTO programs (id, code, name, description, coordinator_id, created_at) VALUES
(1, 'MCD-2026', 'Maestría en Ciencia de Datos',       'Programa de posgrado en analítica avanzada, machine learning e inteligencia artificial.', 2, CURRENT_TIMESTAMP - INTERVAL '26 days'),
(2, 'MCN-2026', 'Maestría en Computación en la Nube', 'Programa de posgrado en arquitecturas cloud, contenedores, DevOps y automatización.',   6, CURRENT_TIMESTAMP - INTERVAL '26 days'),
(3, 'MCB-2026', 'Maestría en Ciberseguridad',         'Programa de posgrado en defensa de infraestructuras, auditoría y criptografía.',        6, CURRENT_TIMESTAMP - INTERVAL '25 days');

-- ============================================================================
-- 3. CONVOCATORIAS (3 registros con fechas relativas a CURRENT_DATE)
-- ============================================================================
INSERT INTO calls (id, program_id, name, start_date, end_date, min_approval_pct, is_open, created_at) VALUES
(1, 1, 'Convocatoria 2026-I', CURRENT_DATE - 20, CURRENT_DATE + 40, 80.0, TRUE, CURRENT_TIMESTAMP - INTERVAL '24 days'),
(2, 2, 'Convocatoria 2026-I', CURRENT_DATE - 15, CURRENT_DATE + 45, 80.0, TRUE, CURRENT_TIMESTAMP - INTERVAL '24 days'),
(3, 3, 'Convocatoria 2026-I', CURRENT_DATE - 18, CURRENT_DATE + 42, 80.0, TRUE, CURRENT_TIMESTAMP - INTERVAL '23 days');

-- ============================================================================
-- 4. CURSOS PREPARATORIOS (4 registros)
-- ============================================================================
INSERT INTO prep_courses (id, call_id, code, name, min_approval_pct, created_at) VALUES
(1, 1, 'PREP-101', 'Nivelación de Python y Estadística',   80.0, CURRENT_TIMESTAMP - INTERVAL '22 days'),
(2, 2, 'PREP-201', 'Fundamentos de Linux y Contenedores',  80.0, CURRENT_TIMESTAMP - INTERVAL '22 days'),
(3, 2, 'PREP-202', 'Arquitectura y Redes en la Nube',      80.0, CURRENT_TIMESTAMP - INTERVAL '22 days'),
(4, 3, 'PREP-301', 'Fundamentos de Seguridad y Redes',     80.0, CURRENT_TIMESTAMP - INTERVAL '21 days');

-- ============================================================================
-- 5. ACTIVIDADES (12 registros; suma de pesos = 100% por convocatoria)
--    Fechas alineadas con ALERT_OFFSETS = (15, 10, 5, 3, 1) y 1 vencida/convocatoria
-- ============================================================================
INSERT INTO activities (id, course_id, title, description, weight_pct, due_date, required, created_at) VALUES
-- Convocatoria 1 (MCD-2026 - Ciencia de Datos): 4 x 25% = 100%
(1,  1, 'Certificado Módulo 1 (Python)',           'Completar fundamentos de Python y estructuras de datos.',                25.0, CURRENT_DATE - 4,  TRUE, CURRENT_TIMESTAMP - INTERVAL '21 days'),
(2,  1, 'Taller de Limpieza de Datos',             'Preprocesamiento y exploración de datasets con Pandas.',                 25.0, CURRENT_DATE + 3,  TRUE, CURRENT_TIMESTAMP - INTERVAL '21 days'),
(3,  1, 'Proyecto Estadística Aplicada',           'Análisis inferencial y pruebas de hipótesis aplicadas.',                 25.0, CURRENT_DATE + 10, TRUE, CURRENT_TIMESTAMP - INTERVAL '21 days'),
(4,  1, 'Evaluación Integradora de Analítica',     'Notebook final integrador con visualización y conclusiones.',            25.0, CURRENT_DATE + 15, TRUE, CURRENT_TIMESTAMP - INTERVAL '21 days'),

-- Convocatoria 2 (MCN-2026 - Computación en la Nube): 2 cursos x 2 x 25% = 100%
(5,  2, 'Laboratorio de Administración Linux',     'Gestión de usuarios, permisos, systemd y scripting Bash.',              25.0, CURRENT_DATE - 3,  TRUE, CURRENT_TIMESTAMP - INTERVAL '21 days'),
(6,  2, 'Despliegue con Docker y Compose',         'Contenerización de servicios API + PostgreSQL con volúmenes.',          25.0, CURRENT_DATE + 5,  TRUE, CURRENT_TIMESTAMP - INTERVAL '21 days'),
(7,  3, 'Diseño de VPC y Subredes Cloud',          'Diagrama y configuración de redes privadas, NAT y security groups.',    25.0, CURRENT_DATE + 10, TRUE, CURRENT_TIMESTAMP - INTERVAL '21 days'),
(8,  3, 'Proyecto Infraestructura como Código',    'Plantilla declarativa reproducible para entorno multi-capa.',           25.0, CURRENT_DATE + 15, TRUE, CURRENT_TIMESTAMP - INTERVAL '21 days'),

-- Convocatoria 3 (MCB-2026 - Ciberseguridad): 4 x 25% = 100%
(9,  4, 'Análisis de Vulnerabilidades Básico',     'Escaneo controlado y clasificación CVSS de hallazgos.',                 25.0, CURRENT_DATE - 2,  TRUE, CURRENT_TIMESTAMP - INTERVAL '20 days'),
(10, 4, 'Hardening de Servidores Linux',           'Aplicación de controles CIS, firewall y auditoría SSH.',                25.0, CURRENT_DATE + 1,  TRUE, CURRENT_TIMESTAMP - INTERVAL '20 days'),
(11, 4, 'Criptografía Aplicada y PKI',             'Gestión de certificados TLS, firmas digitales y hashing seguro.',       25.0, CURRENT_DATE + 5,  TRUE, CURRENT_TIMESTAMP - INTERVAL '20 days'),
(12, 4, 'Informe de Auditoría de Seguridad',       'Reporte ejecutivo con matriz de riesgos y plan de remediación.',        25.0, CURRENT_DATE + 15, TRUE, CURRENT_TIMESTAMP - INTERVAL '20 days');

-- ============================================================================
-- 6. INSCRIPCIONES (31 registros: Ana Pérez + 30 postulantes agregados)
--    progress_pct, risk y status son 100% consistentes con evaluate_risk()
-- ============================================================================
INSERT INTO enrollments (id, applicant_id, call_id, tutor_id, status, progress_pct, risk, enrolled_at) VALUES
-- Convocatoria 1: Maestría en Ciencia de Datos (11 postulantes)
(1,  4,  1, 3, 'active',   25.0,  'medium', CURRENT_TIMESTAMP - INTERVAL '19 days'), -- Ana Pérez (base)
(2,  9,  1, 3, 'active',   75.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '18 days'), -- Daniel Icaza (nombrado)
(3,  10, 1, 3, 'approved', 100.0, 'low',    CURRENT_TIMESTAMP - INTERVAL '18 days'), -- Diego Fernando Andrade
(4,  11, 1, 3, 'active',   75.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '17 days'), -- Camila Alejandra Torres
(5,  12, 1, 3, 'active',   50.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '17 days'), -- Sebastián David Paredes
(6,  13, 1, 3, 'active',   50.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '17 days'), -- Valeria Sofía Castillo
(7,  14, 1, 3, 'active',   25.0,  'medium', CURRENT_TIMESTAMP - INTERVAL '16 days'), -- Andrés Felipe Herrera
(8,  15, 1, 3, 'active',   25.0,  'medium', CURRENT_TIMESTAMP - INTERVAL '16 days'), -- Gabriela Estefanía León
(9,  16, 1, 3, 'at_risk',  0.0,   'high',   CURRENT_TIMESTAMP - INTERVAL '16 days'), -- Mateo Alejandro Vargas
(10, 17, 1, 7, 'at_risk',  0.0,   'high',   CURRENT_TIMESTAMP - INTERVAL '15 days'), -- Paula Andrea Mendoza
(11, 18, 1, 7, 'at_risk',  25.0,  'high',   CURRENT_TIMESTAMP - INTERVAL '15 days'), -- Jorge Luis Benítez

-- Convocatoria 2: Maestría en Computación en la Nube (11 postulantes)
(12, 8,  2, 7, 'active',   75.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '14 days'), -- Steven Cazar (nombrado)
(13, 19, 2, 7, 'approved', 100.0, 'low',    CURRENT_TIMESTAMP - INTERVAL '14 days'), -- Sofía Carolina Salazar
(14, 20, 2, 7, 'approved', 100.0, 'low',    CURRENT_TIMESTAMP - INTERVAL '14 days'), -- Luis Fernando Ortiz
(15, 21, 2, 7, 'active',   75.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '14 days'), -- Daniela Belén Ríos
(16, 22, 2, 7, 'active',   50.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '13 days'), -- Ricardo Javier Espinoza
(17, 23, 2, 7, 'active',   50.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '13 days'), -- Andrea Patricia Zambrano
(18, 24, 2, 7, 'active',   25.0,  'medium', CURRENT_TIMESTAMP - INTERVAL '13 days'), -- Esteban Patricio Molina
(19, 25, 2, 3, 'active',   25.0,  'medium', CURRENT_TIMESTAMP - INTERVAL '13 days'), -- Natalia Cristina Cordero
(20, 26, 2, 3, 'at_risk',  0.0,   'high',   CURRENT_TIMESTAMP - INTERVAL '12 days'), -- Kevin Alexander Suárez
(21, 27, 2, 7, 'at_risk',  0.0,   'high',   CURRENT_TIMESTAMP - INTERVAL '12 days'), -- Melissa Fernanda Navarro
(22, 28, 2, 7, 'approved', 100.0, 'low',    CURRENT_TIMESTAMP - INTERVAL '12 days'), -- Cristian Eduardo Peña

-- Convocatoria 3: Maestría en Ciberseguridad (9 postulantes)
(23, 29, 3, 3, 'approved', 100.0, 'low',    CURRENT_TIMESTAMP - INTERVAL '15 days'), -- Carolina Isabel Aguirre
(24, 30, 3, 3, 'approved', 100.0, 'low',    CURRENT_TIMESTAMP - INTERVAL '15 days'), -- Fernando José Cevallos
(25, 31, 3, 3, 'active',   75.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '14 days'), -- Karla Gabriela Proaño
(26, 32, 3, 3, 'active',   75.0,  'low',    CURRENT_TIMESTAMP - INTERVAL '14 days'), -- David Alejandro Jaramillo
(27, 33, 3, 7, 'active',   50.0,  'medium', CURRENT_TIMESTAMP - INTERVAL '13 days'), -- Verónica Lucía Delgado
(28, 34, 3, 7, 'active',   25.0,  'medium', CURRENT_TIMESTAMP - INTERVAL '13 days'), -- Pablo Andrés Guerrero
(29, 35, 3, 7, 'active',   25.0,  'medium', CURRENT_TIMESTAMP - INTERVAL '12 days'), -- Adriana Raquel Maldonado
(30, 36, 3, 3, 'at_risk',  0.0,   'high',   CURRENT_TIMESTAMP - INTERVAL '12 days'), -- Jonathan Mauricio Cabrera
(31, 37, 3, 7, 'at_risk',  0.0,   'high',   CURRENT_TIMESTAMP - INTERVAL '11 days'); -- Lorena Beatriz Villacís

-- ============================================================================
-- 7. EVIDENCIAS ENTREGADAS (approved, pending y rejected)
--    Las evidencias pendientes permiten probar aprobación/rechazo desde el frontend
-- ============================================================================
INSERT INTO evidence_submissions (id, enrollment_id, activity_id, file_name, storage_key, status, observations, reviewer_id, uploaded_at, reviewed_at) VALUES
-- Enrollment 1: Ana Pérez (25%, medium) -> A1 approved, A2 pending
(1,  1,  1, 'certificado_python_ana_perez.pdf',        'seed_enr01_act01.pdf',  'approved', 'Certificado verificado correctamente.',                 3,    CURRENT_TIMESTAMP - INTERVAL '8 days',  CURRENT_TIMESTAMP - INTERVAL '7 days'),
(2,  1,  2, 'taller_limpieza_datos_ana.pdf',           'seed_enr01_act02.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '1 day',   NULL),

-- Enrollment 2: Daniel Icaza (75%, low) -> A1..A3 approved, A4 pending
(3,  2,  1, 'certificado_python_daniel_icaza.pdf',     'seed_enr02_act01.pdf',  'approved', 'Excelente desempeño en el módulo.',                   3,    CURRENT_TIMESTAMP - INTERVAL '14 days', CURRENT_TIMESTAMP - INTERVAL '13 days'),
(4,  2,  2, 'taller_pandas_daniel_icaza.pdf',          'seed_enr02_act02.pdf',  'approved', 'Notebook ordenado y bien documentado.',               3,    CURRENT_TIMESTAMP - INTERVAL '11 days', CURRENT_TIMESTAMP - INTERVAL '10 days'),
(5,  2,  3, 'proyecto_estadistica_daniel_icaza.pdf',   'seed_enr02_act03.pdf',  'approved', 'Pruebas de hipótesis correctamente interpretadas.',   3,    CURRENT_TIMESTAMP - INTERVAL '7 days',  CURRENT_TIMESTAMP - INTERVAL '6 days'),
(6,  2,  4, 'evaluacion_integradora_daniel_icaza.pdf', 'seed_enr02_act04.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '4 hours', NULL),

-- Enrollment 3: Diego Fernando Andrade (100%, approved)
(7,  3,  1, 'certificado_python_diego.pdf',            'seed_enr03_act01.pdf',  'approved', 'Aprobado sin observaciones.',                         3,    CURRENT_TIMESTAMP - INTERVAL '13 days', CURRENT_TIMESTAMP - INTERVAL '12 days'),
(8,  3,  2, 'limpieza_datos_diego.zip',                'seed_enr03_act02.zip',  'approved', 'Dataset limpio y validado.',                          3,    CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(9,  3,  3, 'estadistica_aplicada_diego.pdf',          'seed_enr03_act03.pdf',  'approved', 'Buen uso de modelos estadísticos.',                   3,    CURRENT_TIMESTAMP - INTERVAL '6 days',  CURRENT_TIMESTAMP - INTERVAL '5 days'),
(10, 3,  4, 'proyecto_final_analitica_diego.pdf',      'seed_enr03_act04.pdf',  'approved', 'Aprobado con nota destacada.',                        2,    CURRENT_TIMESTAMP - INTERVAL '3 days',  CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Enrollment 4: Camila Alejandra Torres (75%, low) -> A1..A3 approved, A4 pending
(11, 4,  1, 'certificado_python_camila.pdf',           'seed_enr04_act01.pdf',  'approved', 'Validado correctamente.',                             3,    CURRENT_TIMESTAMP - INTERVAL '12 days', CURRENT_TIMESTAMP - INTERVAL '11 days'),
(12, 4,  2, 'taller_pandas_camila.pdf',                'seed_enr04_act02.pdf',  'approved', 'Buen análisis exploratorio.',                         3,    CURRENT_TIMESTAMP - INTERVAL '9 days',  CURRENT_TIMESTAMP - INTERVAL '8 days'),
(13, 4,  3, 'estadistica_camila.pdf',                  'seed_enr04_act03.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '5 days',  CURRENT_TIMESTAMP - INTERVAL '4 days'),
(14, 4,  4, 'evaluacion_integradora_camila.pdf',       'seed_enr04_act04.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '12 hours',NULL),

-- Enrollment 5: Sebastián David Paredes (50%, low) -> A1..A2 approved, A3 pending
(15, 5,  1, 'certificado_python_sebastian.pdf',        'seed_enr05_act01.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '11 days', CURRENT_TIMESTAMP - INTERVAL '10 days'),
(16, 5,  2, 'taller_limpieza_sebastian.pdf',           'seed_enr05_act02.pdf',  'approved', 'Cumple con todos los requerimientos.',                3,    CURRENT_TIMESTAMP - INTERVAL '6 days',  CURRENT_TIMESTAMP - INTERVAL '5 days'),
(17, 5,  3, 'avance_estadistica_sebastian.docx',       'seed_enr05_act03.docx', 'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '1 day',   NULL),

-- Enrollment 6: Valeria Sofía Castillo (50%, low) -> A1..A2 approved
(18, 6,  1, 'certificado_python_valeria.pdf',          'seed_enr06_act01.pdf',  'approved', 'Certificado válido.',                                 3,    CURRENT_TIMESTAMP - INTERVAL '11 days', CURRENT_TIMESTAMP - INTERVAL '10 days'),
(19, 6,  2, 'taller_datos_valeria.pdf',                'seed_enr06_act02.pdf',  'approved', 'Excelente presentación.',                             3,    CURRENT_TIMESTAMP - INTERVAL '5 days',  CURRENT_TIMESTAMP - INTERVAL '4 days'),

-- Enrollment 7: Andrés Felipe Herrera (25%, medium) -> A1 approved, A2 pending
(20, 7,  1, 'certificado_python_andres.pdf',           'seed_enr07_act01.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '9 days',  CURRENT_TIMESTAMP - INTERVAL '8 days'),
(21, 7,  2, 'taller_limpieza_andres.pdf',              'seed_enr07_act02.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '18 hours',NULL),

-- Enrollment 8: Gabriela Estefanía León (25%, medium) -> A1 approved, A2 rejected
(22, 8,  1, 'certificado_python_gabriela.pdf',         'seed_enr08_act01.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(23, 8,  2, 'taller_datos_gabriela_v1.pdf',            'seed_enr08_act02.pdf',  'rejected', 'Faltan gráficos de valores atípicos. Por favor reenviar.', 3, CURRENT_TIMESTAMP - INTERVAL '3 days', CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Enrollment 9: Mateo Alejandro Vargas (0%, at_risk/high) -> A1 rejected (vencida)
(24, 9,  1, 'certificado_incompleto_mateo.png',        'seed_enr09_act01.png',  'rejected', 'Imagen ilegible, no muestra nombre ni código de verificación.', 3, CURRENT_TIMESTAMP - INTERVAL '6 days', CURRENT_TIMESTAMP - INTERVAL '5 days'),

-- Enrollment 10: Paula Andrea Mendoza (0%, at_risk/high) -> sin entregas aún (A1 vencida)

-- Enrollment 11: Jorge Luis Benítez (25%, at_risk/high) -> A1 rejected (vencida!), A2 approved
(25, 11, 1, 'certificado_python_jorge_borrador.pdf',   'seed_enr11_act01.pdf',  'rejected', 'Falta completar evaluación final del módulo Python.', 7,    CURRENT_TIMESTAMP - INTERVAL '7 days',  CURRENT_TIMESTAMP - INTERVAL '6 days'),
(26, 11, 2, 'taller_limpieza_jorge.pdf',               'seed_enr11_act02.pdf',  'approved', 'Taller aprobado; regularizar Módulo 1 urgente.',      7,    CURRENT_TIMESTAMP - INTERVAL '3 days',  CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Enrollment 12: Steven Cazar (75%, low) -> A5, A6, A7 approved; A8 pending
(27, 12, 5, 'lab_linux_steven_cazar.pdf',              'seed_enr12_act05.pdf',  'approved', 'Excelente dominio de comandos y permisos Linux.',     7,    CURRENT_TIMESTAMP - INTERVAL '11 days', CURRENT_TIMESTAMP - INTERVAL '10 days'),
(28, 12, 6, 'docker_compose_steven_cazar.zip',         'seed_enr12_act06.zip',  'approved', 'Contenedores y redes configurados correctamente.',    7,    CURRENT_TIMESTAMP - INTERVAL '7 days',  CURRENT_TIMESTAMP - INTERVAL '6 days'),
(29, 12, 7, 'diseno_vpc_steven_cazar.pdf',             'seed_enr12_act07.pdf',  'approved', 'Arquitectura multi-AZ bien justificada.',             7,    CURRENT_TIMESTAMP - INTERVAL '3 days',  CURRENT_TIMESTAMP - INTERVAL '2 days'),
(30, 12, 8, 'proyecto_iac_steven_cazar.zip',           'seed_enr12_act08.zip',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '6 hours', NULL),

-- Enrollment 13: Sofía Carolina Salazar (100%, approved)
(31, 13, 5, 'lab_linux_sofia.pdf',                     'seed_enr13_act05.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '12 days', CURRENT_TIMESTAMP - INTERVAL '11 days'),
(32, 13, 6, 'docker_sofia.zip',                        'seed_enr13_act06.zip',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '9 days',  CURRENT_TIMESTAMP - INTERVAL '8 days'),
(33, 13, 7, 'vpc_cloud_sofia.pdf',                     'seed_enr13_act07.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '6 days',  CURRENT_TIMESTAMP - INTERVAL '5 days'),
(34, 13, 8, 'terraform_iac_sofia.zip',                 'seed_enr13_act08.zip',  'approved', 'Excelente implementación de IaC.',                    6,    CURRENT_TIMESTAMP - INTERVAL '2 days',  CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Enrollment 14: Luis Fernando Ortiz (100%, approved)
(35, 14, 5, 'lab_linux_luis_ortiz.pdf',                'seed_enr14_act05.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '12 days', CURRENT_TIMESTAMP - INTERVAL '11 days'),
(36, 14, 6, 'docker_compose_luis.zip',                 'seed_enr14_act06.zip',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '8 days',  CURRENT_TIMESTAMP - INTERVAL '7 days'),
(37, 14, 7, 'redes_cloud_luis.pdf',                    'seed_enr14_act07.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '5 days',  CURRENT_TIMESTAMP - INTERVAL '4 days'),
(38, 14, 8, 'iac_proyecto_luis.zip',                   'seed_enr14_act08.zip',  'approved', 'Aprobado con felicitación.',                          7,    CURRENT_TIMESTAMP - INTERVAL '2 days',  CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Enrollment 15: Daniela Belén Ríos (75%, low) -> A5..A7 approved
(39, 15, 5, 'lab_linux_daniela.pdf',                   'seed_enr15_act05.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(40, 15, 6, 'docker_daniela.pdf',                      'seed_enr15_act06.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '7 days',  CURRENT_TIMESTAMP - INTERVAL '6 days'),
(41, 15, 7, 'vpc_daniela.pdf',                         'seed_enr15_act07.pdf',  'approved', 'Diseño claro y seguro.',                              7,    CURRENT_TIMESTAMP - INTERVAL '4 days',  CURRENT_TIMESTAMP - INTERVAL '3 days'),

-- Enrollment 16: Ricardo Javier Espinoza (50%, low) -> A5..A6 approved, A7 pending
(42, 16, 5, 'lab_linux_ricardo.pdf',                   'seed_enr16_act05.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(43, 16, 6, 'docker_ricardo.zip',                      'seed_enr16_act06.zip',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '5 days',  CURRENT_TIMESTAMP - INTERVAL '4 days'),
(44, 16, 7, 'vpc_ricardo.pdf',                         'seed_enr16_act07.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '10 hours',NULL),

-- Enrollment 17: Andrea Patricia Zambrano (50%, low) -> A5..A6 approved
(45, 17, 5, 'lab_linux_andrea.pdf',                    'seed_enr17_act05.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '9 days',  CURRENT_TIMESTAMP - INTERVAL '8 days'),
(46, 17, 6, 'docker_andrea.pdf',                       'seed_enr17_act06.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '4 days',  CURRENT_TIMESTAMP - INTERVAL '3 days'),

-- Enrollment 18: Esteban Patricio Molina (25%, medium) -> A5 approved, A6 pending
(47, 18, 5, 'lab_linux_esteban.pdf',                   'seed_enr18_act05.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '8 days',  CURRENT_TIMESTAMP - INTERVAL '7 days'),
(48, 18, 6, 'docker_esteban.zip',                      'seed_enr18_act06.zip',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '20 hours',NULL),

-- Enrollment 19: Natalia Cristina Cordero (25%, medium) -> A5 approved
(49, 19, 5, 'lab_linux_natalia.pdf',                   'seed_enr19_act05.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '8 days',  CURRENT_TIMESTAMP - INTERVAL '7 days'),

-- Enrollment 20: Kevin Alexander Suárez (0%, at_risk/high) -> A5 pending (vencida y aún no aprobada)
(50, 20, 5, 'lab_linux_kevin_tardio.pdf',              'seed_enr20_act05.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '1 day',   NULL),

-- Enrollment 21: Melissa Fernanda Navarro (0%, at_risk/high) -> sin entregas aún (A5 vencida)

-- Enrollment 22: Cristian Eduardo Peña (100%, approved)
(51, 22, 5, 'lab_linux_cristian.pdf',                  'seed_enr22_act05.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(52, 22, 6, 'docker_cristian.zip',                     'seed_enr22_act06.zip',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '7 days',  CURRENT_TIMESTAMP - INTERVAL '6 days'),
(53, 22, 7, 'vpc_cristian.pdf',                        'seed_enr22_act07.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '5 days',  CURRENT_TIMESTAMP - INTERVAL '4 days'),
(54, 22, 8, 'iac_cristian.zip',                        'seed_enr22_act08.zip',  'approved', 'Aprobado.',                                           6,    CURRENT_TIMESTAMP - INTERVAL '2 days',  CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Enrollment 23: Carolina Isabel Aguirre (100%, approved)
(55, 23, 9,  'vulnerabilidades_carolina.pdf',          'seed_enr23_act09.pdf',  'approved', 'Clasificación CVSS precisa.',                         3,    CURRENT_TIMESTAMP - INTERVAL '12 days', CURRENT_TIMESTAMP - INTERVAL '11 days'),
(56, 23, 10, 'hardening_carolina.pdf',                 'seed_enr23_act10.pdf',  'approved', 'Controles CIS aplicados correctamente.',              3,    CURRENT_TIMESTAMP - INTERVAL '9 days',  CURRENT_TIMESTAMP - INTERVAL '8 days'),
(57, 23, 11, 'criptografia_pki_carolina.pdf',          'seed_enr23_act11.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '6 days',  CURRENT_TIMESTAMP - INTERVAL '5 days'),
(58, 23, 12, 'auditoria_seguridad_carolina.pdf',       'seed_enr23_act12.pdf',  'approved', 'Informe ejecutivo de alta calidad.',                  6,    CURRENT_TIMESTAMP - INTERVAL '2 days',  CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Enrollment 24: Fernando José Cevallos (100%, approved)
(59, 24, 9,  'vulnerabilidades_fernando.pdf',          'seed_enr24_act09.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '11 days', CURRENT_TIMESTAMP - INTERVAL '10 days'),
(60, 24, 10, 'hardening_fernando.pdf',                 'seed_enr24_act10.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '8 days',  CURRENT_TIMESTAMP - INTERVAL '7 days'),
(61, 24, 11, 'pki_fernando.pdf',                       'seed_enr24_act11.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '5 days',  CURRENT_TIMESTAMP - INTERVAL '4 days'),
(62, 24, 12, 'auditoria_fernando.pdf',                 'seed_enr24_act12.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '2 days',  CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Enrollment 25: Karla Gabriela Proaño (75%, low) -> A9..A11 approved, A12 pending
(63, 25, 9,  'vulnerabilidades_karla.pdf',             'seed_enr25_act09.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(64, 25, 10, 'hardening_karla.pdf',                    'seed_enr25_act10.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '7 days',  CURRENT_TIMESTAMP - INTERVAL '6 days'),
(65, 25, 11, 'criptografia_karla.pdf',                 'seed_enr25_act11.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '4 days',  CURRENT_TIMESTAMP - INTERVAL '3 days'),
(66, 25, 12, 'auditoria_karla.pdf',                    'seed_enr25_act12.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '8 hours', NULL),

-- Enrollment 26: David Alejandro Jaramillo (75%, low) -> A9..A11 approved
(67, 26, 9,  'vulnerabilidades_david.pdf',             'seed_enr26_act09.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(68, 26, 10, 'hardening_david.pdf',                    'seed_enr26_act10.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '6 days',  CURRENT_TIMESTAMP - INTERVAL '5 days'),
(69, 26, 11, 'pki_david.pdf',                          'seed_enr26_act11.pdf',  'approved', 'Aprobado.',                                           3,    CURRENT_TIMESTAMP - INTERVAL '3 days',  CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Enrollment 27: Verónica Lucía Delgado (50%, medium porque A11 vence en 5 días) -> A9..A10 approved, A11 pending
(70, 27, 9,  'vulnerabilidades_veronica.pdf',          'seed_enr27_act09.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '9 days',  CURRENT_TIMESTAMP - INTERVAL '8 days'),
(71, 27, 10, 'hardening_veronica.pdf',                 'seed_enr27_act10.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '5 days',  CURRENT_TIMESTAMP - INTERVAL '4 days'),
(72, 27, 11, 'criptografia_veronica.pdf',              'seed_enr27_act11.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '14 hours',NULL),

-- Enrollment 28: Pablo Andrés Guerrero (25%, medium) -> A9 approved, A10 pending
(73, 28, 9,  'vulnerabilidades_pablo.pdf',             'seed_enr28_act09.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '8 days',  CURRENT_TIMESTAMP - INTERVAL '7 days'),
(74, 28, 10, 'hardening_pablo.pdf',                    'seed_enr28_act10.pdf',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '5 hours', NULL),

-- Enrollment 29: Adriana Raquel Maldonado (25%, medium) -> A9 approved
(75, 29, 9,  'vulnerabilidades_adriana.pdf',           'seed_enr29_act09.pdf',  'approved', 'Aprobado.',                                           7,    CURRENT_TIMESTAMP - INTERVAL '7 days',  CURRENT_TIMESTAMP - INTERVAL '6 days'),

-- Enrollment 30: Jonathan Mauricio Cabrera (0%, at_risk/high) -> A9 rejected
(76, 30, 9,  'escaneo_jonathan_v1.pdf',                'seed_enr30_act09.pdf',  'rejected', 'El informe no incluye evidencias ni mitigaciones.',   3,    CURRENT_TIMESTAMP - INTERVAL '4 days',  CURRENT_TIMESTAMP - INTERVAL '3 days'),

-- Enrollment 31: Lorena Beatriz Villacís (0%, at_risk/high) -> sin entregas aún (A9 vencida)
-- (Se registra seguimiento sin respuesta abajo)
(77, 19, 6,  'docker_natalia_revision.zip',            'seed_enr19_act06.zip',  'pending',  '',                                                    NULL, CURRENT_TIMESTAMP - INTERVAL '9 hours', NULL);

-- ============================================================================
-- 8. SEGUIMIENTOS (follow_ups)
--    seq_number consecutivo desde 1 por enrollment_id; sin respuesta = ''
-- ============================================================================
INSERT INTO follow_ups (id, enrollment_id, tutor_id, seq_number, channel, outcome, observations, commitments, recommendations, next_action, applicant_response, case_status, contacted_at) VALUES
-- Ana Pérez (Enrollment 1)
(1,  1,  3, 1, 'whatsapp',   'Contacto inicial exitoso',                   'Se explicaron las fechas límite y rúbricas del curso.',    'Subir Certificado Módulo 1',               'Mantener entregas semanales',                 'Revisar entrega del Taller 2',         'Confirmado, gracias tutor',          'open',        CURRENT_TIMESTAMP - INTERVAL '14 days'),

-- Daniel Icaza (Enrollment 2 - 75% low)
(2,  2,  3, 1, 'email',      'Seguimiento de avance destacado',            'Completó 3 de 4 actividades con excelente calificación.',  'Subir evaluación integradora final',       'Revisar conclusiones del notebook final',     'Validar evidencia final pendiente',    'Listo tutor, ya cargué el archivo',  'in_progress', CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Diego Fernando Andrade (Enrollment 3 - approved)
(3,  3,  3, 1, 'video_call', 'Cierre de curso preparatorio',               'Avance del 100% verificado.',                              'Ninguno pendiente',                        'Revisar calendario de inducción',             'Emitir constancia de aprobación',      'Excelente, recibido',                'resolved',    CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Camila Alejandra Torres (Enrollment 4 - 75%)
(4,  4,  3, 1, 'whatsapp',   'Seguimiento de avance intermedio',           'Falta únicamente revisar evaluación integradora.',         'Subir evaluación integradora',             'Incluir conclusiones ejecutivas',             'Revisar evidencia pendiente',          'Ya subí el archivo hoy',             'in_progress', CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Andrés Felipe Herrera (Enrollment 7 - medium)
(5,  7,  3, 1, 'phone',      'Recordatorio de actividad próxima a vencer', 'Indicó sobrecarga laboral esta semana.',                   'Cargar Taller de Limpieza antes del plazo','Dedicar 1 hora diaria al taller',             'Verificar carga en 48 horas',          'Lo subiré esta noche',               'open',        CURRENT_TIMESTAMP - INTERVAL '3 days'),

-- Gabriela Estefanía León (Enrollment 8 - medium, rejected A2)
(6,  8,  3, 1, 'video_call', 'Retroalimentación de evidencia rechazada',   'Se revisaron observaciones del Taller de Limpieza.',       'Corregir gráficos de outliers y reenviar', 'Usar boxplot con Matplotlib/Seaborn',         'Validar segunda versión',              'Entendido, corrijo y reenvío',       'in_progress', CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Mateo Alejandro Vargas (Enrollment 9 - high, 2 seguimientos sin respuesta)
(7,  9,  3, 1, 'email',      'Aviso de actividad vencida sin respuesta',   'No ha subsanado el rechazo del Módulo 1.',                 'Reenviar certificado legible',             'Contactar mesa de ayuda si tiene problemas',  'Llamar por teléfono en 48 horas',      '',                                   'open',        CURRENT_TIMESTAMP - INTERVAL '4 days'),
(8,  9,  3, 2, 'phone',      'Sin contestación en llamada de seguimiento', 'Se dejó buzón de voz y mensaje por correo.',               'Regularizar entrega vencida',              'Escalar a coordinación si persiste silencio', 'Escalar caso a coordinación',          '',                                   'escalated',   CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Paula Andrea Mendoza (Enrollment 10 - high, 2 seguimientos sin respuesta)
(9,  10, 7, 1, 'whatsapp',   'Primer intento de contacto por inactividad', 'Sin entregas registradas desde inscripción.',              'Iniciar Módulo 1 de Python',               'Agendar tutoría de apoyo',                    'Reintentar llamada telefónica',        '',                                   'open',        CURRENT_TIMESTAMP - INTERVAL '5 days'),
(10, 10, 7, 2, 'phone',      'Segundo intento sin respuesta',              'Teléfono apagado; se envió correo de alerta.',             'Confirmar continuidad en la convocatoria', 'Evaluar prórroga con coordinación',           'Notificar a coordinación académica',   '',                                   'escalated',   CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Jorge Luis Benítez (Enrollment 11 - high)
(11, 11, 7, 1, 'video_call', 'Plan de regularización Módulo 1',            'Aprobó Taller 2 pero tiene pendiente certificado Python.', 'Completar examen Python en 3 días',        'Priorizar actividad vencida',                 'Confirmar carga de certificado',       'Me comprometo a subirlo el viernes', 'in_progress', CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Steven Cazar (Enrollment 12 - 75% low)
(12, 12, 7, 1, 'whatsapp',   'Seguimiento de progreso sobresaliente',      'Completó Linux, Docker y VPC sin observaciones.',          'Entregar proyecto final de IaC',           'Documentar variables de Terraform',           'Revisar entrega final pendiente',      'Listo tutor, ya cargué el ZIP',      'in_progress', CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Sofía Carolina Salazar (Enrollment 13 - approved)
(13, 13, 7, 1, 'email',      'Notificación de aprobación de curso',        '100% de actividades aprobadas en Computación en la Nube.', 'Ninguno pendiente',                        'Continuar proceso de admisión',               'Cerrar seguimiento',                   'Gracias por el acompañamiento',      'resolved',    CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Esteban Patricio Molina (Enrollment 18 - medium)
(14, 18, 7, 1, 'whatsapp',   'Recordatorio laboratorio Docker',            'Consultó dudas sobre redes bridge en Docker Compose.',     'Subir laboratorio Docker esta semana',     'Revisar guía de volúmenes persistentes',      'Validar entrega recién cargada',       'Gracias, ya pude subir el archivo',  'open',        CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Natalia Cristina Cordero (Enrollment 19 - medium)
(15, 19, 3, 1, 'email',      'Seguimiento de avance Cloud',                'Aprobó Linux; faltaba entrega de Docker.',                 'Cargar evidencia de Docker Compose',       'Probar docker compose up antes de comprimir', 'Revisar archivo pendiente',            'Enviado para revisión',              'open',        CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Kevin Alexander Suárez (Enrollment 20 - high)
(16, 20, 3, 1, 'phone',      'Contacto por entrega vencida de Linux',      'Tuvo inconvenientes técnicos con máquina virtual.',        'Subir laboratorio Linux de forma inmediata','Usar imagen oficial Ubuntu en WSL/VirtualBox','Revisar entrega tardía cargada',       'Ya logré subir el PDF ayer',         'in_progress', CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Melissa Fernanda Navarro (Enrollment 21 - high, 2 sin respuesta)
(17, 21, 7, 1, 'email',      'Alerta temprana de inactividad',             'No registra accesos ni cargas en el curso.',               'Confirmar estado de matrícula',            'Agendar sesión de nivelación',                'Llamar en 72 horas',                   '',                                   'open',        CURRENT_TIMESTAMP - INTERVAL '6 days'),
(18, 21, 7, 2, 'whatsapp',   'Segundo seguimiento sin confirmación',       'Mensaje leído sin respuesta.',                             'Responder disponibilidad para tutoría',    'Revisar caso con Coordinador',                'Escalar a coordinación',               '',                                   'escalated',   CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Verónica Lucía Delgado (Enrollment 27 - medium)
(19, 27, 7, 1, 'in_person',  'Asesoría presencial de criptografía',        'Se aclararon dudas sobre generación de certificados PKI.', 'Entregar práctica de PKI antes del plazo', 'Verificar cadena de confianza X.509',         'Revisar evidencia cargada',            'Todo claro, gracias por la asesoría','in_progress', CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Pablo Andrés Guerrero (Enrollment 28 - medium)
(20, 28, 7, 1, 'whatsapp',   'Recordatorio urgente Hardening Linux',       'La actividad vence mañana.',                               'Subir evidencia de hardening hoy',         'Adjuntar salida de ufw y sshd_config',        'Revisar entrega pendiente hoy',        'Acabo de subirla a la plataforma',   'open',        CURRENT_TIMESTAMP - INTERVAL '6 hours'),

-- Adriana Raquel Maldonado (Enrollment 29 - medium)
(21, 29, 7, 1, 'phone',      'Seguimiento preventivo Ciberseguridad',      'Hardening Linux vence mañana y aún no carga archivo.',     'Cargar informe de hardening hoy',          'Aplicar checklist CIS nivel 1',               'Verificar carga antes del cierre',     'Lo estoy finalizando hoy',           'open',        CURRENT_TIMESTAMP - INTERVAL '1 day'),

-- Jonathan Mauricio Cabrera (Enrollment 30 - high)
(22, 30, 3, 1, 'video_call', 'Revisión de actividad rechazada',            'El escaneo inicial carecía de plan de mitigación.',        'Reenviar informe corregido en 48h',        'Usar plantilla institucional de auditoría',   'Validar corrección',                   'De acuerdo, lo corrijo mañana',      'in_progress', CURRENT_TIMESTAMP - INTERVAL '2 days'),

-- Lorena Beatriz Villacís (Enrollment 31 - high, 2 sin respuesta)
(23, 31, 7, 1, 'email',      'Primer aviso por actividad vencida',         'No entregó Análisis de Vulnerabilidades.',                 'Contactar al tutor para plan de acción',   'Revisar grabaciones de la semana 1',          'Intentar contacto telefónico',         '',                                   'open',        CURRENT_TIMESTAMP - INTERVAL '4 days'),
(24, 31, 7, 2, 'phone',      'Llamada sin respuesta',                      'Sin contestación en dos intentos.',                        'Confirmar continuidad en el programa',     'Escalar a Anthony Romo (Coordinador)',        'Seguimiento desde coordinación',       '',                                   'escalated',   CURRENT_TIMESTAMP - INTERVAL '1 day');

-- ============================================================================
-- 9. ALERTAS DESPACHADAS HISTÓRICAS (alert_dispatches)
--    Se registran solo alertas previas de actividades ya vencidas (offset 5 y 1)
--    para que el botón "Ejecutar Alertas (15/10/5/3/1)" despache alertas reales
--    sobre las actividades vigentes (+1, +3, +5, +10 y +15 días).
-- ============================================================================
INSERT INTO alert_dispatches (id, enrollment_id, activity_id, offset_days, channel, sent_at) VALUES
(1, 9,  1, 5, 'email', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(2, 9,  1, 1, 'email', CURRENT_TIMESTAMP - INTERVAL '5 days'),
(3, 10, 1, 5, 'email', CURRENT_TIMESTAMP - INTERVAL '9 days'),
(4, 10, 1, 1, 'email', CURRENT_TIMESTAMP - INTERVAL '5 days'),
(5, 20, 5, 5, 'email', CURRENT_TIMESTAMP - INTERVAL '8 days'),
(6, 21, 5, 1, 'email', CURRENT_TIMESTAMP - INTERVAL '4 days'),
(7, 30, 9, 5, 'email', CURRENT_TIMESTAMP - INTERVAL '7 days'),
(8, 31, 9, 1, 'email', CURRENT_TIMESTAMP - INTERVAL '3 days');

-- ============================================================================
-- 10. REGISTRO DE NOTIFICACIONES (notification_logs)
-- ============================================================================
INSERT INTO notification_logs (id, recipient_email, subject, body, event_type, sent_at) VALUES
(1,  'postulante@uide.edu.ec',       'Inscripción confirmada',        'Inscripción #1 registrada en Maestría en Ciencia de Datos.',               'enrollment',        CURRENT_TIMESTAMP - INTERVAL '19 days'),
(2,  'steven.cazar@uide.edu.ec',     'Inscripción confirmada',        'Inscripción #12 registrada en Maestría en Computación en la Nube.',        'enrollment',        CURRENT_TIMESTAMP - INTERVAL '14 days'),
(3,  'postulante@uide.edu.ec',       'Evidencia approved',            'Tu evidencia certificado_python_ana_perez.pdf fue approved.',              'evidence_reviewed', CURRENT_TIMESTAMP - INTERVAL '7 days'),
(4,  'daniel.icaza@uide.edu.ec',     'Evidencia recibida',            'Se cargó evaluacion_integradora_daniel_icaza.pdf para revisión.',          'evidence_uploaded', CURRENT_TIMESTAMP - INTERVAL '4 hours'),
(5,  'gabriela.leon@uide.edu.ec',    'Evidencia rejected',            'Tu evidencia taller_datos_gabriela_v1.pdf fue rejected.',                  'evidence_reviewed', CURRENT_TIMESTAMP - INTERVAL '2 days'),
(6,  'mateo.vargas@uide.edu.ec',     'Alerta: vence en 1 días',       'Actividad Certificado Módulo 1 (Python) vence pronto.',                    'deadline_alert',    CURRENT_TIMESTAMP - INTERVAL '5 days'),
(7,  'paula.mendoza@uide.edu.ec',    'Alerta: vence en 1 días',       'Actividad Certificado Módulo 1 (Python) vence pronto.',                    'deadline_alert',    CURRENT_TIMESTAMP - INTERVAL '5 days'),
(8,  'steven.cazar@uide.edu.ec',     'Evidencia recibida',            'Se cargó proyecto_iac_steven_cazar.zip para revisión.',                    'evidence_uploaded', CURRENT_TIMESTAMP - INTERVAL '6 hours'),
(9,  'pablo.guerrero@uide.edu.ec',   'Evidencia recibida',            'Se cargó hardening_pablo.pdf para revisión.',                              'evidence_uploaded', CURRENT_TIMESTAMP - INTERVAL '5 hours'),
(10, 'lorena.villacis@uide.edu.ec',  'Alerta: vence en 1 días',       'Actividad Análisis de Vulnerabilidades Básico vence pronto.',              'deadline_alert',    CURRENT_TIMESTAMP - INTERVAL '3 days');

-- ============================================================================
-- 11. BITÁCORA DE AUDITORÍA (audit_logs)
-- ============================================================================
INSERT INTO audit_logs (id, actor_id, action, entity_type, entity_id, details, created_at) VALUES
(1,  1, 'seed_datos_uso',    'system',      NULL, '{"message": "Carga inicial de datosUso.sql con 37 usuarios y 31 inscripciones"}', CURRENT_TIMESTAMP - INTERVAL '26 days'),
(2,  2, 'create_program',    'program',     1,    '{"code": "MCD-2026", "name": "Maestría en Ciencia de Datos"}',                     CURRENT_TIMESTAMP - INTERVAL '26 days'),
(3,  6, 'create_program',    'program',     2,    '{"code": "MCN-2026", "name": "Maestría en Computación en la Nube"}',               CURRENT_TIMESTAMP - INTERVAL '26 days'),
(4,  6, 'create_program',    'program',     3,    '{"code": "MCB-2026", "name": "Maestría en Ciberseguridad"}',                       CURRENT_TIMESTAMP - INTERVAL '25 days'),
(5,  5, 'login',             'user',        5,    '{"email": "juan.baez@uide.edu.ec", "role": "admin"}',                              CURRENT_TIMESTAMP - INTERVAL '15 days'),
(6,  8, 'create_enrollment', 'enrollment',  12,   '{"call_id": 2, "applicant": "Steven Cazar"}',                                      CURRENT_TIMESTAMP - INTERVAL '14 days'),
(7,  3, 'review_evidence',   'evidence',    1,    '{"status": "approved", "observations": "Certificado verificado correctamente."}',  CURRENT_TIMESTAMP - INTERVAL '7 days'),
(8,  7, 'review_evidence',   'evidence',    29,   '{"status": "approved", "observations": "Arquitectura multi-AZ bien justificada."}',CURRENT_TIMESTAMP - INTERVAL '2 days'),
(9,  3, 'create_follow_up',  'follow_up',   8,    '{"channel": "phone", "seq": 2, "case_status": "escalated"}',                       CURRENT_TIMESTAMP - INTERVAL '1 day'),
(10, 7, 'create_follow_up',  'follow_up',   12,   '{"channel": "whatsapp", "seq": 1, "case_status": "in_progress"}',                  CURRENT_TIMESTAMP - INTERVAL '1 day'),
(11, 8, 'upload_evidence',   'evidence',    30,   '{"activity_id": 8, "file_name": "proyecto_iac_steven_cazar.zip"}',                 CURRENT_TIMESTAMP - INTERVAL '6 hours'),
(12, 6, 'login',             'user',        6,    '{"email": "anthony.romo@uide.edu.ec", "role": "coordinator"}',                     CURRENT_TIMESTAMP - INTERVAL '3 hours');

-- ============================================================================
-- 12. SINCRONIZAR SECUENCIAS SERIAL (evita colisiones en nuevos INSERT desde la API)
-- ============================================================================
SELECT setval(pg_get_serial_sequence('users',                'id'), COALESCE((SELECT MAX(id) FROM users),                1), true);
SELECT setval(pg_get_serial_sequence('programs',             'id'), COALESCE((SELECT MAX(id) FROM programs),             1), true);
SELECT setval(pg_get_serial_sequence('calls',                'id'), COALESCE((SELECT MAX(id) FROM calls),                1), true);
SELECT setval(pg_get_serial_sequence('prep_courses',         'id'), COALESCE((SELECT MAX(id) FROM prep_courses),         1), true);
SELECT setval(pg_get_serial_sequence('activities',           'id'), COALESCE((SELECT MAX(id) FROM activities),           1), true);
SELECT setval(pg_get_serial_sequence('enrollments',          'id'), COALESCE((SELECT MAX(id) FROM enrollments),          1), true);
SELECT setval(pg_get_serial_sequence('evidence_submissions', 'id'), COALESCE((SELECT MAX(id) FROM evidence_submissions), 1), true);
SELECT setval(pg_get_serial_sequence('follow_ups',           'id'), COALESCE((SELECT MAX(id) FROM follow_ups),           1), true);
SELECT setval(pg_get_serial_sequence('alert_dispatches',     'id'), COALESCE((SELECT MAX(id) FROM alert_dispatches),     1), true);
SELECT setval(pg_get_serial_sequence('notification_logs',    'id'), COALESCE((SELECT MAX(id) FROM notification_logs),    1), true);
SELECT setval(pg_get_serial_sequence('audit_logs',           'id'), COALESCE((SELECT MAX(id) FROM audit_logs),           1), true);

COMMIT;
