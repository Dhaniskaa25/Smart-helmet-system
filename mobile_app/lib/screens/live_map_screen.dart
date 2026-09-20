import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';

class LiveMapScreen extends StatefulWidget {
  const LiveMapScreen({super.key});

  @override
  State<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends State<LiveMapScreen> {
  final MapController _mapController = MapController();
  Timer? _pollingTimer;

  // Default coordinate: Bangalore, India
  LatLng _currentLocation = const LatLng(12.971598, 77.594562);

  @override
  void initState() {
    super.initState();
    // Poll every 2 seconds for live coordinates
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      final api = context.read<ApiService>();
      api.fetchRealtimeStatus();
      api.fetchRecentPoints();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiService>();
    final status = api.currentStatus;
    final points = api.recentPoints;

    if (status?.latitude != null && status?.longitude != null) {
      _currentLocation = LatLng(status!.latitude!, status.longitude!);
    }

    // Convert recent breadcrumb points to LatLng for Leaflet polyline
    final List<LatLng> polylinePoints = points
        .map((p) => LatLng(p.latitude, p.longitude))
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.map, color: Colors.cyanAccent),
            SizedBox(width: 10),
            Text(
              'Live GPS Tracking (Leaflet)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location, color: Colors.cyanAccent),
            onPressed: () {
              _mapController.move(_currentLocation, 16.0);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Leaflet-powered Map using flutter_map & OpenStreetMap
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation,
              initialZoom: 15.0,
            ),
            children: [
              // OpenStreetMap Standard Tiles (Leaflet engine)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'io.smarthelmet.app',
              ),

              // Ride Path Breadcrumb Polyline
              if (polylinePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: polylinePoints,
                      strokeWidth: 4.0,
                      color: const Color(0xFF06B6D4),
                    ),
                  ],
                ),

              // Live Motorcycle Location Marker
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentLocation,
                    width: 50,
                    height: 50,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: status?.ignitionLocked == true
                            ? Colors.redAccent
                            : const Color(0xFF06B6D4),
                        boxShadow: [
                          BoxShadow(
                            color: (status?.ignitionLocked == true
                                    ? Colors.red
                                    : Colors.cyan)
                                .withOpacity(0.6),
                            blurRadius: 16,
                            spreadRadius: 4,
                          ),
                        ],
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                      child: const Icon(
                        Icons.motorcycle,
                        color: Colors.black,
                        size: 26,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Floating Top HUD Overlay (Speed, Helmet, BAC)
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xDD111827),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
                boxShadow: const [
                  BoxShadow(color: Colors.black45, blurRadius: 10)
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SPEED',
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                      Text(
                        '${(status?.speed ?? 0.0).toStringAsFixed(1)} km/h',
                        style: const TextStyle(
                          color: Colors.cyanAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        'HELMET',
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                      Text(
                        status?.helmetWorn == true ? 'WORN' : 'NOT WORN',
                        style: TextStyle(
                          color: status?.helmetWorn == true
                              ? Colors.greenAccent
                              : Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'RELAY',
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                      Text(
                        status?.ignitionLocked == true ? 'LOCKED' : 'UNLOCKED',
                        style: TextStyle(
                          color: status?.ignitionLocked == true
                              ? Colors.redAccent
                              : Colors.greenAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

