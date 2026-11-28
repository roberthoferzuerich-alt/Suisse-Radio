import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:suisse_radio/models/radio_station.dart';
import 'package:suisse_radio/services/stream_resolver_service.dart';

void main() {
  group('StreamResolverService Tests', () {
    test('checkStreamUrl returns isWorking true on 200/206 with audio stream', () async {
      final mockClient = MockClient((request) async {
        return http.Response('fake-audio-chunk', 200, headers: {
          'content-type': 'audio/mpeg',
        });
      });

      final resolver = StreamResolverService(client: mockClient);
      final result = await resolver.checkStreamUrl('https://stream.example.com/live.mp3');

      expect(result.isWorking, isTrue);
      expect(result.statusCode, 200);
      expect(result.resolvedUrl, 'https://stream.example.com/live.mp3');
    });

    test('checkStreamUrl handles 404 or 500 error gracefully', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Not Found', 404);
      });

      final resolver = StreamResolverService(client: mockClient);
      final result = await resolver.checkStreamUrl('https://stream.example.com/dead.mp3');

      expect(result.isWorking, isFalse);
      expect(result.statusCode, 404);
      expect(result.errorMessage, contains('404'));
    });

    test('checkStreamUrl returns error on empty URL', () async {
      final resolver = StreamResolverService();
      final result = await resolver.checkStreamUrl('   ');

      expect(result.isWorking, isFalse);
      expect(result.errorMessage, contains('leer'));
    });

    test('verifyOrResolveStation returns initial check if station is already working', () async {
      final mockClient = MockClient((request) async {
        return http.Response('audio-data', 200);
      });

      final resolver = StreamResolverService(client: mockClient);
      const station = RadioStation(
        id: 'srf3',
        name: 'SRF 3',
        frequency: '105.6 FM',
        city: 'Basel',
        streamUrl: 'https://stream.srg-ssr.ch/live',
        logoColor: Colors.blue,
        logoText: 'SRF3',
      );

      final result = await resolver.verifyOrResolveStation(station);
      expect(result.isWorking, isTrue);
      expect(result.wasUpdated, isFalse);
    });
  });
}
