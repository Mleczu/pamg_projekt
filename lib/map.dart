import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'results.dart';
import 'login.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'dart:io';
import 'dart:convert';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';

//---------------------------------

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  bool showOrtofoto = true;
  final MapController mapController = MapController();

  StreamSubscription<AccelerometerEvent>? accelerationStream;
  
  List<AccelerometerEvent> accelerationPoints = [];
  DateTime? lastSampleTime;
  Position? firstPosition;
  bool isMeasuring = false;

  Future<void> startMeasurement() async {
    if (isMeasuring) return;
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokalizacja telefonu jest wyłączona')),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Brak uprawnień do lokalizacji')),
      );
      return;
    }

    accelerationPoints.clear();
    setState(() {
      isMeasuring = true;
    });
    
    final LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.best,
    );

    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: locationSettings
    );
    firstPosition = position;
    mapController.move(LatLng(position.latitude, position.longitude), 17);

    accelerationStream = accelerometerEventStream(
      samplingPeriod: const Duration(seconds: 1)
    ).listen((AccelerometerEvent data) {
      if (!isMeasuring) {
        accelerationStream?.cancel();
        return;
      }

      if (lastSampleTime == null) {
        lastSampleTime = DateTime.now();
      }

      final now = DateTime.now();
      if (now.difference(lastSampleTime!).inSeconds < 1) return;

      lastSampleTime = now;
      print('Przyspieszenie: x=${data.x}, y=${data.y}, z=${data.z}');

      setState(() {
        accelerationPoints.add(data);
      });

      ScaffoldMessenger.of(context).clearSnackBars();
      if (accelerationPoints.length >= 3) {
        stopMeasurement();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Zatrzymano zbieranie danych po 3 pomiarach!'))
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Zebrano ${accelerationPoints.length} pomiarów przyspieszenia'))
        );
      }
    });
  }

  void stopMeasurement() {
    accelerationStream?.cancel();
    accelerationStream = null;
    setState(() {
      isMeasuring = false;
    });
    print("Pomiar zatrzymany");
    print('Liczba zapisanych pomiarów przyspieszenia: ${accelerationPoints.length}');
  }

  void resetMeasurement() {
    accelerationStream?.cancel();
    accelerationStream = null;
    setState(() {
      isMeasuring = false;
      accelerationPoints.clear();
    });
    print("Pomiar zresetowany");
  }

  Future<void> saveMeasurement() async {
    final geoJson = {
      "type": "Feature",
      "properties": {
        "created_at": DateTime.now().toIso8601String(),
        "samples_count": accelerationPoints.length,
        "samples": accelerationPoints.map((point) {
          return {
            "x": point.x,
            "y": point.y,
            "z": point.z,
            "timestamp": point.timestamp.toIso8601String()
          };
        }).toList(),
      },
      "geometry": {
        "type": "Point",
        "coordinates": [firstPosition?.longitude ?? 0.0, firstPosition?.latitude ?? 0.0]
      }
    };

    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').replaceAll('.', '-');
    final file = File('${directory.path}/pomiar_$timestamp.geojson');
    await file.writeAsString(jsonEncode(geoJson));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pomiar zapisany do pliku\n${file.path}')));
  }

  Future<void> exportRoutes() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final files = directory.listSync().whereType<File>().where(
        (file) => file.path.endsWith('.geojson') && file.path.split(Platform.pathSeparator).last.startsWith('pomiar_')
      ).toList();
      if (files.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Brak zapisanych pomiarów do wyświetlenia lub eksportu')));
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          title: 'Eksport pomiaru',
          text: 'Zapisane pomiary przyśpieszenia',
          files: files.map((file) => XFile(file.path)).toList()
        )
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Błąd eksportu: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GeoGrav'),
        actions: [
          IconButton(
            icon: Icon(showOrtofoto ? Icons.map : Icons.satellite_alt),
            tooltip: showOrtofoto ? 'Przełącz na OSM' : 'Przełącz na ortofotomapę',
            onPressed: () {
              setState(() {
                showOrtofoto = !showOrtofoto;
              });
            },

          ),

          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle),
            tooltip: 'Menu',
            onSelected: (value) {
              if (value == 'logout') {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()), (route) => false
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 10),
                    Text('Wyloguj')
                  ]
                ),
              )
            ],
          ),
          const SizedBox(width: 5)
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: const MapOptions(
              initialCenter: LatLng(52.23, 21.05),
              initialZoom: 12,
              minZoom: 5,
              maxZoom: 19,
            ),
            children: [
              if (!showOrtofoto)
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.pamg_proj',
                  maxZoom: 19,
                ),
              if (showOrtofoto)
                TileLayer(
                  wmsOptions: WMSTileLayerOptions(
                    baseUrl: 'https://mapy.geoportal.gov.pl/wss/service/PZGIK/ORTO/WMS/StandardResolution',
                    layers: const ['Raster'],
                    format: 'image/jpeg',
                    transparent: false,
                    version: '1.3.0'
                  ),
                  userAgentPackageName: 'com.example.pamg_proj'
                ),
              RichAttributionWidget(attributions: [
                if (!showOrtofoto)
                  const TextSourceAttribution('OSM contributors'),
                if (!showOrtofoto)
                  const TextSourceAttribution('geoportal.gov.pl'),
              ])
            ]
          ),
          Positioned(
            right: 15,
            bottom: 90,
            child: Column(
              children: [
                FloatingActionButton(
                  heroTag: 'my_location',
                  mini: true,
                  onPressed: () {
                    Geolocator.getCurrentPosition(locationSettings: LocationSettings(accuracy: LocationAccuracy.best)).then((position) {
                      mapController.move(
                        LatLng(position.latitude, position.longitude),
                        17
                      );
                    });
                  },
                  child: const Icon(Icons.pin_drop)
                ),
                const SizedBox(height: 8),
                FloatingActionButton(
                  heroTag: 'zoom_in',
                  mini: true,
                  onPressed: () {
                    mapController.move(
                      mapController.camera.center,
                      mapController.camera.zoom + 1
                    );
                  },
                  child: const Icon(Icons.add)
                ),
                const SizedBox(height: 8),
                FloatingActionButton(
                  heroTag: 'zoom_out',
                  mini: true,
                  onPressed: () {
                    mapController.move(
                      mapController.camera.center,
                      mapController.camera.zoom - 1
                    );
                  },
                  child: const Icon(Icons.remove)
                )
              ]
            )
          ),
        ]
      ),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(onPressed: startMeasurement, icon: const Icon(Icons.play_arrow), tooltip: 'Rozpocznij pomiar'),
            IconButton(onPressed: stopMeasurement, icon: const Icon(Icons.stop), tooltip: 'Zakończ pomiar'),
            IconButton(onPressed: resetMeasurement, icon: const Icon(Icons.refresh), tooltip: 'Resetuj pomiar'),
            IconButton(onPressed: saveMeasurement, icon: const Icon(Icons.save), tooltip: 'Zapisz pomiar'),
            IconButton(onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const ResultsPage()));
            }, icon: const Icon(Icons.analytics), tooltip: 'Wyniki'),
            IconButton(
              icon: const Icon(Icons.file_download),
              tooltip: 'Eksportuj',
              onPressed: exportRoutes
            )
          ]
        )
      ),
    );
  }
}