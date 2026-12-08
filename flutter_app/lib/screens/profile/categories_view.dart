import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/finlab_models.dart';
import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Categories manager backed by `/api/categories` with create, edit, and confirmed delete.
class CategoriesView extends StatefulWidget {
  const CategoriesView({super.key});

  @override
  State<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<CategoriesView> {
  List<CategoryModel> _categories = const [];
  String _typeFilter = 'expense';
  String? _error;
  bool _loading = true;
  bool _loadedOnce = false;

  static const _colorOptions = [
    '#1E5658',
    '#0D3334',
    '#16A34A',
    '#D97706',
    '#DC2626',
    '#1D4ED8',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      _reload();
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await FinLabScope.of(context)
          .finance
          .getCategories(type: _typeFilter);
      if (!mounted) return;
      setState(() {
        _categories = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load categories.';
        _loading = false;
      });
    }
  }

  Future<void> _deleteCategory(CategoryModel c) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete Category',
      message: 'Delete "${c.name}"? Existing transactions remain intact.',
    );
    if (!confirmed || !mounted) return;
    try {
      await FinLabScope.of(context).finance.deleteCategory(c.id);
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Color _parseHex(String hex) {
    final clean = hex.replaceFirst('#', '');
    if (clean.length == 6) {
      final value = int.tryParse('FF$clean', radix: 16);
      if (value != null) return Color(value);
    }
    return FinLabColors.primary;
  }

  Future<void> _openCategoryForm({CategoryModel? existing}) async {
    final isEditing = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    var type = existing?.type ?? _typeFilter;
    var selectedColor =
        _colorOptions.contains(existing?.color) ? existing!.color : _colorOptions.first;
    String? formError;
    var saving = false;

    final saved = await showFinLabSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? 'Edit Category' : 'New Category',
              style: FinLabText.bold20.copyWith(color: FinLabColors.textPrimary),
            ),
            const SizedBox(height: 14),
            if (!isEditing) ...[
              Row(
                children: [
                  for (final t in ['expense', 'income'])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: t == 'expense' ? 8 : 0),
                        child: ChoiceChip(
                          label: Text(t == 'expense' ? 'Expense' : 'Income'),
                          selected: type == t,
                          selectedColor: FinLabColors.primarySoft,
                          onSelected: (_) => setSheetState(() => type = t),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            AuthField(
              label: 'Category Name',
              hint: 'Groceries, Freelance...',
              icon: Iconsax.category,
              controller: nameCtrl,
            ),
            const SizedBox(height: 14),
            Text(
              'Accent Color',
              style: FinLabText.semiBold12.copyWith(
                color: FinLabColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: _colorOptions.map((hex) {
                final selected = selectedColor == hex;
                return GestureDetector(
                  onTap: () => setSheetState(() => selectedColor = hex),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _parseHex(hex),
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: FinLabColors.textPrimary, width: 2.5)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
            if (formError != null) ...[
              const SizedBox(height: 12),
              AuthStatusBanner(message: formError!, isError: true),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: isEditing ? 'Update Category' : 'Create Category',
              isLoading: saving,
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  setSheetState(
                    () => formError = 'Category name is required.',
                  );
                  return;
                }
                setSheetState(() {
                  saving = true;
                  formError = null;
                });
                try {
                  final finance = FinLabScope.of(context).finance;
                  if (isEditing) {
                    await finance.updateCategory(
                      id: existing.id,
                      name: nameCtrl.text,
                      color: selectedColor,
                    );
                  } else {
                    await finance.createCategory(
                      name: nameCtrl.text,
                      type: type,
                      color: selectedColor,
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } on ApiException catch (e) {
                  setSheetState(() {
                    saving = false;
                    formError = e.message;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    if (saved == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: FinLabColors.background,
      resizeToAvoidBottomInset: false,
      floatingActionButton: keyboardOpen
          ? null
          : FloatingActionButton(
              heroTag: 'fab_categories',
              backgroundColor: FinLabColors.primary,
              foregroundColor: FinLabColors.white,
              onPressed: () => _openCategoryForm(),
              child: const Icon(Iconsax.add),
            ),
      body: SafeArea(
        child: Column(
          children: [
            const SubPageAppBar(title: 'Categories'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  for (final t in ['expense', 'income'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(t == 'expense' ? 'Expense' : 'Income'),
                        selected: _typeFilter == t,
                        selectedColor: FinLabColors.primarySoft,
                        onSelected: (_) {
                          setState(() => _typeFilter = t);
                          _reload();
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: RefreshIndicator(
                color: FinLabColors.primary,
                onRefresh: _reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                  children: [
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: FinLabColors.primary,
                          ),
                        ),
                      )
                    else if (_error != null)
                      FinLabErrorCard(message: _error!, onRetry: _reload)
                    else if (_categories.isEmpty)
                      FinLabEmptyState(
                        icon: Iconsax.category,
                        title: 'No categories yet',
                        subtitle: 'Create a custom category for tracking.',
                        actionLabel: 'Add Category',
                        onAction: () => _openCategoryForm(),
                      )
                    else
                      for (final c in _categories) ...[
                        FinLabCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          onTap: c.isSystem
                              ? null
                              : () => _openCategoryForm(existing: c),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: _parseHex(c.color).withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  Iconsax.category,
                                  size: 18,
                                  color: _parseHex(c.color),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.name,
                                      style: FinLabText.semiBold14.copyWith(
                                        color: FinLabColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${c.usageCount} transactions${c.isSystem ? ' • System' : ''}',
                                      style: FinLabText.regular12.copyWith(
                                        color: FinLabColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!c.isSystem) ...[
                                IconButton(
                                  onPressed: () => _openCategoryForm(existing: c),
                                  tooltip: 'Edit',
                                  icon: const Icon(
                                    Iconsax.edit_2,
                                    size: 16,
                                    color: FinLabColors.primary,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _deleteCategory(c),
                                  tooltip: 'Delete',
                                  icon: const Icon(
                                    Iconsax.trash,
                                    size: 16,
                                    color: FinLabColors.red,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
