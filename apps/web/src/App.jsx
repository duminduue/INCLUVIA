import { useEffect, useState } from "react";
import "./App.css";

function App() {
  const [apiStatus, setApiStatus] = useState("Checking...");
  const [databaseStatus, setDatabaseStatus] = useState("—");

  useEffect(() => {
    fetch("http://localhost:5000/health")
      .then((response) => {
        if (!response.ok) throw new Error("API request failed");
        return response.json();
      })
      .then((data) => {
        setApiStatus(data.status === "healthy" ? "Connected" : "Unhealthy");
        setDatabaseStatus(data.database || "Unknown");
      })
      .catch(() => {
        setApiStatus("Offline");
        setDatabaseStatus("Unavailable");
      });
  }, []);

  return (
    <div className="app">
      <header className="header">
        <h2>INCLUVIA</h2>
        <span>Inclusive Learning Ecosystem</span>
      </header>

      <main className="hero">
        <p className="tagline">Learning Without Barriers</p>
        <h1>
          Intelligence for
          <br />
          Every Learner.
        </h1>
        <p className="description">
          An inclusive, accessible and intelligent learning
          platform designed to empower every learner.
        </p>
        <div className="actions">
          <button>Get Started</button>
          <button className="secondary">Explore Platform</button>
        </div>
      </main>

      <section className="features">
        <div>
          <h3>Inclusive Learning</h3>
          <p>Accessible education for learners of all abilities.</p>
        </div>
        <div>
          <h3>AI-Powered Learning</h3>
          <p>Intelligent learning assistance and personalization.</p>
        </div>
        <div>
          <h3>Multilingual Support</h3>
          <p>Learning experiences in Sinhala, Tamil and English.</p>
        </div>
      </section>

      <section className="api-status" aria-live="polite">
        <h3>System Connection</h3>
        <p>Backend API: <strong>{apiStatus}</strong></p>
        <p>PostgreSQL: <strong>{databaseStatus}</strong></p>
      </section>

      <footer>INCLUVIA © 2026 | Learning Without Barriers</footer>
    </div>
  );
}

export default App;
