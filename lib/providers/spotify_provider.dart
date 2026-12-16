import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  SpotifyTrack copyWith({bool? isPlaying, Duration? progress}) => SpotifyTrack(
    title: title,
    artist: artist,
    isPlaying: isPlaying ?? this.isPlaying,
    duration: duration,
    progress: progress ?? this.progress,
    artworkUrl: artworkUrl,
  );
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

const _mockTracks = [
  SpotifyTrack(
    title: 'Midnight City',
    artist: 'M83',
    isPlaying: true,
    duration: Duration(minutes: 4, seconds: 3),
    progress: Duration(minutes: 1, seconds: 28),
  ),
  SpotifyTrack(
    title: 'Blinding Lights',
    artist: 'The Weeknd',
    isPlaying: true,
    duration: Duration(minutes: 3, seconds: 20),
    progress: Duration(seconds: 45),
  ),
  SpotifyTrack(
    title: 'Nightcall',
    artist: 'Kavinsky',
    isPlaying: true,
    duration: Duration(minutes: 4, seconds: 18),
    progress: Duration(minutes: 1, seconds: 12),
  ),
];

final spotifyProvider =
    AsyncNotifierProvider<SpotifyController, SpotifySession>(
      SpotifyController.new,
    );

class SpotifyController extends AsyncNotifier<SpotifySession> {
  int _index = 0;

  @override
  Future<SpotifySession> build() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    return SpotifySession(connected: true, track: _mockTracks[_index]);
  }

  Future<void> connect() async {
    state = const AsyncLoading();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    state = AsyncData(
      SpotifySession(connected: true, track: _mockTracks[_index]),
    );
  }

  Future<void> refresh() async {
    final current = state.asData?.value;
    if (current?.connected != true) return;
    state = AsyncData(
      SpotifySession(connected: true, track: current?.track ?? _mockTracks[_index]),
    );
  }

  Future<void> control(String action) async {
    final current = state.asData?.value;
    if (current?.connected != true) return;
    final track = current?.track;
    switch (action) {
      case 'next':
        _index = (_index + 1) % _mockTracks.length;
        state = AsyncData(
          SpotifySession(connected: true, track: _mockTracks[_index]),
        );
      case 'previous':
        _index = (_index - 1 + _mockTracks.length) % _mockTracks.length;
        state = AsyncData(
          SpotifySession(connected: true, track: _mockTracks[_index]),
        );
      case 'pause':
        if (track != null) {
          state = AsyncData(
            SpotifySession(
              connected: true,
              track: track.copyWith(isPlaying: false),
            ),
          );
        }
      case 'play':
        if (track != null) {
          state = AsyncData(
            SpotifySession(
              connected: true,
              track: track.copyWith(isPlaying: true),
            ),
          );
        }
    }
  }

  Future<List<SpotifySearchResult>> search(String query) async {
    final q = query.trim().toLowerCase();
    final results = [
      for (var i = 0; i < _mockTracks.length; i++)
        SpotifySearchResult(
          title: _mockTracks[i].title,
          artist: _mockTracks[i].artist,
          uri: 'spotify:track:mock_$i',
        ),
    ];
    if (q.isEmpty) return results;
    return results
        .where(
          (r) =>
              r.title.toLowerCase().contains(q) ||
              r.artist.toLowerCase().contains(q),
        )
        .toList();
  }

  Future<void> playTrack(String uri) async {
    final idx = int.tryParse(uri.replaceFirst('spotify:track:mock_', ''));
    if (idx != null && idx >= 0 && idx < _mockTracks.length) {
      _index = idx;
    }
    state = AsyncData(
      SpotifySession(connected: true, track: _mockTracks[_index]),
    );
  }

  Future<void> disconnect() async {
    state = const AsyncData(SpotifySession(connected: false));
  }
}
