/**
 * Smart Helmet & Motorcycle Interlock - Node.js 14 Ingestion & MySQL Service
 * Compatible with Node.js 14.x LTS
 */

const express = require('express');
const mysql = require('mysql2/promise');
const cors = require('cors');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

// MySQL Connection Pool
let dbPool;

async function initDatabase() {
  try {
    dbPool = mysql.createPool({
      host: process.env.DB_HOST || 'localhost',
      user: process.env.DB_USER || 'root',
      password: process.env.DB_PASSWORD || 'password',
      database: process.env.DB_NAME || 'smart_helmet_db',
      waitForConnections: true,
      connectionLimit: 10,
      queueLimit: 0
    });
    console.log('[Node.js 14 Service] Connected to MySQL database pool.');
  } catch (err) {
    console.error('[Node.js 14 Service] MySQL Connection Error:', err.message);
  }
}

// 1. Health check
app.get('/health', (req, res) => {
  res.json({ status: 'healthy', runtime: `Node.js ${process.version}` });
});

// 2. Ingest telemetry from ESP32 into MySQL
app.post('/api/telemetry', async (req, res) => {
  const {
    helmet_mac,
    bike_mac,
    helmet_worn,
    alcohol_detected,
    alcohol_value,
    latitude,
    longitude,
    speed,
    satellites
  } = req.body;

  // Interlock Decision
  const ignitionLocked = (!helmet_worn || alcohol_detected || alcohol_value > 500);
  const ignitionCommand = ignitionLocked ? 'LOCK_IGNITION' : 'ALLOW_IGNITION';

  try {
    if (dbPool) {
      // Find or get default device
      const [devices] = await dbPool.query(
        'SELECT id FROM devices WHERE bike_mac = ? OR helmet_mac = ? LIMIT 1',
        [bike_mac, helmet_mac]
      );
      
      const deviceId = devices.length > 0 ? devices[0].id : 1;

      // Insert Telemetry record
      const insertSql = `
        INSERT INTO telemetry 
        (device_id, helmet_worn, alcohol_detected, alcohol_value, ignition_locked, latitude, longitude, speed, satellites)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      `;
      const [result] = await dbPool.execute(insertSql, [
        deviceId,
        helmet_worn ? 1 : 0,
        alcohol_detected ? 1 : 0,
        alcohol_value,
        ignitionLocked ? 1 : 0,
        latitude || null,
        longitude || null,
        speed || 0.0,
        satellites || 0
      ]);

      // If drunk, record critical alert
      if (alcohol_detected || alcohol_value > 500) {
        await dbPool.execute(
          'INSERT INTO alerts (device_id, alert_type, severity, alcohol_value, details) VALUES (?, ?, ?, ?, ?)',
          [deviceId, 'DRUNK_ATTEMPT', 'CRITICAL', alcohol_value, 'Drunk driving prevented by interlock']
        );
      }

      return res.status(201).json({
        success: true,
        telemetry_id: result.insertId,
        ignition_command: ignitionCommand
      });
    } else {
      // Offline fallback response
      return res.status(201).json({
        success: true,
        ignition_command: ignitionCommand,
        note: 'Database offline, interlock calculated in-memory'
      });
    }
  } catch (err) {
    console.error('Error inserting telemetry in Node.js:', err);
    res.status(500).json({ error: err.message });
  }
});

// 3. REST API for Flutter App / Leaflet Map
app.get('/api/mobile/status/:deviceId', async (req, res) => {
  try {
    if (!dbPool) return res.status(503).json({ error: 'Database unavailable' });

    const deviceId = req.params.deviceId;
    const [rows] = await dbPool.query(
      'SELECT * FROM telemetry WHERE device_id = ? ORDER BY recorded_at DESC LIMIT 1',
      [deviceId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ error: 'No telemetry available' });
    }

    res.json(rows[0]);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

initDatabase().then(() => {
  app.listen(PORT, () => {
    console.log(`[Node.js 14 Service] Running on port ${PORT}`);
  });
});

