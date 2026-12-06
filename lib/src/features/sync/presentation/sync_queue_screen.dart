// Sync Queue Screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_queue_state.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';

class SyncQueueScreen extends ConsumerWidget {
  const SyncQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syncQueueProvider);
    final notifier = ref.read(syncQueueProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('File d\'attente de synchronisation'),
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

  Widget _buildBody(BuildContext context, SyncQueueState state, SyncQueueNotifier notifier) {
    switch (state) {
      case SyncQueueLoading():
        return const Center(child: CircularProgressIndicator());
      case SyncQueueError(:final message):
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
      case SyncQueueLoaded(:final queue):
        if (queue.isEmpty) {
          return _buildEmptyState();
        }
        return RefreshIndicator(
          onRefresh: () async {
            notifier.refresh();
            return Future.value();
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: queue.length,
            itemBuilder: (context, index) {
              final item = queue[index];
              return _QueueItem(item: item);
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
          Icon(Icons.queue_outlined, size: 80, color: Colors.grey),
          SizedBox(height: 24),
          Text(
            'File d\'attente vide',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Aucune opération en attente de synchronisation.',
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _QueueItem extends StatelessWidget {
  final SyncQueueItem item;

  const _QueueItem({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            item.operation == 'create' ? Icons.add : (item.operation == 'update' ? Icons.edit : Icons.delete),
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(
          '${item.entityType.capitalize()} - ${item.operation}',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Tentatives: ${item.tentatives}'),
            if (item.version != null) Text('Version: ${item.version}'),
            const SizedBox(height: 4),
            Text(
              '${item.dateCreation.day.toString().padLeft(2, '0')}/${item.dateCreation.month.toString().padLeft(2, '0')}/${item.dateCreation.year}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: const Icon(Icons.pending_actions, color: Colors.orange),
      ),
    );
  }
}

extension StringQueueExt on String {
  String capitalize() => isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
}
