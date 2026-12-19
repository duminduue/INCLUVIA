require("dotenv").config();
const pool = require("../db");

const roles = [
  ["platform_admin", "Platform Administrator"],
  ["institution_admin", "Institution Administrator"],
  ["teacher", "Teacher"],
  ["support_staff", "Learning Support Staff"],
  ["learner", "Learner"]
];
const permissions = [
  ["platform.manage", "Manage platform configuration"],
  ["institution.manage", "Manage institution and its members"],
  ["users.manage", "Manage institution users"],
  ["courses.manage", "Create and manage courses"],
  ["courses.view", "View enrolled or published courses"],
  ["lessons.manage", "Create and manage course lessons"],
  ["assignments.manage", "Create and grade assignments"],
  ["assignments.submit", "Submit learner assignments"],
  ["exams.manage", "Create and manage examinations"],
  ["exams.take", "Take assigned examinations"],
  ["grades.view", "View permitted grades"],
  ["accessibility.manage", "Manage accessibility preferences and features"],
  ["ai.use", "Use the AI learning assistant"],
  ["analytics.view", "View institution analytics"],
  ["audit.view", "View authorized audit events"]
];

async function seed() {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    for (const [code, name] of roles) {
      await client.query("INSERT INTO roles(code,name) VALUES($1,$2) ON CONFLICT(code) DO NOTHING", [code,name]);
    }
    for (const [code, description] of permissions) {
      await client.query("INSERT INTO permissions(code,description) VALUES($1,$2) ON CONFLICT(code) DO NOTHING", [code,description]);
    }
    const grants = {
      platform_admin: permissions.map((p) => p[0]),
      institution_admin: permissions.filter((p) => !p[0].startsWith("platform.")).map((p) => p[0]),
      teacher: ["courses.view","courses.manage","lessons.manage","assignments.manage","exams.manage","grades.view","accessibility.manage","ai.use","analytics.view"],
      support_staff: ["courses.view","grades.view","accessibility.manage","ai.use"],
      learner: ["courses.view","assignments.submit","exams.take","grades.view","accessibility.manage","ai.use"]
    };
    for (const [roleCode, permissionCodes] of Object.entries(grants)) {
      for (const permissionCode of permissionCodes) {
        await client.query(`INSERT INTO role_permissions(role_id,permission_id)
          SELECT r.id,p.id FROM roles r CROSS JOIN permissions p
          WHERE r.code=$1 AND p.code=$2 ON CONFLICT DO NOTHING`, [roleCode,permissionCode]);
      }
    }
    await client.query("INSERT INTO accessibility_features(code,name,category,description) VALUES ($1,$2,$3,$4),($5,$6,$7,$8),($9,$10,$11,$12),($13,$14,$15,$16),($17,$18,$19,$20) ON CONFLICT(code) DO NOTHING", [
      "screen_reader","Screen reader support","vision","Screen-reader-friendly navigation and content",
      "captions","Captions and transcripts","hearing","Captions and transcripts for audio and video",
      "text_to_speech","Text to speech","reading","Read supported learning text aloud",
      "dyslexia_reading","Dyslexia-friendly reading","reading","Adjustable typography, spacing and reading presentation",
      "keyboard_access","Keyboard-only access","mobility","Keyboard navigation and visible focus"
    ]);
    await client.query("COMMIT");
    console.log("INCLUVIA seed data inserted (safe to run repeatedly).");
  } catch (error) {
    await client.query("ROLLBACK");
    console.error("Seed failed:", error.message);
    process.exitCode = 1;
  } finally {
    client.release();
    await pool.end();
  }
}
seed();
