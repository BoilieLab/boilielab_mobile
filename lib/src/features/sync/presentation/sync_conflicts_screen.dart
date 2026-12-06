// Sync Conflicts Screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_conflicts_state.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';

class SyncConflictsScreen extends ConsumerWidget {
  const SyncConflictsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syncConflictsProvider);
    final notifier = ref.read(syncConflictsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conflits de synchronisation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => notifier.refresh(),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _buildBody(context, state, notifier),
      floatingActionButton: PrimaryButton(
        text: 'Actualiser',
        icon: Icons.refresh,
        isFullWidth: false,
        onPressed: () => notifier.refresh(),
      ),
    );
  }

  Widget _buildBody(BuildContext context, SyncConflictsState state, SyncConflictsNotifier notifier) {
    switch (state) {
      case SyncConflictsLoading():
        return const Center(child: CircularProgressIndicator());
      case SyncConflictsError(:final message):
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Erreur: $message'),
              const SizedBox(height: 16),
              PrimaryButton(text: 'Réessayer', onPressed: () => notifier.refresh()),
            ],
          ),
        );
      case SyncConflictsLoaded(:final conflicts):
        if (conflicts.isEmpty) {
          return _buildEmptyState();
        }
        return RefreshIndicator(
          onRefresh: () async {
            notifier.refresh();
            return Future.value();
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: conflicts.length,
            itemBuilder: (context, index) {
              final conflict = conflicts[index];
              final isResolved = conflict.resolved == true;
              return _ConflictItem(
                conflict: conflict,
                isResolved: isResolved,
                onResolve: (resolution) => _showResolveDialog(context, notifier, conflict.id, resolution),
                onDismiss: () => _showDismissDialog(context, notifier, conflict.id),
              );
            },
          ),
        );
    }
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.warning_outlined, size: 80, color: Colors.grey),
          SizedBox(height: 24),
          Text(
            'Aucun conflit',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Aucun conflit de synchronisation à résoudre.',
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showResolveDialog(BuildContext context, SyncConflictsNotifier notifier, int conflictId, String resolution) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Résoudre le conflit #$conflictId'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Comment souhaitez-vous résoudre ce conflit ?'),
            const SizedBox(height: 16),
            ...['server_wins', 'client_wins', 'merged'].map((r) => ListTile(
              title: Text(r == 'server_wins' ? 'Garder la version serveur' :
                  r == 'client_wins' ? 'Garder la version locale' : 'Fusionner les données'),
              onTap: () {
                Navigator.pop(context);
                notifier.resolveConflict(conflictId, r);
              },
            )),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        ],
      ),
    );
  }

  void _showDismissDialog(BuildContext context, SyncConflictsNotifier notifier, int conflictId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rejeter le conflit ?'),
        content: const Text('Cette action supprimera le conflit sans résoudre les données.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              notifier.dismissConflict(conflictId);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Rejeter'),
          ),
        ],
      ),
    );
  }
}

class _ConflictItem extends StatelessWidget {
  final SyncConflict conflict;
  final bool isResolved;
  final void Function(String) onResolve;
  final VoidCallback onDismiss;

  const _ConflictItem({
    required this.conflict,
    required this.isResolved,
    required this.onResolve,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isResolved ? Colors.green : Colors.orange,
          child: Icon(
            isResolved ? Icons.check_circle : Icons.warning,
            color: Colors.white,
          ),
        ),
        title: Text(
          '${conflict.entityType.capitalize()} - #{conflict.entityId}',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Type: ${conflict.conflictType}'),
            Text('Appareil: ${conflict.appareil}'),
            if (!isResolved)
              Text('Créé le ${conflict.dateCreation.day.toString().padLeft(2, '0')}/${conflict.dateCreation.month.toString().padLeft(2, '0')}/${conflict.dateCreation.year}',
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        trailing: isResolved
            ? const Icon(Icons.check_circle, color: Colors.green)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () => onResolve('server_wins'),
                    tooltip: 'Garder le serveur',
                  ),
                  IconButton(
                    icon: const Icon(Icons.device_unknown, color: Colors.blue),
                    onPressed: () => onResolve('client_wins'),
                    tooltip: 'Garder le local',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: onDismiss,
                    tooltip: 'Rejeter',
                  ),
                ],
              ),
      ),
    );
  }
}

extension StringConflictExt on String {
  String capitalize() => isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
}
