// Sync History Screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_history_state.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';

class SyncHistoryScreen extends ConsumerWidget {
  const SyncHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syncHistoryProvider);
    final notifier = ref.read(syncHistoryProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique de synchronisation'),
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

  Widget _buildBody(BuildContext context, SyncHistoryState state, SyncHistoryNotifier notifier) {
    switch (state) {
      case SyncHistoryLoading():
        return const Center(child: CircularProgressIndicator());
      case SyncHistoryError(:final message):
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
      case SyncHistoryLoaded(:final history):
        if (history.isEmpty) {
          return _buildEmptyState();
        }
        return RefreshIndicator(
          onRefresh: () async {
            notifier.refresh();
            return Future.value();
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: history.length,
            itemBuilder: (context, index) {
              final item = history[index];
              return _HistoryItem(item: item);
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
          Icon(Icons.history_outlined, size: 80, color: Colors.grey),
          SizedBox(height: 24),
          Text(
            'Aucun historique',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            "L'historique des synchronisations apparaîtra ici.",
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final SyncHistory item;

  const _HistoryItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final isSuccess = item.statut == 'success';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isSuccess ? Colors.green : Colors.red,
          child: Icon(
            item.type == 'pull' ? Icons.cloud_download : Icons.cloud_upload,
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(
          item.type == 'pull' ? 'Pull (Serveur → Appareil)' : 'Push (Appareil → Serveur)',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Statut: ${item.statut}'),
            if (item.recettesSync != null)
              Text('Recettes: ${item.recettesSync}'),
            if (item.ingredientsSync != null)
              Text('Ingrédients: ${item.ingredientsSync}'),
            if (item.sessionsSync != null)
              Text('Sessions: ${item.sessionsSync}'),
            if (item.erreur != null && item.erreur!.isNotEmpty)
              Text('Erreur: ${item.erreur}', style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 4),
            Text(
              '${item.dateSync.day.toString().padLeft(2, '0')}/${item.dateSync.month.toString().padLeft(2, '0')}/${item.dateSync.year} ${item.dateSync.hour.toString().padLeft(2, '0')}:${item.dateSync.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: Icon(
          isSuccess ? Icons.check_circle : Icons.error,
          color: isSuccess ? Colors.green : Colors.red,
        ),
      ),
    );
  }
}
