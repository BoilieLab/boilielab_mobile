// Session Form Screen (Create / Edit) - avec Recipe Picker
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/sessions/domain/session_state.dart';
import 'package:boilielab_mobile/src/features/sessions/data/session_repository.dart';
import 'package:boilielab_mobile/src/features/recipes/domain/recipe_state.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';
import 'package:boilielab_mobile/src/shared/widgets/custom_text_field.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';
import 'package:boilielab_mobile/src/shared/widgets/image_picker_widget.dart';
import 'package:boilielab_mobile/src/app/routes.dart';

class SessionFormScreen extends ConsumerStatefulWidget {
  final int? sessionId;

  const SessionFormScreen({super.key, this.sessionId});

  @override
  ConsumerState<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends ConsumerState<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _dateController = TextEditingController();
  final _lieuController = TextEditingController();
  final _conditionsController = TextEditingController();
  final _resultatsController = TextEditingController();
  final _notesController = TextEditingController();
  final _recetteController = TextEditingController();

  DateTime _selectedDate = DateTime.now();

  // Image state
  String? _imagePath;
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _dateController.text = _formatDate(_selectedDate);
    if (widget.sessionId != null) {
      // Will be loaded via provider listener
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(sessionFormProvider.notifier).initNew();
      });
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _lieuController.dispose();
    _conditionsController.dispose();
    _resultatsController.dispose();
    _notesController.dispose();
    _recetteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionFormProvider);
    final isEditing = widget.sessionId != null;

    ref.listen<SessionFormState>(sessionFormProvider, (previous, next) {
      if (next is SessionFormReady && previous is! SessionFormReady) {
        _syncControllers(next.data);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier la session' : 'Nouvelle session'),
      ),
      body: Form(
        key: _formKey,
        child: _buildBody(context, state),
      ),
      bottomNavigationBar: _buildBottomBar(context, state),
    );
  }

  Widget _buildBody(BuildContext context, SessionFormState state) {
    if (state is SessionFormLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is SessionFormError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Erreur: ${state.message}'),
            const SizedBox(height: 16),
            PrimaryButton(text: 'Réessayer', onPressed: () {
              if (widget.sessionId != null) {
                // Reload
              } else {
                ref.read(sessionFormProvider.notifier).initNew();
              }
            }),
          ],
        ),
      );
    }
    if (state is! SessionFormReady) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Informations principales', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                // Date picker
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date de la session *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      _formatDate(_selectedDate),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _lieuController,
                  label: 'Lieu',
                  hint: 'Ex: Étang du Moulin, Lac de...',
                  onChanged: (v) => ref.read(sessionFormProvider.notifier).updateField(lieu: v),
                ),
                const SizedBox(height: 16),
                // Recipe Picker
                _buildRecipePicker(context, state),
                const SizedBox(height: 16),
                // Image Picker
                ImagePickerWidget(
                  imageUrl: _imageUrl,
                  imagePath: _imagePath,
                  onImageSelected: (file) {
                    setState(() {
                      _imagePath = file?.path;
                      _imageUrl = null;
                    });
                    ref.read(sessionFormProvider.notifier).updateField(imagePath: file?.path, imageUrl: null);
                  },
                  label: 'Photo de la session',
                  height: 180,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Conditions de pêche', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _conditionsController,
                  label: 'Conditions',
                  hint: 'Météo, température eau, vent, pression...',
                  maxLines: 3,
                  onChanged: (v) => ref.read(sessionFormProvider.notifier).updateField(conditions: v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Résultats', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _resultatsController,
                  label: 'Résultats *',
                  hint: 'Ex: 3 carpes (12kg, 15kg, 9kg) - 2 détections',
                  maxLines: 3,
                  validator: (v) => v?.isEmpty ?? true ? 'Résultats requis' : null,
                  onChanged: (v) => ref.read(sessionFormProvider.notifier).updateField(resultats: v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notes', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _notesController,
                  label: 'Notes',
                  hint: 'Montages utilisés, appâts, observations...',
                  maxLines: 3,
                  onChanged: (v) => ref.read(sessionFormProvider.notifier).updateField(notes: v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildRecipePicker(BuildContext context, SessionFormReady state) {
    final hasRecipe = state.data.recetteId != null;
    final recipeName = state.data.recetteNom ?? 'Aucune recette sélectionnée';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recette utilisée', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _showRecipePickerBottomSheet(context),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).colorScheme.outline),
              borderRadius: BorderRadius.circular(12),
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            ),
            child: Row(
              children: [
                Icon(
                  hasRecipe ? Icons.menu_book : Icons.menu_book_outlined,
                  color: hasRecipe ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipeName,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: hasRecipe ? FontWeight.w500 : FontWeight.normal,
                              color: hasRecipe ? null : Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      if (hasRecipe) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Appuyer pour changer',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ] else ...[
                        const SizedBox(height: 2),
                        Text(
                          'Sélectionner une recette',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (hasRecipe)
                  IconButton(
                    icon: Icon(Icons.clear, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    onPressed: () {
                      _recetteController.clear();
                      ref.read(sessionFormProvider.notifier).updateField(recetteId: null, recetteNom: null);
                    },
                    tooltip: 'Retirer la recette',
                  )
                else
                  Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showRecipePickerBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _RecipePickerBottomSheet(
        onSelected: (recipeId, recipeName) {
          _recetteController.text = recipeName;
          ref.read(sessionFormProvider.notifier).updateField(recetteId: recipeId, recetteNom: recipeName);
        },
        currentRecipeId: (ref.read(sessionFormProvider) as SessionFormReady).data.recetteId,
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, SessionFormState state) {
    final isLoading = state is SessionFormLoading;
    final isReady = state is SessionFormReady;
    final isEditing = isReady && state.isEditing;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            if (isEditing)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isLoading ? null : () => _showDeleteDialog(context),
                  icon: const Icon(Icons.delete),
                  label: const Text('Supprimer'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            if (isEditing) const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: PrimaryButton(
                text: isEditing ? 'Enregistrer' : 'Créer',
                onPressed: isLoading ? null : _handleSave,
                isLoading: isLoading,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _syncControllers(SessionData data) {
    _selectedDate = data.dateSession;
    _dateController.text = _formatDate(_selectedDate);
    _lieuController.text = data.lieu ?? '';
    _conditionsController.text = data.conditions ?? '';
    _resultatsController.text = data.resultats ?? '';
    _notesController.text = data.notes ?? '';
    _recetteController.text = data.recetteNom ?? '';
    _imagePath = data.imagePath;
    _imageUrl = data.imageUrl;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = _formatDate(picked);
      });
      ref.read(sessionFormProvider.notifier).updateField(dateSession: picked);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await ref.read(sessionFormProvider.notifier).save();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.sessionId != null ? 'Session modifiée' : 'Session créée')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la session ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.sessionId != null) {
                ref.read(sessionListProvider.notifier).deleteSession(widget.sessionId!);
                Navigator.pop(context, true);
              }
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

class _RecipePickerBottomSheet extends ConsumerWidget {
  final Function(int, String) onSelected;
  final int? currentRecipeId;

  const _RecipePickerBottomSheet({
    required this.onSelected,
    this.currentRecipeId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipeState = ref.watch(recipeListProvider);

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Text('Choisir une recette', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Search field
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Rechercher une recette...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              onChanged: (value) {
                ref.read(recipeListProvider.notifier).loadRemote(search: value.isEmpty ? null : value, refresh: true);
              },
            ),
          ),
          // Recipe list
          Expanded(
            child: _buildRecipeList(context, ref, recipeState),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeList(BuildContext context, WidgetRef ref, RecipeListState state) {
    switch (state) {
      case RecipeListLoading():
        return const Center(child: CircularProgressIndicator());
      case RecipeListError(:final message):
        return Center(child: Text('Erreur: $message'));
      case RecipeListInitial():
        return const Center(child: CircularProgressIndicator());
      case RecipeListLoaded(:final recipes, :final hasMore, :final isLoadingMore):
        if (recipes.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.menu_book_outlined, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text('Aucune recette trouvée', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, AppRoutes.recetteCreate);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Créer une recette'),
                ),
              ],
            ),
          );
        }
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.pixels >= notification.metrics.maxScrollExtent - 200 && hasMore && !isLoadingMore) {
              ref.read(recipeListProvider.notifier).loadMore();
            }
            return false;
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: recipes.length + (hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= recipes.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              final recipe = recipes[index];
              final isSelected = recipe.id == currentRecipeId;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: isSelected ? Theme.of(context).colorScheme.primaryContainer : null,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      isSelected ? Icons.check : Icons.menu_book,
                      color: isSelected ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  title: Text(recipe.nom, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                  subtitle: recipe.description != null
                      ? Text(recipe.description!, maxLines: 1, overflow: TextOverflow.ellipsis)
                      : null,
                  trailing: isSelected
                      ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    onSelected(recipe.id, recipe.nom);
                    Navigator.pop(context);
                  },
                ),
              );
            },
          ),
        );
    }
  }
}