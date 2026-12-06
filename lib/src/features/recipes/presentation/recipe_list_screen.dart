// Recipe List Screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:boilielab_mobile/src/features/recipes/data/recipe_repository.dart';
import 'package:boilielab_mobile/src/features/recipes/domain/recipe_state.dart';
import 'package:boilielab_mobile/src/shared/widgets/custom_text_field.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';
import 'package:boilielab_mobile/src/app/routes.dart';

class RecipeListScreen extends ConsumerStatefulWidget {
  const RecipeListScreen({super.key});

  @override
  ConsumerState<RecipeListScreen> createState() => _RecipeListScreenState();
}

class _RecipeListScreenState extends ConsumerState<RecipeListScreen> {
  final RefreshController _refreshController = RefreshController();
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatut = 'Tous';
  final List<String> _statuts = ['Tous', 'brouillon', 'teste', 'valide', 'archive', 'a_completer'];

  @override
  void dispose() {
    _refreshController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(recipeListProvider);
    final notifier = ref.read(recipeListProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Recettes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () => _showSyncDialog(context),
            tooltip: 'Synchroniser',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(context),
            tooltip: 'Filtres',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: CustomTextField(
              controller: _searchController,
              hint: 'Rechercher une recette...',
              prefixIcon: Icons.search,
              onChanged: (value) {
                // Debounce search
                Future.delayed(const Duration(milliseconds: 300), () {
                  if (_searchController.text == value) {
                    notifier.loadRemote(search: value.isEmpty ? null : value, refresh: true);
                  }
                });
              },
            ),
          ),
        ),
      ),
      body: _buildBody(state, notifier),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.recetteCreate),
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle recette'),
      ),
    );
  }

  Widget _buildBody(RecipeListState state, RecipeListNotifier notifier) {
    switch (state) {
      case RecipeListInitial():
        return const Center(child: CircularProgressIndicator());
      case RecipeListLoading():
        return const Center(child: CircularProgressIndicator());
      case RecipeListError(:final message):
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Erreur: $message'),
              const SizedBox(height: 16),
              PrimaryButton(
                text: 'Réessayer',
                onPressed: () => notifier.loadLocal(),
              ),
            ],
          ),
        );
      case RecipeListLoaded(:final recipes, :final hasMore, :final isLoadingMore):
        if (recipes.isEmpty) {
          return _buildEmptyState(notifier);
        }
        return SmartRefresher(
          controller: _refreshController,
          enablePullDown: true,
          enablePullUp: hasMore,
          onRefresh: () async {
            await notifier.refresh();
            _refreshController.refreshCompleted();
          },
          onLoading: () async {
            await notifier.loadMore();
            _refreshController.loadComplete();
          },
          header: const WaterDropHeader(),
          footer: CustomFooter(
            builder: (context, mode) {
              if (mode == LoadStatus.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              return const SizedBox.shrink();
            },
          ),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: recipes.length,
            itemBuilder: (context, index) {
              final recipe = recipes[index];
              return _RecipeCard(recipe: recipe);
            },
          ),
        );
    }
  }

  Widget _buildEmptyState(RecipeListNotifier notifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 100,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              'Aucune recette',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Créez votre première recette de bouillettes',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              text: 'Créer une recette',
              onPressed: () => Navigator.pushNamed(context, AppRoutes.recetteCreate),
              isFullWidth: false,
              icon: Icons.add,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => notifier.loadRemote(refresh: true),
              icon: const Icon(Icons.cloud_download),
              label: const Text('Synchroniser depuis le serveur'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtrer par statut'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _statuts.map((statut) {
            return RadioListTile<String>(
              title: Text(statut == 'Tous' ? 'Tous les statuts' : statut.capitalize()),
              value: statut,
              groupValue: _selectedStatut,
              onChanged: (value) {
                _selectedStatut = value!;
                Navigator.pop(context);
                ref.read(recipeListProvider.notifier).loadLocal(
                  statut: _selectedStatut == 'Tous' ? null : _selectedStatut,
                );
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showSyncDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Synchronisation'),
        content: const Text('Fonctionnalité de sync à venir - utilisez l\'onglet Sync pour l\'instant.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }
}

extension StringListExtension on String {
  String capitalize() => isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
}

class _RecipeCard extends ConsumerWidget {
  final RecetteData recipe;

  const _RecipeCard({required this.recipe});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.recetteDetail,
          arguments: recipe.id,
        ),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      recipe.nom,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  _buildStatusChip(recipe.statut),
                  if (!recipe.isSynced) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.cloud_off,
                      size: 18,
                      color: Colors.orange,
                    ),
                  ],
                ],
              ),
              if (recipe.description != null && recipe.description!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  recipe.description!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (recipe.categorie != null)
                    _InfoChip(icon: Icons.category, label: recipe.categorie!),
                  if (recipe.objectif != null)
                    _InfoChip(icon: Icons.flag, label: recipe.objectif!),
                  if (recipe.diametre != null)
                    _InfoChip(icon: Icons.straighten, label: '${recipe.diametre}mm'),
                  _InfoChip(icon: Icons.tag, label: 'v${recipe.version}'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Modifié le ${_formatDate(recipe.dateModification)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleMenuAction(context, ref, value),
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                      const PopupMenuItem(value: 'duplicate', child: Text('Dupliquer')),
                      const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: Colors.red))),
                    ],
                    child: Icon(
                      Icons.more_vert,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String statut) {
    Color color;
    switch (statut) {
      case 'valide':
        color = Colors.green;
        break;
      case 'teste':
        color = Colors.blue;
        break;
      case 'archive':
        color = Colors.grey;
        break;
      case 'a_completer':
        color = Colors.orange;
        break;
      default:
        color = Colors.grey;
    }
    return Chip(
      label: Text(statut.capitalize(), style: const TextStyle(fontSize: 11, color: Colors.white)),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Widget _InfoChip({required IconData icon, required String label}) {
    return Chip(
      avatar: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _handleMenuAction(BuildContext context, WidgetRef ref, String action) {
    switch (action) {
      case 'edit':
        Navigator.pushNamed(context, AppRoutes.recetteEdit, arguments: recipe.id);
        break;
      case 'duplicate':
        _duplicateRecipe(ref);
        break;
      case 'delete':
        _confirmDelete(context, ref);
        break;
    }
  }

  void _duplicateRecipe(WidgetRef ref) {
    // TODO: Implement duplication
    ScaffoldMessenger.of(ref.context).showSnackBar(
      const SnackBar(content: Text('Duplication à implémenter')),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la recette ?'),
        content: Text('Voulez-vous vraiment supprimer "${recipe.nom}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(recipeListProvider.notifier).deleteRecipe(recipe.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}