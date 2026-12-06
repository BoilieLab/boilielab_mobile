// Ingredient Form Screen (Create / Edit)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/features/ingredients/domain/ingredient_state.dart';
import 'package:boilielab_mobile/src/features/ingredients/data/ingredient_repository.dart';
import 'package:boilielab_mobile/src/shared/widgets/custom_text_field.dart';
import 'package:boilielab_mobile/src/shared/widgets/primary_button.dart';
import 'package:boilielab_mobile/src/app/routes.dart';

class IngredientFormScreen extends ConsumerStatefulWidget {
  final int? ingredientId;

  const IngredientFormScreen({super.key, this.ingredientId});

  @override
  ConsumerState<IngredientFormScreen> createState() => _IngredientFormScreenState();
}

class _IngredientFormScreenState extends ConsumerState<IngredientFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nomController = TextEditingController();
  final _categorieController = TextEditingController();
  final _uniteStockController = TextEditingController();
  final _quantiteStockController = TextEditingController();
  final _seuilAlerteController = TextEditingController();

  final List<String> _categories = [
    'Farines et bases',
    'Graines et particules',
    'Liquides et attractants',
    'Additifs',
    'Autres',
  ];

  final List<String> _unites = ['g', 'kg', 'ml', 'L', 'unité', 'cl'];

  String _selectedCategorie = 'Farines et bases';
  String _selectedUnite = 'g';

  @override
  void initState() {
    super.initState();
    if (widget.ingredientId != null) {
      // Will be loaded via provider listener
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(ingredientFormProvider.notifier).initNew();
      });
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _categorieController.dispose();
    _uniteStockController.dispose();
    _quantiteStockController.dispose();
    _seuilAlerteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ingredientFormProvider);
    final isEditing = widget.ingredientId != null;

    ref.listen<IngredientFormState>(ingredientFormProvider, (previous, next) {
      if (next is IngredientFormReady && previous is! IngredientFormReady) {
        _syncControllers(next.data);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier l\'ingrédient' : 'Nouvel ingrédient'),
      ),
      body: Form(
        key: _formKey,
        child: _buildBody(context, state),
      ),
      bottomNavigationBar: _buildBottomBar(context, state),
    );
  }

  Widget _buildBody(BuildContext context, IngredientFormState state) {
    if (state is IngredientFormLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is IngredientFormError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Erreur: ${state.message}'),
            const SizedBox(height: 16),
            PrimaryButton(text: 'Réessayer', onPressed: () {
              if (widget.ingredientId != null) {
                // Reload
              } else {
                ref.read(ingredientFormProvider.notifier).initNew();
              }
            }),
          ],
        ),
      );
    }
    if (state is! IngredientFormReady) {
      return const Center(child: CircularProgressIndicator());
    }

    final data = state.data;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Informations', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _nomController,
                  label: 'Nom *',
                  hint: 'Ex: Farine de blé',
                  validator: (v) => v?.isEmpty ?? true ? 'Nom requis' : null,
                  onChanged: (v) => ref.read(ingredientFormProvider.notifier).updateField(nom: v),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedCategorie,
                  decoration: const InputDecoration(labelText: 'Catégorie *', border: OutlineInputBorder()),
                  items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) {
                    setState(() => _selectedCategorie = v!);
                    ref.read(ingredientFormProvider.notifier).updateField(categorie: v);
                  },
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
                Text('Stock & Alertes', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _quantiteStockController,
                        label: 'Quantité en stock *',
                        hint: '0',
                        keyboardType: TextInputType.number,
                        validator: (v) => v?.isEmpty ?? true ? 'Requis' : null,
                        onChanged: (v) => ref.read(ingredientFormProvider.notifier).updateField(
                          quantiteStock: double.tryParse(v),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedUnite,
                        decoration: const InputDecoration(labelText: 'Unité *', border: OutlineInputBorder()),
                        items: _unites.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                        onChanged: (v) {
                          setState(() => _selectedUnite = v!);
                          ref.read(ingredientFormProvider.notifier).updateField(uniteStock: v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _seuilAlerteController,
                  label: 'Seuil d\'alerte',
                  hint: '1 (0 = pas d\'alerte)',
                  keyboardType: TextInputType.number,
                  onChanged: (v) => ref.read(ingredientFormProvider.notifier).updateField(
                    seuilAlerte: double.tryParse(v) ?? 0,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        // Stock status preview
        if (state is IngredientFormReady) _buildStockPreview(context, state.data),
        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildStockPreview(BuildContext context, IngredientData data) {
    final status = data.stockStatus;
    Color color;
    String label;
    IconData icon;

    switch (status) {
      case 'rupture':
        color = Colors.red;
        label = 'Rupture de stock';
        icon = Icons.error;
        break;
      case 'alerte':
        color = Colors.orange;
        label = 'Stock bas - Alerte !';
        icon = Icons.warning_amber;
        break;
      default:
        color = Colors.green;
        label = 'Stock OK';
        icon = Icons.check_circle;
    }

    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                  const SizedBox(height: 4),
                  Text(
                    '${data.quantiteStock} ${data.uniteStock} '
                    '${data.seuilAlerte > 0 ? '(alerte à ${data.seuilAlerte} ${data.uniteStock})' : ''}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, IngredientFormState state) {
    final isLoading = state is IngredientFormLoading;
    final isReady = state is IngredientFormReady;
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

  void _syncControllers(IngredientData data) {
    _nomController.text = data.nom;
    _categorieController.text = data.categorie;
    _uniteStockController.text = data.uniteStock;
    _quantiteStockController.text = data.quantiteStock.toString();
    _seuilAlerteController.text = data.seuilAlerte.toString();
    _selectedCategorie = data.categorie;
    _selectedUnite = data.uniteStock;
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await ref.read(ingredientFormProvider.notifier).save();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.ingredientId != null ? 'Ingrédient modifié' : 'Ingrédient créé')),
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
        title: const Text('Supprimer l\'ingrédient ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.ingredientId != null) {
                ref.read(ingredientListProvider.notifier).deleteIngredient(widget.ingredientId!);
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