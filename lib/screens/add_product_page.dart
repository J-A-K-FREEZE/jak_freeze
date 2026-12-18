import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../helpers/app_settings.dart';
import '../helpers/product_helpers.dart';
import 'profile_screen.dart';
import 'scanner_screen.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({
    super.key,
    required this.title,
    this.initialName,
    this.initialAmount,
  });
  final String title;
  final String? initialName;
  final String? initialAmount;

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _kcalController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  final _units = ['g', 'ml', 'szt.', 'l', 'kg'];
  String _selectedUnit = 'g';

  final _productTypes = [
    'Nabiał',
    'Warzywa',
    'Owoce',
    'Mięso i ryby',
    'Pieczywo',
    'Napoje',
    'Inne',
  ];
  String _selectedType = 'Nabiał';

  DateTime? _selectedDate;
  String? productImage;
  String? productEmoji;
  bool isScanned = false;
  bool _isSaving = false;

  List _searchResults = [];
  bool _isSearching = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    if (widget.initialName != null && widget.initialName!.trim().isNotEmpty) {
      final name = widget.initialName!.trim();
      _nameController.text = name;
      _selectedType = _guessCategory(name);
    }
    if (widget.initialAmount != null && widget.initialAmount!.trim().isNotEmpty) {
      String raw = widget.initialAmount!.trim();
      bool matchedUnit = false;
      for (final u in _units) {
        if (raw.endsWith(' $u')) {
          _selectedUnit = u;
          raw = raw.substring(0, raw.length - u.length - 1).trim();
          matchedUnit = true;
          break;
        } else if (raw.endsWith(u) && raw != u) {
          _selectedUnit = u;
          raw = raw.substring(0, raw.length - u.length).trim();
          matchedUnit = true;
          break;
        }
      }
      if (!matchedUnit && raw.isNotEmpty) {
        _selectedUnit = 'szt.';
      }
      _amountController.text = raw;
    }
  }

  String _translateCategory(String cat) {
    switch (cat) {
      case 'Nabiał':
        return AppSettings.t('Nabiał', 'Dairy');
      case 'Warzywa':
        return AppSettings.t('Warzywa', 'Vegetables');
      case 'Owoce':
        return AppSettings.t('Owoce', 'Fruits');
      case 'Mięso i ryby':
        return AppSettings.t('Mięso i ryby', 'Meat & fish');
      case 'Pieczywo':
        return AppSettings.t('Pieczywo', 'Bakery');
      case 'Napoje':
        return AppSettings.t('Napoje', 'Drinks');
      default:
        return AppSettings.t('Inne', 'Other');
    }
  }

  String _translateUnit(String unit) {
    if (unit == 'szt.') return AppSettings.t('szt.', 'pcs');
    return unit;
  }

  String _guessCategory(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('mlek') || lower.contains('ser') || lower.contains('jogurt') || lower.contains('masł') || lower.contains('kefir') || lower.contains('śmietan') || lower.contains('twaróg') || lower.contains('jajk')) {
      return 'Nabiał';
    }
    if (lower.contains('pomidor') || lower.contains('ogór') || lower.contains('brokuł') || lower.contains('marchew') || lower.contains('papryk') || lower.contains('sałat') || lower.contains('ziemniak') || lower.contains('cebul')) {
      return 'Warzywa';
    }
    if (lower.contains('banan') || lower.contains('jabłk') || lower.contains('owoc') || lower.contains('truskawk') || lower.contains('pomarańcz')) {
      return 'Owoce';
    }
    if (lower.contains('kurczak') || lower.contains('mięs') || lower.contains('szynk') || lower.contains('kiełbas') || lower.contains('ryb') || lower.contains('łosoś') || lower.contains('indyk')) {
      return 'Mięso i ryby';
    }
    if (lower.contains('chleb') || lower.contains('bułk') || lower.contains('pieczyw')) {
      return 'Pieczywo';
    }
    if (lower.contains('woda') || lower.contains('sok') || lower.contains('napój')) {
      return 'Napoje';
    }
    return 'Inne';
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final results = await searchProductsByName(query);
      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _nameController.dispose();
    _kcalController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return AppSettings.t('dd.mm.rrrr', 'dd.mm.yyyy');
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _scanBarcode() async {
    String? res = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ScannerScreen(),
      ),
    );

    if (res != null && res != '-1' && res.isNotEmpty) {
      var productData = await fetchProductFromApi(res);
      if (productData != null) {
        setState(() {
          _nameController.text = productData['name'] ?? '';
          productImage = productData['image'];
          productEmoji = productData['emoji'];
          isScanned = true;
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppSettings.t(
                  'Nie znaleziono w bazie – wpisz dane ręcznie.',
                  'Not found in database – enter details manually.',
                ),
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _saveProduct() async {
    final nazwa = _nameController.text.trim();
    if (nazwa.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t('Wpisz nazwę produktu.', 'Enter a product name.'),
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final ilosc = int.tryParse(_amountController.text.trim()) ?? 0;
      final kcal = int.tryParse(_kcalController.text.trim()) ?? 0;
      final ikona = productEmoji ?? getEmojiForProduct(null, nazwa);

      await FirebaseFirestore.instance.collection('lodowka').add({
        'nazwa': nazwa,
        'marka': 'Brak',
        'typ': _selectedType,
        'ilosc_gram': ilosc,
        'jednostka': _selectedUnit,
        'kcal': kcal,
        'data_waznosci': _selectedDate,
        'zdjecie': productImage ?? '',
        'ikona': ikona,
        'kto_dodal': isScanned ? 'Skaner' : 'Ręcznie',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppSettings.t(
                'Dodano $nazwa do lodówki!',
                'Added $nazwa to your fridge!',
              ),
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppSettings.t('Błąd zapisu', 'Save error')}: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  InputDecoration _inputDecoration({
    required String hint,
    Widget? prefixIcon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.subtext, fontSize: 15),
      prefixIcon: prefixIcon,
      suffix: suffix,
      filled: true,
      fillColor: AppColors.inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.border, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final initial = (user?.displayName?.isNotEmpty == true
            ? user!.displayName![0]
            : (user?.email?.isNotEmpty == true ? user!.email![0] : 'A'))
        .toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- GÓRNY PASEK (J.A.K. Freeze + Avatar) ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.eco_outlined, color: AppColors.primary, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        'J.A.K. Freeze',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ProfileScreen()),
                      );
                      if (mounted) setState(() {});
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.avatarBg,
                      child: Text(
                        initial,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // --- POWRÓT: < Moja lodówka ---
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_left, color: AppColors.primary, size: 20),
                      const SizedBox(width: 2),
                      Text(
                        AppSettings.t('Moja lodówka', 'My fridge'),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // --- TYTUŁ ---
              Text(
                AppSettings.t('Dodaj produkt', 'Add product'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppSettings.t(
                  'Zeskanuj kod lub wpisz nazwę produktu.',
                  'Scan a barcode or enter a product name.',
                ),
                style: TextStyle(fontSize: 14, color: AppColors.subtext),
              ),
              const SizedBox(height: 18),

              // --- KARTA SKANERA ---
              InkWell(
                onTap: _scanBarcode,
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.softCard,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.avatarBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.qr_code_scanner,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppSettings.t('Zeskanuj kod kreskowy', 'Scan barcode'),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              AppSettings.t(
                                'Użyj aparatu — dane produktu uzupełnią się automatycznie.',
                                'Use your camera — product details will fill in automatically.',
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.subtext,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // --- SEPARATOR ---
              Row(
                children: [
                  Expanded(child: Divider(color: AppColors.border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      AppSettings.t('lub dodaj ręcznie', 'or add manually'),
                      style: TextStyle(fontSize: 12, color: AppColors.subtext),
                    ),
                  ),
                  Expanded(child: Divider(color: AppColors.border)),
                ],
              ),
              const SizedBox(height: 14),

              // --- WYSZUKAJ PRODUKT ---
              Text(
                AppSettings.t('Wyszukaj produkt', 'Search product'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: TextStyle(color: AppColors.text),
                decoration: _inputDecoration(
                  hint: AppSettings.t('Wpisz nazwę, np. mleko', 'Enter name, e.g. milk'),
                  prefixIcon: Icon(Icons.search, color: AppColors.subtext),
                  suffix: _isSearching
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
              ),
              if (_searchResults.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _searchResults.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: AppColors.border),
                    itemBuilder: (context, index) {
                      final item = _searchResults[index];
                      final String name = item['name'] ?? '';
                      final String brand = item['brand'] ?? '';
                      final String title = brand.isNotEmpty ? '$name — $brand' : name;

                      return ListTile(
                        dense: true,
                        leading: Text(item['emoji'] ?? '🛒', style: const TextStyle(fontSize: 22)),
                        title: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, color: AppColors.text),
                        ),
                        subtitle: item['kcal'] != null
                            ? Text(
                                '${item['kcal']} kcal / 100 g',
                                style: TextStyle(fontSize: 11, color: AppColors.subtext),
                              )
                            : null,
                        onTap: () {
                          setState(() {
                            _nameController.text = title;
                            if (item['kcal'] != null) {
                              _kcalController.text = item['kcal'].toString();
                            }
                            productImage = item['image'];
                            productEmoji = item['emoji'];
                            _searchResults = [];
                            _searchController.clear();
                          });
                        },
                      );
                    },
                  ),
                ),
              const SizedBox(height: 22),

              // --- NAGŁÓWEK: DANE PRODUKTU + ETYKIETA ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppSettings.t('Dane produktu', 'Product details'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.softCard,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isScanned ? Icons.qr_code_scanner : Icons.edit_outlined,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isScanned
                              ? AppSettings.t('Skaner', 'Scanner')
                              : AppSettings.t('Ręcznie', 'Manual'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // --- NAZWA PRODUKTU ---
              Text(
                AppSettings.t('Nazwa produktu', 'Product name'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                style: TextStyle(color: AppColors.text),
                decoration: _inputDecoration(
                  hint: AppSettings.t('Jogurt naturalny', 'Plain yogurt'),
                ),
              ),
              const SizedBox(height: 14),

              // --- KATEGORIA (do półek w lodówce) ---
              Text(
                AppSettings.t('Kategoria', 'Category'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedType,
                dropdownColor: AppColors.card,
                style: TextStyle(color: AppColors.text, fontSize: 15),
                icon: Icon(Icons.keyboard_arrow_down, color: AppColors.primary),
                decoration: _inputDecoration(
                  hint: AppSettings.t('Wybierz kategorię', 'Select category'),
                ),
                items: _productTypes.map((typ) {
                  return DropdownMenuItem(
                    value: typ,
                    child: Text(_translateCategory(typ)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedType = val);
                },
              ),
              const SizedBox(height: 14),

              // --- WARTOŚĆ ENERGETYCZNA ---
              Text(
                AppSettings.t('Wartość energetyczna', 'Energy value'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _kcalController,
                keyboardType: TextInputType.number,
                style: TextStyle(color: AppColors.text),
                decoration: _inputDecoration(
                  hint: '61',
                  suffix: Text(
                    'kcal / 100 g',
                    style: TextStyle(color: AppColors.subtext, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // --- DATA WAŻNOŚCI ---
              Text(
                AppSettings.t('Data ważności', 'Expiration date'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border, width: 1.2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDate(_selectedDate),
                        style: TextStyle(
                          fontSize: 15,
                          color: _selectedDate == null ? AppColors.subtext : AppColors.text,
                        ),
                      ),
                      Icon(
                        Icons.calendar_today_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // --- ILOŚĆ I JEDNOSTKA OBOK SIEBIE ---
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppSettings.t('Ilość', 'Amount'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          style: TextStyle(color: AppColors.text),
                          decoration: _inputDecoration(hint: '150'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppSettings.t('Jednostka', 'Unit'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          value: _selectedUnit,
                          dropdownColor: AppColors.card,
                          style: TextStyle(color: AppColors.text, fontSize: 15),
                          icon: Icon(
                            Icons.keyboard_arrow_down,
                            color: AppColors.primary,
                          ),
                          decoration: _inputDecoration(hint: 'g'),
                          items: _units.map((u) {
                            return DropdownMenuItem(
                              value: u,
                              child: Text(_translateUnit(u)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedUnit = val);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),

              // --- PRZYCISK ZAPISU ---
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.buttonBg,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isSaving ? null : _saveProduct,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add, size: 22),
                  label: Text(
                    AppSettings.t('Dodaj do lodówki', 'Add to fridge'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  AppSettings.t(
                    'Wszystko gotowe? Czas schować coś dobrego.',
                    'All set? Time to store something good.',
                  ),
                  style: TextStyle(fontSize: 12, color: AppColors.subtext),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}