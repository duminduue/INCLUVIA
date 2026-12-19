require("dotenv").config();
const fs = require("fs");
const path = require("path");
const pool = require("../db");

async function migrate() {
  const client = await pool.connect();
  try {
    await client.query(`CREATE TABLE IF NOT EXISTS schema_migrations (
      version VARCHAR(120) PRIMARY KEY,
      applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )`);
    const dir = path.join(__dirname, "..", "db", "migrations");
    const files = fs.readdirSync(dir).filter((f) => f.endsWith(".sql")).sort();
    for (const file of files) {
      const already = await client.query("SELECT 1 FROM schema_migrations WHERE version = $1", [file]);
      if (already.rowCount) {
        console.log(`Skipping already applied migration: ${file}`);
        continue;
      }
      console.log(`Applying migration: ${file}`);
      const sql = fs.readFileSync(path.join(dir, file), "utf8");
      await client.query(sql);
      await client.query("INSERT INTO schema_migrations(version) VALUES($1)", [file]);
      console.log(`Applied migration: ${file}`);
    }
    console.log("INCLUVIA database migrations completed.");
  } catch (error) {
    console.error("Migration failed:", error.message);
    process.exitCode = 1;
  } finally {
    client.release();
    await pool.end();
  }
}
migrate();
