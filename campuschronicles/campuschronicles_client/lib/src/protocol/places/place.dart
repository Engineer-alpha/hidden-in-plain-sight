/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class Place
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Place._({
    this.id,
    required this.title,
    required this.story,
    required this.source,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    this.photoPath,
    this.audioPath,
    this.isCommunity,
    required this.status,
    required this.createdAt,
  });

  factory Place({
    int? id,
    required String title,
    required String story,
    required String source,
    required double latitude,
    required double longitude,
    required int radiusMeters,
    String? photoPath,
    String? audioPath,
    bool? isCommunity,
    required String status,
    required DateTime createdAt,
  }) = _PlaceImpl;

  factory Place.fromJson(Map<String, dynamic> jsonSerialization) {
    return Place(
      id: jsonSerialization['id'] as int?,
      title: jsonSerialization['title'] as String,
      story: jsonSerialization['story'] as String,
      source: jsonSerialization['source'] as String,
      latitude: (jsonSerialization['latitude'] as num).toDouble(),
      longitude: (jsonSerialization['longitude'] as num).toDouble(),
      radiusMeters: jsonSerialization['radiusMeters'] as int,
      photoPath: jsonSerialization['photoPath'] as String?,
      audioPath: jsonSerialization['audioPath'] as String?,
      isCommunity: jsonSerialization['isCommunity'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['isCommunity']),
      status: jsonSerialization['status'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  String title;

  String story;

  String source;

  double latitude;

  double longitude;

  int radiusMeters;

  String? photoPath;

  String? audioPath;

  bool? isCommunity;

  String status;

  DateTime createdAt;

  /// Returns a shallow copy of this [Place]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Place copyWith({
    int? id,
    String? title,
    String? story,
    String? source,
    double? latitude,
    double? longitude,
    int? radiusMeters,
    String? photoPath,
    String? audioPath,
    bool? isCommunity,
    String? status,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Place',
      if (id != null) 'id': id,
      'title': title,
      'story': story,
      'source': source,
      'latitude': latitude,
      'longitude': longitude,
      'radiusMeters': radiusMeters,
      if (photoPath != null) 'photoPath': photoPath,
      if (audioPath != null) 'audioPath': audioPath,
      if (isCommunity != null) 'isCommunity': isCommunity,
      'status': status,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Place',
      if (id != null) 'id': id,
      'title': title,
      'story': story,
      'source': source,
      'latitude': latitude,
      'longitude': longitude,
      'radiusMeters': radiusMeters,
      if (photoPath != null) 'photoPath': photoPath,
      if (audioPath != null) 'audioPath': audioPath,
      if (isCommunity != null) 'isCommunity': isCommunity,
      'status': status,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PlaceImpl extends Place {
  _PlaceImpl({
    int? id,
    required String title,
    required String story,
    required String source,
    required double latitude,
    required double longitude,
    required int radiusMeters,
    String? photoPath,
    String? audioPath,
    bool? isCommunity,
    required String status,
    required DateTime createdAt,
  }) : super._(
         id: id,
         title: title,
         story: story,
         source: source,
         latitude: latitude,
         longitude: longitude,
         radiusMeters: radiusMeters,
         photoPath: photoPath,
         audioPath: audioPath,
         isCommunity: isCommunity,
         status: status,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Place]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Place copyWith({
    Object? id = _Undefined,
    String? title,
    String? story,
    String? source,
    double? latitude,
    double? longitude,
    int? radiusMeters,
    Object? photoPath = _Undefined,
    Object? audioPath = _Undefined,
    Object? isCommunity = _Undefined,
    String? status,
    DateTime? createdAt,
  }) {
    return Place(
      id: id is int? ? id : this.id,
      title: title ?? this.title,
      story: story ?? this.story,
      source: source ?? this.source,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      photoPath: photoPath is String? ? photoPath : this.photoPath,
      audioPath: audioPath is String? ? audioPath : this.audioPath,
      isCommunity: isCommunity is bool? ? isCommunity : this.isCommunity,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
