import 'package:flutter/material.dart';

class Playlist {
  final String id;
  final String name;
  final String description;
  final List<String> stationIds;
  final int colorValue;
  final DateTime createdAt;

  const Playlist({
    required this.id,
    required this.name,
    this.description = '',
    required this.stationIds,
    required this.colorValue,
    required this.createdAt,
  });

  Color get color => Color(colorValue);

  Playlist copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? stationIds,
    int? colorValue,
    DateTime? createdAt,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      stationIds: stationIds ?? this.stationIds,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'stationIds': stationIds,
      'colorValue': colorValue,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      stationIds: (json['stationIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      colorValue: json['colorValue'] as int? ?? 0xFF1565C0,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
