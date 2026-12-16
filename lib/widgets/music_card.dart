import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/app_colors.dart';
import '../providers/spotify_provider.dart';
import '../screens/spotify_search_screen.dart';
import 'premium_surface.dart';
import 'shimmer_skeleton.dart';

class MusicCard extends ConsumerStatefulWidget {
  const MusicCard({super.key});

  @override
  ConsumerState<MusicCard> createState() => _MusicCardState();
}

class _MusicCardState extends ConsumerState<MusicCard> {
  Timer? _ticker;
  Duration _extraElapsed = Duration.zero;
  Duration? _lastBaseProgress;
  String? _lastTrackKey;
  bool _wasPlaying = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_wasPlaying) return;
      setState(() {
        _extraElapsed += const Duration(seconds: 1);
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _time(Duration value) =>
      '${value.inMinutes}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(spotifyProvider);
    final session = state.asData?.value;
    final track = session?.track;

    if (track == null) {
      _wasPlaying = false;
      _extraElapsed = Duration.zero;
      _lastBaseProgress = null;
      _lastTrackKey = null;
    } else {
      final key = '${track.title}|${track.artist}';
      if (_lastTrackKey != key || _lastBaseProgress != track.progress) {
        _lastTrackKey = key;
        _lastBaseProgress = track.progress;
        _extraElapsed = Duration.zero;
      }
      _wasPlaying = track.isPlaying;
    }

    final liveProgress = track == null
        ? Duration.zero
        : (track.progress + _extraElapsed > track.duration &&
                track.duration > Duration.zero)
            ? track.duration
            : track.progress + _extraElapsed;
    return PremiumSurface(
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColors.music
          : const Color(0xFFEDF6F1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.graphic_eq_rounded,
                color: AppColors.mint,
                size: 21,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Music',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              if (session?.connected == true)
                IconButton(
                  tooltip: 'Search Spotify',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SpotifySearchScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.search_rounded, size: 20),
                ),
              if (session?.connected == true)
                IconButton(
                  tooltip: 'Refresh Spotify',
                  onPressed: () => ref.read(spotifyProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              const Text(
                'Spotify',
                style: TextStyle(
                  color: AppColors.mint,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.isLoading)
            const ShimmerSkeleton(
              child: Row(
                children: [
                  ShimmerBox(width: 74, height: 74, borderRadius: 17),
                  SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 140, height: 15, borderRadius: 7),
                        SizedBox(height: 8),
                        ShimmerBox(width: 96, height: 12, borderRadius: 6),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else if (state.hasError) ...[
            Text(
              '${state.error}'.replaceFirst('Bad state: ', ''),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => ref.read(spotifyProvider.notifier).connect(),
              child: const Text('Reconnect Spotify'),
            ),
          ] else if (session?.connected != true) ...[
            Row(
              children: [
                const _AlbumArt(),
                const SizedBox(width: 15),
                const Expanded(
                  child: Text(
                    'Connect to see what’s playing on Spotify.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => ref.read(spotifyProvider.notifier).connect(),
              icon: const Icon(Icons.link_rounded, size: 17),
              label: const Text('Connect Spotify'),
            ),
          ] else if (track == null) ...[
            Row(
              children: [
                const _AlbumArt(),
                const SizedBox(width: 15),
                Expanded(
                  child: Text(
                    session?.message ?? 'Nothing is playing right now.',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => ref.read(spotifyProvider.notifier).disconnect(),
              child: const Text('Disconnect Spotify'),
            ),
          ] else ...[
            if (session?.message != null) ...[
              Text(
                session!.message!,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                _AlbumArt(url: track.artworkUrl),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: track.duration.inMilliseconds == 0
                    ? 0
                    : (liveProgress.inMilliseconds /
                              track.duration.inMilliseconds)
                          .clamp(0, 1),
                minHeight: 4,
                backgroundColor: AppColors.border,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Text(
                  _time(liveProgress),
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
                const Spacer(),
                Text(
                  _time(track.duration),
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Previous track',
                  onPressed: () =>
                      ref.read(spotifyProvider.notifier).control('previous'),
                  icon: const Icon(Icons.skip_previous_rounded, size: 28),
                ),
                const SizedBox(width: 18),
                IconButton(
                  tooltip: track.isPlaying ? 'Pause Spotify' : 'Resume Spotify',
                  onPressed: () => ref
                      .read(spotifyProvider.notifier)
                      .control(track.isPlaying ? 'pause' : 'play'),
                  icon: Icon(
                    track.isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_fill_rounded,
                    color: AppColors.mint,
                    size: 43,
                  ),
                ),
                const SizedBox(width: 18),
                IconButton(
                  tooltip: 'Next track',
                  onPressed: () =>
                      ref.read(spotifyProvider.notifier).control('next'),
                  icon: const Icon(Icons.skip_next_rounded, size: 28),
                ),
              ],
            ),
            const Center(
              child: Text(
                'Playing on your active Spotify device',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    ref.read(spotifyProvider.notifier).disconnect(),
                child: const Text('Disconnect'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AlbumArt extends StatelessWidget {
  const _AlbumArt({this.url});
  final String? url;
  @override
  Widget build(BuildContext context) => Container(
    width: 82,
    height: 82,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF56B994), Color(0xFF244E61), Color(0xFF172436)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(17),
    ),
    child: url == null
        ? const Icon(Icons.music_note_rounded, color: Colors.white, size: 36)
        : Image.network(
            url!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(
              Icons.music_note_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
  );
}
