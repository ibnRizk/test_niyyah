import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/main_shell.dart';
import '../../../../core/widgets/segmented_control.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../sync/presentation/app_gate_cubit.dart';
import '../../../sync/presentation/feature_gate.dart';
import '../../../favorites/presentation/favorites_cubit.dart';
import '../../domain/entities/intention.dart';
import '../cubit/library_cubit.dart';
import '../widgets/add_intention_sheet.dart';
import '../widgets/category_tile.dart';
import '../widgets/intention_card.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<LibraryCubit>()..load(),
    child: const _LibraryView(),
  );
}

class _LibraryView extends StatefulWidget {
  const _LibraryView();

  @override
  State<_LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<_LibraryView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addIntention(LibraryState state) async {
    final cubit = context.read<LibraryCubit>();
    final result = await AddIntentionSheet.show(context, state.categories);
    if (result == null || !mounted) return;
    final ok = await cubit.addCustom(
      categoryId: result.categoryId,
      title: result.title,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.tr(ok ? 'intention_added' : 'save_failed')),
      ),
    );
  }

  void _open(Intention i) =>
      context.push(AppRoutes.intention(i.categoryId, highlight: i.id));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<LibraryCubit, LibraryState>(
          builder: (context, state) {
            if (state.status == LibraryStatus.loading) {
              return const LoadingView();
            }
            if (state.status == LibraryStatus.error) {
              return ErrorView(
                onRetry: () => context.read<LibraryCubit>().load(),
              );
            }
            final total = state.allIntentions.where((i) => !i.isCustom).length;
            final canWrite = context.select(
              (AppGateCubit g) => g.state.config.features.customIntentions,
            );
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        context.tr('library_title'),
                        style: AppTextStyles.title.copyWith(
                          color: c.text,
                          fontSize: 26,
                        ),
                      ),
                      Text(
                        context.tr('library_subtitle', {
                          'n': total,
                          'm': state.categories.length,
                        }),
                        style: AppTextStyles.caption.copyWith(
                          color: c.textMuted,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _search,
                        onChanged: context.read<LibraryCubit>().search,
                        textInputAction: TextInputAction.search,
                        style: AppTextStyles.body.copyWith(
                          color: c.text,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: context.tr('search_library_hint'),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: c.textMuted,
                          ),
                          suffixIcon: state.searching
                              ? IconButton(
                                  tooltip: context.tr('clear'),
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _search.clear();
                                    context.read<LibraryCubit>().search('');
                                  },
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (!state.searching) _Tabs(selected: state.tab),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                if (state.searching)
                  _IntentionList(
                    state: state,
                    intentions: state.results,
                    empty: MessageView(
                      icon: Icons.search_off_rounded,
                      title: context.tr('no_results'),
                      body: context.tr('no_results_body'),
                    ),
                    onOpen: _open,
                  )
                else
                  switch (state.tab) {
                    LibraryTab.all => _CategoriesGrid(
                      state: state,
                      onAdd: () => _addIntention(state),
                    ),
                    LibraryTab.favorites =>
                      BlocBuilder<FavoritesCubit, FavoritesState>(
                        builder: (context, fav) => _IntentionList(
                          state: state,
                          intentions: [
                            for (final id in fav.ids) ?state.intentionById(id),
                          ],
                          empty: MessageView(
                            icon: Icons.favorite_border_rounded,
                            title: context.tr('no_favorites'),
                            body: context.tr('no_favorites_body'),
                          ),
                          onOpen: _open,
                        ),
                      ),
                    LibraryTab.mine => _IntentionList(
                      state: state,
                      intentions: state.custom,
                      onDelete: (i) =>
                          context.read<LibraryCubit>().deleteCustom(i.id),
                      empty: MessageView(
                        icon: Icons.edit_note_rounded,
                        title: context.tr('no_custom'),
                        body: context.tr('no_custom_body'),
                        actionLabel: canWrite
                            ? context.tr('add_intention')
                            : null,
                        onAction: canWrite ? () => _addIntention(state) : null,
                      ),
                      onOpen: _open,
                    ),
                  },
                const SliverToBoxAdapter(
                  child: SizedBox(height: navBarClearance),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected});
  final LibraryTab selected;

  @override
  Widget build(BuildContext context) => SegmentedControl<LibraryTab>(
    selected: selected,
    onChanged: context.read<LibraryCubit>().selectTab,
    options: {
      LibraryTab.all: context.tr('tab_all'),
      LibraryTab.favorites: context.tr('tab_favorites'),
      LibraryTab.mine: context.tr('tab_mine'),
    },
  );
}

class _CategoriesGrid extends StatelessWidget {
  const _CategoriesGrid({required this.state, required this.onAdd});
  final LibraryState state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList.list(
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.3,
            children: [
              for (final cat in state.categories)
                CategoryRowTile(
                  category: cat,
                  onTap: () => context.push(AppRoutes.intention(cat.id)),
                ),
            ],
          ),
          FeatureGate(
            feature: (f) => f.customIntentions,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                height: 60,
                child: OutlinedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.tr('write_my_intention')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.primary,
                    side: BorderSide(color: c.borderStrong, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    textStyle: AppTextStyles.label,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntentionList extends StatelessWidget {
  const _IntentionList({
    required this.state,
    required this.intentions,
    required this.empty,
    required this.onOpen,
    this.onDelete,
  });

  final LibraryState state;
  final List<Intention> intentions;
  final Widget empty;
  final ValueChanged<Intention> onOpen;
  final ValueChanged<Intention>? onDelete;

  @override
  Widget build(BuildContext context) {
    if (intentions.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(padding: const EdgeInsets.only(top: 24), child: empty),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList.separated(
        itemCount: intentions.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final i = intentions[index];
          return IntentionCard(
            intention: i,
            categoryTitle:
                state.categoryOf(i.categoryId)?.title.of(context.lang) ?? '',
            onTap: () => onOpen(i),
            onDelete: onDelete == null ? null : () => onDelete!(i),
          );
        },
      ),
    );
  }
}
