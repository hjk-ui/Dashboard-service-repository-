class MusicModel {
  const MusicModel({
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.isPlaying = false,
  });
  final String title, artist;
  final String? artworkUrl;
  final bool isPlaying;
  MusicModel copyWith({bool? isPlaying}) => MusicModel(
    title: title,
    artist: artist,
    artworkUrl: artworkUrl,
    isPlaying: isPlaying ?? this.isPlaying,
  );
}
