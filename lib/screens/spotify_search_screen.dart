import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/app_colors.dart';
import '../providers/spotify_provider.dart';

class SpotifySearchScreen extends ConsumerStatefulWidget {
  const SpotifySearchScreen({super.key});
  @override
  ConsumerState<SpotifySearchScreen> createState() =>
      _SpotifySearchScreenState();
}

class _SpotifySearchScreenState extends ConsumerState<SpotifySearchScreen> {
  Timer? _debounce;
  String _query = '';
  Future<List<SpotifySearchResult>>? _results;
  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String query) {
    _debounce?.cancel();
    setState(() => _query = query);
    if (query.trim().isEmpty) {
      setState(() => _results = null);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        setState(
          () => _results = ref.read(spotifyProvider.notifier).search(query),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Search Spotify'),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: TextField(
                  autofocus: true,
                  onChanged: _search,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Songs or artists',
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Search the Spotify catalog. Playback uses your active Spotify device.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
              ),
              Expanded(
                child: _results == null
                    ? Center(
                        child: Text(
                          _query.isEmpty
                              ? 'Search for a song to get started'
                              : 'Searching…',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      )
                    : FutureBuilder<List<SpotifySearchResult>>(
                        future: _results,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState !=
                              ConnectionState.done) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (snapshot.hasError) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  '${snapshot.error}'.replaceFirst(
                                    'Bad state: ',
                                    '',
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          }
                          final items = snapshot.data ?? [];
                          if (items.isEmpty) {
                            return const Center(
                              child: Text(
                                'No songs found',
                                style: TextStyle(color: AppColors.muted),
                              ),
                            );
                          }
                          return ListView.separated(
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 5,
                                ),
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: item.artworkUrl == null
                                        ? const ColoredBox(
                                            color: AppColors.raised,
                                            child: Icon(
                                              Icons.music_note_rounded,
                                            ),
                                          )
                                        : Image.network(
                                            item.artworkUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                const ColoredBox(
                                                  color: AppColors.raised,
                                                  child: Icon(
                                                    Icons.music_note_rounded,
                                                  ),
                                                ),
                                          ),
                                  ),
                                ),
                                title: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  item.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  tooltip: 'Play on Spotify',
                                  onPressed: item.isPlayable
                                      ? () async {
                                          try {
                                            await ref
                                                .read(spotifyProvider.notifier)
                                                .playTrack(item.uri);
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Playing on your active Spotify device',
                                                      ),
                                                    ),
                                                  );
                                              Navigator.pop(context);
                                            }
                                          } catch (error) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        '$error'.replaceFirst(
                                                          'Bad state: ',
                                                          '',
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                            }
                                          }
                                        }
                                      : null,
                                  icon: const Icon(
                                    Icons.play_circle_fill_rounded,
                                    color: AppColors.mint,
                                    size: 32,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
