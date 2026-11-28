import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api_exception.dart';
import '../models/anime.dart';
import '../services/anime_service.dart';
import '../services/favourites_service.dart';
import '../widgets/anime_card.dart';
import '../widgets/app_drawer.dart';
import '../widgets/message_view.dart';

/// Part C, question 4: the fix for Test 2.
/// After `await context.push('/fav')` returns, Home reloads its favourite IDs.
/// Set this to false to see the Test 2 bug again (stale heart after pop).
const reloadFavouritesAfterPush = true;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<Anime> _animes = [];
  Set<String> _favouriteIds = {};

  // Pagination
  var _nextOffset = 0;
  var _hasMore = true;
  var _loadingFirstPage = false;
  var _loadingNextPage = false;
  String? _firstPageError;

  // Every new first-page load gets a new number. An answer that comes back
  // for an older search/filter is ignored.
  var _generation = 0;

  // Current search and filter
  var _query = '';
  var _status = AnimeStatus.all;
  var _totalCount = 0;

  @override
  void initState() {
    super.initState();
    debugPrint('Home: initState');
    _favouriteIds = FavouritesService.getIds().toSet();
    _scrollController.addListener(_onScroll);
    _loadFirstPage(clearList: true);
  }

  @override
  void dispose() {
    debugPrint('Home: dispose');
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------
  //  Loading
  // ------------------------------------------------------------------

  /// Loads page 1. Used at start, on pull-to-refresh, search and filter.
  Future<void> _loadFirstPage({bool clearList = false}) async {
    final generation = ++_generation;
    setState(() {
      _loadingFirstPage = true;
      _loadingNextPage = false;
      _firstPageError = null;
      if (clearList) _animes = [];
    });

    try {
      final page = await AnimeService.getPage(
        offset: 0,
        search: _query,
        status: _status,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _animes = page.items;
        _totalCount = page.totalCount;
        _nextOffset = AnimeService.pageSize;
        _hasMore = page.hasNext;
        _loadingFirstPage = false;
      });
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loadingFirstPage = false;
        // Nothing on screen yet: full-page error with Retry.
        if (_animes.isEmpty) _firstPageError = e.message;
      });
      // A refresh failed but we still have the old list: keep it, tell the user.
      if (_animes.isNotEmpty) _showSnackBar(e.message);
    }
  }

  /// Loads the next page when the user scrolls near the bottom.
  Future<void> _loadNextPage() async {
    // No double requests, and stop at the end (no links.next).
    if (_loadingFirstPage || _loadingNextPage || !_hasMore) return;
    if (_firstPageError != null || _animes.isEmpty) return;

    final generation = _generation;
    setState(() => _loadingNextPage = true);

    try {
      final page = await AnimeService.getPage(
        offset: _nextOffset,
        search: _query,
        status: _status,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _animes.addAll(page.items);
        _nextOffset += AnimeService.pageSize;
        _hasMore = page.hasNext;
        _loadingNextPage = false;
      });
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      // _hasMore stays true, so scrolling again retries this page.
      setState(() => _loadingNextPage = false);
      _showSnackBar(e.message);
    }
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) _loadNextPage();
  }

  // ------------------------------------------------------------------
  //  Search and filter
  // ------------------------------------------------------------------

  void _onSearchChanged(String text) {
    setState(() {}); // show/hide the clear button
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      _search(text);
    });
  }

  void _search(String text) {
    _searchDebounce?.cancel();
    final query = text.trim();
    if (query == _query) return;
    _query = query;
    _scrollToTop();
    _loadFirstPage(clearList: true);
  }

  void _clearSearch() {
    _searchController.clear();
    _search('');
  }

  void _changeStatus(AnimeStatus status) {
    if (status == _status) return;
    _status = status;
    _scrollToTop();
    _loadFirstPage(clearList: true);
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  // ------------------------------------------------------------------
  //  Favourites
  // ------------------------------------------------------------------

  Future<void> _toggleFavourite(Anime anime) async {
    final nowFavourite = await FavouritesService.toggle(anime.id);
    if (!mounted) return;
    setState(() {
      if (nowFavourite) {
        _favouriteIds.add(anime.id);
      } else {
        _favouriteIds.remove(anime.id);
      }
    });
  }

  /// Part C, Test 2: open Favourites with push. Home stays alive under it,
  /// so when we come back we must reload the IDs ourselves.
  Future<void> _openFavouritesWithPush() async {
    await context.push('/fav');
    if (!mounted) return;
    if (reloadFavouritesAfterPush) {
      setState(() => _favouriteIds = FavouritesService.getIds().toSet());
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ------------------------------------------------------------------
  //  UI
  // ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MyAnime'),
        actions: [
          IconButton(
            tooltip: 'Favourites (push)',
            icon: const Icon(Icons.favorite),
            onPressed: _openFavouritesWithPush,
          ),
        ],
      ),
      drawer: const AppDrawer(currentPath: '/home'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Search anime',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final status in AnimeStatus.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status.label),
                      selected: status == _status,
                      onSelected: (_) => _changeStatus(status),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadFirstPage,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: _buildSlivers(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSlivers() {
    if (_animes.isEmpty) {
      final Widget child;
      if (_loadingFirstPage) {
        child = const Center(child: CircularProgressIndicator());
      } else if (_firstPageError != null) {
        child = MessageView(
          icon: Icons.cloud_off,
          message: _firstPageError!,
          buttonText: 'Retry',
          onPressed: () => _loadFirstPage(clearList: true),
        );
      } else {
        child = MessageView(
          icon: Icons.search_off,
          message: _query.isEmpty ? 'No anime found' : 'No results for "$_query"',
        );
      }
      return [SliverFillRemaining(hasScrollBody: false, child: child)];
    }

    return [
      if (_query.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Text('$_totalCount results for "$_query"'),
          ),
        ),
      SliverPadding(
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
              isFavourite: _favouriteIds.contains(anime.id),
              onFavouriteTap: () => _toggleFavourite(anime),
            );
          },
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24, top: 4),
          child: Center(
            child: _loadingNextPage
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : _hasMore
                    ? const SizedBox(height: 24)
                    : Text(
                        "That's all",
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
          ),
        ),
      ),
    ];
  }
}
