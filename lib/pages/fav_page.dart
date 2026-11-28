import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api_exception.dart';
import '../models/anime.dart';
import '../services/anime_service.dart';
import '../services/favourites_service.dart';
import '../widgets/anime_card.dart';
import '../widgets/app_drawer.dart';
import '../widgets/message_view.dart';

class FavPage extends StatefulWidget {
  const FavPage({super.key});

  @override
  State<FavPage> createState() => _FavPageState();
}

class _FavPageState extends State<FavPage> {
  List<Anime> _animes = [];
  var _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    debugPrint('Favourites: initState');
    _load();
  }

  @override
  void dispose() {
    debugPrint('Favourites: dispose');
    super.dispose();
  }

  /// Loads ALL favourites in ONE request: /anime?filter[id]=1,5,11
  Future<void> _load() async {
    final ids = FavouritesService.getIds();
    if (ids.isEmpty) {
      // Nothing saved: no request needed.
      setState(() {
        _animes = [];
        _loading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final animes = await AnimeService.getByIds(ids);
      if (!mounted) return;
      setState(() {
        _animes = animes;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  /// Removing an anime here removes it from the list right away.
  Future<void> _remove(Anime anime) async {
    await FavouritesService.toggle(anime.id);
    if (!mounted) return;
    setState(() => _animes.removeWhere((a) => a.id == anime.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favourites'),
        // Opened with push (Part C, Test 2): show a back arrow.
        // Opened with go (Test 1): the default drawer button.
        leading: context.canPop() ? const BackButton() : null,
      ),
      drawer: const AppDrawer(currentPath: '/fav'),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [_buildBody()],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _animes.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: MessageView(
          icon: Icons.cloud_off,
          message: _error!,
          buttonText: 'Retry',
          onPressed: _load,
        ),
      );
    }
    if (_animes.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: MessageView(icon: Icons.favorite_border, message: 'No favourites yet'),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.all(8),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          childAspectRatio: 0.55,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: _animes.length,
        itemBuilder: (context, index) {
          final anime = _animes[index];
          return AnimeCard(
            anime: anime,
            isFavourite: true,
            onFavouriteTap: () => _remove(anime),
          );
        },
      ),
    );
  }
}
