// Recipe Form Screen (Create / Edit)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/recipes/data/recipe_repository.dart';
import 'package:boilielab_mobile/src/features/recipes/domain/recipe_state.dart';
import 'package:boilielab_mobile/src/shared/widgets/custom_text_field.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';
import 'package:boilielab_mobile/src/shared/widgets/image_picker_widget.dart';
import 'package:boilielab_mobile/src/app/routes.dart';

class RecipeFormScreen extends ConsumerStatefulWidget {
  final int? recipeId;

  const RecipeFormScreen({super.key, this.recipeId});

  @override
  ConsumerState<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends ConsumerState<RecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  // Controllers for base fields
  final _nomController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categorieController = TextEditingController();
  final _objectifController = TextEditingController();
  final _notesController = TextEditingController();
  final _quantiteReferenceController = TextEditingController();
  final _uniteReferenceController = TextEditingController();
  final _diametreController = TextEditingController();
  final _tempsReposController = TextEditingController();
  final _methodeRoulageController = TextEditingController();
  final _tempsCuissonController = TextEditingController();
  final _methodeSechageController = TextEditingController();
  final _conservationController = TextEditingController();
  final _resultatsController = TextEditingController();

  String _selectedStatut = 'brouillon';
  String? _selectedTypeRecette;

  // Image state
  List<String> _imagePaths = [];
  List<String> _imageUrls = [];

  final List<String> _statuts = ['brouillon', 'teste', 'valide', 'archive', 'a_completer'];
  final List<String> _typesRecette = ['base', 'arome', 'mixte', 'particule'];

  @override
  void initState() {
    super.initState();
    if (widget.recipeId != null) {
      // Load existing recipe for editing
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // The state will be loaded via the provider
      });
    } else {
      // Initialize new recipe form
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(recipeFormProvider.notifier).initNew();
      });
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _descriptionController.dispose();
    _categorieController.dispose();
    _objectifController.dispose();
    _notesController.dispose();
    _quantiteReferenceController.dispose();
    _uniteReferenceController.dispose();
    _diametreController.dispose();
    _tempsReposController.dispose();
    _methodeRoulageController.dispose();
    _tempsCuissonController.dispose();
    _methodeSechageController.dispose();
    _conservationController.dispose();
    _resultatsController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(recipeFormProvider);
    final isEditing = widget.recipeId != null;

    // Sync controllers with state when loading existing recipe
    ref.listen<RecipeFormState>(recipeFormProvider, (previous, next) {
      if (next is RecipeFormReady && previous is! RecipeFormReady) {
        _syncControllers(next.data);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier la recette' : 'Nouvelle recette'),
        actions: [
          if (state is RecipeFormReady && state.isEditing)
            IconButton(
              icon: const Icon(Icons.content_copy),
              onPressed: () => _showDuplicateDialog(context),
              tooltip: 'Dupliquer',
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: _buildBody(context, state),
      ),
      bottomNavigationBar: _buildBottomBar(context, state),
    );
  }

  Widget _buildBody(BuildContext context, RecipeFormState state) {
    if (state is RecipeFormLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is RecipeFormError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Erreur: ${state.message}'),
            const SizedBox(height: 16),
            PrimaryButton(text: 'Réessayer', onPressed: () {
              if (widget.recipeId != null) {
                ref.read(recipeFormProvider.notifier).initEdit(
                  // Need to load from detail - simplified
                  RecetteDetailData(
                    recette: RecetteData(
                      id: widget.recipeId!,
                      nom: '',
                      statut: 'brouillon',
                      version: 1,
                      dateCreation: DateTime.now(),
                      dateModification: DateTime.now(),
                      isSynced: false,
                    ),
                    ingredients: [],
                    etapes: [],
                  ),
                );
              } else {
                ref.read(recipeFormProvider.notifier).initNew();
              }
            }),
          ],
        ),
      );
    }
    if (state is! RecipeFormReady) {
      return const Center(child: CircularProgressIndicator());
    }

    final data = state.data;

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        _buildBasicInfoSection(context, data),
        const SizedBox(height: 24),
        _buildQuantitesSection(context, data),
        const SizedBox(height: 24),
        _buildProcessSection(context, data),
        const SizedBox(height: 24),
        _buildImagesSection(context, data),
        const SizedBox(height: 24),
        _buildIngredientsSection(context, data),
        const SizedBox(height: 24),
        _buildEtapesSection(context, data),
        const SizedBox(height: 24),
        _buildNotesResultsSection(context, data),
        const SizedBox(height: 100), // Space for bottom bar
      ],
    );
  }

  Widget _buildBasicInfoSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Informations de base', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _nomController,
              label: 'Nom de la recette *',
              hint: 'Ex: Coco-Banane Spéciale',
              validator: (v) => v?.isEmpty ?? true ? 'Nom requis' : null,
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(nom: v),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _descriptionController,
              label: 'Description',
              hint: 'Description courte de la recette',
              maxLines: 3,
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(description: v),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _categorieController,
                    label: 'Catégorie',
                    hint: 'Ex: Bouillettes, Pop-ups...',
                    onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(categorie: v),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedStatut,
                    decoration: const InputDecoration(labelText: 'Statut *', border: OutlineInputBorder()),
                    items: _statuts.map((s) => DropdownMenuItem(value: s, child: Text(s.capitalize()))).toList(),
                    onChanged: (v) {
                      setState(() => _selectedStatut = v!);
                      ref.read(recipeFormProvider.notifier).updateRecetteBase(statut: v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _objectifController,
              label: 'Objectif',
              hint: 'Ex: Gros poissons, Eau trouble...',
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(objectif: v),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedTypeRecette,
              decoration: const InputDecoration(labelText: 'Type de recette', border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem(value: null, child: Text('Non spécifié')),
                ..._typesRecette.map((t) => DropdownMenuItem(value: t, child: Text(t.capitalize()))),
              ],
              onChanged: (v) {
                setState(() => _selectedTypeRecette = v);
                ref.read(recipeFormProvider.notifier).updateRecetteBase(typeRecette: v);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantitesSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quantités & Dimensions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _quantiteReferenceController,
                    label: 'Quantité référence',
                    hint: '1000',
                    keyboardType: TextInputType.number,
                    onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(
                      quantiteReference: int.tryParse(v),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: CustomTextField(
                    controller: _uniteReferenceController,
                    label: 'Unité',
                    hint: 'g',
                    onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(uniteReference: v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _diametreController,
              label: 'Diamètre (mm)',
              hint: '20',
              keyboardType: TextInputType.number,
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(
                diametre: int.tryParse(v),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Processus de fabrication', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _tempsReposController,
                    label: 'Temps repos (min)',
                    hint: '30',
                    keyboardType: TextInputType.number,
                    onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(
                      tempsRepos: int.tryParse(v),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: CustomTextField(
                    controller: _tempsCuissonController,
                    label: 'Temps cuisson (min)',
                    hint: '2',
                    keyboardType: TextInputType.number,
                    onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(
                      tempsCuisson: int.tryParse(v),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _methodeRoulageController,
              label: 'Méthode roulage',
              hint: 'À la main / Rouleau / Machine',
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(methodeRoulage: v),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _methodeSechageController,
              label: 'Méthode séchage',
              hint: 'Air libre / Déshydrateur / Four',
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(methodeSechage: v),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _conservationController,
              label: 'Conservation',
              hint: 'Congélateur / Frigo / Sec',
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(conservation: v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagesSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: MultiImagePickerWidget(
          imagePaths: _imagePaths,
          imageUrls: _imageUrls,
          onImagesChanged: (newPaths) {
            setState(() {
              _imagePaths = newPaths;
            });
            ref.read(recipeFormProvider.notifier).updateRecetteBase(
              imagePaths: newPaths,
            );
          },
          maxImages: 5,
          label: 'Photos de la recette',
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
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _showIngredientDialog(context, ref),
                ),
              ],
            ),
            if (data.ingredients.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                      const SizedBox(height: 8),
                      Text('Aucun ingrédient', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => _showIngredientDialog(context, ref),
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter un ingrédient'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                onReorder: (oldIndex, newIndex) => ref.read(recipeFormProvider.notifier).reorderIngredients(oldIndex, newIndex),
                children: data.ingredients.asMap().entries.map((entry) {
                  final index = entry.key;
                  final ing = entry.value;
                  return _IngredientTile(
                    key: ValueKey(ing.id),
                    index: index,
                    ingredient: ing,
                    onEdit: () => _showIngredientDialog(context, ref, index: index, ingredient: ing),
                    onDelete: () => ref.read(recipeFormProvider.notifier).removeIngredient(index),
                  );
                }).toList(),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Étapes (${data.etapes.length})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _showEtapeDialog(context, ref),
                ),
              ],
            ),
            if (data.etapes.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.format_list_numbered_outlined, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                      const SizedBox(height: 8),
                      Text('Aucune étape', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => _showEtapeDialog(context, ref),
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter une étape'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                onReorder: (oldIndex, newIndex) => ref.read(recipeFormProvider.notifier).reorderEtapes(oldIndex, newIndex),
                children: data.etapes.asMap().entries.map((entry) {
                  final index = entry.key;
                  final etape = entry.value;
                  return _EtapeTile(
                    key: ValueKey(etape.id),
                    index: index,
                    etape: etape,
                    onEdit: () => _showEtapeDialog(context, ref, index: index, etape: etape),
                    onDelete: () => ref.read(recipeFormProvider.notifier).removeEtape(index),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesResultsSection(BuildContext context, RecetteDetailData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notes & Résultats', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _notesController,
              label: 'Notes',
              hint: 'Notes personnelles, astuces...',
              maxLines: 3,
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(notes: v),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _resultatsController,
              label: 'Résultats de pêche',
              hint: 'Poids, nombre, conditions...',
              maxLines: 3,
              onChanged: (v) => ref.read(recipeFormProvider.notifier).updateRecetteBase(resultats: v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, RecipeFormState state) {
    final isLoading = state is RecipeFormLoading;
    final isReady = state is RecipeFormReady;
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

  void _syncControllers(RecetteDetailData data) {
    final r = data.recette;
    _nomController.text = r.nom;
    _descriptionController.text = r.description ?? '';
    _categorieController.text = r.categorie ?? '';
    _objectifController.text = r.objectif ?? '';
    _notesController.text = r.notes ?? '';
    _quantiteReferenceController.text = r.quantiteReference?.toString() ?? '';
    _uniteReferenceController.text = r.uniteReference ?? 'g';
    _diametreController.text = r.diametre?.toString() ?? '';
    _tempsReposController.text = r.tempsRepos?.toString() ?? '';
    _methodeRoulageController.text = r.methodeRoulage ?? '';
    _tempsCuissonController.text = r.tempsCuisson?.toString() ?? '';
    _methodeSechageController.text = r.methodeSechage ?? '';
    _conservationController.text = r.conservation ?? '';
    _resultatsController.text = r.resultats ?? '';
    _selectedStatut = r.statut;
    _selectedTypeRecette = r.typeRecette;
    _imagePaths = r.imagePath != null && r.imagePath!.isNotEmpty ? [r.imagePath!] : [];
    _imageUrls = r.imageUrl != null && r.imageUrl!.isNotEmpty ? [r.imageUrl!] : [];
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await ref.read(recipeFormProvider.notifier).save();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.recipeId != null ? 'Recette modifiée' : 'Recette créée')),
        );
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showIngredientDialog(BuildContext context, WidgetRef ref, {int? index, IngredientData? ingredient}) {
    final isEditing = index != null && ingredient != null;
    final nomController = TextEditingController(text: ingredient?.nom ?? '');
    final categorieController = TextEditingController(text: ingredient?.categorie ?? '');
    final quantiteController = TextEditingController(text: ingredient?.quantite?.toString() ?? '');
    final uniteController = TextEditingController(text: ingredient?.unite ?? 'g');
    final notesController = TextEditingController(text: ingredient?.notes ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'Modifier l\'ingrédient' : 'Ajouter un ingrédient'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomTextField(controller: nomController, label: 'Nom *', hint: 'Farine de blé', validator: (v) => v?.isEmpty ?? true ? 'Requis' : null),
              const SizedBox(height: 12),
              CustomTextField(controller: categorieController, label: 'Catégorie', hint: 'Farines et bases'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: CustomTextField(controller: quantiteController, label: 'Quantité', hint: '500', keyboardType: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(child: CustomTextField(controller: uniteController, label: 'Unité', hint: 'g')),
                ],
              ),
              const SizedBox(height: 12),
              CustomTextField(controller: notesController, label: 'Notes', hint: 'Optionnel', maxLines: 2),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          PrimaryButton(
            text: isEditing ? 'Modifier' : 'Ajouter',
            isFullWidth: false,
            onPressed: () {
              if (nomController.text.isEmpty) return;
              final newIngredient = IngredientData(
                id: ingredient?.id ?? DateTime.now().millisecondsSinceEpoch,
                recetteId: widget.recipeId ?? 0,
                nom: nomController.text,
                categorie: categorieController.text.isEmpty ? null : categorieController.text,
                quantite: double.tryParse(quantiteController.text),
                unite: uniteController.text.isEmpty ? 'g' : uniteController.text,
                ordre: ingredient?.ordre ?? 0,
                notes: notesController.text.isEmpty ? null : notesController.text,
              );
              if (isEditing) {
                ref.read(recipeFormProvider.notifier).updateIngredient(index, newIngredient);
              } else {
                ref.read(recipeFormProvider.notifier).addIngredient(newIngredient);
              }
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showEtapeDialog(BuildContext context, WidgetRef ref, {int? index, EtapeData? etape}) {
    final isEditing = index != null && etape != null;
    final descriptionController = TextEditingController(text: etape?.description ?? '');
    final dureeController = TextEditingController(text: etape?.duree ?? '');
    final temperatureController = TextEditingController(text: etape?.temperature ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'Modifier l\'étape' : 'Ajouter une étape'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomTextField(controller: descriptionController, label: 'Description *', hint: 'Mélanger les ingrédients secs', validator: (v) => v?.isEmpty ?? true ? 'Requis' : null, maxLines: 3),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: CustomTextField(controller: dureeController, label: 'Durée', hint: '10 min')),
                  const SizedBox(width: 12),
                  Expanded(child: CustomTextField(controller: temperatureController, label: 'Température', hint: '—')),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          PrimaryButton(
            text: isEditing ? 'Modifier' : 'Ajouter',
            isFullWidth: false,
            onPressed: () {
              if (descriptionController.text.isEmpty) return;
              final newEtape = EtapeData(
                id: etape?.id ?? DateTime.now().millisecondsSinceEpoch,
                recetteId: widget.recipeId ?? 0,
                ordre: etape?.ordre ?? 0,
                description: descriptionController.text,
                duree: dureeController.text.isEmpty ? null : dureeController.text,
                temperature: temperatureController.text.isEmpty ? null : temperatureController.text,
              );
              if (isEditing) {
                ref.read(recipeFormProvider.notifier).updateEtape(index, newEtape);
              } else {
                ref.read(recipeFormProvider.notifier).addEtape(newEtape);
              }
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showDuplicateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dupliquer la recette'),
        content: const Text('Cela créera une nouvelle recette basée sur celle-ci. Continuer ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          PrimaryButton(
            text: 'Dupliquer',
            isFullWidth: false,
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement duplication
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Duplication à implémenter')));
            },
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la recette ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.recipeId != null) {
                ref.read(recipeListProvider.notifier).deleteRecipe(widget.recipeId!);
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
}

class _IngredientTile extends StatelessWidget {
  final int index;
  final IngredientData ingredient;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _IngredientTile({
    super.key,
    required this.index,
    required this.ingredient,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey(ingredient.id),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text('${ingredient.ordre}', style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      title: Text(ingredient.nom, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text('${ingredient.quantite ?? 0} ${ingredient.unite ?? ''} • ${ingredient.categorie ?? '—'}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(icon: const Icon(Icons.edit), onPressed: onEdit, tooltip: 'Modifier'),
          IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: onDelete, tooltip: 'Supprimer'),
          const Icon(Icons.drag_indicator),
        ],
      ),
    );
  }
}

class _EtapeTile extends StatelessWidget {
  final int index;
  final EtapeData etape;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _EtapeTile({
    super.key,
    required this.index,
    required this.etape,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey(etape.id),
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Text('${etape.ordre}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
      title: Text(etape.description, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: _buildDetails(etape),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(icon: const Icon(Icons.edit), onPressed: onEdit, tooltip: 'Modifier'),
          IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: onDelete, tooltip: 'Supprimer'),
          const Icon(Icons.drag_indicator),
        ],
      ),
    );
  }

  Widget? _buildDetails(EtapeData etape) {
    final parts = <String>[];
    if (etape.duree != null && etape.duree!.isNotEmpty) parts.add('⏱ ${etape.duree}');
    if (etape.temperature != null && etape.temperature!.isNotEmpty) parts.add('🌡 ${etape.temperature}');
    if (parts.isEmpty) return null;
    return Text(parts.join(' • '), style: const TextStyle(fontSize: 12));
  }
}

extension StringFormExtension on String {
  String capitalize() => isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
}