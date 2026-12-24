import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

class PlaceEndpoint extends Endpoint {
  Future<List<Place>> getPlaces(Session session) async {
    var places = await Place.db.find(session);

    if (places.isEmpty) {
      final now = DateTime.utc(2026, 1, 1);
      final samples = [
        Place(
          title: '[Sample] North Campus Point 1',
          story:
              '[Sample placeholder] Story text is intentionally not a factual history entry.',
          source: '[Placeholder] Add a checked source before publishing.',
          latitude: 28.6869,
          longitude: 77.2099,
          radiusMeters: 75,
          createdAt: now,
        ),
        Place(
          title: '[Sample] North Campus Point 2',
          story:
              '[Sample placeholder] Story text is intentionally not a factual history entry.',
          source: '[Placeholder] Add a checked source before publishing.',
          latitude: 28.6901,
          longitude: 77.2124,
          radiusMeters: 75,
          createdAt: now,
        ),
        Place(
          title: '[Sample] North Campus Point 3',
          story:
              '[Sample placeholder] Story text is intentionally not a factual history entry.',
          source: '[Placeholder] Add a checked source before publishing.',
          latitude: 28.6928,
          longitude: 77.2078,
          radiusMeters: 75,
          createdAt: now,
        ),
        Place(
          title: '[Sample] North Campus Point 4',
          story:
              '[Sample placeholder] Story text is intentionally not a factual history entry.',
          source: '[Placeholder] Add a checked source before publishing.',
          latitude: 28.6884,
          longitude: 77.2160,
          radiusMeters: 75,
          createdAt: now,
        ),
        Place(
          title: '[Sample] North Campus Point 5',
          story:
              '[Sample placeholder] Story text is intentionally not a factual history entry.',
          source: '[Placeholder] Add a checked source before publishing.',
          latitude: 28.6952,
          longitude: 77.2141,
          radiusMeters: 75,
          createdAt: now,
        ),
        Place(
          title: '[Sample] North Campus Point 6',
          story:
              '[Sample placeholder] Story text is intentionally not a factual history entry.',
          source: '[Placeholder] Add a checked source before publishing.',
          latitude: 28.6838,
          longitude: 77.2057,
          radiusMeters: 75,
          createdAt: now,
        ),
      ];

      for (final place in samples) {
        await Place.db.insertRow(session, place);
      }
      places = await Place.db.find(session);
    }

    return places;
  }

  Future<Place> addStory(
    Session session,
    String title,
    String story,
    String source,
    double latitude,
    double longitude,
  ) async {
    final cleanTitle = title.trim();
    final cleanStory = story.trim();
    final cleanSource = source.trim();

    if (cleanTitle.isEmpty) {
      throw ArgumentError('Title is required.');
    }
    if (cleanStory.isEmpty) {
      throw ArgumentError('Story is required.');
    }
    if (cleanSource.isEmpty) {
      throw ArgumentError('Source is required.');
    }
    if (latitude < -90 || latitude > 90 ||
        longitude < -180 || longitude > 180) {
      throw ArgumentError('Location is outside a valid range.');
    }

    return Place.db.insertRow(
      session,
      Place(
        title: cleanTitle,
        story: cleanStory,
        source: cleanSource,
        latitude: latitude,
        longitude: longitude,
        radiusMeters: 40,
        isCommunity: true,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }
}
