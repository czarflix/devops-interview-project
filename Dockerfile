# STAGE 1: Builder (The "Kitchen")
# We use 3.11 because it offers significant speed improvements over 3.10
FROM python:3.11-slim AS builder

# Prevent Python from writing .pyc files to disk
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

WORKDIR /app

# Install system build tools (GCC) needed for some Python packages
# This makes your image robust for future complex dependencies
RUN apt-get update && \
    apt-get install -y --no-install-recommends gcc libpq-dev && \
    rm -rf /var/lib/apt/lists/*

# --- PATH FIX: requirements.txt is now inside the 'app' folder ---
COPY app/requirements.txt . 

# Install python dependencies into a virtual environment
RUN pip install --no-cache-dir -r requirements.txt

# STAGE 2: Runtime (The "Serving Tray")
FROM python:3.11-slim

WORKDIR /app

# Security: Create a non-root user 'appuser'
RUN groupadd -r appuser && useradd -r -g appuser appuser

# Copy ONLY the installed libraries from the Builder stage
# We do NOT copy GCC or build tools, reducing attack surface.
COPY --from=builder /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=builder /usr/local/bin /usr/local/bin

# Copy our application code
COPY ./app /app/app

# Change ownership to the non-root user
RUN chown -R appuser:appuser /app

# Switch to non-root user
USER appuser

# Document that the container listens on port 8000
EXPOSE 8000

# Start the application using Uvicorn
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]