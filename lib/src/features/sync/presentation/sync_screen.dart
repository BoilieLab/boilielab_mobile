// Sync Screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/features/sync/data/sync_service.dart';
import 'package:boilielab_mobile/src/core/storage/secure_storage.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';
import 'package:boilielab_mobile/src/app/routes.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_history_state.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_queue_state.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_conflicts_state.dart';

class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({super.key});

  @override
  ConsumerState<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends ConsumerState<SyncScreen> {
  bool _isSyncing = false;
  String _lastSyncMessage = '';
  String _deviceId = '';

  @override
  void initState() {
    super.initState();
    _loadDeviceId();
  }

  Future<void> _loadDeviceId() async {
    final storage = ref.read(secureStorageProvider);
    final deviceId = await storage.getOrCreateDeviceId();
    setState(() => _deviceId = deviceId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Synchronisation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Device Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appareil', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _InfoRow(label: 'ID appareil', value: _deviceId.isEmpty ? '—' : _deviceId),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      text: 'Vérifier le statut',
                      icon: Icons.info,
                      isFullWidth: false,
                      onPressed: _checkStatus,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Sync Actions
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      text: 'Pull (Récupérer depuis le serveur)',
                      icon: Icons.cloud_download,
                      onPressed: _isSyncing ? null : () => _performSync(pullOnly: true),
                      isLoading: _isSyncing,
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      text: 'Push (Envoyer vers le serveur)',
                      icon: Icons.cloud_upload,
                      onPressed: _isSyncing ? null : () => _performSync(pushOnly: true),
                      isLoading: _isSyncing,
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      text: 'Sync complète (Pull + Push)',
                      icon: Icons.sync,
                      isFullWidth: true,
                      onPressed: _isSyncing ? null : _performFullSync,
                      isLoading: _isSyncing,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Sync Status
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('État de la synchronisation', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _InfoRow(label: 'Dernière action', value: _lastSyncMessage.isEmpty ? '—' : _lastSyncMessage),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Navigation vers écrans dédiés
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Détails de synchronisation', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _SyncActionTile(
                      icon: Icons.history,
                      title: 'Historique',
                      subtitle: 'Voir l\'historique des synchronisations',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.syncHistory),
                    ),
                    _SyncActionTile(
                      icon: Icons.queue,
                      title: 'File d\'attente',
                      subtitle: 'Voir les opérations en attente',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.syncQueue),
                    ),
                    _SyncActionTile(
                      icon: Icons.warning,
                      title: 'Conflits',
                      subtitle: 'Résoudre les conflits de synchronisation',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.syncConflicts),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _performSync({bool pullOnly = false, bool pushOnly = false}) async {
    setState(() {
      _isSyncing = true;
      _lastSyncMessage = pullOnly ? 'Pull en cours...' : (pushOnly ? 'Push en cours...' : 'Sync en cours...');
    });

    try {
      final syncService = ref.read(syncServiceProvider);

      if (pullOnly || !pushOnly) {
        await syncService.pull(full: false);
        _lastSyncMessage = 'Pull terminé avec succès';
      }

      if (pushOnly || !pullOnly) {
        await syncService.push();
        _lastSyncMessage = 'Push terminé avec succès';
      }

      if (!pullOnly && !pushOnly) {
        _lastSyncMessage = 'Sync complète terminée';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_lastSyncMessage), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      _lastSyncMessage = 'Erreur: $e';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_lastSyncMessage), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _performFullSync() async {
    await _performSync(pullOnly: false, pushOnly: false);
  }

  Future<void> _checkStatus() async {
    try {
      final syncService = ref.read(syncServiceProvider);
      final storage = ref.read(secureStorageProvider);
      final deviceId = await storage.getOrCreateDeviceId();
      final status = await syncService.getSyncStatus(deviceId);

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Statut de synchronisation'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailRow(label: 'Appareil', value: status.appareil),
                _DetailRow(label: 'Dernière sync', value: status.lastSync?.toString() ?? 'Jamais'),
                _DetailRow(label: 'Opérations en attente', value: '${status.pendingOperations}'),
                _DetailRow(label: 'Conflits non résolus', value: '${status.unresolvedConflicts}'),
                _DetailRow(label: 'En ligne', value: status.isOnline ? 'Oui' : 'Non', valueColor: status.isOnline ? Colors.green : Colors.red),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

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
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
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

class _SyncActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SyncActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}
