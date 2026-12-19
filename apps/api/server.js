const express = require("express");
const cors = require("cors");
require("dotenv").config();
const pool = require("./db");
const authRoutes = require("./routes/auth");
const app = express();
const PORT = process.env.PORT || 5000;
app.use(cors({ origin: process.env.WEB_ORIGIN || "http://localhost:5173" }));
app.use(express.json({ limit: "20kb" }));
app.get("/", (req, res) => res.json({ message: "INCLUVIA Backend API", status: "Running" }));
app.get("/health", async (req, res) => {
  try {
    await pool.query("SELECT 1");
    res.status(200).json({ status: "healthy", service: "INCLUVIA API", database: "connected", timestamp: new Date().toISOString() });
  } catch {
    res.status(503).json({ status: "unhealthy", service: "INCLUVIA API", database: "disconnected" });
  }
});
app.use("/api/auth", authRoutes);
app.use((req, res) => res.status(404).json({ error: "Route not found." }));
app.listen(PORT, () => console.log(`INCLUVIA API running at http://localhost:${PORT}`));