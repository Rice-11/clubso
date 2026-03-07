import 'package:flutter/foundation.dart';

@immutable
class VenueModel {
  const VenueModel({
    required this.id,
    required this.name,
    this.building,
    this.room,
    this.capacity,
    this.facility,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String? building;
  final String? room;
  final int? capacity;
  final String? facility;
  final bool isAvailable;

  /// e.g. "Tutorial Room A101 · Block A"
  String get displayName =>
      building != null ? '$name · $building' : name;

  /// e.g. "Block A / A101"
  String get locationInfo => [
        if (building != null) building!,
        if (room != null) room!,
      ].join(' / ');

  factory VenueModel.fromJson(Map<String, dynamic> json) {
    return VenueModel(
      id: json['id'] as String,
      name: json['name'] as String,
      building: json['building'] as String?,
      room: json['room'] as String?,
      capacity: json['capacity'] as int?,
      facility: json['facility'] as String?,
      isAvailable: json['is_available'] as bool? ?? true,
    );
  }
}
