# INCLUVIA
## Intelligent Inclusive Learning Ecosystem
**Tagline:** Learning Without Barriers. Intelligence for Every Learner.

INCLUVIA is a multilingual, AI-powered and accessibility-focused learning ecosystem designed to make education more inclusive and accessible for everyone.

## Inclusive learning focus
The platform aims to support learners with and without disabilities through customizable accessibility rather than assumptions about diagnoses:
- Blind and visually impaired: screen-reader-friendly UI, text-to-speech, accessible materials.
- Deaf and hard-of-hearing: captions, transcripts and visual learning.
- Physical disabilities: keyboard access and alternative input support.
- Dyslexia and reading difficulties: readable layouts, adjustable text and text-to-speech.
- Learning disabilities: clear, structured content and flexible learning support.
- Speech impairments: alternative communication and interaction options.
- Multiple disabilities: combined, customizable accessibility features.
These are design goals to be implemented and validated throughout development.

## Intended users
Students, teachers/lecturers, learning support staff, schools, colleges, universities, training institutions, institution admins and authorized guardians/support persons.

## Platform roadmap
LMS courses/materials/assignments/assessments; accessibility engine; AI learning assistant; speech and language technology; educational data science; computer vision; IoT smart classroom; assistive learning robotics.

## Technology
React + Vite | React Native + Expo | Node.js + Express | Python + FastAPI | PostgreSQL + pgvector | Docker
Languages planned: Sinhala, Tamil and English.

## Local Development — Stages 03–04
1. Copy `apps/api/.env.example` to `apps/api/.env` and configure your local database password plus a private random JWT secret (32+ chars). Never commit `.env`.
2. Pull latest `develop` branch.
3. Start services: `docker compose up -d --build`
4. Apply versioned schema migrations: `docker compose exec api npm run db:migrate`
5. Insert safe, repeatable role/permission/accessibility seed data: `docker compose exec api npm run db:seed`
6. Web: http://localhost:5173 | API health: http://localhost:5000/health | AI health: http://localhost:8000/health
7. Combined dependency status: http://localhost:5000/api/system/status

## Stage 04 database foundation
- PostgreSQL extensions: `pgcrypto` and `vector` (pgvector).
- Institution, user profile, role, permission and membership models.
- Authentication sessions and password-reset token storage.
- Accessibility preferences and feature catalog.
- Courses, enrollments, lessons, learning materials, assignments, submissions.
- Exams, questions, attempts, answers and grades.
- Notifications, AI conversations/messages and embedding-ready document chunks.
- Analytics, recommendations, consent records, audit logs, IoT devices/telemetry and monitoring events.
- Tenant-aware foreign keys, unique constraints and query indexes.
- Row-level security policies on institution-owned tables; API database transactions must set `app.current_institution` to the authorized tenant UUID before accessing tenant data.
- Migration history stored in `schema_migrations`; migration files run in lexical order and are recorded after success.
- Seed script is idempotent and safe to re-run.

## Important PostgreSQL setup note
The PostgreSQL server must have the pgvector extension installed before applying the migration. `CREATE EXTENSION vector` enables it in the database but cannot install the extension package on the server. If the migration reports that `vector` is unavailable, install a pgvector build compatible with your PostgreSQL installation and retry.

## Implemented foundation
- Docker Compose frontend, backend and AI services.
- PostgreSQL connection and versioned Stage 04 database schema.
- Registration/login with bcrypt and JWT; protected profile endpoint.
- API/database/AI status endpoint.
- JSON request logging, centralized error handling, startup logs and graceful shutdown.

LMS workflows, accessibility, AI learning, mobile, IoT and robotics application features remain to be implemented progressively.

**INCLUVIA — Learning Without Barriers. Intelligence for Every Learner.**
