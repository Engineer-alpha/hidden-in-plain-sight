import 'dart:async';
import 'dart:math' as math;

import 'package:campuschronicles_client/campuschronicles_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../client.dart';

class PlacesMapScreen extends StatefulWidget {
  const PlacesMapScreen({super.key});

  @override
  State<PlacesMapScreen> createState() => _PlacesMapScreenState();
}

class _PlacesMapScreenState extends State<PlacesMapScreen> {
  final Set<String> _placesInsideRadius = {};
  final Set<String> _placesTriggered = {};

  late final Future<List<Place>> _placesFuture;
  List<Place> _places = [];
  LatLng? _userPosition;
  StreamSubscription<Position>? _locationSubscription;
  Timer? _simulationTimer;
  bool _storySheetOpen = false;
  String? _locationMessage;

  @override
  void initState() {
    super.initState();
    _placesFuture = client.place.getPlaces();
    _placesFuture.then((places) {
      if (!mounted) return;
      setState(() => _places = places);
      _startLocation();
    });
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _simulationTimer?.cancel();
    super.dispose();
  }

  Future<void> _startLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _locationMessage =
                'Location is turned off. Turn it on in browser settings to use "You are here".';
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        if (mounted) {
          setState(() {
            _locationMessage =
                'Location permission was not granted. The map still works.';
          });
        }
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _locationMessage =
                'Location is blocked. Allow it in browser settings, then reload.';
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
        ),
      );
      _updateUserPosition(position);
      _locationSubscription?.cancel();
      _locationSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
          ).listen(_updateUserPosition);
    } catch (_) {
      if (mounted) {
        setState(() {
          _locationMessage =
              'We could not access your location. The map still works.';
        });
      }
    }
  }

  void _updateUserPosition(Position position) {
    if (!mounted) return;
    setState(() {
      _userPosition = LatLng(position.latitude, position.longitude);
      _locationMessage = null;
    });
    _checkPlaces(_userPosition!);
  }

  void _checkPlaces(LatLng position) {
    final currentlyInside = <String>{};
    for (final place in _places) {
      final key = place.title;
      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        place.latitude,
        place.longitude,
      );
      if (distance <= place.radiusMeters) {
        currentlyInside.add(key);
        if (!_placesTriggered.contains(key)) {
          _placesTriggered.add(key);
          _placesInsideRadius.add(key);
          _showPlace(place, youAreHere: true);
        }
      }
    }

    for (final key in _placesInsideRadius.toList()) {
      if (!currentlyInside.contains(key)) {
        _placesInsideRadius.remove(key);
        _placesTriggered.remove(key);
      }
    }
  }

  void _showPlace(Place place, {bool youAreHere = false}) {
    if (_storySheetOpen) return;
    _storySheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (youAreHere)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'You are here',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              Text(place.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(place.story),
              const SizedBox(height: 16),
              Text(
                'Source: ${place.source}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() => _storySheetOpen = false);
  }

  void _openDebugPanel() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'DEBUG',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final place in _places)
              ListTile(
                title: Text('Simulate walking to ${place.title}'),
                onTap: () {
                  Navigator.pop(context);
                  _simulateWalkingTo(place);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _simulateWalkingTo(Place place) {
    _simulationTimer?.cancel();
    _locationSubscription?.cancel();

    final start = _userPosition ?? const LatLng(28.69, 77.209);
    final longitudeOffset =
        0.00035 / math.cos(place.latitude * math.pi / 180);
    final target = LatLng(
      place.latitude + 0.00035,
      place.longitude + longitudeOffset,
    );
    var step = 0;
    const steps = 60;

    _simulationTimer =
        Timer.periodic(const Duration(milliseconds: 50), (timer) {
      step++;
      final progress = step / steps;
      final eased = progress * progress * (3 - 2 * progress);
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _userPosition = LatLng(
          start.latitude + (target.latitude - start.latitude) * eased,
          start.longitude + (target.longitude - start.longitude) * eased,
        );
      });
      _checkPlaces(_userPosition!);

      if (step >= steps) {
        timer.cancel();
        _simulationTimer = null;
        _startLocation();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Place>>(
      future: _placesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Could not load places: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final places = snapshot.data!;
        return Stack(
          children: [
            FlutterMap(
              options: const MapOptions(
                initialCenter: LatLng(28.69, 77.209),
                initialZoom: 14,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.campuschonicles',
                ),
                MarkerLayer(
                  markers: [
                    ...places.map(
                      (place) => Marker(
                        point: LatLng(place.latitude, place.longitude),
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => _showPlace(place),
                          child: const Icon(
                            Icons.location_pin,
                            size: 44,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                    if (_userPosition != null)
                      Marker(
                        point: _userPosition!,
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (_locationMessage != null)
              Positioned(
                top: 12,
                left: 12,
                right: 76,
                child: Material(
                  color: Colors.white,
                  elevation: 3,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(_locationMessage!),
                  ),
                ),
              ),
            Positioned(
              top: 12,
              right: 12,
              child: ElevatedButton(
                onPressed: _openDebugPanel,
                child: const Text('DEBUG'),
              ),
            ),
          ],
        );
      },
    );
  }
}
