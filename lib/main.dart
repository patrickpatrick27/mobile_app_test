import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';

void main() => runApp(const SmartAgriApp());

class SmartAgriApp extends StatefulWidget {
  const SmartAgriApp({super.key});
  @override
  State<SmartAgriApp> createState() => _SmartAgriAppState();
}

class _SmartAgriAppState extends State<SmartAgriApp> {
  Map<String, dynamic>? data;
  Timer? timer;
  final Random _rnd = Random();

  // -------------------------------------------------
  // Fake data generator – replace this with real HTTP later
  // -------------------------------------------------
  Future<void> fetchData() async {
    // Simulate network latency
    await Future.delayed(const Duration(milliseconds: 300));

    // Random but realistic values
    final fake = {
      "temperature": (20 + _rnd.nextDouble() * 15).toStringAsFixed(1), // 20-35 °C
      "humidity": (40 + _rnd.nextDouble() * 40).toStringAsFixed(1),    // 40-80 %
      "moisture": (30 + _rnd.nextDouble() * 50).toStringAsFixed(1),    // 30-80 %
      "level": _rnd.nextBool() ? "Good" : "Low",
    };

    setState(() => data = fake);
  }

  @override
  void initState() {
    super.initState();
    fetchData(); // first read
    timer = Timer.periodic(const Duration(seconds: 3), (_) => fetchData());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Agri Monitor',
      theme: ThemeData(primarySwatch: Colors.green),
      home: Scaffold(
        appBar: AppBar(title: const Text("Smart Agriculture Monitor")),
        body: Center(
          child: data == null
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    infoTile("Temperature", "${data!['temperature']} °C"),
                    infoTile("Humidity", "${data!['humidity']} %"),
                    infoTile("Moisture", "${data!['moisture']} %"),
                    infoTile("Level", data!['level']),
                  ],
                ),
        ),
      ),
    );
  }

  Widget infoTile(String title, String value) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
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