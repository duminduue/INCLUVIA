require("dotenv").config();
const express = require("express");
const cors = require("cors");
const pool = require("./db");
const authRoutes = require("./routes/auth");
const logger = require("./utils/logger");
const app = express();
const PORT = Number(process.env.PORT || 5000);
const AI_SERVICE_URL = process.env.AI_SERVICE_URL || "http://127.0.0.1:8000";
app.use(cors({ origin: process.env.WEB_ORIGIN || "http://localhost:5173" }));
app.use(express.json({ limit: "20kb" }));
app.use((req, res, next) => {
  req.requestStartedAt = Date.now();
  res.on("finish", () => logger.info("http_request", { method: req.method, path: req.path, status: res.statusCode, duration_ms: Date.now() - req.requestStartedAt }));
  next();
});
app.get("/", (req, res) => res.json({ message: "INCLUVIA Backend API", status: "Running" }));
app.get("/health", async (req, res) => {
  try { await pool.query("SELECT 1"); res.status(200).json({ status: "healthy", service: "INCLUVIA API", database: "connected", timestamp: new Date().toISOString() }); }
  catch (error) { logger.error("database_health_check_failed", { error: error.message }); res.status(503).json({ status: "unhealthy", service: "INCLUVIA API", database: "disconnected" }); }
});
app.get("/api/system/status", async (req, res) => {
  let database = "connected", ai = "unknown";
  try { await pool.query("SELECT 1"); } catch { database = "disconnected"; }
  try { const response = await fetch(`${AI_SERVICE_URL}/health`, { signal: AbortSignal.timeout(3000) }); ai = response.ok ? "connected" : "unhealthy"; } catch { ai = "disconnected"; }
  const healthy = database === "connected" && ai === "connected";
  res.status(healthy ? 200 : 503).json({ status: healthy ? "healthy" : "degraded", service: "INCLUVIA Platform", database, ai, timestamp: new Date().toISOString() });
});
app.use("/api/auth", authRoutes);
app.use((req, res) => res.status(404).json({ error: "Route not found.", path: req.path }));
app.use((error, req, res, next) => {
  logger.error("unhandled_request_error", { error: error.message, path: req.path });
  if (res.headersSent) return next(error);
  res.status(error.status || 500).json({ error: error.status === 413 ? "Request body too large." : "Internal server error." });
});
const server = app.listen(PORT, () => logger.info("server_started", { port: PORT, ai_service_url: AI_SERVICE_URL }));
async function shutdown(signal) {
  logger.info("shutdown_requested", { signal });
  server.close(async () => { await pool.end(); process.exit(0); });
  setTimeout(() => process.exit(1), 10000).unref();
}
process.on("SIGINT", () => shutdown("SIGINT"));
process.on("SIGTERM", () => shutdown("SIGTERM"));
process.on("unhandledRejection", (reason) => logger.error("unhandled_rejection", { error: String(reason) }));