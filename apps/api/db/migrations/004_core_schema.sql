-- INCLUVIA Stage 04: core PostgreSQL schema
-- Requires PostgreSQL with pgcrypto and pgvector installed.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS institutions (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 name VARCHAR(160) NOT NULL,
 slug VARCHAR(120) NOT NULL UNIQUE,
 institution_type VARCHAR(40) NOT NULL DEFAULT 'school' CHECK (institution_type IN ('school','college','university','training','other')),
 status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active','suspended','archived')),
 default_language VARCHAR(10) NOT NULL DEFAULT 'en',
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS roles (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), code VARCHAR(50) NOT NULL UNIQUE,
 name VARCHAR(100) NOT NULL, description TEXT, is_system BOOLEAN NOT NULL DEFAULT TRUE,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS permissions (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), code VARCHAR(100) NOT NULL UNIQUE,
 description TEXT, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS role_permissions (
 role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
 permission_id UUID NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
 PRIMARY KEY(role_id, permission_id)
);

-- Preserve the Stage 03 users table and its UUIDs/password hashes.
CREATE TABLE IF NOT EXISTS users (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), full_name VARCHAR(100) NOT NULL,
 email VARCHAR(254) NOT NULL UNIQUE, password_hash VARCHAR(255) NOT NULL,
 role VARCHAR(30) NOT NULL DEFAULT 'learner' CHECK (role IN ('learner','teacher','support_staff','institution_admin','platform_admin')),
 status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active','pending','suspended','deleted')),
 preferred_language VARCHAR(10) NOT NULL DEFAULT 'en',
 email_verified_at TIMESTAMPTZ, last_login_at TIMESTAMPTZ,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE users ADD COLUMN IF NOT EXISTS status VARCHAR(20) NOT NULL DEFAULT 'active';
ALTER TABLE users ADD COLUMN IF NOT EXISTS preferred_language VARCHAR(10) NOT NULL DEFAULT 'en';
ALTER TABLE users ADD COLUMN IF NOT EXISTS email_verified_at TIMESTAMPTZ;
ALTER TABLE users ADD COLUMN IF NOT EXISTS last_login_at TIMESTAMPTZ;
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;
ALTER TABLE users ADD CONSTRAINT users_role_check CHECK (role IN ('learner','teacher','support_staff','institution_admin','platform_admin'));

CREATE TABLE IF NOT EXISTS user_profiles (
 user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
 display_name VARCHAR(120), avatar_url TEXT, bio TEXT, date_of_birth DATE,
 timezone VARCHAR(60) NOT NULL DEFAULT 'Asia/Colombo',
 profile_data JSONB NOT NULL DEFAULT '{}'::jsonb,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS institution_memberships (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 role_id UUID NOT NULL REFERENCES roles(id),
 membership_status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (membership_status IN ('invited','active','suspended','left')),
 joined_at TIMESTAMPTZ, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 UNIQUE(institution_id,user_id)
);
CREATE TABLE IF NOT EXISTS auth_sessions (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 refresh_token_hash TEXT NOT NULL UNIQUE, user_agent TEXT, ip_address INET,
 expires_at TIMESTAMPTZ NOT NULL, revoked_at TIMESTAMPTZ, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS password_reset_tokens (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 token_hash TEXT NOT NULL UNIQUE, expires_at TIMESTAMPTZ NOT NULL, used_at TIMESTAMPTZ,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS accessibility_preferences (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 institution_id UUID REFERENCES institutions(id) ON DELETE CASCADE,
 preferences JSONB NOT NULL DEFAULT '{}'::jsonb, profile_key VARCHAR(50),
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 UNIQUE(user_id,institution_id)
);
CREATE TABLE IF NOT EXISTS accessibility_features (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), code VARCHAR(80) NOT NULL UNIQUE,
 name VARCHAR(120) NOT NULL, category VARCHAR(60) NOT NULL, description TEXT,
 config_schema JSONB NOT NULL DEFAULT '{}'::jsonb, enabled BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS courses (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 created_by UUID NOT NULL REFERENCES users(id), title VARCHAR(200) NOT NULL, slug VARCHAR(180) NOT NULL,
 description TEXT, language VARCHAR(10) NOT NULL DEFAULT 'en',
 status VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','archived')),
 course_metadata JSONB NOT NULL DEFAULT '{}'::jsonb, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), UNIQUE(institution_id,slug), UNIQUE(id,institution_id)
);
CREATE TABLE IF NOT EXISTS course_enrollments (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 course_id UUID NOT NULL, user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 enrollment_status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (enrollment_status IN ('active','completed','withdrawn')),
 enrolled_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), completed_at TIMESTAMPTZ,
 UNIQUE(course_id,user_id), FOREIGN KEY(course_id,institution_id) REFERENCES courses(id,institution_id) ON DELETE CASCADE
);
CREATE TABLE IF NOT EXISTS lessons (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 course_id UUID NOT NULL, title VARCHAR(200) NOT NULL, description TEXT, position INTEGER NOT NULL DEFAULT 0,
 content JSONB NOT NULL DEFAULT '{}'::jsonb, published BOOLEAN NOT NULL DEFAULT FALSE,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 FOREIGN KEY(course_id,institution_id) REFERENCES courses(id,institution_id) ON DELETE CASCADE, UNIQUE(course_id,position)
);
CREATE TABLE IF NOT EXISTS learning_materials (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 course_id UUID NOT NULL, lesson_id UUID, uploaded_by UUID NOT NULL REFERENCES users(id),
 title VARCHAR(200) NOT NULL, material_type VARCHAR(40) NOT NULL, storage_key TEXT NOT NULL,
 mime_type VARCHAR(120), language VARCHAR(10) DEFAULT 'en', accessibility_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 FOREIGN KEY(course_id,institution_id) REFERENCES courses(id,institution_id) ON DELETE CASCADE,
 FOREIGN KEY(lesson_id,institution_id) REFERENCES lessons(id,institution_id) ON DELETE SET NULL
);
CREATE TABLE IF NOT EXISTS assignments (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 course_id UUID NOT NULL, lesson_id UUID, title VARCHAR(200) NOT NULL, instructions TEXT,
 due_at TIMESTAMPTZ, max_score NUMERIC(8,2) NOT NULL DEFAULT 100, status VARCHAR(20) NOT NULL DEFAULT 'draft',
 created_by UUID NOT NULL REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 FOREIGN KEY(course_id,institution_id) REFERENCES courses(id,institution_id) ON DELETE CASCADE,
 FOREIGN KEY(lesson_id,institution_id) REFERENCES lessons(id,institution_id) ON DELETE SET NULL
);
CREATE TABLE IF NOT EXISTS assignment_submissions (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 assignment_id UUID NOT NULL REFERENCES assignments(id) ON DELETE CASCADE, user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 submission_text TEXT, storage_key TEXT, submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 status VARCHAR(20) NOT NULL DEFAULT 'submitted', UNIQUE(assignment_id,user_id)
);
CREATE TABLE IF NOT EXISTS examinations (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 course_id UUID NOT NULL, title VARCHAR(200) NOT NULL, instructions TEXT, opens_at TIMESTAMPTZ, closes_at TIMESTAMPTZ,
 duration_minutes INTEGER CHECK(duration_minutes > 0), total_marks NUMERIC(8,2) NOT NULL DEFAULT 0,
 settings JSONB NOT NULL DEFAULT '{}'::jsonb, status VARCHAR(20) NOT NULL DEFAULT 'draft',
 created_by UUID NOT NULL REFERENCES users(id), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 FOREIGN KEY(course_id,institution_id) REFERENCES courses(id,institution_id) ON DELETE CASCADE
);
CREATE TABLE IF NOT EXISTS exam_questions (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 examination_id UUID NOT NULL REFERENCES examinations(id) ON DELETE CASCADE, question_type VARCHAR(40) NOT NULL,
 prompt JSONB NOT NULL, options JSONB NOT NULL DEFAULT '[]'::jsonb, answer_key JSONB,
 marks NUMERIC(8,2) NOT NULL DEFAULT 1, position INTEGER NOT NULL DEFAULT 0, rubric JSONB,
 UNIQUE(examination_id,position)
);
CREATE TABLE IF NOT EXISTS exam_attempts (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 examination_id UUID NOT NULL REFERENCES examinations(id) ON DELETE CASCADE, user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 attempt_number INTEGER NOT NULL DEFAULT 1, started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), submitted_at TIMESTAMPTZ,
 status VARCHAR(20) NOT NULL DEFAULT 'in_progress', score NUMERIC(8,2),
 UNIQUE(examination_id,user_id,attempt_number)
);
CREATE TABLE IF NOT EXISTS exam_answers (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), attempt_id UUID NOT NULL REFERENCES exam_attempts(id) ON DELETE CASCADE,
 question_id UUID NOT NULL REFERENCES exam_questions(id) ON DELETE CASCADE, answer JSONB NOT NULL DEFAULT '{}'::jsonb,
 marks_awarded NUMERIC(8,2), feedback TEXT, answered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), UNIQUE(attempt_id,question_id)
);
CREATE TABLE IF NOT EXISTS grades (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE, course_id UUID REFERENCES courses(id) ON DELETE CASCADE,
 assignment_submission_id UUID REFERENCES assignment_submissions(id) ON DELETE CASCADE,
 exam_attempt_id UUID REFERENCES exam_attempts(id) ON DELETE CASCADE, score NUMERIC(8,2) NOT NULL,
 max_score NUMERIC(8,2) NOT NULL, feedback TEXT, graded_by UUID REFERENCES users(id), graded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 CHECK(max_score > 0), CHECK(score >= 0)
);
CREATE TABLE IF NOT EXISTS notifications (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID REFERENCES institutions(id) ON DELETE CASCADE,
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE, title VARCHAR(200) NOT NULL, body TEXT NOT NULL,
 notification_type VARCHAR(50) NOT NULL DEFAULT 'system', payload JSONB NOT NULL DEFAULT '{}'::jsonb,
 read_at TIMESTAMPTZ, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS ai_conversations (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID REFERENCES institutions(id) ON DELETE CASCADE,
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE, title VARCHAR(200),
 context JSONB NOT NULL DEFAULT '{}'::jsonb, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS ai_messages (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), conversation_id UUID NOT NULL REFERENCES ai_conversations(id) ON DELETE CASCADE,
 role VARCHAR(20) NOT NULL CHECK(role IN ('system','user','assistant','tool')), content TEXT NOT NULL,
 model VARCHAR(100), token_usage JSONB, safety_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS document_chunks (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 material_id UUID REFERENCES learning_materials(id) ON DELETE CASCADE, chunk_index INTEGER NOT NULL, content TEXT NOT NULL,
 metadata JSONB NOT NULL DEFAULT '{}'::jsonb, embedding VECTOR(1536), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 UNIQUE(material_id,chunk_index)
);
CREATE TABLE IF NOT EXISTS analytics_events (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID REFERENCES institutions(id) ON DELETE CASCADE,
 user_id UUID REFERENCES users(id) ON DELETE SET NULL, event_name VARCHAR(100) NOT NULL,
 event_data JSONB NOT NULL DEFAULT '{}'::jsonb, occurred_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS learning_recommendations (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE, course_id UUID REFERENCES courses(id) ON DELETE CASCADE,
 recommendation_type VARCHAR(50) NOT NULL, reason TEXT, score NUMERIC(6,4), status VARCHAR(20) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), acted_at TIMESTAMPTZ
);
CREATE TABLE IF NOT EXISTS consent_records (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID REFERENCES institutions(id) ON DELETE CASCADE,
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE, consent_type VARCHAR(80) NOT NULL,
 purpose TEXT NOT NULL, policy_version VARCHAR(40) NOT NULL, granted BOOLEAN NOT NULL,
 recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), withdrawn_at TIMESTAMPTZ
);
CREATE TABLE IF NOT EXISTS audit_logs (
 id BIGSERIAL PRIMARY KEY, institution_id UUID REFERENCES institutions(id) ON DELETE SET NULL,
 actor_user_id UUID REFERENCES users(id) ON DELETE SET NULL, action VARCHAR(100) NOT NULL,
 resource_type VARCHAR(100), resource_id UUID, outcome VARCHAR(20) NOT NULL DEFAULT 'success',
 details JSONB NOT NULL DEFAULT '{}'::jsonb, ip_address INET, occurred_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS iot_devices (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 device_key VARCHAR(120) NOT NULL UNIQUE, name VARCHAR(160) NOT NULL, device_type VARCHAR(80) NOT NULL,
 location_label VARCHAR(160), status VARCHAR(20) NOT NULL DEFAULT 'registered',
 metadata JSONB NOT NULL DEFAULT '{}'::jsonb, last_seen_at TIMESTAMPTZ, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS iot_telemetry (
 id BIGSERIAL PRIMARY KEY, institution_id UUID NOT NULL REFERENCES institutions(id) ON DELETE CASCADE,
 device_id UUID NOT NULL REFERENCES iot_devices(id) ON DELETE CASCADE, metric VARCHAR(100) NOT NULL,
 numeric_value DOUBLE PRECISION, text_value TEXT, unit VARCHAR(30), payload JSONB NOT NULL DEFAULT '{}'::jsonb,
 recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS monitoring_events (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), institution_id UUID REFERENCES institutions(id) ON DELETE CASCADE,
 user_id UUID REFERENCES users(id) ON DELETE SET NULL, event_type VARCHAR(80) NOT NULL,
 severity VARCHAR(20) NOT NULL DEFAULT 'info' CHECK(severity IN ('info','low','medium','high','critical')),
 details JSONB NOT NULL DEFAULT '{}'::jsonb, reviewed_by UUID REFERENCES users(id), reviewed_at TIMESTAMPTZ,
 occurred_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Common lookup indexes; tenant ID is the leading key for tenant-owned data.
CREATE INDEX IF NOT EXISTS idx_memberships_user ON institution_memberships(user_id);
CREATE INDEX IF NOT EXISTS idx_courses_tenant_status ON courses(institution_id,status);
CREATE INDEX IF NOT EXISTS idx_enrollments_tenant_user ON course_enrollments(institution_id,user_id);
CREATE INDEX IF NOT EXISTS idx_lessons_course_position ON lessons(course_id,position);
CREATE INDEX IF NOT EXISTS idx_materials_tenant_course ON learning_materials(institution_id,course_id);
CREATE INDEX IF NOT EXISTS idx_assignments_tenant_course ON assignments(institution_id,course_id);
CREATE INDEX IF NOT EXISTS idx_submissions_tenant_user ON assignment_submissions(institution_id,user_id);
CREATE INDEX IF NOT EXISTS idx_exams_tenant_course ON examinations(institution_id,course_id);
CREATE INDEX IF NOT EXISTS idx_attempts_tenant_user ON exam_attempts(institution_id,user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_unread ON notifications(user_id,created_at) WHERE read_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_ai_conversations_user ON ai_conversations(user_id,updated_at);
CREATE INDEX IF NOT EXISTS idx_chunks_tenant_material ON document_chunks(institution_id,material_id);
CREATE INDEX IF NOT EXISTS idx_chunks_embedding ON document_chunks USING hnsw (embedding vector_cosine_ops) WHERE embedding IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_analytics_tenant_time ON analytics_events(institution_id,occurred_at);
CREATE INDEX IF NOT EXISTS idx_iot_telemetry_device_time ON iot_telemetry(device_id,recorded_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_tenant_time ON audit_logs(institution_id,occurred_at DESC);
CREATE INDEX IF NOT EXISTS idx_monitoring_tenant_time ON monitoring_events(institution_id,occurred_at DESC);

-- PostgreSQL Row-Level Security: API must set app.current_institution per transaction.
DO $$
DECLARE t TEXT;
BEGIN
 FOREACH t IN ARRAY ARRAY['courses','course_enrollments','lessons','learning_materials','assignments','assignment_submissions','examinations','exam_questions','exam_attempts','grades','accessibility_preferences','notifications','ai_conversations','document_chunks','analytics_events','learning_recommendations','consent_records','audit_logs','iot_devices','iot_telemetry','monitoring_events']
 LOOP
  EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('DROP POLICY IF EXISTS tenant_isolation ON %I',t);
  EXECUTE format('CREATE POLICY tenant_isolation ON %I USING (institution_id IS NULL OR institution_id = NULLIF(current_setting(''app.current_institution'', true), '''')::uuid) WITH CHECK (institution_id IS NULL OR institution_id = NULLIF(current_setting(''app.current_institution'', true), '''')::uuid)',t);
 END LOOP;
END $$;
COMMIT;
