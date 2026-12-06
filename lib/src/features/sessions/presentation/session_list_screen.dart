// Session List Screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/sessions/domain/session_state.dart';
import 'package:boilielab_mobile/src/features/sessions/data/session_repository.dart';
import 'package:boilielab_mobile/src/shared/widgets/custom_text_field.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';
import 'package:boilielab_mobile/src/app/routes.dart';

class SessionListScreen extends ConsumerStatefulWidget {
  const SessionListScreen({super.key});

  @override
  ConsumerState<SessionListScreen> createState() => _SessionListScreenState();
}

class _SessionListScreenState extends ConsumerState<SessionListScreen> {
  int? _filterRecetteId;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionListProvider);
    final notifier = ref.read(sessionListProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sessions de pêche'),
        actions: [
          if (_filterRecetteId != null)
            IconButton(
              icon: const Icon(Icons.filter_alt_off),
              onPressed: () {
                setState(() => _filterRecetteId = null);
                notifier.filterByRecette(null);
              },
              tooltip: 'Retirer le filtre recette',
            ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showRecetteFilter(context, notifier),
            tooltip: 'Filtrer par recette',
          ),
        ],
      ),
      body: _buildBody(context, state, notifier),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.sessionCreate),
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle session'),
      ),
    );
  }

  Widget _buildBody(BuildContext context, SessionListState state, SessionListNotifier notifier) {
    switch (state) {
      case SessionListLoading():
        return const Center(child: CircularProgressIndicator());
      case SessionListError(:final message):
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
      case SessionListLoaded(:final sessions):
        if (sessions.isEmpty) {
          return _buildEmptyState(notifier);
        }
        return RefreshIndicator(
          onRefresh: () => notifier.refresh(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];
              return _SessionCard(session: session);
            },
          ),
        );
    }
  }

  Widget _buildEmptyState(SessionListNotifier notifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.waves_outlined,
              size: 100,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              'Aucune session',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Enregistrez vos sorties de pêche pour tracker vos résultats',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              text: 'Nouvelle session',
              onPressed: () => Navigator.pushNamed(context, AppRoutes.sessionCreate),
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

  void _showRecetteFilter(BuildContext context, SessionListNotifier notifier) {
    // Show a dialog to select a recipe to filter by
    // For now, just show a simple input
    final controller = TextEditingController(text: _filterRecetteId?.toString() ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtrer par recette'),
        content: CustomTextField(
          controller: controller,
          label: 'ID de la recette',
          hint: 'Laisser vide pour tout afficher',
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              final id = int.tryParse(controller.text);
              setState(() => _filterRecetteId = id);
              notifier.filterByRecette(id);
              Navigator.pop(context);
            },
            child: const Text('Filtrer'),
          ),
          if (_filterRecetteId != null)
            TextButton(
              onPressed: () {
                setState(() => _filterRecetteId = null);
                notifier.filterByRecette(null);
                Navigator.pop(context);
              },
              child: const Text('Tout afficher'),
            ),
        ],
      ),
    );
  }
}

class _SessionCard extends ConsumerWidget {
  final SessionData session;

  const _SessionCard({required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showDetailDialog(context),
        borderRadius: BorderRadius.circular(16),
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
                        Row(
                          children: [
                            if (session.recetteNom != null) ...[
                              Chip(
                                label: Text(session.recetteNom!, style: const TextStyle(fontSize: 11)),
                                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              _formatDate(session.dateSession),
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                        if (session.lieu != null && session.lieu!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.location_on, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              const SizedBox(width: 4),
                              Text(
                                session.lieu!,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!session.isSynced)
                    Icon(Icons.cloud_off, size: 18, color: Colors.orange),
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleAction(context, ref, value),
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                      const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: Colors.red))),
                    ],
                    child: Icon(Icons.more_vert, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              if (session.conditions != null && session.conditions!.isNotEmpty) ...[
                const SizedBox(height: 12),
                _InfoRow(icon: Icons.cloud, label: 'Conditions', value: session.conditions!),
              ],
              if (session.resultats != null && session.resultats!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.emoji_events, label: 'Résultats', value: session.resultats!),
              ],
              if (session.notes != null && session.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.note, label: 'Notes', value: session.notes!),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showDetailDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Session du ${_formatDate(session.dateSession)}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (session.recetteNom != null) _DetailRow(label: 'Recette', value: session.recetteNom!),
            _DetailRow(label: 'Date', value: _formatDateTime(session.dateSession)),
            if (session.lieu != null) _DetailRow(label: 'Lieu', value: session.lieu!),
            if (session.conditions != null) _DetailRow(label: 'Conditions', value: session.conditions!),
            if (session.resultats != null) _DetailRow(label: 'Résultats', value: session.resultats!),
            if (session.notes != null) _DetailRow(label: 'Notes', value: session.notes!),
            if (!session.isSynced) _DetailRow(label: 'Sync', value: 'Non synchronisé', valueColor: Colors.orange),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.sessionEdit, arguments: session.id);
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
        Navigator.pushNamed(context, AppRoutes.sessionEdit, arguments: session.id);
        break;
      case 'delete':
        _confirmDelete(context, ref);
        break;
    }
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la session ?'),
        content: Text('Voulez-vous vraiment supprimer la session du ${_formatDate(session.dateSession)} ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(sessionListProvider.notifier).deleteSession(session.id);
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

  String _formatDateTime(DateTime date) {
    return '${_formatDate(date)} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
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
            width: 100,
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
              Text(value, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}