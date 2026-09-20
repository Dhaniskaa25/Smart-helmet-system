import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiService>();
    final status = api.currentStatus;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.two_wheeler, color: Colors.cyanAccent),
            SizedBox(width: 10),
            Text(
              'Smart Helmet Telemetry',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.cyanAccent),
            onPressed: () => api.fetchRealtimeStatus(),
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white70),
            onPressed: () => _showSettingsDialog(context, api),
          ),
        ],
      ),
      body: status == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Colors.cyanAccent),
                  const SizedBox(height: 16),
                  Text(
                    api.errorMessage ?? 'Connecting to motorcycle telemetry...',
                    style: const TextStyle(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyan.shade700,
                    ),
                    onPressed: () => api.fetchRealtimeStatus(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry Connection'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => api.fetchRealtimeStatus(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Primary Interlock Card
                    _buildIgnitionInterlockCard(status),
                    const SizedBox(height: 16),

                    // Grid for Sensors
                    Row(
                      children: [
                        Expanded(
                          child: _buildSensorCard(
                            title: 'Helmet Status',
                            value: status.helmetWorn ? 'WORN' : 'NOT WORN',
                            subtitle: 'IR Proximity Sensor',
                            icon: Icons.security,
                            isOk: status.helmetWorn,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildSensorCard(
                            title: 'Alcohol Test',
                            value: status.alcoholDetected ? 'DRUNK!' : 'SOBER',
                            subtitle: '${status.alcoholValue.toStringAsFixed(0)} ADC',
                            icon: Icons.local_drink,
                            isOk: !status.alcoholDetected,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Speedometer & Telemetry
                    _buildSpeedometerCard(status),
                    const SizedBox(height: 16),

                    // Vehicle & Link Info
                    _buildVehicleInfoCard(status),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildIgnitionInterlockCard(dynamic status) {
    final bool isLocked = status.ignitionLocked;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: isLocked
              ? [const Color(0x33EF4444), const Color(0xFF1E293B)]
              : [const Color(0x3310B981), const Color(0xFF1E293B)],
        ),
        border: Border.all(
          color: isLocked ? Colors.redAccent.withOpacity(0.5) : Colors.greenAccent.withOpacity(0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isLocked ? Colors.red.withOpacity(0.2) : Colors.green.withOpacity(0.2),
            blurRadius: 15,
            spreadRadius: 2,
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isLocked ? Colors.red.withOpacity(0.2) : Colors.green.withOpacity(0.2),
            ),
            child: Icon(
              isLocked ? Icons.lock : Icons.lock_open,
              size: 36,
              color: isLocked ? Colors.redAccent : Colors.greenAccent,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MOTORCYCLE IGNITION',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isLocked ? 'LOCKED / CUT-OFF' : 'UNLOCKED / ACTIVE',
                  style: TextStyle(
                    color: isLocked ? Colors.redAccent : Colors.greenAccent,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isLocked
                      ? (status.helmetWorn
                          ? 'Drunk driving prohibited!'
                          : 'Rider must wear helmet to start.')
                      : 'Safe to ride. Engine starter enabled.',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required bool isOk,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              Icon(icon, size: 18, color: isOk ? Colors.cyanAccent : Colors.redAccent),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: isOk ? Colors.greenAccent : Colors.redAccent,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildSpeedometerCard(dynamic status) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('CURRENT SPEED', style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    status.speed.toStringAsFixed(1),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Courier',
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('km/h', style: TextStyle(color: Colors.cyanAccent, fontSize: 14)),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('GPS LOCATION', style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 6),
              Text(
                status.latitude != null
                    ? '${status.latitude!.toStringAsFixed(4)}, ${status.longitude!.toStringAsFixed(4)}'
                    : 'Searching GPS...',
                style: const TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'Courier'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleInfoCard(dynamic status) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Registered Vehicle', style: TextStyle(color: Colors.white60, fontSize: 13)),
              Text(
                status.vehiclePlate ?? 'KA-05-AB-1234',
                style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Divider(color: Colors.white10, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Active Safety Violations', style: TextStyle(color: Colors.white60, fontSize: 13)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: status.activeAlertsCount > 0 ? Colors.red.withOpacity(0.2) : Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${status.activeAlertsCount} Alerts',
                  style: TextStyle(
                    color: status.activeAlertsCount > 0 ? Colors.redAccent : Colors.greenAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog(BuildContext context, ApiService api) {
    final controller = TextEditingController(text: api.baseUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Backend API URL', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'http://192.168.1.100:8000',
            hintStyle: TextStyle(color: Colors.white30),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.cyanAccent)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.cyan.shade700),
            onPressed: () {
              api.setBaseUrl(controller.text.trim());
              api.fetchRealtimeStatus();
              Navigator.pop(ctx);
            },
            child: const Text('Save & Reconnect'),
          ),
        ],
      ),
    );
  }
}

