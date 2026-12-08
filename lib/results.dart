import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:path_provider/path_provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:sensors_plus/sensors_plus.dart';

class ResultsPage extends StatefulWidget {
  const ResultsPage({super.key});

  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> {
  List<File> savedFiles = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadRoutes();
  }

  Future<void> loadRoutes() async {
    final directory = await getApplicationDocumentsDirectory();
    final files = directory
        .listSync()
        .whereType<File>()
        .where((file) {
          final name = file.path.split(Platform.pathSeparator).last;
          return name.toLowerCase().endsWith('.geojson') &&
              name.startsWith('pomiar_');
        })
        .toList();

    files.sort(
      (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
    );

    if (!mounted) return;

    setState(() {
      savedFiles = files;
      isLoading = false;
    });
  }

  Future<void> deleteRoute(File file) async {
    await file.delete();
    await loadRoutes();
  }

  String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zapisane wyniki'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Wróć do mapy',
          onPressed: () {
            Navigator.popUntil(context, (route) => route.isFirst);
          },
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : savedFiles.isEmpty
              ? const Center(
                  child: Text(
                    'Brak zapisanych pomiarów',
                    style: TextStyle(fontSize: 20),
                  ),
                )
              : ListView.builder(
                  itemCount: savedFiles.length,
                  itemBuilder: (context, index) {
                    final file = savedFiles[index];
                    final fileName = file.path.split(Platform.pathSeparator).last;

                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.route)),
                      title: Text(
                        fileName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(formatDate(file.lastModifiedSync())),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) {
                              return AlertDialog(
                                title: const Text('Usuń pomiar'),
                                content: const Text(
                                    'Czy na pewno chcesz usunąć pomiar?'),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                    },
                                    child: const Text('Anuluj'),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      Navigator.pop(context);
                                      await deleteRoute(file);
                                    },
                                    child: const Text('Usuń'),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RouteDetailsPage(filePath: file.path),
                          ),
                        );  
                      },
                    );
                  },
                ),
    );
  }
}

class RouteDetailsPage extends StatefulWidget {
    final String filePath;
    const RouteDetailsPage({super.key, required this.filePath});
 
    @override
    State<RouteDetailsPage> createState() => _RouteDetailsPageState();
}
 
class _RouteDetailsPageState extends State<RouteDetailsPage> {
    List<AccelerometerEvent> savedPoints = [];
    double gForce = 0.0;
    bool isLoading = true;
    LatLng center = LatLng(0, 0);

    @override
    void initState() {
      super.initState();
      loadRoute();
    }

    Future<void> loadRoute() async {
      try {
        final file = File(widget.filePath);
        final content = await file.readAsString();
        final geoJson = jsonDecode(content);

        final pointsData = geoJson['properties']['samples'] as List;

        savedPoints = pointsData.map((points) => AccelerometerEvent(
          (points['x'] as num).toDouble(),
          (points['y'] as num).toDouble(),
          (points['z'] as num).toDouble(),
          DateTime.parse(points['timestamp'] as String),
        )).toList();
        center = LatLng(
          (geoJson['geometry']['coordinates'][1] as num).toDouble(),
          (geoJson['geometry']['coordinates'][0] as num).toDouble(),
        );

        if (savedPoints.isNotEmpty) {
          double sum = 0.0;
          for (var point in savedPoints) {
            double sqr = point.x * point.x + point.y * point.y + point.z * point.z;
            sum += sqr;
          }
          gForce = sqrt(sum / savedPoints.length);
        } else {
          gForce = 0.0;
        }

        if (!mounted) return;

        setState(() {
          isLoading = false;
        });
      } catch (e) {
        print('Blad wczytywania strony; $e');
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });
      }
    }

    String formatDuration(Duration duration) {
      final hours = duration.inHours;
      final minutes = duration.inMinutes.remainder(60);
      final seconds = duration.inSeconds.remainder(60);

      if (hours > 0) {
        return '$hours h $minutes m $seconds s';
      } else {
        return '$minutes m $seconds s';
      }
    }

    @override
    Widget build(BuildContext context) {
      if (isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      return Scaffold(
        appBar: AppBar(
          title: const Text('Wyniki pomiaru'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Zamknij',
            onPressed: () {
              Navigator.popUntil(context, (route) => route.isFirst);
            },
          )
        ),

        body: Column(
          children: [
            Expanded(
              child: FlutterMap(
                options: MapOptions(initialCenter: center, initialZoom: 15),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.pamg_labs',
                    maxZoom: 19,
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: center,
                        width: 80,
                        height: 80,
                        child: const Icon(Icons.location_on, size: 40, color: Colors.blue),
                      ),
                    ],
                  ),
                ]
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Statystyki',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)
                    ),
                    const SizedBox(height: 35),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Statistic(
                          icon: Icons.speed,
                          title: 'Przyspieszenie',
                          value: '${gForce.toStringAsFixed(2)} m/s²'
                        ),

                        _Statistic(
                          icon: Icons.timer,
                          title: 'Czas',
                          value: formatDuration(Duration(seconds: savedPoints.length))
                        ),

                        _Statistic(
                          icon: Icons.speed,
                          title: 'Liczba pomiarów',
                          value: '${savedPoints.length}'
                        )
                      ],
                    )
                  ],
                )
              )
            )
          ]
        )
      );
    }
}

class _Statistic extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _Statistic({
    required this.icon,
    required this.title,
    required this.value
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 35),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center),
          const SizedBox(height: 5),
          Text(value, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))
        ]
      )
    );
  }
}