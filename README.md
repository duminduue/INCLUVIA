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

## Local Development — Stage 03
1. Copy apps/api/.env.example to apps/api/.env and configure local database password plus a private random JWT secret (32+ chars). Never commit .env.
2. Pull latest develop branch.
3. Start services: docker compose up -d --build
4. Initialize schema once: docker compose exec api npm run db:init
5. Web: http://localhost:5173 | API health: http://localhost:5000/health | AI health: http://localhost:8000/health
6. Combined dependency status: http://localhost:5000/api/system/status

## Implemented foundation
- Docker Compose frontend, backend and AI services.
- PostgreSQL connection and initial users schema.
- Registration/login with bcrypt and JWT.
- Protected profile endpoint GET /api/auth/me.
- API/database/AI status endpoint GET /api/system/status.
- JSON request logging, centralized error handling, startup logs and graceful shutdown.

LMS, accessibility, AI learning, mobile, IoT and robotics features remain roadmap goals to be implemented progressively.

**INCLUVIA — Learning Without Barriers. Intelligence for Every Learner.**