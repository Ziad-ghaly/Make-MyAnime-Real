import 'anime.dart';

/// One page of results from a list request.
class AnimePage {
  final List<Anime> items;

  /// `meta.count`: how many anime match in total.
  final int totalCount;

  /// `links.next`: null when this is the last page.
  final String? nextUrl;

  const AnimePage({
    required this.items,
    required this.totalCount,
    required this.nextUrl,
  });

  bool get hasNext => nextUrl != null;

  factory AnimePage.fromJson(dynamic body) {
    final json = body is Map<String, dynamic> ? body : const <String, dynamic>{};
    final data = json['data'];
    final meta = json['meta'];
    final links = json['links'];

    final items = <Anime>[];
    if (data is List) {
      for (final item in data) {
        // One broken item is skipped. It never breaks the whole page.
        if (item is! Map<String, dynamic>) continue;
        try {
          final anime = Anime.fromJson(item);
          if (anime.id.isNotEmpty) items.add(anime);
        } catch (_) {}
      }
    }

    final count = meta is Map ? meta['count'] : null;
    final next = links is Map ? links['next'] : null;

    return AnimePage(
      items: items,
      totalCount: count is num ? count.toInt() : items.length,
      nextUrl: next is String && next.isNotEmpty ? next : null,
    );
  }
}
