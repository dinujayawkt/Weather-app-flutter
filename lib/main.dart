
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: WeatherDashboard(),
    );
  }
}

class WeatherDashboard extends StatefulWidget {
  const WeatherDashboard({super.key});

  @override
  State<WeatherDashboard> createState() => _WeatherDashboardState();
}

class _WeatherDashboardState extends State<WeatherDashboard> {
  final TextEditingController _indexController = TextEditingController(text: '224041E');
  double? lat;
  double? lon;
  String? requestUrl;
  String? lastUpdate;
  bool isLoading = false;
  String? error;
  Map<String, dynamic>? weatherData;
  bool isCached = false;

  @override
  void initState() {
    super.initState();
    _loadCachedWeather();
    _computeCoords();
  }

  void _computeCoords() {
    final index = _indexController.text;
    if (index.length >= 5) {
      try {
        final firstTwo = int.parse(index.substring(0, 2));
        final nextTwo = int.parse(index.substring(2, 4));
        lat = double.parse((5 + (firstTwo / 10.0)).toStringAsFixed(2));
        lon = double.parse((79 + (nextTwo / 10.0)).toStringAsFixed(2));
        requestUrl =
            'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current_weather=true';
      } catch (e) {
        lat = null;
        lon = null;
        requestUrl = null;
      }
    } else {
      lat = null;
      lon = null;
      requestUrl = null;
    }
    setState(() {});
  }

  Future<void> _fetchWeather() async {
    if (lat == null || lon == null || requestUrl == null) return;
    setState(() {
      isLoading = true;
      error = null;
      isCached = false;
    });
    try {
      final response = await http.get(Uri.parse(requestUrl!));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        weatherData = data['current_weather'];
        lastUpdate = DateTime.now().toLocal().toString().substring(0, 19);
        // Cache result
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cached_weather', json.encode({
          'weather': weatherData,
          'lastUpdate': lastUpdate,
          'index': _indexController.text,
          'lat': lat,
          'lon': lon,
          'requestUrl': requestUrl,
        }));
        isCached = false;
      } else {
        // Connection lost, load cache
        await _loadCachedWeather();
        isCached = true;
        error = 'Connection is lost. Loaded from cache.';
      }
    } catch (e) {
      // Connection lost, load cache
      await _loadCachedWeather();
      isCached = true;
      error = 'Connection is lost..';
    }
    setState(() {
      isLoading = false;
    });
  }

  Future<void> _loadCachedWeather() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('cached_weather');
    if (cached != null) {
      final data = json.decode(cached);
      weatherData = data['weather'];
      lastUpdate = data['lastUpdate'];
      _indexController.text = data['index'] ?? '224041E';
      lat = data['lat'];
      lon = data['lon'];
      requestUrl = data['requestUrl'];
      isCached = true;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Weather Dashboard'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2193b0), Color(0xFF6dd5ed)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 40.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Material(
                    elevation: 8,
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.white.withOpacity(0.9),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _indexController,
                            style: const TextStyle(fontSize: 18),
                            decoration: InputDecoration(
                              labelText: 'Student Index',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              prefixIcon: const Icon(Icons.person),
                            ),
                            onChanged: (val) {
                              _computeCoords();
                            },
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.location_on, color: Colors.blue),
                                  const SizedBox(width: 6),
                                  Text('Lat: ${lat?.toStringAsFixed(2) ?? '--'}'),
                                ],
                              ),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, color: Colors.green),
                                  const SizedBox(width: 6),
                                  Text('Lon: ${lon?.toStringAsFixed(2) ?? '--'}'),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Request URL:', style: const TextStyle(fontSize: 12)),
                          ),
                          SelectableText(
                            requestUrl ?? '',
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.cloud_download),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              textStyle: const TextStyle(fontSize: 18),
                            ),
                            onPressed: isLoading ? null : _fetchWeather,
                            label: const Text('Fetch Weather'),
                          ),
                          if (isLoading)
                            const Padding(
                              padding: EdgeInsets.all(12.0),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          if (error != null)
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 16)),
                            ),
                          if (weatherData != null)
                            Container(
                              margin: const EdgeInsets.only(top: 18),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.blue.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(18.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.thermostat, color: Colors.red),
                                        const SizedBox(width: 8),
                                        Text('Temperature: ${weatherData?['temperature'] ?? '--'} °C', style: const TextStyle(fontSize: 18)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(Icons.air, color: Colors.blue),
                                        const SizedBox(width: 8),
                                        Text('Wind Speed: ${weatherData?['windspeed'] ?? '--'}', style: const TextStyle(fontSize: 18)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(Icons.cloud, color: Colors.grey),
                                        const SizedBox(width: 8),
                                        Text('Weather Code: ${weatherData?['weathercode'] ?? '--'}', style: const TextStyle(fontSize: 18)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(Icons.update, color: Colors.orange),
                                        const SizedBox(width: 8),
                                        Text('Last Update: ${lastUpdate ?? '--'}', style: const TextStyle(fontSize: 16)),
                                      ],
                                    ),
                                    if (isCached)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 6.0),
                                        child: Text('Current Results are Loaded from cache', style: TextStyle(fontSize: 14, color: Colors.orange)),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
