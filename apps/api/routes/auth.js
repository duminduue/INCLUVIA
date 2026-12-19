const express = require("express");
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const pool = require("../db");
const logger = require("../utils/logger");
const router = express.Router();
const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
function createToken(user) {
  if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32) throw new Error("JWT_SECRET must be at least 32 characters");
  return jwt.sign({ sub: user.id, role: user.role }, process.env.JWT_SECRET, { expiresIn: process.env.JWT_EXPIRES_IN || "2h", issuer: "incluvia-api" });
}
const normalizeEmail = (value) => value.trim().toLowerCase();
router.post("/register", async (req, res) => {
  const { fullName, email, password } = req.body || {};
  if (typeof fullName !== "string" || fullName.trim().length < 2 || fullName.trim().length > 100) return res.status(400).json({ error: "Full name must be 2–100 characters." });
  if (typeof email !== "string" || !emailPattern.test(email.trim()) || email.trim().length > 254) return res.status(400).json({ error: "Enter a valid email address." });
  if (typeof password !== "string" || password.length < 8 || password.length > 72) return res.status(400).json({ error: "Password must be 8–72 characters." });
  try {
    const hash = await bcrypt.hash(password, 12);
    const result = await pool.query("INSERT INTO users (full_name, email, password_hash) VALUES ($1, $2, $3) RETURNING id, full_name, email, role, created_at", [fullName.trim(), normalizeEmail(email), hash]);
    const user = result.rows[0];
    return res.status(201).json({ message: "Account created.", user, token: createToken(user) });
  } catch (error) {
    if (error.code === "23505") return res.status(409).json({ error: "An account with this email already exists." });
    logger.error("registration_failed", { error: error.message });
    return res.status(500).json({ error: "Unable to create account right now." });
  }
});
router.post("/login", async (req, res) => {
  const { email, password } = req.body || {};
  if (typeof email !== "string" || typeof password !== "string" || !emailPattern.test(email.trim()) || password.length > 72) return res.status(400).json({ error: "Enter a valid email and password." });
  try {
    const result = await pool.query("SELECT id, full_name, email, password_hash, role, created_at FROM users WHERE email = $1", [normalizeEmail(email)]);
    const user = result.rows[0];
    if (!user || !(await bcrypt.compare(password, user.password_hash))) return res.status(401).json({ error: "Invalid email or password." });
    const safeUser = { id: user.id, full_name: user.full_name, email: user.email, role: user.role, created_at: user.created_at };
    return res.json({ message: "Login successful.", user: safeUser, token: createToken(safeUser) });
  } catch (error) { logger.error("login_failed", { error: error.message }); return res.status(500).json({ error: "Unable to sign in right now." }); }
});
router.get("/me", async (req, res) => {
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : "";
  if (!token) return res.status(401).json({ error: "Bearer token required." });
  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET, { issuer: "incluvia-api" });
    const result = await pool.query("SELECT id, full_name, email, role, created_at FROM users WHERE id = $1", [payload.sub]);
    if (!result.rows[0]) return res.status(401).json({ error: "Account no longer exists." });
    return res.json({ user: result.rows[0] });
  } catch { return res.status(401).json({ error: "Invalid or expired token." }); }
});
module.exports = router;