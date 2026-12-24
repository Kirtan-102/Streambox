import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/movie.dart';
import '../viewmodels/movie_viewmodel.dart';
import '../viewmodels/search_viewmodel.dart';
import '../viewmodels/user_viewmodel.dart';
import '../widgets/movie_card.dart';
import 'home_screen.dart';

/// Search bar + genre chips + results grid.
/// Before typing it shows "Recommended for you".
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => SearchViewModel(ctx.read<MovieViewModel>()),
      child: const _SearchView(),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SearchViewModel>();
    context.watch<MovieViewModel>(); // rebuild when new movies arrive
    final userVm = context.watch<UserViewModel>();
    final items = vm.items;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Search movies',
            filled: false,
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (q) {
            vm.onQueryChanged(q);
            setState(() {}); // shows or hides the clear button
          },
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              tooltip: 'Clear',
              icon: const Icon(Icons.close),
              onPressed: () {
                _controller.clear();
                vm.onQueryChanged('');
                setState(() {});
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // Genre chips
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _chip(vm, 'All', null),
                for (final id in MovieViewModel.homeGenreIds)
                  _chip(vm, genreNames[id] ?? '', id),
              ],
            ),
          ),
          Expanded(child: _content(context, vm, userVm, items)),
        ],
      ),
    );
  }

  Widget _chip(SearchViewModel vm, String label, int? id) {
    final selected = vm.genreId == id && (id != null || vm.isIdle);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppTheme.accent,
        labelStyle: TextStyle(
            color: Colors.white,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal),
        onSelected: (_) {
          _controller.clear(); // choosing a genre clears the typed text
          vm.selectGenre(id);
          setState(() {});
        },
      ),
    );
  }

  Widget _content(BuildContext context, SearchViewModel vm,
      UserViewModel userVm, List<Movie> items) {
    if (vm.isLoading && items.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.accent));
    }
    if (vm.error != null && items.isEmpty) {
      return _Message(
          text: '${vm.error} Check your connection.',
          actionLabel: 'Retry',
          onAction: vm.retry);
    }
    if (items.isEmpty) {
      return _Message(
          text: vm.isIdle
              ? 'Nothing to recommend yet.'
              : 'No movies found. Try another title.');
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(vm.title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 170,
              childAspectRatio: 0.56,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) {
                final m = items[i];
                return MovieCard(
                  movie: m,
                  userIsVip: userVm.isVip,
                  onTap: () => HomeScreen.openDetails(context, m),
                );
              },
              childCount: items.length,
            ),
          ),
        ),
        if (!vm.isIdle && vm.canLoadMore)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: vm.isLoadingMore
                    ? const CircularProgressIndicator(color: AppTheme.accent)
                    : OutlinedButton(
                        onPressed: vm.loadMore,
                        child: const Text('Load more'),
                      ),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _Message({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: 160,
                child: ElevatedButton(
                    onPressed: onAction, child: Text(actionLabel!)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
