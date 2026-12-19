const levels = { error: 0, warn: 1, info: 2, debug: 3 };
const threshold = levels[process.env.LOG_LEVEL || "info"] ?? levels.info;
function write(level, message, meta = {}) {
  if (levels[level] > threshold) return;
  const entry = { timestamp: new Date().toISOString(), level, service: "incluvia-api", message, ...meta };
  const output = JSON.stringify(entry);
  if (level === "error") console.error(output); else if (level === "warn") console.warn(output); else console.log(output);
}
module.exports = { info: (m, d) => write("info", m, d), warn: (m, d) => write("warn", m, d), error: (m, d) => write("error", m, d), debug: (m, d) => write("debug", m, d) };