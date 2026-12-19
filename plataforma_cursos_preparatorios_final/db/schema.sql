-- Esquema PostgreSQL de referencia (alineado con app/models.py)
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    role VARCHAR(30) NOT NULL,
    phone VARCHAR(40) DEFAULT '',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS programs (
    id SERIAL PRIMARY KEY,
    code VARCHAR(30) UNIQUE NOT NULL,
    name VARCHAR(180) NOT NULL,
    description TEXT,
    coordinator_id INTEGER REFERENCES users(id),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS calls (
    id SERIAL PRIMARY KEY,
    program_id INTEGER NOT NULL REFERENCES programs(id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    min_approval_pct FLOAT NOT NULL DEFAULT 80.0,
    is_open BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS prep_courses (
    id SERIAL PRIMARY KEY,
    call_id INTEGER NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
    code VARCHAR(30) NOT NULL,
    name VARCHAR(180) NOT NULL,
    min_approval_pct FLOAT NOT NULL DEFAULT 80.0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS activities (
    id SERIAL PRIMARY KEY,
    course_id INTEGER NOT NULL REFERENCES prep_courses(id) ON DELETE CASCADE,
    title VARCHAR(180) NOT NULL,
    description TEXT,
    weight_pct FLOAT NOT NULL,
    due_date DATE NOT NULL,
    required BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS enrollments (
    id SERIAL PRIMARY KEY,
    applicant_id INTEGER NOT NULL REFERENCES users(id),
    call_id INTEGER NOT NULL REFERENCES calls(id),
    tutor_id INTEGER REFERENCES users(id),
    status VARCHAR(30) NOT NULL DEFAULT 'active',
    progress_pct FLOAT NOT NULL DEFAULT 0.0,
    risk VARCHAR(20) NOT NULL DEFAULT 'low',
    enrolled_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(applicant_id, call_id)
);
CREATE TABLE IF NOT EXISTS evidence_submissions (
    id SERIAL PRIMARY KEY,
    enrollment_id INTEGER NOT NULL REFERENCES enrollments(id) ON DELETE CASCADE,
    activity_id INTEGER NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
    file_name VARCHAR(255) NOT NULL,
    storage_key VARCHAR(255) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    observations TEXT DEFAULT '',
    reviewer_id INTEGER REFERENCES users(id),
    uploaded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reviewed_at TIMESTAMP
);
CREATE TABLE IF NOT EXISTS follow_ups (
    id SERIAL PRIMARY KEY,
    enrollment_id INTEGER NOT NULL REFERENCES enrollments(id) ON DELETE CASCADE,
    tutor_id INTEGER NOT NULL REFERENCES users(id),
    seq_number INTEGER NOT NULL,
    channel VARCHAR(30) NOT NULL,
    outcome TEXT NOT NULL,
    observations TEXT DEFAULT '',
    commitments TEXT DEFAULT '',
    recommendations TEXT DEFAULT '',
    next_action TEXT DEFAULT '',
    applicant_response TEXT DEFAULT '',
    case_status VARCHAR(50) NOT NULL DEFAULT 'open',
    contacted_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(enrollment_id, seq_number)
);
CREATE TABLE IF NOT EXISTS alert_dispatches (
    id SERIAL PRIMARY KEY,
    enrollment_id INTEGER NOT NULL REFERENCES enrollments(id) ON DELETE CASCADE,
    activity_id INTEGER NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
    offset_days INTEGER NOT NULL,
    channel VARCHAR(20) NOT NULL DEFAULT 'email',
    sent_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(enrollment_id, activity_id, offset_days, channel)
);
CREATE TABLE IF NOT EXISTS notification_logs (
    id SERIAL PRIMARY KEY,
    recipient_email VARCHAR(150) NOT NULL,
    subject VARCHAR(200) NOT NULL,
    body TEXT NOT NULL,
    event_type VARCHAR(80) NOT NULL,
    sent_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS audit_logs (
    id SERIAL PRIMARY KEY,
    actor_id INTEGER REFERENCES users(id),
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(80) NOT NULL,
    entity_id INTEGER,
    details TEXT DEFAULT '{}',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
