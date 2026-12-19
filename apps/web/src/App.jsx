import { useEffect, useState } from "react";
import "./App.css";
const API = "http://localhost:5000";
function App() {
  const [apiStatus, setApiStatus] = useState("Checking..."), [databaseStatus, setDatabaseStatus] = useState("—"), [aiStatus, setAiStatus] = useState("Checking...");
  const [mode, setMode] = useState("register"), [fullName, setFullName] = useState(""), [email, setEmail] = useState(""), [password, setPassword] = useState("");
  const [busy, setBusy] = useState(false), [notice, setNotice] = useState(""), [user, setUser] = useState(null);
  useEffect(() => {
    fetch(`${API}/api/system/status`).then((r) => r.json()).then((data) => {
      setApiStatus(data.status === "healthy" || data.status === "degraded" ? "Connected" : "Offline");
      setDatabaseStatus(data.database || "Unknown"); setAiStatus(data.ai || "Unknown");
    }).catch(() => { setApiStatus("Offline"); setDatabaseStatus("Unavailable"); setAiStatus("Unavailable"); });
  }, []);
  useEffect(() => {
    const token = localStorage.getItem("incluvia_token"); if (!token) return;
    fetch(`${API}/api/auth/me`, { headers: { Authorization: `Bearer ${token}` } }).then(async (r) => {
      const data = await r.json(); if (!r.ok) throw new Error(data.error); setUser(data.user); localStorage.setItem("incluvia_user", JSON.stringify(data.user));
    }).catch(() => { localStorage.removeItem("incluvia_token"); localStorage.removeItem("incluvia_user"); });
  }, []);
  async function submitAuth(event) {
    event.preventDefault(); setBusy(true); setNotice("");
    try {
      const endpoint = mode === "register" ? "/api/auth/register" : "/api/auth/login";
      const body = mode === "register" ? { fullName, email, password } : { email, password };
      const response = await fetch(`${API}${endpoint}`, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) });
      const data = await response.json(); if (!response.ok) throw new Error(data.error || "Authentication failed.");
      localStorage.setItem("incluvia_token", data.token); localStorage.setItem("incluvia_user", JSON.stringify(data.user));
      setUser(data.user); setPassword(""); setNotice(data.message || "Success!");
    } catch (error) { setNotice(error.message || "Could not connect to the API."); } finally { setBusy(false); }
  }
  function logout() { localStorage.removeItem("incluvia_token"); localStorage.removeItem("incluvia_user"); setUser(null); setNotice("You have signed out."); }
  return <div className="app">
    <header className="header"><div><h2>INCLUVIA</h2><span>Inclusive Learning Ecosystem</span></div><span className="connection">API: {apiStatus} · DB: {databaseStatus} · AI: {aiStatus}</span></header>
    <main className="hero"><p className="tagline">Learning Without Barriers</p><h1>Intelligence for<br />Every Learner.</h1><p className="description">An inclusive, accessible and intelligent learning platform designed to empower every learner.</p>
      <div className="actions"><button onClick={() => { setMode("register"); document.getElementById("auth")?.scrollIntoView({ behavior: "smooth" }); }}>Get Started</button><button className="secondary" onClick={() => document.getElementById("features")?.scrollIntoView({ behavior: "smooth" })}>Explore Platform</button></div>
    </main>
    <section className="auth-panel" id="auth">{user ? <div className="welcome"><p className="tagline">JWT Verified Account</p><h2>Welcome, {user.full_name}!</h2><p>{user.email} · Role: {user.role}</p><p className="profile-meta">Account ID: {user.id}</p><button onClick={logout}>Sign out</button></div> : <>
      <div className="auth-tabs"><button className={mode === "register" ? "tab active" : "tab"} onClick={() => { setMode("register"); setNotice(""); }}>Create account</button><button className={mode === "login" ? "tab active" : "tab"} onClick={() => { setMode("login"); setNotice(""); }}>Sign in</button></div>
      <h2>{mode === "register" ? "Join INCLUVIA" : "Welcome back"}</h2><p className="auth-subtitle">{mode === "register" ? "Create your learner account to get started." : "Sign in to your account."}</p>
      <form onSubmit={submitAuth}>{mode === "register" && <label>Full name<input autoComplete="name" value={fullName} onChange={(e) => setFullName(e.target.value)} minLength="2" maxLength="100" required /></label>}
        <label>Email address<input type="email" autoComplete="email" value={email} onChange={(e) => setEmail(e.target.value)} required /></label>
        <label>Password<input type="password" autoComplete={mode === "register" ? "new-password" : "current-password"} value={password} onChange={(e) => setPassword(e.target.value)} minLength="8" maxLength="72" required /></label>
        <button type="submit" disabled={busy}>{busy ? "Please wait..." : mode === "register" ? "Create account" : "Sign in"}</button></form>
      {notice && <p className="notice" role="status">{notice}</p>}</>}</section>
    <section className="features" id="features"><div><h3>Inclusive Learning</h3><p>Accessible education for learners of all abilities.</p></div><div><h3>AI-Powered Learning</h3><p>Intelligent learning assistance and personalization.</p></div><div><h3>Multilingual Support</h3><p>Learning experiences in Sinhala, Tamil and English.</p></div></section>
    <footer>INCLUVIA © 2026 | Learning Without Barriers</footer></div>;
}
export default App;