/// One anime, as the app uses it.
///
/// Real API data is not perfect: upcoming anime have `averageRating: null`,
/// some have no poster, no description or no episode count. Every field is
/// read safely, so one broken anime never breaks the whole page.
class Anime {
  final String id;
  final String title;
  final String? description;

  /// Kitsu sends the rating as a String, for example "82.13".
  final String? averageRating;

  /// Kitsu sends the episode count as a number (or null).
  final int? episodeCount;
  final String? posterUrl;

  const Anime({
    required this.id,
    required this.title,
    this.description,
    this.averageRating,
    this.episodeCount,
    this.posterUrl,
  });

  /// The fields Home and Favourites show. Used in `fields[anime]=...`.
  static const listFields =
      'canonicalTitle,slug,description,averageRating,episodeCount,posterImage';

  // ---- Values ready for the UI (with fallbacks) ----

  String get ratingText => averageRating ?? 'N/A';

  String get descriptionText =>
      (description == null || description!.isEmpty) ? 'No description' : description!;

  String get episodesText =>
      episodeCount == null ? '? eps' : '$episodeCount eps';

  factory Anime.fromJson(Map<String, dynamic> json) {
    final attributes = _map(json['attributes']);
    final poster = _map(attributes['posterImage']);

    return Anime(
      id: json['id']?.toString() ?? '',
      title: _string(attributes['canonicalTitle']) ??
          _string(attributes['slug']) ??
          'Untitled',
      description: _string(attributes['description']),
      averageRating: _string(attributes['averageRating']),
      episodeCount: _int(attributes['episodeCount']),
      posterUrl: _string(poster['medium']) ??
          _string(poster['small']) ??
          _string(poster['original']),
    );
  }

  // ---- Safe readers: never throw, return null when the value is unusable ----

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map<String, dynamic> ? value : const {};

  static String? _string(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static int? _int(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
