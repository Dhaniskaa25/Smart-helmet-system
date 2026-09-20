# Smart Helmet & Motorcycle Ignition Interlock: Circuit & Wiring Guide

---

## 1. System Overview

The system consists of two distinct hardware units:
1. **Helmet Node**: Worn on the rider's head. Battery powered.
2. **Bike Node**: Mounted under the motorcycle seat/chassis. Powered by the bike battery.
3. **Wireless Link**: Direct 2.4GHz ESP-NOW peer-to-peer radio link (<5ms latency).

---

## 2. Helmet Node Schematic & Wiring

```
                         +-----------------------------+
                         |      ESP32 (HELMET NODE)    |
                         |                             |
[3.7V LiPo Battery]      |                             |
      |                  |                             |
[TP4056 + 5V Boost] ---> | VIN (5V)                    |
                         | GND ------------------------+----> Ground Bus
                         |                             |
[IR Sensor OUT] -------> | GPIO 18 (Input Pullup)      |
[MQ-3 Sensor A0] ------> | GPIO 34 (ADC1 Analog In)    |
[MQ-3 Sensor D0] ------> | GPIO 19 (Digital In)        |
                         |                             |
[Green LED Anode] <----- | GPIO 21 (via 220 ohm res)   |
[Red LED Anode] <------- | GPIO 22 (via 220 ohm res)   |
[Piezo Buzzer (+)] <---- | GPIO 25 (Digital Out)       |
                         +-----------------------------+
```

### Sensor Notes:
- **MQ-3 Gas Sensor**: The internal heater requires 5V to heat the SnO2 layer properly. Power it from the 5V boost converter rail. The analog output `A0` is connected to ADC1 pin `GPIO 34`.
- **IR Obstacle Proximity Sensor**: Mounted facing inward towards the rider's temple/forehead. When the helmet is worn, the infrared reflection switches the `OUT` pin to `LOW`.
- **Battery & Charging**: 3.7V 1200mAh LiPo battery paired with a TP4056 USB-C charging board and a compact 3.7V-to-5V step-up boost converter.

---

## 3. Bike Node Schematic & Wiring

```
                         +-------------------------------+
                         |       ESP32 (BIKE NODE)       |
                         |                               |
[Motorcycle 12V Battery] |                               |
          |              |                               |
[LM2596 Buck Converter]  |                               |
  (12V -> 5.0V DC) ----> | VIN (5V)                      |
                         | GND --------------------------+----> Ground Bus
                         |                               |
[NEO-6M GPS TX] -------> | GPIO 16 (UART2 RX2)           |
[NEO-6M GPS RX] <------- | GPIO 17 (UART2 TX2)           |
                         |                               |
[5V Relay Module IN] <-- | GPIO 23 (Digital Out)         |
                         +-------------------------------+
                                      |
                                  [5V Relay]
                                      |
                  COM <---------------+-------------> NO
                   |                                  |
            [Ignition Cut / Starter Switch Wire on Motorcycle]
```

### Motorcycle Ignition Interlock Integration:
- The relay is placed in series with the motorcycle's **Electric Starter Relay** wire or the **Ignition Kill Switch** circuit:
  - **Relay ENERGIZED (Closed/Active)**: The starter/kill circuit is connected. The rider can press the starter button and run the engine.
  - **Relay DE-ENERGIZED (Open/Cut-off)**: The circuit is broken. The engine cannot start, or immediately shuts off if attempted while intoxicated.
- **Power isolation**: Motorcycles generate voltage spikes when running. Always use a dedicated buck converter with electrolytic capacitors (e.g. LM2596 DC-DC) rather than cheap linear regulators.

---

## 4. Truth Table for Local Interlock Logic

| Condition | Helmet Worn (IR) | Alcohol Status (MQ-3) | Relay Output | Motorcycle Status |
| :--- | :---: | :---: | :---: | :--- |
| **Normal Safe Ride** | YES | SOBER (ADC < 500) | ACTIVE (Closed) | Engine ON / Starts |
| **No Helmet** | NO | SOBER | INACTIVE (Open) | Engine CANNOT start |
| **Drunk Attempt** | YES | DRUNK (ADC >= 500) | INACTIVE (Open) | Engine CANNOT start + Buzzer Alarm |
| **Helmet Removed While Riding** | NO | SOBER | INACTIVE (Open) | Engine Disabled + Critical Cloud Alert |
| **Helmet Node Disconnected/Dead**| TIMEOUT (>3s) | UNKNOWN | INACTIVE (Open) | Failsafe Lock Engaged |

