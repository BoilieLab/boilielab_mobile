// Recipe Detail Screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/recipes/data/recipe_repository.dart';
import 'package:boilielab_mobile/src/features/recipes/domain/recipe_state.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';
import 'package:boilielab_mobile/src/app/routes.dart';

class RecipeDetailScreen extends ConsumerWidget {
  final int recipeId;

  const RecipeDetailScreen({super.key, required this.recipeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recipeDetailProvider(recipeId));

    return Scaffold(
      appBar: AppBar(
        title: Text(state is RecipeDetailLoaded ? state.data.recette.nom : 'Détail'),
        actions: [
          if (state is RecipeDetailLoaded) ...[
            IconButton(
              icon: const Icon(Icons.content_copy),
              onPressed: () => _showVersionHistory(context, ref),
              tooltip: 'Historique versions',
            ),
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.recetteEdit,
                arguments: recipeId,
              ),
              tooltip: 'Modifier',
            ),
          ],
        ],
      ),
      body: _buildBody(context, ref, state),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, RecipeDetailState state) {
    switch (state) {
      case RecipeDetailLoading():
        return const Center(child: CircularProgressIndicator());
      case RecipeDetailError(:final message):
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
                onPressed: () => ref.read(recipeDetailProvider(recipeId).notifier).load(),
              ),
            ],
          ),
        );
      case RecipeDetailLoaded(:final data):
        return RefreshIndicator(
          onRefresh: () => ref.read(recipeDetailProvider(recipeId).notifier).refresh(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, data),
                const SizedBox(height: 24),
                _buildInfoSection(context, data),
                const SizedBox(height: 24),
                _buildIngredientsSection(context, data),
                const SizedBox(height: 24),
                _buildEtapesSection(context, data),
                if (data.recette.notes != null && data.recette.notes!.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _buildNotesSection(context, data),
                ],
                if (data.recette.resultats != null && data.recette.resultats!.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _buildResultatsSection(context, data),
                ],
              ],
            ),
          ),
        );
    }
  }

  Widget _buildHeader(BuildContext context, RecetteDetailData data) {
    final recette = data.recette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recette.nom,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _StatusChip(statut: recette.statut),
                          if (recette.categorie != null)
                            _InfoChip(label: recette.categorie!, icon: Icons.category),
                          if (recette.objectif != null)
                            _InfoChip(label: recette.objectif!, icon: Icons.flag),
                          if (recette.diametre != null)
                            _InfoChip(label: '${recette.diametre}mm', icon: Icons.straighten),
                          _InfoChip(label: 'v${recette.version}', icon: Icons.tag),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!recette.isSynced)
              Chip(
                label: const Text('Hors ligne', style: TextStyle(fontSize: 11, color: Colors.white)),
                backgroundColor: Colors.orange,
                avatar: const Icon(Icons.cloud_off, size: 14, color: Colors.white),
              ),
            if (recette.description != null && recette.description!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                recette.description!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoSection(BuildContext context, RecetteDetailData data) {
    final r = data.recette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Informations', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _InfoRow(label: 'Quantité référence', value: r.quantiteReference != null ? '${r.quantiteReference} ${r.uniteReference ?? 'g'}' : '—'),
            _InfoRow(label: 'Diamètre', value: r.diametre != null ? '${r.diametre} mm' : '—'),
            _InfoRow(label: 'Temps de repos', value: r.tempsRepos != null ? '${r.tempsRepos} min' : '—'),
            _InfoRow(label: 'Méthode roulage', value: r.methodeRoulage ?? '—'),
            _InfoRow(label: 'Temps cuisson', value: r.tempsCuisson != null ? '${r.tempsCuisson} min' : '—'),
            _InfoRow(label: 'Méthode séchage', value: r.methodeSechage ?? '—'),
            _InfoRow(label: 'Conservation', value: r.conservation ?? '—'),
            _InfoRow(label: 'Type recette', value: r.typeRecette ?? '—'),
            const Divider(height: 24),
            _InfoRow(label: 'Créée le', value: _formatDateTime(r.dateCreation)),
            _InfoRow(label: 'Modifiée le', value: _formatDateTime(r.dateModification)),
            if (!r.isSynced)
              _InfoRow(label: 'Statut sync', value: 'Non synchronisé', valueColor: Colors.orange),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientsSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Ingrédients (${data.ingredients.length})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                if (data.ingredients.isNotEmpty)
                  Text('Total: ${_calculateTotal(data.ingredients)}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.primary)),
              ],
            ),
            const SizedBox(height: 12),
            if (data.ingredients.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text('Aucun ingrédient', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: data.ingredients.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final ing = data.ingredients[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Text('${ing.ordre}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    title: Text(ing.nom, style: const TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: Text('${ing.categorie ?? '—'} • ${ing.quantite ?? 0} ${ing.unite ?? ''}'),
                    trailing: ing.notes != null && ing.notes!.isNotEmpty
                        ? Icon(Icons.note_alt, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant)
                        : null,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEtapesSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Étapes (${data.etapes.length})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (data.etapes.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text('Aucune étape', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: data.etapes.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final etape = data.etapes[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Text('${etape.ordre}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                    title: Text(etape.description, style: const TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: _buildEtapeDetails(etape),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget? _buildEtapeDetails(EtapeData etape) {
    final parts = <String>[];
    if (etape.duree != null && etape.duree!.isNotEmpty) parts.add('⏱ ${etape.duree}');
    if (etape.temperature != null && etape.temperature!.isNotEmpty) parts.add('🌡 ${etape.temperature}');
    if (parts.isEmpty) return null;
    return Text(parts.join(' • '), style: const TextStyle(fontSize: 12));
  }

  Widget _buildNotesSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notes', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(data.recette.notes!, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  Widget _buildResultatsSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events, color: Colors.amber),
                const SizedBox(width: 8),
                Text('Résultats', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Text(data.recette.resultats!, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  void _showVersionHistory(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SizedBox(
        height: 300,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Historique des versions', style: Theme.of(context).textTheme.titleLarge),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder(
                future: ref.read(recipeDetailProvider(recipeId).notifier).loadVersions(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  // TODO: Display versions list
                  return const Center(child: Text('Versions à implémenter'));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _calculateTotal(List<IngredientData> ingredients) {
    // Simple total calculation - would need unit conversion in real app
    return ingredients.where((i) => i.quantite != null).length.toString();
  }
}

class _StatusChip extends StatelessWidget {
  final String statut;
  const _StatusChip({required this.statut});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (statut) {
      case 'valide': color = Colors.green; break;
      case 'teste': color = Colors.blue; break;
      case 'archive': color = Colors.grey; break;
      case 'a_completer': color = Colors.orange; break;
      default: color = Colors.grey;
    }
    return Chip(
      label: Text(statut.capitalize(), style: const TextStyle(fontSize: 11, color: Colors.white)),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _InfoChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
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

extension StringDetailExtension on String {
  String capitalize() => isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
}