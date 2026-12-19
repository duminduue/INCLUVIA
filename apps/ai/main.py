from fastapi import FastAPI
from datetime import datetime, timezone

app = FastAPI(
    title="INCLUVIA AI Service",
    description="AI services for the Intelligent Inclusive Learning Ecosystem",
    version="1.0.0",
)


@app.get("/")
def root():
    return {
        "message": "INCLUVIA AI Service",
        "status": "Running",
        "version": "1.0.0",
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "service": "INCLUVIA AI",
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }