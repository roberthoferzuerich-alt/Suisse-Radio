import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';

class RadioStation {
  final String id;
  final String name;
  final String frequency;
  final String city;
  final String streamUrl;
  final String? logoUrl;
  final Color logoColor;
  final String logoText;
  final int listenerCount;
  final bool isTop20;

  const RadioStation({
    required this.id,
    required this.name,
    required this.frequency,
    required this.city,
    required this.streamUrl,
    this.logoUrl,
    required this.logoColor,
    required this.logoText,
    this.listenerCount = 0,
    this.isTop20 = false,
  });

  /// Formatted listener count e.g. "12K", "8.7K", "500"
  String get formattedListenerCount {
    if (listenerCount >= 1000) {
      final k = listenerCount / 1000.0;
      if (listenerCount % 1000 == 0) {
        return '${k.toInt()}K';
      } else {
        return '${k.toStringAsFixed(1)}K';
      }
    }
    return listenerCount.toString();
  }

  /// Converts this [RadioStation] into a [MediaItem] for audio_service.
  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      title: name,
      artist: city,
      album: frequency,
      artUri: (logoUrl != null && logoUrl!.isNotEmpty)
          ? Uri.parse(logoUrl!)
          : null,
    );
  }

  factory RadioStation.fromJson(Map<String, dynamic> json) {
    return RadioStation(
      id: json['id'] as String,
      name: json['name'] as String,
      streamUrl: json['streamUrl'] as String,
      frequency: json['frequency'] as String? ?? '',
      city: json['city'] as String? ?? '',
      logoUrl: json['logoUrl'] as String?,
      logoColor: Color(json['logoColor'] as int),
      logoText: json['logoText'] as String? ?? '',
      listenerCount: json['listenerCount'] as int? ?? 0,
      // sqflite doesn't have a boolean type, so we use 0 and 1
      isTop20: (json['isTop20'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'streamUrl': streamUrl,
      'frequency': frequency,
      'city': city,
      'logoUrl': logoUrl,
      'logoColor': logoColor.toARGB32(),
      'logoText': logoText,
      'listenerCount': listenerCount,
      // sqflite doesn't have a boolean type, so we use 0 and 1
      'isTop20': isTop20 ? 1 : 0,
    };
  }

  RadioStation copyWith({
    String? id,
    String? name,
    String? frequency,
    String? city,
    String? streamUrl,
    String? logoUrl,
    Color? logoColor,
    String? logoText,
    int? listenerCount,
    bool? isTop20,
  }) {
    return RadioStation(
      id: id ?? this.id,
      name: name ?? this.name,
      frequency: frequency ?? this.frequency,
      city: city ?? this.city,
      streamUrl: streamUrl ?? this.streamUrl,
      logoUrl: logoUrl ?? this.logoUrl,
      logoColor: logoColor ?? this.logoColor,
      logoText: logoText ?? this.logoText,
      listenerCount: listenerCount ?? this.listenerCount,
      isTop20: isTop20 ?? this.isTop20,
    );
  }
}
