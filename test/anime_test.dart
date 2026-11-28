import 'package:flutter_test/flutter_test.dart';
import 'package:myanime_1/models/anime.dart';
import 'package:myanime_1/models/anime_page.dart';

void main() {
  test('upcoming anime with null fields uses fallbacks', () {
    final anime = Anime.fromJson({
      'id': '48903',
      'attributes': {
        'canonicalTitle': 'MASHLE',
        'description': '',
        'averageRating': null,
        'episodeCount': null,
        'posterImage': null,
      },
    });
    expect(anime.title, 'MASHLE');
    expect(anime.ratingText, 'N/A');
    expect(anime.descriptionText, 'No description');
    expect(anime.posterUrl, isNull);
    expect(anime.episodeCount, isNull);
  });

  test('normal anime keeps the right types', () {
    final anime = Anime.fromJson({
      'id': '1',
      'attributes': {
        'canonicalTitle': 'Cowboy Bebop',
        'averageRating': '82.13',
        'episodeCount': 26,
        'posterImage': {'medium': 'https://example.com/m.jpg'},
      },
    });
    expect(anime.averageRating, '82.13');
    expect(anime.episodeCount, 26);
    expect(anime.posterUrl, 'https://example.com/m.jpg');
  });

  test('one broken item never breaks the page', () {
    final page = AnimePage.fromJson({
      'data': [
        {'id': '1', 'attributes': {'canonicalTitle': 'Good'}},
        'not a map',
        {'id': '2', 'attributes': 'broken'},
        {'attributes': {'canonicalTitle': 'No id'}},
      ],
      'meta': {'count': 4},
      'links': {},
    });
    expect(page.items.map((a) => a.id), ['1', '2']);
    expect(page.items[1].title, 'Untitled');
    expect(page.hasNext, isFalse);
  });
}
