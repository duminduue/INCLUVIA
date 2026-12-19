require("dotenv").config();
const pool = require("../db");

const requiredTables = [
  "institutions", "roles", "permissions", "role_permissions", "users",
  "institution_memberships", "auth_sessions", "password_reset_tokens",
  "email_verification_tokens", "accessibility_profiles", "accessibility_features",
  "courses", "course_enrollments", "lessons", "learning_materials", "assignments",
  "assignment_submissions", "examinations", "exam_questions", "exam_attempts",
  "exam_answers", "grades", "notifications", "ai_conversations", "ai_messages",
  "document_chunks", "analytics_events", "learning_recommendations", "consent_records",
  "audit_logs", "iot_devices", "iot_readings", "monitoring_events"
];

const tenantTables = [
  "institution_memberships", "courses", "course_enrollments", "lessons",
  "learning_materials", "assignments", "assignment_submissions", "examinations",
  "exam_questions", "exam_attempts", "exam_answers", "grades", "notifications",
  "ai_conversations", "document_chunks", "analytics_events",
  "learning_recommendations", "consent_records", "audit_logs", "iot_devices",
  "iot_readings", "monitoring_events", "accessibility_profiles"
];

async function verify() {
  const client = await pool.connect();
  const failures = [];
  const check = (ok, message) => {
    console.log(`${ok ? "PASS" : "FAIL"} - ${message}`);
    if (!ok) failures.push(message);
  };

  try {
    const tables = await client.query(
      "SELECT table_name FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE'"
    );
    const existing = new Set(tables.rows.map((r) => r.table_name));
    const missing = requiredTables.filter((t) => !existing.has(t));
    check(missing.length === 0, missing.length ? `Missing tables: ${missing.join(", ")}` : `All ${requiredTables.length} expected tables exist`);

    const fk = await client.query(`
      SELECT COUNT(*)::int AS count
      FROM information_schema.table_constraints
      WHERE constraint_schema='public' AND constraint_type='FOREIGN KEY'
    `);
    check(fk.rows[0].count >= 25, `Foreign key constraints found: ${fk.rows[0].count} (expected at least 25)`);

    const idx = await client.query(`
      SELECT COUNT(*)::int AS count FROM pg_indexes
      WHERE schemaname='public' AND indexname NOT LIKE 'pg_%'
    `);
    check(idx.rows[0].count >= 35, `Indexes found: ${idx.rows[0].count} (expected at least 35)`);

    const roleCount = await client.query("SELECT COUNT(*)::int AS count FROM roles");
    const permissionCount = await client.query("SELECT COUNT(*)::int AS count FROM permissions");
    const mappingCount = await client.query("SELECT COUNT(*)::int AS count FROM role_permissions");
    const featureCount = await client.query("SELECT COUNT(*)::int AS count FROM accessibility_features");
    check(roleCount.rows[0].count >= 5, `Seeded roles: ${roleCount.rows[0].count}`);
    check(permissionCount.rows[0].count >= 10, `Seeded permissions: ${permissionCount.rows[0].count}`);
    check(mappingCount.rows[0].count > 0, `Role-permission mappings: ${mappingCount.rows[0].count}`);
    check(featureCount.rows[0].count >= 5, `Accessibility feature seeds: ${featureCount.rows[0].count}`);

    const rls = await client.query(`
      SELECT c.relname, c.relrowsecurity, c.relforcerowsecurity,
             EXISTS(SELECT 1 FROM pg_policies p
                    WHERE p.schemaname='public' AND p.tablename=c.relname
                      AND p.policyname='tenant_isolation') AS has_policy
      FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
      WHERE n.nspname='public' AND c.relname = ANY($1::text[])
    `, [tenantTables]);
    const rlsIssues = rls.rows.filter((t) => !t.relrowsecurity || !t.relforcerowsecurity || !t.has_policy);
    check(rlsIssues.length === 0,
      rlsIssues.length ? `RLS missing/incorrect on: ${rlsIssues.map((t) => t.relname).join(", ")}` :
      `RLS enabled, forced, and tenant policy present on all ${tenantTables.length} listed tables`);

    const mig = await client.query("SELECT version FROM schema_migrations ORDER BY version");
    check(mig.rows.some((r) => r.version === "004_core_database.sql") &&
          mig.rows.some((r) => r.version === "005_accessibility_features.sql"),
      `Migration history contains 004 and 005 (${mig.rows.map((r) => r.version).join(", ")})`);

    const current = await client.query(`
      SELECT current_user,
             (SELECT rolsuper OR rolbypassrls FROM pg_roles WHERE rolname=current_user) AS bypasses_rls
    `);
    console.log(`INFO - DB role: ${current.rows[0].current_user}; superuser/BYPASSRLS: ${current.rows[0].bypasses_rls}`);
    if (current.rows[0].bypasses_rls) {
      console.log("WARN - This database account can bypass RLS. Use a non-superuser app role for meaningful runtime tenant-isolation testing.");
    } else {
      await client.query("BEGIN");
      await client.query("SELECT set_config('app.institution_id', '00000000-0000-0000-0000-000000000000', true)");
      const visible = await client.query("SELECT COUNT(*)::int AS count FROM courses");
      check(visible.rows[0].count === 0, `RLS blocks course visibility without matching institution context (visible rows: ${visible.rows[0].count})`);
      await client.query("ROLLBACK");
    }

    console.log(`\\nDatabase verification: ${failures.length ? "FAILED" : "PASSED"} (${failures.length} failed check(s))`);
    if (failures.length) process.exitCode = 1;
  } catch (error) {
    console.error("Database verification error:", error.message);
    process.exitCode = 1;
  } finally {
    client.release();
    await pool.end();
  }
}

verify();
