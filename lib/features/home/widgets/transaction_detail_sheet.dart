import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' hide Column;
import '../../../core/utils/jalali_utils.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../../../database/repositories/category_repository.dart';

import '../../../core/utils/category_utils.dart';

class TransactionDirection {
  final String value;
  final String label;

  const TransactionDirection({required this.value, required this.label});

  static const income = TransactionDirection(value: 'income', label: 'درآمد');
  static const expense = TransactionDirection(value: 'expense', label: 'هزینه');
  static const transfer = TransactionDirection(value: 'transfer', label: 'انتقال');

  static List<TransactionDirection> get all => [income, expense, transfer];

  static TransactionDirection fromString(String? value) {
    return switch (value) {
      'income' => income,
      'transfer' => transfer,
      _ => expense,
    };
  }

  static IconData iconFor(String value) {
    return switch (value) {
      'income' => Icons.arrow_downward_rounded,
      'transfer' => Icons.swap_horiz_rounded,
      _ => Icons.arrow_upward_rounded,
    };
  }

  static Color colorFor(String value) {
    return switch (value) {
      'income' => const Color(0xFF4CAF50),
      'transfer' => const Color(0xFF2196F3),
      _ => const Color(0xFFEF5350),
    };
  }
}

class TransactionDetailSheet extends StatefulWidget {
  final Transaction transaction;
  final TransactionRepository transactionRepository;
  final CategoryRepository categoryRepository;

  const TransactionDetailSheet({
    super.key,
    required this.transaction,
    required this.transactionRepository,
    required this.categoryRepository,
  });

  @override
  State<TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<TransactionDetailSheet> {
  late String _selectedDirection;
  late int? _selectedCategoryId;
  late TextEditingController _directionController;
  late TextEditingController _categoryController;
  late TextEditingController _noteController;
  List<Category> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _selectedDirection = t.direction ?? (t.amount > 0 ? 'income' : 'expense');
    _selectedCategoryId = t.categoryId;
    _directionController = TextEditingController(text: TransactionDirection.fromString(_selectedDirection).label);
    _categoryController = TextEditingController(text: _categoryNameForId(_selectedCategoryId));
    _noteController = TextEditingController(text: t.note ?? '');
    _loadCategories();
  }

  @override
  void dispose() {
    _directionController.dispose();
    _categoryController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _categoryNameForId(int? id) {
    if (id == null) return '';
    final cat = _categories.where((c) => c.id == id).firstOrNull;
    return cat?.name ?? '';
  }

  Future<void> _loadCategories() async {
    final all = await widget.categoryRepository.getAll();
    setState(() {
      _categories = all;
      _isLoading = false;
    });
  }

  List<Category> _filteredCategories() {
    return _categories.where((c) {
      if (c.type == 'both') return true;
      return c.type == _selectedDirection;
    }).toList();
  }

  Future<void> _save() async {
    final t = widget.transaction;
    final noteText = _noteController.text.trim();
    await widget.transactionRepository.updateTransaction(
      t.id,
      TransactionsCompanion(
        direction: Value(_selectedDirection),
        categoryId: Value(_selectedCategoryId),
        note: Value(noteText.isEmpty ? null : noteText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final formatter = NumberFormat.decimalPattern('fa');
    final t = widget.transaction;

    final directionColor = TransactionDirection.colorFor(_selectedDirection);
    final showPlus = switch (_selectedDirection) {
      'expense' => false,
      'income' => true,
      _ => t.amount >= 0,
    };

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 12,
        ),
        child: _isLoading
            ? const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: directionColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          TransactionDirection.iconFor(_selectedDirection),
                          color: directionColor,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        '${showPlus ? '+' : ''}${formatter.format(t.amount)}',
                        style: TextStyle(
                          fontFamily: 'PeydaFaNum',
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: directionColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        'تومان',
                        style: TextStyle(
                          fontFamily: 'PeydaFaNum',
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildInfoRow(colorScheme, 'تاریخ', formatJalaliDateTime(t.createdAt)),
                    if (t.bankConnectionId != null) ...[
                      const SizedBox(height: 10),
                      _buildInfoRow(colorScheme, 'بانک', _bankLabel(t)),
                    ],
                    if (t.description != null) ...[
                      const SizedBox(height: 10),
                      _buildInfoRow(colorScheme, 'متن پیامک', t.description!),
                    ],
                    const SizedBox(height: 24),
                    Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 1),
                    const SizedBox(height: 24),
                    _buildDirectionDropdown(colorScheme, isDark),
                    const SizedBox(height: 20),
                    _buildCategoryDropdown(colorScheme, isDark),
                    const SizedBox(height: 20),
                    _buildNoteInputField(colorScheme, isDark),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  String _bankLabel(Transaction t) {
    if (t.bankConnectionId != null) {
      if (t.type.contains('blu') || t.title?.contains('بلو') == true) {
        return 'بلوبانک';
      }
      return 'بانک صادرات';
    }
    return 'حساب پیش‌فرض';
  }

  Widget _buildInfoRow(ColorScheme colorScheme, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'PeydaFaNum',
            fontSize: 13,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Expanded(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontFamily: 'PeydaFaNum',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDirectionDropdown(ColorScheme colorScheme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'نوع تراکنش',
          style: TextStyle(
            fontFamily: 'PeydaFaNum',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        DropdownMenu<String>(
          controller: _directionController,
          initialSelection: _selectedDirection,
          expandedInsets: EdgeInsets.zero,
          trailingIcon: Icon(Icons.keyboard_arrow_down_rounded, color: colorScheme.onSurfaceVariant),
          selectedTrailingIcon: Icon(Icons.keyboard_arrow_up_rounded, color: colorScheme.primary),
          textStyle: TextStyle(
            fontFamily: 'PeydaFaNum',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.03),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3), width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3), width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          menuStyle: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(isDark ? const Color(0xFF1E1E1E) : Colors.white),
            elevation: const WidgetStatePropertyAll(8),
            shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          ),
          dropdownMenuEntries: TransactionDirection.all.map((d) {
            return DropdownMenuEntry<String>(
              value: d.value,
              label: d.label,
              leadingIcon: Icon(
                TransactionDirection.iconFor(d.value),
                size: 18,
                color: TransactionDirection.colorFor(d.value),
              ),
            );
          }).toList(),
          onSelected: (value) async {
            if (value != null) {
              setState(() {
                _selectedDirection = value;
                _directionController.text = TransactionDirection.fromString(value).label;
                if (_selectedCategoryId != null) {
                  final cat = _categories.where((c) => c.id == _selectedCategoryId).firstOrNull;
                  if (cat != null && cat.type != 'both' && cat.type != value) {
                    _selectedCategoryId = null;
                    _categoryController.text = '';
                  }
                }
              });
              await _save();
            }
          },
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown(ColorScheme colorScheme, bool isDark) {
    final filtered = _filteredCategories();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'دسته‌بندی',
          style: TextStyle(
            fontFamily: 'PeydaFaNum',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        DropdownMenu<int?>(
          controller: _categoryController,
          initialSelection: filtered.any((c) => c.id == _selectedCategoryId)
              ? _selectedCategoryId
              : null,
          expandedInsets: EdgeInsets.zero,
          hintText: 'انتخاب دسته‌بندی',
          trailingIcon: Icon(Icons.keyboard_arrow_down_rounded, color: colorScheme.onSurfaceVariant),
          selectedTrailingIcon: Icon(Icons.keyboard_arrow_up_rounded, color: colorScheme.primary),
          textStyle: TextStyle(
            fontFamily: 'PeydaFaNum',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.03),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3), width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3), width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          menuStyle: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(isDark ? const Color(0xFF1E1E1E) : Colors.white),
            elevation: const WidgetStatePropertyAll(8),
            shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          ),
          dropdownMenuEntries: filtered.map((c) {
            return DropdownMenuEntry<int?>(
              value: c.id,
              label: c.name,
              leadingIcon: Icon(
                getCategoryIconData(c.name),
                size: 18,
                color: Color(c.color),
              ),
            );
          }).toList(),
          onSelected: (value) async {
            setState(() {
              _selectedCategoryId = value;
              _categoryController.text = value != null
                  ? filtered.where((c) => c.id == value).firstOrNull?.name ?? ''
                  : '';
            });
            await _save();
          },
        ),
      ],
    );
  }

  Widget _buildNoteInputField(ColorScheme colorScheme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'توضیحات / یادداشت',
          style: TextStyle(
            fontFamily: 'PeydaFaNum',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _noteController,
          maxLines: 2,
          minLines: 1,
          style: TextStyle(
            fontFamily: 'PeydaFaNum',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: 'مثلاً: ناهار کاری، تعمیر خودرو...',
            hintStyle: TextStyle(
              fontFamily: 'PeydaFaNum',
              fontSize: 13,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.03),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3), width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3), width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onChanged: (_) async {
            await _save();
          },
        ),
      ],
    );
  }
}

