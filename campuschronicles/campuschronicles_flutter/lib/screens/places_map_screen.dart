import 'package:campuschronicles_client/campuschronicles_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../client.dart';

class PlacesMapScreen extends StatefulWidget {
  const PlacesMapScreen({super.key});

  @override
  State<PlacesMapScreen> createState() => _PlacesMapScreenState();
}

class _PlacesMapScreenState extends State<PlacesMapScreen> {
  late final Future<List<Place>> _placesFuture;

  @override
  void initState() {
    super.initState();
    _placesFuture = client.place.getPlaces();
  }

  void _showPlace(Place place) {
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
    );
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
        return FlutterMap(
          options: const MapOptions(
            initialCenter: LatLng(28.69, 77.209),
            initialZoom: 14,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.campuschonicles',
            ),
            MarkerLayer(
              markers: places
                  .map(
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
                  )
                  .toList(),
            ),
          ],
        );
      },
    );
  }
}
