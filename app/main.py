from fastapi import FastAPI

app = FastAPI()

@app.get("/")
def read_root():
    return {"message": "Zero-Touch Pipeline", "deployed_via": "GitHub Actions"}

@app.get("/health")
def health_check():
    # A simple check. In real life, you'd check DB connectivity here.
    return {"status": "healthy", "service": "active"}