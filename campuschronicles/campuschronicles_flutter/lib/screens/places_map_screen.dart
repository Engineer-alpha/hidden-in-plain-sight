import 'dart:async';
import 'dart:math' as math;

import 'package:campuschronicles_client/campuschronicles_client.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../client.dart';
import 'admin_screen.dart';

enum MapViewType { standard, satellite, terrain }

class MapViewOption {
  const MapViewOption({
    required this.label,
    required this.urlTemplate,
    required this.maxZoom,
    required this.attribution,
  });

  final String label;
  final String urlTemplate;
  final int maxZoom;
  final String attribution;
}

const campusCenter = LatLng(28.69, 77.209);

const mapViewOptions = {
  MapViewType.standard: MapViewOption(
    label: 'Standard',
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    maxZoom: 19,
    attribution: '© OpenStreetMap contributors',
  ),
  MapViewType.satellite: MapViewOption(
    label: 'Satellite',
    urlTemplate:
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
    maxZoom: 17,
    attribution: 'Tiles © Esri — Source: Esri, Maxar, Earthstar Geographics',
  ),
  MapViewType.terrain: MapViewOption(
    label: 'Terrain',
    urlTemplate: 'https://tile.opentopomap.org/{z}/{x}/{y}.png',
    maxZoom: 17,
    attribution: '© OpenTopoMap contributors (CC-BY-SA)',
  ),
};

class PlacesMapScreen extends StatefulWidget {
  const PlacesMapScreen({super.key});

  @override
  State<PlacesMapScreen> createState() => _PlacesMapScreenState();
}

class _PlacesMapScreenState extends State<PlacesMapScreen> {
  final Set<String> _placesInsideRadius = {};
  final Set<String> _placesTriggered = {};
  final MapController _mapController = MapController();

  late final Future<List<Place>> _placesFuture;
  List<Place> _places = [];
  bool _placesLoaded = false;
  LatLng? _userPosition;
  StreamSubscription<Position>? _locationSubscription;
  Timer? _simulationTimer;
  bool _storySheetOpen = false;
  String? _locationMessage;
  double? _lastPointerScale;
  final GlobalKey _mainMapKey = GlobalKey();
  double _mapRotation = 0;
  bool _initialViewSet = false;
  Timer? _rotationTimer;
  MapViewType _selectedMapView = MapViewType.standard;
  bool _followSimulation = false;
  final List<Place> _pendingPlaces = [];
  String _deviceId = '';

  @override
  void initState() {
    super.initState();
    _loadDeviceId();
    _placesFuture = client.place.getPlaces();
    _placesFuture.then((places) {
      if (!mounted) return;
      setState(() {
        _places = [...places, ..._pendingPlaces];
        _placesLoaded = true;
      });
      _startLocation();
    });
  }

  Future<void> _loadDeviceId() async {
    final preferences = await SharedPreferences.getInstance();
    var value = preferences.getString('campuschronicles_device_id');
    if (value == null || value.isEmpty) {
      value =
          '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 32)}';
      await preferences.setString('campuschronicles_device_id', value);
    }
    if (mounted) setState(() => _deviceId = value!);
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _simulationTimer?.cancel();
    _rotationTimer?.cancel();
    super.dispose();
  }

  void _centreOnCampus() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _initialViewSet) return;
      _initialViewSet = true;
      _mapController.move(const LatLng(28.69, 77.209), 14);
      _mapController.rotate(0);
      setState(() => _mapRotation = 0);
    });
  }

  void _centreOnInitialPosition(Position position) {
    if (_initialViewSet) return;
    final user = LatLng(position.latitude, position.longitude);
    final distance = Geolocator.distanceBetween(
      user.latitude,
      user.longitude,
      28.69,
      77.209,
    );
    _initialViewSet = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final center = distance <= 5000 ? user : const LatLng(28.69, 77.209);
      _mapController.move(center, 14);
      _mapController.rotate(0);
      setState(() => _mapRotation = 0);
    });
  }

  Future<void> _startLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _centreOnCampus();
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
        _centreOnCampus();
        if (mounted) {
          setState(() {
            _locationMessage =
                'Location permission was not granted. The map still works.';
          });
        }
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _centreOnCampus();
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
      _locationSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen(_updateUserPosition);
    } catch (_) {
      _centreOnCampus();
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
    _centreOnInitialPosition(position);
    setState(() {
      _userPosition = LatLng(position.latitude, position.longitude);
      _locationMessage = null;
    });
    _checkPlaces(_userPosition!);
  }

  void _checkPlaces(LatLng position) {
    final currentlyInside = <String>{};
    var insideChanged = false;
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
          insideChanged = true;
          _showPlace(place, youAreHere: true);
        }
      }
    }

    for (final key in _placesInsideRadius.toList()) {
      if (!currentlyInside.contains(key)) {
        _placesInsideRadius.remove(key);
        _placesTriggered.remove(key);
        insideChanged = true;
      }
    }
    if (insideChanged && mounted) setState(() {});
  }

  void _showPlace(Place place, {bool youAreHere = false}) {
    if (_storySheetOpen) return;
    _storySheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                if (place.isCommunity == true)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: const Text(
                      'Community story',
                      style: TextStyle(
                        color: Colors.deepPurple,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                if (place.status == 'pending')
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: const Text(
                      'Pending review',
                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                if (youAreHere)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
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
                Text(
                  place.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 14),
                Text(place.story, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Source: ${place.source}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() => _storySheetOpen = false);
  }

  Future<void> _openAddStoryForm() async {
    final savedPlace = await showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.92,
        child: AddStorySheet(
          selectedMapView: _selectedMapView,
          deviceId: _deviceId,
          onMapViewChanged: (view) {
            if (mounted) setState(() => _selectedMapView = view);
          },
        ),
      ),
    );

    if (savedPlace != null && mounted) {
      if (savedPlace.status == 'pending') {
        _pendingPlaces.add(savedPlace);
      }
      setState(() {
        _places = [
          ..._places.where((place) => place.status != 'pending'),
          ..._pendingPlaces,
        ];
        _placesLoaded = true;
      });
      _checkPlaces(_userPosition ?? const LatLng(28.69, 77.209));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openPin(savedPlace);
      });
      unawaited(
        client.place.getPlaces().then((places) {
          if (!mounted) return;
          setState(() {
            _places = [...places, ..._pendingPlaces];
            _placesLoaded = true;
          });
        }),
      );
    }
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
            const Divider(),
            ListTile(
              title: const Text('Admin'),
              dense: true,
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const AdminScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openLayersMenu() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Map view',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final entry in mapViewOptions.entries)
              RadioListTile<MapViewType>(
                value: entry.key,
                groupValue: _selectedMapView,
                title: Text(entry.value.label),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _selectedMapView = value);
                  Navigator.of(context).pop();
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
    _followSimulation = true;

    final start = _userPosition ?? const LatLng(28.69, 77.209);
    final longitudeOffset = 0.00035 / math.cos(place.latitude * math.pi / 180);
    final target = LatLng(
      place.latitude + 0.00035,
      place.longitude + longitudeOffset,
    );
    var step = 0;
    const steps = 60;

    _simulationTimer = Timer.periodic(const Duration(milliseconds: 50), (
      timer,
    ) {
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
      if (_followSimulation) {
        final camera = _mapController.camera;
        final followZoom = math.max(camera.zoom, 17.0);
        _mapController.move(
          _userPosition!,
          followZoom
              .clamp(
                3.0,
                mapViewOptions[_selectedMapView]!.maxZoom.toDouble(),
              )
              .toDouble(),
        );
      }
      _checkPlaces(_userPosition!);

      if (step >= steps) {
        timer.cancel();
        _simulationTimer = null;
        _followSimulation = false;
        _mapController.move(
          _userPosition!,
          math.max(_mapController.camera.zoom, 17),
        );
        _startLocation();
      }
    });
  }

  void _zoomBy(double change) {
    final camera = _mapController.camera;
    final nextZoom = (camera.zoom + change).clamp(3.0, 18.0);
    _mapController.move(camera.center, nextZoom);
  }

  void _recenterOnMyLocation() {
    final position = _userPosition;
    if (position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your location is unavailable right now.'),
        ),
      );
      return;
    }
    final camera = _mapController.camera;
    final start = camera.center;
    final startZoom = camera.zoom;
    final targetZoom = math.max(startZoom, 17.0);
    final started = DateTime.now();
    const duration = Duration(milliseconds: 650);
    Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final progress =
          (DateTime.now().difference(started).inMilliseconds /
                  duration.inMilliseconds)
              .clamp(0.0, 1.0);
      final eased = 1 - math.pow(1 - progress, 3).toDouble();
      _mapController.move(
        LatLng(
          start.latitude + (position.latitude - start.latitude) * eased,
          start.longitude + (position.longitude - start.longitude) * eased,
        ),
        startZoom + (targetZoom - startZoom) * eased,
      );
      if (progress >= 1) timer.cancel();
    });
  }

  Offset? _mainMapLocalPosition(PointerEvent event) {
    final box = _mainMapKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(event.position);
    if (!Rect.fromLTWH(0, 0, box.size.width, box.size.height).contains(local)) {
      return null;
    }
    return local;
  }

  void _handleMapPointerSignal(PointerSignalEvent event) {
    GestureBinding.instance.pointerSignalResolver.register(event, (
      resolvedEvent,
    ) {
      if (resolvedEvent is PointerScrollEvent) {
        final local = _mainMapLocalPosition(resolvedEvent);
        if (local == null) return;

        if (HardwareKeyboard.instance.isControlPressed) {
          _zoomMapAround(resolvedEvent.scrollDelta.dy, local);
          return;
        }

        final camera = _mapController.camera;
        final center = camera.nonRotatedSize.center(Offset.zero);
        final target = center - resolvedEvent.scrollDelta;
        _mapController.move(
          camera.screenOffsetToLatLng(target),
          camera.zoom,
        );
      } else if (resolvedEvent is PointerScaleEvent) {
        final local = _mainMapLocalPosition(resolvedEvent);
        if (local == null) return;
        final previous = _lastPointerScale;
        _lastPointerScale = resolvedEvent.scale;
        if (previous == null || previous == 0) return;
        final ratio = resolvedEvent.scale / previous;
        if (ratio > 0) _zoomMapAround(-math.log(ratio) * 500, local);
      }
    });
  }

  void _zoomMapAround(double delta, Offset localPosition) {
    final camera = _mapController.camera;
    final anchor = camera.screenOffsetToLatLng(localPosition);
    final zoomChange = delta == 0 ? 0 : (-delta / 500).clamp(-1.0, 1.0);
    final nextZoom = (camera.zoom + zoomChange).clamp(3.0, 18.0);
    if (nextZoom == camera.zoom) return;

    final anchorOffset = camera.crs.latLngToOffset(anchor, nextZoom);
    final centerOffset =
        anchorOffset -
        localPosition +
        camera.nonRotatedSize.center(Offset.zero);
    final center = camera.crs.offsetToLatLng(centerOffset, nextZoom);
    _mapController.move(center, nextZoom);
  }

  void _openPin(Place place) {
    final start = _mapController.camera.center;
    final target = LatLng(place.latitude, place.longitude);
    final started = DateTime.now();
    const duration = Duration(milliseconds: 550);

    Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final elapsed = DateTime.now().difference(started).inMilliseconds;
      final progress = (elapsed / duration.inMilliseconds).clamp(0.0, 1.0);
      final eased = 1 - math.pow(1 - progress, 3).toDouble();
      _mapController.move(
        LatLng(
          start.latitude + (target.latitude - start.latitude) * eased,
          start.longitude + (target.longitude - start.longitude) * eased,
        ),
        math.max(_mapController.camera.zoom, 15),
      );
      if (progress >= 1) timer.cancel();
    });
    _showPlace(place);
  }

  double _shortestRotation(double from, double to) {
    var difference = (to - from) % 360;
    if (difference > 180) difference -= 360;
    if (difference < -180) difference += 360;
    return from + difference;
  }

  void _animateMapRotation(double target) {
    _rotationTimer?.cancel();
    final start = _mapController.camera.rotation;
    final end = _shortestRotation(start, target);
    final started = DateTime.now();
    const duration = Duration(milliseconds: 350);
    _rotationTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final progress =
          (DateTime.now().difference(started).inMilliseconds /
                  duration.inMilliseconds)
              .clamp(0.0, 1.0);
      final eased = 1 - math.pow(1 - progress, 3).toDouble();
      final rotation = start + (end - start) * eased;
      _mapController.rotate(rotation);
      setState(() => _mapRotation = rotation);
      if (progress >= 1) {
        timer.cancel();
        _mapController.rotate(target);
        setState(() => _mapRotation = target);
      }
    });
  }

  void _rotateMap(double change) {
    _animateMapRotation((_mapController.camera.rotation + change) % 360);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Place>>(
      future: _placesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load places: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final places = _placesLoaded ? _places : snapshot.data!;
        return Stack(
          children: [
            Listener(
              key: _mainMapKey,
              onPointerSignal: _handleMapPointerSignal,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: LatLng(28.69, 77.209),
                  initialZoom: 14,
                  minZoom: 3,
                  onMapEvent: (event) {
                    if (mounted &&
                        (_mapRotation - event.camera.rotation).abs() > 0.01) {
                      setState(() => _mapRotation = event.camera.rotation);
                    }
                    if (_followSimulation &&
                        (event.source == MapEventSource.onDrag ||
                            event.source == MapEventSource.dragStart ||
                            event.source == MapEventSource.onMultiFinger)) {
                      _followSimulation = false;
                    }
                  },
                  maxZoom: mapViewOptions[_selectedMapView]!.maxZoom.toDouble(),
                  interactionOptions: InteractionOptions(
                    flags:
                        InteractiveFlag.drag |
                        InteractiveFlag.flingAnimation |
                        InteractiveFlag.pinchMove |
                        InteractiveFlag.pinchZoom |
                        InteractiveFlag.doubleTapZoom,
                    cursorKeyboardRotationOptions:
                        CursorKeyboardRotationOptions.disabled(),
                    keyboardOptions: const KeyboardOptions.disabled(),
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: mapViewOptions[_selectedMapView]!.urlTemplate,
                    userAgentPackageName: 'com.example.campuschonicles',
                    maxZoom: mapViewOptions[_selectedMapView]!.maxZoom
                        .toDouble(),
                    panBuffer: 2,
                    keepBuffer: 2,
                    tileProvider: NetworkTileProvider(
                      abortObsoleteRequests: true,
                    ),
                    maxNativeZoom: mapViewOptions[_selectedMapView]!.maxZoom,
                  ),
                  AttributionInfoButton(
                    text: mapViewOptions[_selectedMapView]!.attribution,
                  ),
                  MarkerLayer(
                    markers: [
                      ...places.map(
                        (place) => Marker(
                          point: LatLng(place.latitude, place.longitude),
                          width: 44,
                          height: 44,
                          rotate: true,
                          child: GestureDetector(
                            onTap: () => _openPin(place),
                            child: PulsingPin(
                              strongPulse: _placesInsideRadius.contains(
                                place.title,
                              ),
                              satellite:
                                  _selectedMapView == MapViewType.satellite,
                            ),
                          ),
                        ),
                      ),
                      if (_userPosition != null)
                        Marker(
                          point: _userPosition!,
                          width: 24,
                          height: 24,
                          rotate: true,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 3,
                              ),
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
            Positioned(
              top: 64,
              right: 12,
              child: FloatingActionButton.small(
                heroTag: 'layers',
                tooltip: 'Map layers',
                onPressed: _openLayersMenu,
                child: const Icon(Icons.layers),
              ),
            ),
            Positioned(
              bottom: 24,
              left: 12,
              child: ElevatedButton.icon(
                onPressed: _openAddStoryForm,
                icon: const Icon(Icons.add),
                label: const Text('Add a story'),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Transform.rotate(
                      angle: -_mapRotation * math.pi / 180,
                      child: IconButton(
                        tooltip: 'North up',
                        onPressed: () => _animateMapRotation(0),
                        icon: const Icon(Icons.navigation),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FloatingActionButton.small(
                    heroTag: 'rotate-left',
                    tooltip: 'Rotate left',
                    onPressed: () => _rotateMap(-30),
                    child: const Icon(Icons.rotate_left),
                  ),
                  const SizedBox(height: 8),
                  FloatingActionButton.small(
                    heroTag: 'rotate-right',
                    tooltip: 'Rotate right',
                    onPressed: () => _rotateMap(30),
                    child: const Icon(Icons.rotate_right),
                  ),
                  const SizedBox(height: 8),
                  FloatingActionButton.small(
                    heroTag: 'location',
                    tooltip: 'My location',
                    onPressed: _recenterOnMyLocation,
                    child: const Icon(Icons.my_location),
                  ),
                  const SizedBox(height: 8),
                  FloatingActionButton.small(
                    heroTag: 'zoom-in',
                    tooltip: 'Zoom in',
                    onPressed: () => _zoomBy(1),
                    child: const Icon(Icons.add),
                  ),
                  const SizedBox(height: 8),
                  FloatingActionButton.small(
                    heroTag: 'zoom-out',
                    tooltip: 'Zoom out',
                    onPressed: () => _zoomBy(-1),
                    child: const Icon(Icons.remove),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class PulsingPin extends StatefulWidget {
  const PulsingPin({
    super.key,
    required this.strongPulse,
    this.satellite = false,
  });

  final bool strongPulse;
  final bool satellite;

  @override
  State<PulsingPin> createState() => _PulsingPinState();
}

class _PulsingPinState extends State<PulsingPin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.strongPulse ? 850 : 1500),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant PulsingPin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.strongPulse != widget.strongPulse) {
      _controller.duration = Duration(
        milliseconds: widget.strongPulse ? 850 : 1500,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final amount = widget.strongPulse ? 0.18 : 0.08;
        final scale = 1 + amount * _controller.value;
        return Transform.scale(
          scale: scale,
          child: Icon(
            Icons.location_pin,
            size: 44,
            color: Colors.red,
            shadows: widget.satellite
                ? const [
                    Shadow(
                      color: Colors.white,
                      blurRadius: 6,
                    ),
                  ]
                : null,
          ),
        );
      },
    );
  }
}

class AttributionInfoButton extends StatefulWidget {
  const AttributionInfoButton({super.key, required this.text});

  final String text;

  @override
  State<AttributionInfoButton> createState() => _AttributionInfoButtonState();
}

class _AttributionInfoButtonState extends State<AttributionInfoButton> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 8,
      bottom: 8,
      child: Material(
        color: Colors.white,
        elevation: 3,
        borderRadius: BorderRadius.circular(_expanded ? 8 : 18),
        child: InkWell(
          borderRadius: BorderRadius.circular(_expanded ? 8 : 18),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: _expanded ? 10 : 8,
              vertical: 8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'i',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                if (_expanded) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.text,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AddStorySheet extends StatefulWidget {
  const AddStorySheet({
    super.key,
    required this.selectedMapView,
    required this.onMapViewChanged,
    required this.deviceId,
  });

  final MapViewType selectedMapView;
  final ValueChanged<MapViewType> onMapViewChanged;
  final String deviceId;

  @override
  State<AddStorySheet> createState() => _AddStorySheetState();
}

class _AddStorySheetState extends State<AddStorySheet> {
  final _titleController = TextEditingController();
  final _storyController = TextEditingController();
  final _sourceController = TextEditingController();
  final MapController _pickerController = MapController();
  final GlobalKey _pickerKey = GlobalKey();
  LatLng? _pickedLocation;
  String? _error;
  bool _saving = false;
  double? _lastPickerPointerScale;
  late MapViewType _selectedMapView;

  @override
  void initState() {
    super.initState();
    _selectedMapView = widget.selectedMapView;
  }

  void _openPickerLayersMenu() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Map view',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final entry in mapViewOptions.entries)
              RadioListTile<MapViewType>(
                value: entry.key,
                groupValue: _selectedMapView,
                title: Text(entry.value.label),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _selectedMapView = value);
                  widget.onMapViewChanged(value);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _storyController.dispose();
    _sourceController.dispose();
    _pickerController.dispose();
    super.dispose();
  }

  void _zoomPicker(double change) {
    final camera = _pickerController.camera;
    _pickerController.move(
      camera.center,
      (camera.zoom + change).clamp(3.0, 18.0),
    );
  }

  void _movePickedPin(DragUpdateDetails details) {
    final box = _pickerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(details.globalPosition);
    setState(
      () => _pickedLocation = _pickerController.camera.screenOffsetToLatLng(
        local,
      ),
    );
  }

  Offset? _pickerLocalPosition(PointerEvent event) {
    final box = _pickerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(event.position);
    if (!Rect.fromLTWH(0, 0, box.size.width, box.size.height).contains(local)) {
      return null;
    }
    return local;
  }

  void _handlePickerPointerSignal(PointerSignalEvent event) {
    GestureBinding.instance.pointerSignalResolver.register(event, (
      resolvedEvent,
    ) {
      if (resolvedEvent is PointerScrollEvent) {
        final local = _pickerLocalPosition(resolvedEvent);
        if (local == null) return;
        if (HardwareKeyboard.instance.isControlPressed) {
          _zoomPickerAround(resolvedEvent.scrollDelta.dy, local);
          return;
        }
        final camera = _pickerController.camera;
        final center = camera.nonRotatedSize.center(Offset.zero);
        _pickerController.move(
          camera.screenOffsetToLatLng(center - resolvedEvent.scrollDelta),
          camera.zoom,
        );
      } else if (resolvedEvent is PointerScaleEvent) {
        final local = _pickerLocalPosition(resolvedEvent);
        if (local == null) return;
        final previous = _lastPickerPointerScale;
        _lastPickerPointerScale = resolvedEvent.scale;
        if (previous == null || previous == 0) return;
        final ratio = resolvedEvent.scale / previous;
        if (ratio > 0) {
          _zoomPickerAround(-math.log(ratio) * 500, local);
        }
      }
    });
  }

  void _zoomPickerAround(double delta, Offset localPosition) {
    final camera = _pickerController.camera;
    final anchor = camera.screenOffsetToLatLng(localPosition);
    final zoomChange = delta == 0 ? 0 : (-delta / 500).clamp(-1.0, 1.0);
    final nextZoom = (camera.zoom + zoomChange).clamp(3.0, 18.0);
    if (nextZoom == camera.zoom) return;
    final anchorOffset = camera.crs.latLngToOffset(anchor, nextZoom);
    final centerOffset =
        anchorOffset -
        localPosition +
        camera.nonRotatedSize.center(Offset.zero);
    _pickerController.move(
      camera.crs.offsetToLatLng(centerOffset, nextZoom),
      nextZoom,
    );
  }

  Future<void> _save() async {
    if (_sourceController.text.trim().isEmpty) {
      setState(() => _error = 'Source is required.');
      return;
    }
    if (_pickedLocation == null) {
      setState(() => _error = 'Tap the map to choose a location.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final place = await client.place.addStory(
        _titleController.text,
        _storyController.text,
        _sourceController.text,
        _pickedLocation!.latitude,
        _pickedLocation!.longitude,
        widget.deviceId,
      );
      if (mounted) Navigator.of(context).pop(place);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add a story'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                TextField(
                  controller: _storyController,
                  decoration: const InputDecoration(labelText: 'Story'),
                  minLines: 2,
                  maxLines: 3,
                ),
                TextField(
                  controller: _sourceController,
                  decoration: const InputDecoration(
                    labelText: 'Source (required)',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Only share stories you have the right to share. '
                  'Do not include private details about people.',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your story will be reviewed before it is public.',
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                if (_pickedLocation != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Picked location: '
                      '${_pickedLocation!.latitude.toStringAsFixed(6)}, '
                      '${_pickedLocation!.longitude.toStringAsFixed(6)}',
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                Listener(
                  key: _pickerKey,
                  onPointerSignal: _handlePickerPointerSignal,
                  child: FlutterMap(
                    mapController: _pickerController,
                    options: MapOptions(
                      initialCenter: const LatLng(28.69, 77.209),
                      initialZoom: 14,
                      minZoom: 3,
                      maxZoom: mapViewOptions[_selectedMapView]!.maxZoom
                          .toDouble(),
                      interactionOptions: InteractionOptions(
                        flags:
                            InteractiveFlag.drag |
                            InteractiveFlag.flingAnimation |
                            InteractiveFlag.pinchMove |
                            InteractiveFlag.pinchZoom |
                            InteractiveFlag.doubleTapZoom,
                        cursorKeyboardRotationOptions:
                            CursorKeyboardRotationOptions.disabled(),
                        keyboardOptions: const KeyboardOptions.disabled(),
                      ),
                      onTap: (_, point) {
                        setState(() => _pickedLocation = point);
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            mapViewOptions[_selectedMapView]!.urlTemplate,
                        userAgentPackageName: 'com.example.campuschonicles',
                        maxZoom: mapViewOptions[_selectedMapView]!.maxZoom
                            .toDouble(),
                        maxNativeZoom:
                            mapViewOptions[_selectedMapView]!.maxZoom,
                        panBuffer: 2,
                        keepBuffer: 2,
                        tileProvider: NetworkTileProvider(
                          abortObsoleteRequests: true,
                        ),
                      ),
                      AttributionInfoButton(
                        text: mapViewOptions[_selectedMapView]!.attribution,
                      ),
                      MarkerLayer(
                        markers: [
                          if (_pickedLocation != null)
                            Marker(
                              point: _pickedLocation!,
                              width: 44,
                              height: 44,
                              child: GestureDetector(
                                onPanUpdate: _movePickedPin,
                                child: const Icon(
                                  Icons.location_pin,
                                  size: 44,
                                  color: Colors.orange,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'picker_layers',
                        tooltip: 'Map layers',
                        onPressed: _openPickerLayersMenu,
                        child: const Icon(Icons.layers),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'picker_zoom_in',
                        onPressed: () => _zoomPicker(1),
                        child: const Icon(Icons.add),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'picker_zoom_out',
                        onPressed: () => _zoomPicker(-1),
                        child: const Icon(Icons.remove),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
