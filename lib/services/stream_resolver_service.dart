import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/radio_station.dart';
import 'radio_browser_service.dart';

/// Result of checking a station's stream URL
class StreamCheckResult {
  final bool isWorking;
  final int? statusCode;
  final String? resolvedUrl;
  final Duration latency;
  final String? errorMessage;
  final bool wasUpdated;

  const StreamCheckResult({
    required this.isWorking,
    this.statusCode,
    this.resolvedUrl,
    required this.latency,
    this.errorMessage,
    this.wasUpdated = false,
  });

  @override
  String toString() =>
      'StreamCheckResult(isWorking: $isWorking, code: $statusCode, updated: $wasUpdated)';
}

/// Service that validates stream URLs via fast HTTP probes and automatically
/// resolves working replacement streams from RadioBrowser if a stream is dead or outdated.
class StreamResolverService {
  final RadioBrowserService _browserService;
  final http.Client _client;

  StreamResolverService({
    RadioBrowserService? browserService,
    http.Client? client,
  })  : _browserService = browserService ?? RadioBrowserService(),
        _client = client ?? http.Client();

  static const Duration defaultProbeTimeout = Duration(milliseconds: 3500);

  /// Tests whether a stream URL is reachable and actively serving audio data.
  /// Uses HTTP GET with a Range header (first 256 bytes) or HEAD to avoid downloading the stream.
  Future<StreamCheckResult> checkStreamUrl(
    String streamUrl, {
    Duration timeout = defaultProbeTimeout,
  }) async {
    final trimmed = streamUrl.trim();
    if (trimmed.isEmpty) {
      return const StreamCheckResult(
        isWorking: false,
        latency: Duration.zero,
        errorMessage: 'Stream-URL ist leer',
      );
    }

    final stopwatch = Stopwatch()..start();
    try {
      final uri = Uri.parse(trimmed);

      // Attempt 1: GET with Range header (ideal for Icecast/Shoutcast/HLS streams)
      final request = http.Request('GET', uri);
      request.headers['User-Agent'] = 'SuisseRadioApp/1.0';
      request.headers['Range'] = 'bytes=0-255';
      request.headers['Icy-MetaData'] = '1';

      final streamedResponse = await _client.send(request).timeout(timeout);
      stopwatch.stop();

      final code = streamedResponse.statusCode;
      // Close stream response immediately so socket does not leak
      unawaited(streamedResponse.stream.listen((_) {}).cancel());

      // 200 OK, 206 Partial Content are working streams.
      // Many shoutcast servers also respond with 200 or 302/301 redirects.
      final isSuccess = (code >= 200 && code < 400);

      if (isSuccess) {
        return StreamCheckResult(
          isWorking: true,
          statusCode: code,
          latency: stopwatch.elapsed,
          resolvedUrl: streamedResponse.headers['location'] ?? trimmed,
        );
      } else {
        return StreamCheckResult(
          isWorking: false,
          statusCode: code,
          latency: stopwatch.elapsed,
          errorMessage: 'Server meldet HTTP Status $code',
        );
      }
    } on TimeoutException {
      stopwatch.stop();
      return StreamCheckResult(
        isWorking: false,
        latency: stopwatch.elapsed,
        errorMessage: 'Verbindungs-Timeout nach ${timeout.inSeconds}s',
      );
    } on SocketException catch (e) {
      stopwatch.stop();
      return StreamCheckResult(
        isWorking: false,
        latency: stopwatch.elapsed,
        errorMessage: 'Netzwerkfehler: ${e.message}',
      );
    } catch (e) {
      stopwatch.stop();
      return StreamCheckResult(
        isWorking: false,
        latency: stopwatch.elapsed,
        errorMessage: e.toString(),
      );
    }
  }

  /// Verifies a station's stream URL. If the URL is dead, it queries the
  /// RadioBrowser database to discover a fresh and working streaming URL.
  Future<StreamCheckResult> verifyOrResolveStation(
    RadioStation station, {
    Duration timeout = defaultProbeTimeout,
  }) async {
    // 1. First probe current URL
    final initialCheck = await checkStreamUrl(station.streamUrl, timeout: timeout);
    if (initialCheck.isWorking) {
      return initialCheck;
    }

    // 2. If not working, attempt to resolve via RadioBrowser
    final newUrl = await findWorkingStreamUrl(
      stationName: station.name,
      stationUuid: station.id,
      currentUrl: station.streamUrl,
    );

    if (newUrl != null && newUrl.isNotEmpty && newUrl != station.streamUrl) {
      // Re-verify new candidate URL
      final newCheck = await checkStreamUrl(newUrl, timeout: timeout);
      if (newCheck.isWorking) {
        return StreamCheckResult(
          isWorking: true,
          statusCode: newCheck.statusCode,
          latency: newCheck.latency,
          resolvedUrl: newUrl,
          wasUpdated: true,
        );
      }
    }

    // Still failed
    return initialCheck;
  }

  /// Looks up replacement stream URLs for a station by name or UUID from RadioBrowser.
  Future<String?> findWorkingStreamUrl({
    required String stationName,
    String? stationUuid,
    String? currentUrl,
  }) async {
    return await _browserService.findAlternativeStreamUrl(
      stationName: stationName,
      stationUuid: stationUuid,
      excludeUrl: currentUrl,
    );
  }
}
