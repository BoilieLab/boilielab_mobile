// Ingredient List Screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/ingredients/domain/ingredient_state.dart';
import 'package:boilielab_mobile/src/features/ingredients/data/ingredient_repository.dart';
import 'package:boilielab_mobile/src/features/ingredients/presentation/ingredient_form_screen.dart';
import 'package:boilielab_mobile/src/shared/widgets/custom_text_field.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';
import 'package:boilielab_mobile/src/app/routes.dart';

class IngredientListScreen extends ConsumerStatefulWidget {
  const IngredientListScreen({super.key});

  @override
  ConsumerState<IngredientListScreen> createState() => _IngredientListScreenState();
}

class _IngredientListScreenState extends ConsumerState<IngredientListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ingredientListProvider);
    final notifier = ref.read(ingredientListProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bibliothèque d\'ingrédients'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.warning_amber,
              color: (state is IngredientListLoaded && state.showLowStockOnly)
                  ? Colors.orange
                  : null,
            ),
            onPressed: () => notifier.toggleLowStockFilter(),
            tooltip: 'Afficher seulement stock bas/rupture',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showCategoryFilter(context, notifier, state),
            tooltip: 'Filtrer par catégorie',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: CustomTextField(
              controller: _searchController,
              hint: 'Rechercher un ingrédient...',
              prefixIcon: Icons.search,
              onChanged: (value) {
                // Filter locally
                if (state is IngredientListLoaded) {
                  // Search is done client-side for now
                }
              },
            ),
          ),
        ),
      ),
      body: _buildBody(context, state, notifier),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.ingredientCreate),
        icon: const Icon(Icons.add),
        label: const Text('Nouvel ingrédient'),
      ),
    );
  }

  Widget _buildBody(BuildContext context, IngredientListState state, IngredientListNotifier notifier) {
    switch (state) {
      case IngredientListLoading():
        return const Center(child: CircularProgressIndicator());
      case IngredientListError(:final message):
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Erreur: $message'),
              const SizedBox(height: 16),
              PrimaryButton(text: 'Réessayer', onPressed: () => notifier.loadLocal()),
            ],
          ),
        );
      case IngredientListLoaded(:final ingredients, :final categories, :final selectedCategory, :final showLowStockOnly):
        // Apply search filter
        var filtered = ingredients;
        if (_searchController.text.isNotEmpty) {
          final query = _searchController.text.toLowerCase();
          filtered = ingredients.where((i) =>
            i.nom.toLowerCase().contains(query) ||
            i.categorie.toLowerCase().contains(query)
          ).toList();
        }

        if (filtered.isEmpty) {
          return _buildEmptyState(notifier, selectedCategory, showLowStockOnly);
        }

        return RefreshIndicator(
          onRefresh: () => notifier.refresh(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final ingredient = filtered[index];
              return _IngredientCard(ingredient: ingredient);
            },
          ),
        );
    }
  }

  Widget _buildEmptyState(IngredientListNotifier notifier, String? category, bool showLowStockOnly) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              showLowStockOnly ? Icons.warning_amber_outlined : Icons.inventory_2_outlined,
              size: 100,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              showLowStockOnly ? 'Aucun ingrédient en alerte' : 'Aucun ingrédient',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              showLowStockOnly
                  ? 'Tous vos ingrédients sont bien approvisionnés !'
                  : 'Ajoutez vos ingrédients de base pour commencer',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            if (!showLowStockOnly)
              PrimaryButton(
                text: 'Ajouter un ingrédient',
                onPressed: () => Navigator.pushNamed(context, AppRoutes.ingredientCreate),
                isFullWidth: false,
                icon: Icons.add,
              ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => notifier.loadRemote(),
              icon: const Icon(Icons.cloud_download),
              label: const Text('Synchroniser depuis le serveur'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryFilter(BuildContext context, IngredientListNotifier notifier, IngredientListState state) {
    List<String> categories = ['Toutes'];
    if (state is IngredientListLoaded) {
      categories.addAll(state.categories);
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtrer par catégorie'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              final isSelected = (state is IngredientListLoaded && state.selectedCategory == cat) ||
                  (cat == 'Toutes' && (state is! IngredientListLoaded || state.selectedCategory == null));
              return RadioListTile<String>(
                title: Text(cat),
                value: cat == 'Toutes' ? '' : cat,
                groupValue: state is IngredientListLoaded ? (state.selectedCategory ?? '') : '',
                onChanged: (value) {
                  Navigator.pop(context);
                  notifier.filterByCategory(value?.isEmpty ?? true ? null : value);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _IngredientCard extends ConsumerWidget {
  final IngredientData ingredient;

  const _IngredientCard({required this.ingredient});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = _getStatusColor(ingredient.stockStatus);
    final statusIcon = _getStatusIcon(ingredient.stockStatus);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showDetailDialog(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Status indicator
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ingredient.nom,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        if (!ingredient.isSynced)
                          Icon(
                            Icons.cloud_off,
                            size: 16,
                            color: Colors.orange,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ingredient.categorie,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              // Stock info
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${ingredient.quantiteStock.toStringAsFixed(ingredient.uniteStock == 'unité' ? 0 : 2)} ${ingredient.uniteStock}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                  ),
                  if (ingredient.seuilAlerte > 0)
                    Text(
                      'Alerte: ${ingredient.seuilAlerte} ${ingredient.uniteStock}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              // Actions
              PopupMenuButton<String>(
                onSelected: (value) => _handleAction(context, ref, value),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                  const PopupMenuItem(value: 'add_stock', child: Text('Ajouter au stock')),
                  const PopupMenuItem(value: 'use_stock', child: Text('Utiliser du stock')),
                  const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: Colors.red))),
                ],
                child: Icon(
                  Icons.more_vert,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'rupture': return Colors.red;
      case 'alerte': return Colors.orange;
      default: return Colors.green;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'rupture': return Icons.error;
      case 'alerte': return Icons.warning_amber;
      default: return Icons.check_circle;
    }
  }

  void _showDetailDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ingredient.nom),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow(label: 'Catégorie', value: ingredient.categorie),
            _DetailRow(label: 'Stock actuel', value: '${ingredient.quantiteStock} ${ingredient.uniteStock}'),
            _DetailRow(label: 'Seuil d\'alerte', value: '${ingredient.seuilAlerte} ${ingredient.uniteStock}'),
            _DetailRow(label: 'Statut', value: ingredient.stockStatus.capitalize(), valueColor: _getStatusColor(ingredient.stockStatus)),
            _DetailRow(label: 'Créé le', value: _formatDate(ingredient.dateCreation)),
            _DetailRow(label: 'Modifié le', value: _formatDate(ingredient.dateModification)),
            if (!ingredient.isSynced)
              _DetailRow(label: 'Sync', value: 'Non synchronisé', valueColor: Colors.orange),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.ingredientEdit, arguments: ingredient.id);
            },
            child: const Text('Modifier'),
          ),
        ],
      ),
    );
  }

  void _handleAction(BuildContext context, WidgetRef ref, String action) {
    switch (action) {
      case 'edit':
        Navigator.pushNamed(context, AppRoutes.ingredientEdit, arguments: ingredient.id);
        break;
      case 'add_stock':
        _showStockDialog(context, ref, true);
        break;
      case 'use_stock':
        _showStockDialog(context, ref, false);
        break;
      case 'delete':
        _confirmDelete(context, ref);
        break;
    }
  }

  void _showStockDialog(BuildContext context, WidgetRef ref, bool isAdd) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isAdd ? 'Ajouter au stock' : 'Utiliser du stock'),
        content: CustomTextField(
          controller: controller,
          label: 'Quantité',
          hint: 'Ex: 2.5',
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          PrimaryButton(
            text: isAdd ? 'Ajouter' : 'Utiliser',
            isFullWidth: false,
            onPressed: () {
              final qty = double.tryParse(controller.text);
              if (qty != null && qty > 0) {
                final newQty = isAdd ? ingredient.quantiteStock + qty : ingredient.quantiteStock - qty;
                ref.read(ingredientListProvider.notifier).updateIngredientStock(ingredient.id, newQty.clamp(0, double.infinity));
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'ingrédient ?'),
        content: Text('Voulez-vous vraiment supprimer "${ingredient.nom}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(ingredientListProvider.notifier).deleteIngredient(ingredient.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _DetailRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontWeight: FontWeight.w500, color: valueColor)),
          ),
        ],
      ),
    );
  }
}

extension StringExtension on String {
  String capitalize() => isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
}

// Extension to add updateIngredientStock to notifier
extension IngredientListNotifierExtension on IngredientListNotifier {
  void updateIngredientStock(int id, double newQty) {
    if (state is IngredientListLoaded) {
      final current = state as IngredientListLoaded;
      state = current.copyWith(
        ingredients: current.ingredients.map((i) {
          if (i.id == id) return i.copyWith(quantiteStock: newQty);
          return i;
        }).toList(),
      );
    }
  }
}