import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

class PlaceEndpoint extends Endpoint {
  static final Map<String, DateTime> _lastSubmissionByDevice = {};

  Future<List<Place>> getPlaces(Session session) async {
    var places = await Place.db.find(
      session,
      where: (t) => t.status.equals('approved'),
    );

    if (places.isEmpty) {
      final now = DateTime.utc(2026, 1, 1);
      final samples = [
        Place(title: '[Sample] North Campus Point 1', story: '[Sample placeholder] Story text is intentionally not a factual history entry.', source: '[Placeholder] Add a checked source before publishing.', latitude: 28.6869, longitude: 77.2099, radiusMeters: 75, isCommunity: false, status: 'approved', createdAt: now),
        Place(title: '[Sample] North Campus Point 2', story: '[Sample placeholder] Story text is intentionally not a factual history entry.', source: '[Placeholder] Add a checked source before publishing.', latitude: 28.6901, longitude: 77.2124, radiusMeters: 75, isCommunity: false, status: 'approved', createdAt: now),
        Place(title: '[Sample] North Campus Point 3', story: '[Sample placeholder] Story text is intentionally not a factual history entry.', source: '[Placeholder] Add a checked source before publishing.', latitude: 28.6928, longitude: 77.2078, radiusMeters: 75, isCommunity: false, status: 'approved', createdAt: now),
        Place(title: '[Sample] North Campus Point 4', story: '[Sample placeholder] Story text is intentionally not a factual history entry.', source: '[Placeholder] Add a checked source before publishing.', latitude: 28.6884, longitude: 77.2160, radiusMeters: 75, isCommunity: false, status: 'approved', createdAt: now),
        Place(title: '[Sample] North Campus Point 5', story: '[Sample placeholder] Story text is intentionally not a factual history entry.', source: '[Placeholder] Add a checked source before publishing.', latitude: 28.6952, longitude: 77.2141, radiusMeters: 75, isCommunity: false, status: 'approved', createdAt: now),
        Place(title: '[Sample] North Campus Point 6', story: '[Sample placeholder] Story text is intentionally not a factual history entry.', source: '[Placeholder] Add a checked source before publishing.', latitude: 28.6838, longitude: 77.2057, radiusMeters: 75, isCommunity: false, status: 'approved', createdAt: now),
      ];
      for (final place in samples) {
        await Place.db.insertRow(session, place);
      }
      places = await Place.db.find(
        session,
        where: (t) => t.status.equals('approved'),
      );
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
    String deviceId,
  ) async {
    final cleanTitle = title.trim();
    final cleanStory = story.trim();
    final cleanSource = source.trim();
    if (cleanTitle.isEmpty) throw ArgumentError('Title is required.');
    if (cleanStory.isEmpty) throw ArgumentError('Story is required.');
    if (cleanSource.isEmpty) throw ArgumentError('Source is required.');
    if (cleanTitle.length > 100) {
      throw ArgumentError('Title must be 100 characters or fewer.');
    }
    if (cleanStory.length > 3000) {
      throw ArgumentError('Story must be 3000 characters or fewer.');
    }
    if (cleanSource.length > 500) {
      throw ArgumentError('Source must be 500 characters or fewer.');
    }
    if (latitude < 28.66 || latitude > 28.71 ||
        longitude < 77.18 || longitude > 77.23) {
      throw ArgumentError(
        'Location must be inside the Delhi University North Campus area.',
      );
    }
    final combined = '$cleanTitle\n$cleanStory\n$cleanSource'.toLowerCase();
    if (RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}', caseSensitive: false)
        .hasMatch(combined)) {
      throw ArgumentError('Email addresses are not allowed.');
    }
    if (RegExp(r'(?:\+?\d[\d\s\-()]{8,}\d)').hasMatch(combined)) {
      throw ArgumentError('Phone numbers are not allowed.');
    }
    for (final word in ['spamword1', 'blockedword']) {
      if (combined.contains(word)) {
        throw ArgumentError('The submission contains blocked text.');
      }
    }
    final cleanDeviceId = deviceId.trim();
    if (cleanDeviceId.isEmpty) {
      throw ArgumentError('Device identifier is required.');
    }
    final previous = _lastSubmissionByDevice[cleanDeviceId];
    if (previous != null &&
        DateTime.now().difference(previous).inMinutes < 1) {
      throw ArgumentError(
        'Please wait one minute before submitting another story.',
      );
    }
    _lastSubmissionByDevice[cleanDeviceId] = DateTime.now();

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
        status: 'pending',
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  void _checkAdmin(Session session, String passcode) {
    if (passcode != session.passwords['adminPasscode']) {
      throw Exception('Invalid admin passcode.');
    }
  }

  Future<List<Place>> getPendingPlaces(
    Session session,
    String passcode,
  ) async {
    _checkAdmin(session, passcode);
    return Place.db.find(
      session,
      where: (t) => t.status.equals('pending'),
    );
  }

  Future<Place> approvePlace(
    Session session,
    String passcode,
    int placeId,
  ) async {
    _checkAdmin(session, passcode);
    final place = await Place.db.findById(session, placeId);
    if (place == null) throw Exception('Story not found.');
    return Place.db.updateRow(
      session,
      place.copyWith(status: 'approved'),
    );
  }

  Future<Place> rejectPlace(
    Session session,
    String passcode,
    int placeId,
  ) async {
    _checkAdmin(session, passcode);
    final place = await Place.db.findById(session, placeId);
    if (place == null) throw Exception('Story not found.');
    return Place.db.updateRow(
      session,
      place.copyWith(status: 'rejected'),
    );
  }
}
