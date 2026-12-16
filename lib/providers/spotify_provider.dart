import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const spotifyClientId = '9f0223e26df5417c93dda5481b04b6f2';
const spotifyRedirectUri = 'dailyhub-login://callback';
const spotifyScopes = [
  'user-read-currently-playing',
  'user-modify-playback-state',
];
const _configuration = AuthorizationServiceConfiguration(
  authorizationEndpoint: 'https://accounts.spotify.com/authorize',
  tokenEndpoint: 'https://accounts.spotify.com/api/token',
);

class SpotifyTrack {
  const SpotifyTrack({
    required this.title,
    required this.artist,
    required this.isPlaying,
    required this.duration,
    required this.progress,
    this.artworkUrl,
  });
  final String title, artist;
  final bool isPlaying;
  final Duration duration, progress;
  final String? artworkUrl;
}

class SpotifySearchResult {
  const SpotifySearchResult({
    required this.title,
    required this.artist,
    required this.uri,
    this.artworkUrl,
    this.isPlayable = true,
  });
  final String title, artist, uri;
  final String? artworkUrl;
  final bool isPlayable;
}

class SpotifySession {
  const SpotifySession({required this.connected, this.track, this.message});
  final bool connected;
  final SpotifyTrack? track;
  final String? message;
}

final spotifyProvider =
    AsyncNotifierProvider<SpotifyController, SpotifySession>(
      SpotifyController.new,
    );

class SpotifyController extends AsyncNotifier<SpotifySession> {
  final _auth = const FlutterAppAuth();
  final _storage = const FlutterSecureStorage();
  DateTime? _lastFetch;
  bool _quotaBlocked = false;

  @override
  Future<SpotifySession> build() async {
    if (kIsWeb) {
      return const SpotifySession(
        connected: false,
        message: 'Spotify connection is available in the Android and iOS app.',
      );
    }
    final refresh = await _storage.read(key: 'spotify_refresh_token');
    if (refresh == null) return const SpotifySession(connected: false);
    try {
      return await _fetch();
    } catch (error) {
      return SpotifySession(connected: true, message: _message(error));
    }
  }

  Future<void> connect() async {
    if (kIsWeb) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await _auth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          spotifyClientId,
          spotifyRedirectUri,
          serviceConfiguration: _configuration,
          scopes: spotifyScopes,
        ),
      );
      if (result.accessToken == null) {
        throw StateError('Spotify sign-in did not return an access token.');
      }
      await _saveTokens(
        result.accessToken!,
        result.refreshToken,
        result.accessTokenExpirationDateTime,
      );
      _quotaBlocked = false;
      return _fetch();
    });
  }

  Future<void> refresh() async {
    if (_quotaBlocked) return;
    if (_lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < const Duration(seconds: 20)) {
      return;
    }
    final previous = state.asData?.value;
    try {
      state = AsyncData(await _fetch());
    } catch (error) {
      if (previous != null) {
        state = AsyncData(
          SpotifySession(
            connected: previous.connected,
            track: previous.track,
            message: _message(error),
          ),
        );
      } else {
        state = AsyncError(error, StackTrace.current);
      }
    }
  }

  Future<void> control(String action) async {
    if (!const ['play', 'pause', 'next', 'previous'].contains(action)) return;
    final previous = state.asData?.value;
    try {
      final method = action == 'play' || action == 'pause' ? 'PUT' : 'POST';
      final path = '/v1/me/player/$action';
      final response = await _request(method, path);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError(
          'Spotify playback command failed (${response.statusCode}).',
        );
      }
      _lastFetch = null;
      SpotifySession? updated;
      for (final delay in const [
        Duration(milliseconds: 650),
        Duration(milliseconds: 900),
        Duration(milliseconds: 1500),
      ]) {
        await Future<void>.delayed(delay);
        updated = await _fetch();
        if (action != 'next' && action != 'previous') break;
        final oldTrack = previous?.track;
        final newTrack = updated.track;
        if (oldTrack == null ||
            newTrack == null ||
            oldTrack.title != newTrack.title ||
            oldTrack.artist != newTrack.artist) {
          break;
        }
      }
      state = AsyncData(updated!);
    } catch (error) {
      if (previous != null) {
        state = AsyncData(
          SpotifySession(
            connected: previous.connected,
            track: previous.track,
            message: _message(error),
          ),
        );
      } else {
        state = AsyncError(error, StackTrace.current);
      }
    }
  }

  Future<List<SpotifySearchResult>> search(String query) async {
    final cleaned = query.trim();
    if (cleaned.isEmpty) return [];
    final response = await _request(
      'GET',
      '/v1/search',
      query: {
        'q': cleaned.length > 250 ? cleaned.substring(0, 250) : cleaned,
        'type': 'track',
        'limit': '10',
      },
    );
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final tracks = data['tracks'] as Map<String, dynamic>?;
    final items = tracks?['items'] as List<dynamic>? ?? [];
    return items
        .map((item) {
          final track = item as Map<String, dynamic>;
          final artists = (track['artists'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();
          final album = track['album'] as Map<String, dynamic>?;
          final images = (album?['images'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();
          return SpotifySearchResult(
            title: track['name'] as String? ?? 'Unknown track',
            artist: artists
                .map((artist) => artist['name'] as String? ?? '')
                .where((name) => name.isNotEmpty)
                .join(', '),
            uri: track['uri'] as String? ?? '',
            artworkUrl: images.isEmpty ? null : images.first['url'] as String?,
            isPlayable: track['is_playable'] as bool? ?? true,
          );
        })
        .where((track) => track.uri.isNotEmpty)
        .toList();
  }

  Future<void> playTrack(String uri) async {
    if (!uri.startsWith('spotify:track:')) {
      throw StateError('This search result cannot be played.');
    }
    final response = await _request(
      'PUT',
      '/v1/me/player/play',
      body: jsonEncode({
        'uris': [uri],
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Spotify could not start this song.');
    }
    _lastFetch = null;
    await Future<void>.delayed(const Duration(milliseconds: 550));
    await refresh();
  }

  Future<void> disconnect() async {
    await _storage.delete(key: 'spotify_access_token');
    await _storage.delete(key: 'spotify_refresh_token');
    await _storage.delete(key: 'spotify_expiry');
    _lastFetch = null;
    _quotaBlocked = false;
    state = const AsyncData(SpotifySession(connected: false));
  }

  Future<void> _saveTokens(
    String access,
    String? refresh,
    DateTime? expires,
  ) async {
    await _storage.write(key: 'spotify_access_token', value: access);
    if (refresh != null) {
      await _storage.write(key: 'spotify_refresh_token', value: refresh);
    }
    if (expires != null) {
      await _storage.write(
        key: 'spotify_expiry',
        value: expires.millisecondsSinceEpoch.toString(),
      );
    }
  }

  Future<String> _token({bool forceRefresh = false}) async {
    final access = await _storage.read(key: 'spotify_access_token');
    final expiry =
        int.tryParse(await _storage.read(key: 'spotify_expiry') ?? '0') ?? 0;
    if (!forceRefresh &&
        access != null &&
        DateTime.now().millisecondsSinceEpoch < expiry - 60000) {
      return access;
    }
    final refresh = await _storage.read(key: 'spotify_refresh_token');
    if (refresh == null) throw StateError('Connect Spotify to continue.');
    try {
      final result = await _auth.token(
        TokenRequest(
          spotifyClientId,
          spotifyRedirectUri,
          refreshToken: refresh,
          serviceConfiguration: _configuration,
        ),
      );
      if (result.accessToken == null) {
        throw StateError('Spotify session expired. Connect again.');
      }
      await _saveTokens(
        result.accessToken!,
        result.refreshToken ?? refresh,
        result.accessTokenExpirationDateTime,
      );
      return result.accessToken!;
    } catch (error) {
      throw StateError(
        'Could not renew the Spotify session. Check your connection and try again. ${_message(error)}',
      );
    }
  }

  Future<http.Response> _request(
    String method,
    String path, {
    bool retriedAuth = false,
    bool retriedRate = false,
    Map<String, String>? query,
    String? body,
  }) async {
    if (_quotaBlocked) {
      throw StateError('Spotify request quota reached. Try again later.');
    }
    final token = await _token(forceRefresh: retriedAuth);
    final uri = Uri.https('api.spotify.com', path, query);
    final headers = {
      'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };
    final response = switch (method) {
      'PUT' =>
        await http
            .put(uri, headers: headers, body: body)
            .timeout(const Duration(seconds: 12)),
      'POST' =>
        await http
            .post(uri, headers: headers, body: body)
            .timeout(const Duration(seconds: 12)),
      _ =>
        await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 12)),
    };
    if (response.statusCode == 401 && !retriedAuth) {
      return _request(
        method,
        path,
        retriedAuth: true,
        query: query,
        body: body,
      );
    }
    if (response.statusCode == 403) {
      throw StateError(
        'Spotify denied access. Check the Personal app user list, owner Premium status, permissions, and playback Premium status.',
      );
    }
    if (response.statusCode == 429) {
      final errorBody = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body) as Map<String, dynamic>;
      final error = errorBody['error'];
      final reason = error is Map<String, dynamic>
          ? error['reason']
          : errorBody['reason'];
      if (reason == 'QUOTA_EXCEEDED') {
        _quotaBlocked = true;
        throw StateError(
          'Spotify request quota reached. Automatic requests are paused.',
        );
      }
      final delay = int.tryParse(response.headers['retry-after'] ?? '') ?? 1;
      if (!retriedRate && delay <= 5) {
        await Future<void>.delayed(Duration(seconds: delay.clamp(1, 5)));
        return _request(
          method,
          path,
          retriedAuth: retriedAuth,
          retriedRate: true,
          query: query,
          body: body,
        );
      }
      throw StateError('Spotify is rate limiting requests. Try again later.');
    }
    if (response.statusCode == 404 && path.startsWith('/v1/me/player')) {
      throw StateError(
        'No active Spotify device. Open Spotify and start a song first.',
      );
    }
    if (response.statusCode >= 400) {
      throw StateError(
        'Spotify request failed (${response.statusCode}). Try again.',
      );
    }
    return response;
  }

  Future<SpotifySession> _fetch() async {
    final response = await _request('GET', '/v1/me/player/currently-playing');
    _lastFetch = DateTime.now();
    if (response.statusCode == 204 || response.body.isEmpty) {
      return const SpotifySession(
        connected: true,
        message:
            'Nothing is playing right now. Open Spotify and start a track.',
      );
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final item = data['item'] as Map<String, dynamic>?;
    if (item == null) {
      return const SpotifySession(
        connected: true,
        message: 'No track details are available.',
      );
    }
    final artists = (item['artists'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final album = item['album'] as Map<String, dynamic>?;
    final images = (album?['images'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    return SpotifySession(
      connected: true,
      track: SpotifyTrack(
        title: item['name'] as String? ?? 'Unknown track',
        artist: artists
            .map((artist) => artist['name'] as String? ?? '')
            .where((name) => name.isNotEmpty)
            .join(', '),
        isPlaying: data['is_playing'] as bool? ?? false,
        duration: Duration(
          milliseconds: (item['duration_ms'] as num?)?.toInt() ?? 0,
        ),
        progress: Duration(
          milliseconds: (data['progress_ms'] as num?)?.toInt() ?? 0,
        ),
        artworkUrl: images.isEmpty ? null : images.first['url'] as String?,
      ),
    );
  }

  String _message(Object error) =>
      error.toString().replaceFirst('Bad state: ', '');
}
