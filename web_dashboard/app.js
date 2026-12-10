/**
 * Smart Helmet & Motorcycle Interlock System - Web Telemetry Dashboard
 * Leaflet.js Interactive Real-time Map & Sensor Visualization
 */

const BACKEND_BASE_URL = "http://127.0.0.1:8000";
const BACKEND_BASE_URL = window.location.origin.startsWith('http') 
  ? window.location.origin 
  : "http://127.0.0.1:8000";
const DEVICE_ID = 1;

// Global State
let map;
let bikeMarker;
let polylineTrail;
let trailCoordinates = [];
let isSimulating = false;
let simulationInterval = null;

// Initialize Leaflet Map
function initMap() {
  // Default coordinates (e.g. Bangalore center, or anywhere)
  const defaultLat = 12.971598;
  const defaultLng = 77.594562;

  map = L.map('leaflet-map', {
    zoomControl: false
  }).setView([defaultLat, defaultLng], 15);

  // Add Zoom control at bottom right
  L.control.zoom({ position: 'bottomright' }).addTo(map);

  // CartoDB Dark Matter Tiles (High contrast, modern dark mode)
  L.tileLayer('https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png', {
    attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors &copy; <a href="https://carto.com/attributions">CARTO</a>',
    subdomains: 'abcd',
    maxZoom: 20
  }).addTo(map);

  // Custom Motorcycle Marker Icon
  const bikeIcon = L.divIcon({
    className: 'custom-bike-marker',
    html: `
      <div style="
        width: 38px;
        height: 38px;
        background: #06b6d4;
        border: 3px solid #ffffff;
        border-radius: 50%;
        display: flex;
        align-items: center;
        justify-content: center;
        color: #0b0f19;
        font-size: 16px;
        box-shadow: 0 0 15px rgba(6, 182, 212, 0.8);
      ">
        <i class="fa-solid fa-motorcycle"></i>
      </div>
    `,
    iconSize: [38, 38],
    iconAnchor: [19, 19]
  });

  bikeMarker = L.marker([defaultLat, defaultLng], { icon: bikeIcon }).addTo(map);
  bikeMarker.bindPopup(`<b>Smart Motorcycle</b><br>Device ID: #${DEVICE_ID}`);

  // Polyline for breadcrumb trail
  polylineTrail = L.polyline([], {
    color: '#06b6d4',
    weight: 4,
    opacity: 0.8,
    smoothFactor: 1
  }).addTo(map);
}

// Fetch Real-time Device Status from FastAPI
async function fetchDeviceStatus() {
  try {
    const res = await fetch(`${BACKEND_BASE_URL}/api/v1/mobile/status/${DEVICE_ID}`);
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const data = await res.json();
    
    updateBackendPill(true);
    renderDeviceStatus(data);
  } catch (err) {
    updateBackendPill(false);
  }
}

// Fetch Recent Trail Coordinates
async function fetchRecentTrail() {
  try {
    const res = await fetch(`${BACKEND_BASE_URL}/api/v1/mobile/telemetry/recent/${DEVICE_ID}?limit=100`);
    if (!res.ok) return;
    const points = await res.json();
    
    if (points.length > 0) {
      trailCoordinates = points.map(p => [p.latitude, p.longitude]);
      polylineTrail.setLatLngs(trailCoordinates);
      
      const latest = points[points.length - 1];
      updateMarkerPosition(latest.latitude, latest.longitude);
    }
  } catch (err) {
    console.error("Error fetching trail:", err);
  }
}

// Fetch Alerts
async function fetchAlerts() {
  try {
    const res = await fetch(`${BACKEND_BASE_URL}/api/v1/mobile/alerts/${DEVICE_ID}?limit=10`);
    if (!res.ok) return;
    const alerts = await res.json();
    renderAlerts(alerts);
  } catch (err) {
    console.error("Error fetching alerts:", err);
  }
}

// Update Marker on Map
function updateMarkerPosition(lat, lng) {
  if (lat && lng && bikeMarker) {
    const newPos = [lat, lng];
    bikeMarker.setLatLng(newPos);
    
    // Auto-center map if not manually dragging
    if (document.getElementById('btn-center-map').classList.contains('active')) {
      map.panTo(newPos);
    }
  }
}

// Render Telemetry Cards
function renderDeviceStatus(data) {
  // 1. Ignition Interlock Card
  const interlockCard = document.getElementById('interlock-card');
  const ignitionText = document.getElementById('ignition-status-text');
  const ignitionReason = document.getElementById('ignition-reason');
  const ignitionIcon = document.getElementById('ignition-icon');

  if (data.ignition_locked) {
    interlockCard.className = 'interlock-card locked';
    ignitionText.innerText = 'LOCKED (CUT OFF)';
    ignitionIcon.className = 'fa-solid fa-lock';
    
    if (!data.helmet_worn && data.alcohol_detected) {
      ignitionReason.innerText = 'Critical: Helmet not worn & Alcohol detected!';
    } else if (!data.helmet_worn) {
      ignitionReason.innerText = 'Safety Interlock: Rider is not wearing helmet.';
    } else if (data.alcohol_detected) {
      ignitionReason.innerText = 'Safety Interlock: Breath alcohol detected above limit!';
    } else {
      ignitionReason.innerText = 'Ignition disabled by system.';
    }
  } else {
    interlockCard.className = 'interlock-card unlocked';
    ignitionText.innerText = 'UNLOCKED (ENGINE READY)';
    ignitionIcon.className = 'fa-solid fa-lock-open';
    ignitionReason.innerText = 'All safety criteria met: Helmet on & 100% sober.';
  }

  // 2. Helmet Presence Sensor
  const badgeHelmet = document.getElementById('badge-helmet');
  const valHelmet = document.getElementById('helmet-val');
  if (data.helmet_worn) {
    badgeHelmet.className = 'badge badge-success';
    badgeHelmet.innerText = 'WORN';
    valHelmet.innerText = 'Detected';
    valHelmet.style.color = '#10b981';
  } else {
    badgeHelmet.className = 'badge badge-danger';
    badgeHelmet.innerText = 'NOT WORN';
    valHelmet.innerText = 'Removed';
    valHelmet.style.color = '#ef4444';
  }

  // 3. Alcohol Sensor
  const badgeAlcohol = document.getElementById('badge-alcohol');
  const valAlcohol = document.getElementById('alcohol-val');
  const barAlcohol = document.getElementById('alcohol-bar');
  
  valAlcohol.innerHTML = `${data.alcohol_value.toFixed(0)} <small>ADC</small>`;
  const percent = Math.min(100, Math.round((data.alcohol_value / 1024) * 100));
  barAlcohol.style.width = `${percent}%`;

  if (data.alcohol_detected || data.alcohol_value > 500) {
    badgeAlcohol.className = 'badge badge-danger';
    badgeAlcohol.innerText = 'DRUNK!';
    barAlcohol.className = 'progress-bar-fill danger';
  } else {
    badgeAlcohol.className = 'badge badge-success';
    badgeAlcohol.innerText = 'SOBER / SAFE';
    barAlcohol.className = 'progress-bar-fill';
  }

  // 4. Speed & GPS
  document.getElementById('speed-val').innerHTML = `${(data.speed || 0.0).toFixed(1)} <small>km/h</small>`;
  if (data.latitude && data.longitude) {
    document.getElementById('gps-coords').innerText = `Lat: ${data.latitude.toFixed(4)}, Lng: ${data.longitude.toFixed(4)}`;
    updateMarkerPosition(data.latitude, data.longitude);
  }
}

// Render Alerts in List
function renderAlerts(alerts) {
  const container = document.getElementById('alerts-list');
  const countBadge = document.getElementById('alerts-count-badge');
  countBadge.innerText = `${alerts.length} Alerts`;

  if (!alerts || alerts.length === 0) {
    container.innerHTML = '<div class="alert-empty">No safety infractions detected. Safe ride!</div>';
    return;
  }

  container.innerHTML = alerts.map(a => {
    const time = new Date(a.created_at).toLocaleTimeString();
    return `
      <div class="alert-item">
        <div class="alert-item-header">
          <span><i class="fa-solid fa-triangle-exclamation"></i> ${a.alert_type}</span>
          <span style="font-size: 0.7rem; color: #94a3b8;">${time}</span>
        </div>
        <div class="alert-item-details">${a.details || 'Safety threshold breached'}</div>
      </div>
    `;
  }).join('');
}

// Update Backend status indicator
function updateBackendPill(isOnline) {
  const dot = document.getElementById('backend-dot');
  const text = document.getElementById('backend-status-text');
  if (isOnline) {
    dot.className = 'indicator-dot online';
    text.innerText = 'Backend: Online';
  } else {
    dot.className = 'indicator-dot offline';
    text.innerText = 'Backend: Offline (Waiting...)';
  }
}

// Built-in Live Ride Simulator (Pushes simulated ESP32 frames to FastAPI backend)
function toggleSimulation() {
  const btn = document.getElementById('btn-simulate');
  if (isSimulating) {
    clearInterval(simulationInterval);
    isSimulating = false;
    btn.innerHTML = '<i class="fa-solid fa-play"></i> Simulate Ride';
    btn.classList.remove('btn-danger');
  } else {
    isSimulating = true;
    btn.innerHTML = '<i class="fa-solid fa-stop"></i> Stop Simulation';
    btn.classList.add('btn-danger');
    
    let simLat = 12.971598;
    let simLng = 77.594562;
    let step = 0;

    simulationInterval = setInterval(async () => {
      step++;
      // Simulate bike moving along a path
      simLat += 0.0003 * Math.cos(step * 0.1);
      simLng += 0.0003 * Math.sin(step * 0.1);
      const speed = 25.0 + 15.0 * Math.sin(step * 0.2);

      // Normal safe ride by default, inject test conditions occasionally
      let helmetWorn = true;
      let alcoholDetected = false;
      let alcoholVal = 120 + Math.random() * 40;

      // In step 10 to 14, simulate alcohol spike
      if (step >= 10 && step <= 14) {
        alcoholDetected = true;
        alcoholVal = 850.0; // Drunk test
      }

      // In step 20 to 23, simulate removing helmet
      if (step >= 20 && step <= 23) {
        helmetWorn = false;
      }

      const payload = {
        helmet_mac: "24:6F:28:B2:1A:4C",
        bike_mac: "24:6F:28:B2:1B:5D",
        helmet_worn: helmetWorn,
        alcohol_detected: alcoholDetected,
        alcohol_value: alcoholVal,
        ignition_locked: (!helmetWorn || alcoholDetected),
        latitude: simLat,
        longitude: simLng,
        speed: speed,
        satellites: 9
      };

      try {
        await fetch(`${BACKEND_BASE_URL}/api/v1/iot/telemetry`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(payload)
        });
      } catch (err) {
        console.warn("Simulator backend sync failed:", err);
      }
    }, 1500);
  }
}

// Event Listeners
document.addEventListener('DOMContentLoaded', () => {
  initMap();

  document.getElementById('btn-simulate').addEventListener('click', toggleSimulation);
  
  document.getElementById('btn-center-map').addEventListener('click', () => {
    if (bikeMarker) map.panTo(bikeMarker.getLatLng());
  });

  document.getElementById('btn-clear-trail').addEventListener('click', () => {
    trailCoordinates = [];
    polylineTrail.setLatLngs([]);
  });

  // Polling loop every 1.5 seconds
  fetchDeviceStatus();
  fetchRecentTrail();
  fetchAlerts();

  setInterval(() => {
    fetchDeviceStatus();
    fetchRecentTrail();
    fetchAlerts();
  }, 1500);
});

