# Node.js 14 Ingestion & MySQL Service

This module provides a Node.js 14.x LTS microservice implementation for ingesting telemetry from the ESP32 and interacting with the MySQL database.

---

## 1. Prerequisites
- Node.js version 14.x (or 16.x / 18.x)
- MySQL Server 5.7 or 8.0

---

## 2. Setup & Execution

1. Install dependencies:
   ```bash
   npm install
   ```

2. Configure `.env`:
   ```ini
   PORT=5000
   DB_HOST=localhost
   DB_USER=root
   DB_PASSWORD=your_password
   DB_NAME=smart_helmet_db
   ```

3. Start service:
   ```bash
   npm start
   ```

---

## 3. Comparison: FastAPI vs. Node.js 14
- **FastAPI (Python)**: Modern, high performance, automatic interactive OpenAPI/Swagger docs, async support, and fully configured in `backend-fastapi/` with passing unit tests.
- **Node.js (v14)**: Lightweight Express alternative providing the same schema ingestion and REST endpoints for environments where Node.js 14 is specifically required.

