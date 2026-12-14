import 'package:flutter/services.dart';

class FocusPlaylist {
  const FocusPlaylist({
    required this.title,
    required this.subtitle,
    required this.spotifyUrl,
    required this.youtubeMusicUrl,
  });

  final String title;
  final String subtitle;
  final String spotifyUrl;
  final String youtubeMusicUrl;
}

const focusPlaylists = <FocusPlaylist>[
  FocusPlaylist(
    title: 'Lo-fi para estudiar',
    subtitle: 'Ritmos suaves sin letra para mantener el flujo',
    spotifyUrl: 'https://open.spotify.com/search/lofi%20study%20beats',
    youtubeMusicUrl: 'https://music.youtube.com/search?q=lofi+study+beats',
  ),
  FocusPlaylist(
    title: 'Piano instrumental',
    subtitle: 'Concentración serena y lectura prolongada',
    spotifyUrl: 'https://open.spotify.com/search/focus%20piano%20instrumental',
    youtubeMusicUrl:
        'https://music.youtube.com/search?q=focus+piano+instrumental',
  ),
  FocusPlaylist(
    title: 'Lluvia y ruido blanco',
    subtitle: 'Aislamiento acústico continuo tipo bosque',
    spotifyUrl: 'https://open.spotify.com/search/forest%20rain%20focus',
    youtubeMusicUrl: 'https://music.youtube.com/search?q=forest+rain+study',
  ),
  FocusPlaylist(
    title: 'Ambient profundo',
    subtitle: 'Síntesis minimalista para bloques de 45-60 min',
    spotifyUrl: 'https://open.spotify.com/search/deep%20focus%20ambient',
    youtubeMusicUrl: 'https://music.youtube.com/search?q=deep+focus+ambient',
  ),
];

bool isAllowedMusicUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return false;
  if (trimmed.startsWith('spotify:')) {
    return trimmed.length > 'spotify:'.length &&
        !trimmed.contains(RegExp(r'\s'));
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.scheme != 'https') return false;
  return uri.host == 'open.spotify.com' || uri.host == 'music.youtube.com';
}

class MusicLauncherService {
  static final instance = MusicLauncherService();
  static const _channel = MethodChannel('com.helpy/launcher');

  MusicLauncherService({Future<bool> Function(String url)? opener})
    : this._withDeps(opener: opener);

  MusicLauncherService._withDeps({required this._opener});

  final Future<bool> Function(String url)? _opener;

  Future<bool> openUrl(String url) async {
    final clean = url.trim();
    if (!isAllowedMusicUrl(clean)) return false;
    final customOpener = _opener;
    if (customOpener != null) {
      return customOpener(clean);
    }
    try {
      final launched = await _channel.invokeMethod<bool>('openUrl', {
        'url': clean,
      });
      return launched ?? false;
    } catch (_) {
      return false;
    }
  }
}
