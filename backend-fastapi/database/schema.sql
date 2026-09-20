-- ============================================================================
-- Smart Helmet & Motorcycle Interlock System: MySQL Database Schema
-- ============================================================================

CREATE DATABASE IF NOT EXISTS smart_helmet_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE smart_helmet_db;

-- 1. Users table (Rider profiles & emergency contact)
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20) NOT NULL,
    emergency_contact_name VARCHAR(100),
    emergency_contact_phone VARCHAR(20),
    blood_group VARCHAR(10),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. Devices table (Paired Helmet and Bike ESP32 nodes)
CREATE TABLE IF NOT EXISTS devices (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    device_name VARCHAR(100) DEFAULT 'My Smart Bike',
    helmet_mac VARCHAR(32) NOT NULL UNIQUE,
    bike_mac VARCHAR(32) NOT NULL UNIQUE,
    vehicle_plate VARCHAR(32),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 3. Telemetry table (High-frequency sensor & GPS logs)
CREATE TABLE IF NOT EXISTS telemetry (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    device_id INT NOT NULL,
    helmet_worn BOOLEAN NOT NULL COMMENT 'TRUE if IR sensor senses head proximity',
    alcohol_detected BOOLEAN NOT NULL COMMENT 'TRUE if MQ-3 reading exceeds threshold',
    alcohol_value FLOAT NOT NULL COMMENT 'Raw ADC / calibrated PPM value',
    ignition_locked BOOLEAN NOT NULL COMMENT 'TRUE = Relay open (Engine disabled), FALSE = Enabled',
    latitude DECIMAL(10, 8) NULL COMMENT 'GPS latitude from NEO-6M',
    longitude DECIMAL(11, 8) NULL COMMENT 'GPS longitude from NEO-6M',
    speed FLOAT DEFAULT 0.0 COMMENT 'GPS speed in km/h',
    satellites INT DEFAULT 0 COMMENT 'Number of satellites tracked',
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_device_time (device_id, recorded_at),
    FOREIGN KEY (device_id) REFERENCES devices(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 4. Safety Alerts & Incident Logs
CREATE TABLE IF NOT EXISTS alerts (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    device_id INT NOT NULL,
    alert_type ENUM(
        'DRUNK_ATTEMPT',
        'HELMET_REMOVED_WHILE_RIDING',
        'ACCIDENT_FALL',
        'DEVICE_OFFLINE'
    ) NOT NULL,
    severity ENUM('LOW', 'MEDIUM', 'HIGH', 'CRITICAL') DEFAULT 'HIGH',
    alcohol_value FLOAT NULL,
    speed FLOAT NULL,
    latitude DECIMAL(10, 8) NULL,
    longitude DECIMAL(11, 8) NULL,
    resolved BOOLEAN DEFAULT FALSE,
    details TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_device_alert (device_id, created_at),
    FOREIGN KEY (device_id) REFERENCES devices(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 5. Trips / Rides Summary (Aggregated travel data)
CREATE TABLE IF NOT EXISTS trips (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    device_id INT NOT NULL,
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP NULL,
    start_latitude DECIMAL(10, 8),
    start_longitude DECIMAL(11, 8),
    end_latitude DECIMAL(10, 8),
    end_longitude DECIMAL(11, 8),
    max_speed FLOAT DEFAULT 0.0,
    average_speed FLOAT DEFAULT 0.0,
    distance_km FLOAT DEFAULT 0.0,
    drunk_infractions INT DEFAULT 0,
    helmet_infractions INT DEFAULT 0,
    is_completed BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (device_id) REFERENCES devices(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Insert default seed user and device for initial testing
INSERT INTO users (id, name, email, phone, emergency_contact_name, emergency_contact_phone, blood_group)
VALUES (1, 'John Doe', 'rider@smarthelmet.io', '+1234567890', 'Jane Doe', '+1987654321', 'O+')
ON DUPLICATE KEY UPDATE name=name;

INSERT INTO devices (id, user_id, device_name, helmet_mac, bike_mac, vehicle_plate, is_active)
VALUES (1, 1, 'Yamaha MT-15 Smart System', '24:6F:28:B2:1A:4C', '24:6F:28:B2:1B:5D', 'KA-05-AB-1234', TRUE)
ON DUPLICATE KEY UPDATE device_name=device_name;

