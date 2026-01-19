import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const SmartAgriApp());

class SmartAgriApp extends StatefulWidget {
  const SmartAgriApp({super.key});
  @override
  State<SmartAgriApp> createState() => _SmartAgriAppState();
}

class _SmartAgriAppState extends State<SmartAgriApp> {
  Map<String, dynamic>? data;
  Timer? timer;
  bool _fetching = false;
  String? _lastSuccessfulUrl;
  String? _lastError;

  // Try these addresses in order. Update the STA IP to match the one printed
  // by your ESP32 Serial Monitor (when connected to your router).
  // The AP IP (192.168.4.1) is the default when the ESP runs as a hotspot.
  final List<String> _candidateUrls = [
    // Station mode (replace with your ESP32's STA IP when available)
    "http://192.168.68.106/data",
    // Access-point fallback
    "http://192.168.4.1/data",
    // mDNS name (works on some networks/devices)
    "http://esp32-soil-monitor.local/data",
  ];

  @override
  void initState() {
    super.initState();
    fetchData(); // initial fetch
    timer = Timer.periodic(const Duration(seconds: 3), (_) => fetchData());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> fetchData() async {
    if (_fetching) return;
    _fetching = true;
    _lastError = null;

    for (final url in _candidateUrls) {
      try {
        final uri = Uri.parse(url);
        final response = await http.get(uri).timeout(const Duration(seconds: 2));
        if (response.statusCode == 200) {
          // Parse JSON safely
          final body = response.body.trim();
          final parsed = json.decode(body);
          if (parsed is Map<String, dynamic>) {
            setState(() {
              data = parsed;
              _lastSuccessfulUrl = url;
              _lastError = null;
            });
            _fetching = false;
            return;
          } else {
            // Not the JSON shape we expect
            _lastError = "Unexpected JSON format from $url";
          }
        } else {
          _lastError = "HTTP ${response.statusCode} from $url";
        }
      } catch (e) {
        _lastError = e.toString();
      }
    }

    // If none of the candidate URLs worked:
    setState(() {
      data = null;
      // keep _lastSuccessfulUrl as-is (could be null)
    });
    _fetching = false;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Agriculture Monitor',
      theme: ThemeData(primarySwatch: Colors.green),
      home: Scaffold(
        appBar: AppBar(title: const Text("Smart Agriculture Monitor")),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: data == null ? buildDisconnected() : buildDashboard(),
          ),
        ),
      ),
    );
  }

  Widget buildDisconnected() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("Connecting to ESP32...",
            style: TextStyle(fontSize: 18)),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: fetchData,
          child: const Text("Retry now"),
        ),
        const SizedBox(height: 12),
        if (_lastSuccessfulUrl != null)
          Text("Last working URL: $_lastSuccessfulUrl",
              style: const TextStyle(fontSize: 12)),
        if (_lastSuccessfulUrl == null)
          const Text("No working URL found yet.", style: TextStyle(fontSize: 12)),
        const SizedBox(height: 8),
        Text(
          "Tried:\n" + _candidateUrls.join("\n"),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12),
        ),
        if (_lastError != null) ...[
          const SizedBox(height: 8),
          Text("Last error: $_lastError",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.red)),
        ],
        const SizedBox(height: 16),
        const Text(
          "If using AP mode: Connect your phone to the ESP32 hotspot (SSID: ESP32-Soil-AP, pass: 12345678) and the app will try 192.168.4.1.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget buildDashboard() {
    String airTemp = safeRead(data!, 'air_temp');
    String humidity = safeRead(data!, 'humidity');
    String soilTemp = safeRead(data!, 'soil_temp');
    String soilMoisture = safeRead(data!, 'soil_moisture');
    String soilStatus = safeRead(data!, 'soil_status');

    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _lastSuccessfulUrl != null ? "Connected: $_lastSuccessfulUrl" : "Connected",
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          infoTile("Air Temperature", "$airTemp °C"),
          infoTile("Humidity", "$humidity %"),
          infoTile("Soil Temperature", "$soilTemp °C"),
          infoTile("Soil Moisture", "$soilMoisture %"),
          infoTile("Soil Status", soilStatus),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: fetchData,
            child: const Text("Refresh"),
          ),
        ],
      ),
    );
  }

  String safeRead(Map<String, dynamic> m, String key) {
    if (!m.containsKey(key) || m[key] == null) return "-";
    final v = m[key];
    if (v is num) return v.toStringAsFixed(v is double ? 1 : 0);
    return v.toString();
  }

  Widget infoTile(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Card(
        color: Colors.green.shade100,
        elevation: 3,
        child: ListTile(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          trailing: Text(value, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
  }
}
