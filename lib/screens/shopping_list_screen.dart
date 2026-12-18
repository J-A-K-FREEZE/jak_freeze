import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../helpers/app_settings.dart';
import '../helpers/product_helpers.dart';
import 'add_product_page.dart';
import 'profile_screen.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final TextEditingController _itemNameController = TextEditingController();
  final TextEditingController _itemAmountController = TextEditingController(text: '1');
  final ScrollController _scrollController = ScrollController();

  final _units = ['szt.', 'g', 'kg', 'ml', 'l'];
  String _selectedUnit = '';

  bool _isEditingEssentials = false;

  late final Stream<QuerySnapshot> _shoppingStream;
  late final Stream<QuerySnapshot> _fridgeStream;
  late final Stream<QuerySnapshot> _essentialsStream;

  // Domyślne 7 produktów (wgrywane automatycznie, jeśli kolekcja 'podstawy' jest pusta)
  final _defaultEssentials = [
    {'nazwa': 'Mleko', 'ilosc': '1 l', 'ikona': '🥛'},
    {'nazwa': 'Masło', 'ilosc': '200 g', 'ikona': '🧈'},
    {'nazwa': 'Jajka', 'ilosc': '10 szt.', 'ikona': '🥚'},
    {'nazwa': 'Jogurt', 'ilosc': '150 g', 'ikona': '🥛'},
    {'nazwa': 'Pieczywo', 'ilosc': '1 szt.', 'ikona': '🍞'},
    {'nazwa': 'Ser żółty', 'ilosc': '200 g', 'ikona': '🧀'},
    {'nazwa': 'Pomidory', 'ilosc': '3 szt.', 'ikona': '🍅'},
  ];

  @override
  void initState() {
    super.initState();
    _shoppingStream = FirebaseFirestore.instance.collection('zakupy').snapshots();
    _fridgeStream = FirebaseFirestore.instance.collection('lodowka').snapshots();
    _essentialsStream = FirebaseFirestore.instance.collection('podstawy').snapshots();
    _seedDefaultEssentialsIfEmpty();
  }

  Future<void> _seedDefaultEssentialsIfEmpty() async {
    final snap = await FirebaseFirestore.instance.collection('podstawy').limit(1).get();
    if (snap.docs.isEmpty) {
      for (final item in _defaultEssentials) {
        await FirebaseFirestore.instance.collection('podstawy').add(item);
      }
    }
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _itemAmountController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _translateUnit(String unit) {
    if (unit == 'szt.') return AppSettings.t('szt.', 'pcs');
    return unit;
  }

  String _formatAmountDisplay(String raw) {
    if (!AppSettings.isEnglish) return raw;
    return raw.replaceAll('szt.', 'pcs');
  }

  String _displayNote(String notatka) {
    if (!AppSettings.isEnglish) return notatka;
    if (notatka == 'Kończy się w lodówce') return 'Running low in fridge';
    if (notatka == 'Podstawowy produkt') return 'Essential item';
    if (notatka.startsWith('Do: ')) return 'For: ${notatka.substring(4)}';
    return notatka;
  }

  String _itemsCountLabel(int count) {
    if (AppSettings.isEnglish) {
      return count == 1 ? '$count item' : '$count items';
    }
    if (count == 1) return '$count produkt';
    final mod10 = count % 10;
    final mod100 = count % 100;
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$count produkty';
    }
    return '$count produktów';
  }

  String _inCartProgressLabel(int inCartCount, int totalCount) {
    if (AppSettings.isEnglish) {
      return '$inCartCount of $totalCount items';
    }
    final word = totalCount == 1 ? 'produktu' : 'produktów';
    return '$inCartCount z $totalCount $word';
  }

  Future<void> _addToShoppingList(String nazwa, String ilosc, {String notatka = ''}) async {
    final cleanName = nazwa.trim();
    if (cleanName.isEmpty) return;

    await FirebaseFirestore.instance.collection('zakupy').add({
      'nazwa': cleanName,
      'ilosc': ilosc.trim().isEmpty ? '1' : ilosc.trim(),
      'notatka': notatka,
      'w_koszyku': false,
      'utworzono': FieldValue.serverTimestamp(),
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Dopisano do listy: $cleanName',
              'Added to list: $cleanName',
            ),
          ),
        ),
      );
    }
  }

  // Okienko do dodawania lub edycji produktu na liście "Zawsze w lodówce"
  void _showEssentialDialog({String? docId, String initialName = '', String initialAmount = '1'}) {
    final nameCtrl = TextEditingController(text: initialName);

    String parsedNumber = initialAmount.trim();
    String selectedUnit = '';

    for (final u in _units) {
      if (parsedNumber.endsWith(' $u')) {
        selectedUnit = u;
        parsedNumber = parsedNumber.substring(0, parsedNumber.length - u.length - 1).trim();
        break;
      } else if (parsedNumber.endsWith(u) && parsedNumber != u) {
        selectedUnit = u;
        parsedNumber = parsedNumber.substring(0, parsedNumber.length - u.length).trim();
        break;
      }
    }

    final amountCtrl = TextEditingController(text: parsedNumber.isEmpty ? '1' : parsedNumber);
    final Color bodyText = AppSettings.isDark
        ? const Color(0xFFD8C5CB)
        : const Color(0xFF5A4349);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            docId == null
                ? AppSettings.t('Dodaj stały produkt', 'Add essential item')
                : AppSettings.t('Edytuj stały produkt', 'Edit essential item'),
            style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: AppColors.text),
                decoration: _inputDecoration(
                  AppSettings.t('Nazwa (np. Twaróg)', 'Name (e.g. Cottage cheese)'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: AppColors.text),
                decoration: _inputDecoration(
                  AppSettings.t('Ilość (np. 250)', 'Amount (e.g. 250)'),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _units.map((unit) {
                  final isSelected = selectedUnit == unit;
                  return GestureDetector(
                    onTap: () {
                      setDialogState(() {
                        selectedUnit = isSelected ? '' : unit;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.buttonBg : AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? AppColors.buttonBg : AppColors.border,
                        ),
                      ),
                      child: Text(
                        _translateUnit(unit),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : bodyText,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                AppSettings.t('Anuluj', 'Cancel'),
                style: TextStyle(color: AppColors.subtext),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.buttonBg,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final nazwa = nameCtrl.text.trim();
                final rawAmount = amountCtrl.text.trim().isEmpty ? '1' : amountCtrl.text.trim();
                final ilosc = selectedUnit.isEmpty ? rawAmount : '$rawAmount $selectedUnit';
                if (nazwa.isEmpty) return;

                final data = {
                  'nazwa': nazwa,
                  'ilosc': ilosc,
                  'ikona': getEmojiForProduct(null, nazwa),
                };

                if (docId == null) {
                  await FirebaseFirestore.instance.collection('podstawy').add(data);
                } else {
                  await FirebaseFirestore.instance.collection('podstawy').doc(docId).update(data);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(AppSettings.t('Zapisz', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  bool _isLowStock(int ilosc, String jednostka) {
    if (ilosc <= 0) return false;
    final u = jednostka.toLowerCase();
    if (u == 'szt.' || u == 'szt') return ilosc <= 1;
    if (u == 'g' || u == 'ml') return ilosc <= 100;
    if (u == 'kg' || u == 'l') return ilosc <= 1;
    return ilosc <= 2;
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.subtext, fontSize: 14),
      filled: true,
      fillColor: AppColors.inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppSettings.isDark;
    final Color bodyText =
        isDark ? const Color(0xFFD8C5CB) : const Color(0xFF5A4349);
    final Color successColor =
        isDark ? const Color(0xFFA5D6A7) : const Color(0xFF3E6B48);
    final Color warningColor =
        isDark ? const Color(0xFFFFAB91) : const Color(0xFFB85D3B);
    final Color deleteColor =
        isDark ? const Color(0xFFFF8A80) : Colors.red;

    final user = FirebaseAuth.instance.currentUser;
    final initial = (user?.displayName?.isNotEmpty == true
            ? user!.displayName![0]
            : (user?.email?.isNotEmpty == true ? user!.email![0] : 'A'))
        .toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- GÓRNY PASEK ---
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

              // --- POWRÓT ---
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
              const SizedBox(height: 6),

              // --- TYTUŁ ---
              Text(
                AppSettings.t('Lista zakupów', 'Shopping list'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppSettings.t(
                  'W sklepie odhaczaj i skanuj prosto do lodówki.',
                  'Check items off in store and scan straight to your fridge.',
                ),
                style: TextStyle(fontSize: 14, color: AppColors.subtext),
              ),
              const SizedBox(height: 18),

              // --- 1. CO DOPISAĆ DO LISTY? ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.softCard,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppSettings.t('Co dopisać do listy?', 'What to add to the list?'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppSettings.t('Produkt', 'Product'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: bodyText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _itemNameController,
                                style: TextStyle(color: AppColors.text),
                                decoration: _inputDecoration(
                                  AppSettings.t('np. pieczywo', 'e.g. bread'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppSettings.t('Ilość', 'Amount'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: bodyText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _itemAmountController,
                                keyboardType: TextInputType.number,
                                style: TextStyle(color: AppColors.text),
                                decoration: _inputDecoration('1'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Opcjonalne jednostki (kliknij, aby dodać lub odznaczyć)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _units.map((unit) {
                        final isSelected = _selectedUnit == unit;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedUnit = isSelected ? '' : unit;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.buttonBg : AppColors.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? AppColors.buttonBg : AppColors.border,
                              ),
                            ),
                            child: Text(
                              _translateUnit(unit),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? Colors.white : bodyText,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.buttonBg,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          final amount = _itemAmountController.text.trim();
                          final baseAmount = amount.isEmpty ? '1' : amount;
                          final fullAmount = _selectedUnit.isEmpty ? baseAmount : '$baseAmount $_selectedUnit';
                          _addToShoppingList(_itemNameController.text, fullAmount);
                          setState(() {
                            _itemNameController.clear();
                            _itemAmountController.text = '1';
                            _selectedUnit = '';
                          });
                        },
                        icon: const Icon(Icons.add, size: 20),
                        label: Text(
                          AppSettings.t('Dodaj do listy zakupów', 'Add to shopping list'),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- 2. DO KUPIENIA & W KOSZYKU ---
              StreamBuilder<QuerySnapshot>(
                stream: _shoppingStream,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    );
                  }

                  final allItems = snapshot.data!.docs;
                  final toBuy = allItems.where((d) => (d.data() as Map<String, dynamic>)['w_koszyku'] != true).toList();
                  final inCart = allItems.where((d) => (d.data() as Map<String, dynamic>)['w_koszyku'] == true).toList();
                  final double progress = allItems.isEmpty ? 0 : inCart.length / allItems.length;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // DO KUPIENIA
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppSettings.t('Do kupienia', 'To buy'),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.softCard,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _itemsCountLabel(toBuy.length),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppSettings.t(
                          'Zaznacz produkt lub kliknij aparat, aby zeskanować go do lodówki.',
                          'Check off an item or tap the camera to scan it into your fridge.',
                        ),
                        style: TextStyle(fontSize: 13, color: AppColors.subtext),
                      ),
                      const SizedBox(height: 12),

                      if (toBuy.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            AppSettings.t(
                              'Lista do kupienia jest pusta.',
                              'Your shopping list is empty.',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.subtext, fontSize: 13),
                          ),
                        )
                      else
                        ...toBuy.map((doc) => _buildShoppingTile(doc, false)),

                      const SizedBox(height: 22),

                      // W KOSZYKU
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppSettings.t('W koszyku', 'In cart'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                          Text(
                            _inCartProgressLabel(inCart.length, allItems.length),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          backgroundColor: AppColors.border,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (inCart.isNotEmpty) ...inCart.map((doc) => _buildShoppingTile(doc, true)),

                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, size: 15, color: AppColors.subtext),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              AppSettings.t(
                                'Kliknij ikonę aparatu przy produkcie, aby zeskanować jego kod kreskowy i od razu dodać go do lodówki.',
                                'Tap the camera icon next to an item to scan its barcode and add it straight to your fridge.',
                              ),
                              style: TextStyle(fontSize: 12, color: AppColors.subtext, height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 26),

              // --- 3. ZAJRZYJ DO LODÓWKI ---
              Text(
                AppSettings.t('Zajrzyj do lodówki', 'Check your fridge'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 12),

              StreamBuilder<QuerySnapshot>(
                stream: _fridgeStream,
                builder: (context, snapshot) {
                  final fridgeDocs = snapshot.data?.docs ?? [];

                  final lowStock = fridgeDocs.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final int ilosc = data['ilosc_gram'] ?? 0;
                    final String jednostka = data['jednostka'] ?? 'g';
                    return _isLowStock(ilosc, jednostka);
                  }).toList();

                  final fridgeNames = fridgeDocs
                      .map((d) => ((d.data() as Map<String, dynamic>)['nazwa'] ?? '').toString().toLowerCase())
                      .toList();

                  return Column(
                    children: [
                      // Karta: Kończą się zapasy
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.softCard,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.trending_down, color: AppColors.primary, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppSettings.t('Kończą się zapasy', 'Running low'),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.text,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${lowStock.length}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppSettings.t(
                                'Zostało już niewiele w lodówce. Dopisz do listy, żeby nie zabrakło.',
                                'Almost out in your fridge. Add to your list so you do not run out.',
                              ),
                              style: TextStyle(fontSize: 12, color: AppColors.subtext),
                            ),
                            const SizedBox(height: 12),
                            if (lowStock.isEmpty)
                              Text(
                                AppSettings.t(
                                  'Wszystkie zapasy wyglądają dobrze!',
                                  'All stock levels look good!',
                                ),
                                style: TextStyle(fontSize: 13, color: AppColors.subtext),
                              )
                            else
                              ...lowStock.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final nazwa = data['nazwa'] ?? '';
                                final gramy = data['ilosc_gram'] ?? 0;
                                final jednostka = data['jednostka'] ?? 'g';
                                final ikona = data['ikona'] ?? getEmojiForProduct(null, nazwa);
                                final iloscStr = '$gramy $jednostka';
                                final iloscDisplay = '$gramy ${_translateUnit(jednostka)}';

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.card,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(ikona, style: const TextStyle(fontSize: 24)),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              nazwa,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.text,
                                              ),
                                            ),
                                            Text(
                                              AppSettings.t(
                                                'Zostało: $iloscDisplay',
                                                'Left: $iloscDisplay',
                                              ),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: warningColor,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => _addToShoppingList(
                                          nazwa,
                                          iloscStr,
                                          notatka: 'Kończy się w lodówce',
                                        ),
                                        child: Text(
                                          AppSettings.t('+ Do listy', '+ Add'),
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Karta: Zawsze w lodówce (EDYtOWALNA lista w Firebase)
                      StreamBuilder<QuerySnapshot>(
                        stream: _essentialsStream,
                        builder: (context, essSnapshot) {
                          final essentials = essSnapshot.data?.docs ?? [];

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          AppSettings.t('Zawsze w lodówce', 'Always in fridge'),
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        minimumSize: Size.zero,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () {
                                        setState(() => _isEditingEssentials = !_isEditingEssentials);
                                      },
                                      child: Text(
                                        _isEditingEssentials
                                            ? AppSettings.t('Gotowe', 'Done')
                                            : AppSettings.t('Edytuj', 'Edit'),
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  AppSettings.t(
                                    'Twoje podstawowe produkty. Dopisuj je jednym kliknięciem lub edytuj listę pod siebie.',
                                    'Your everyday staples. Add them with one tap or customize the list.',
                                  ),
                                  style: TextStyle(fontSize: 12, color: AppColors.subtext),
                                ),
                                const SizedBox(height: 12),
                                ...essentials.map((doc) {
                                  final item = doc.data() as Map<String, dynamic>;
                                  final String nazwa = item['nazwa'] ?? '';
                                  final String ilosc = item['ilosc'] ?? '1';
                                  final String iloscDisplay = _formatAmountDisplay(ilosc);
                                  final String ikona = item['ikona'] ?? getEmojiForProduct(null, nazwa);
                                  final bool isInFridge = fridgeNames.any((n) => n.contains(nazwa.toLowerCase()));

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: SizedBox(
                                      height: 36,
                                      child: Row(
                                        children: [
                                          Text(ikona, style: const TextStyle(fontSize: 20)),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  nazwa,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.text,
                                                  ),
                                                ),
                                                Text(
                                                  isInFridge
                                                      ? AppSettings.t('Masz w lodówce', 'In your fridge')
                                                      : AppSettings.t(
                                                          'Brak w lodówce · $iloscDisplay',
                                                          'Out of stock · $iloscDisplay',
                                                        ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: isInFridge ? successColor : warningColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (_isEditingEssentials) ...[
                                            IconButton(
                                              constraints: const BoxConstraints(),
                                              padding: const EdgeInsets.all(6),
                                              icon: Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                                              onPressed: () => _showEssentialDialog(
                                                docId: doc.id,
                                                initialName: nazwa,
                                                initialAmount: ilosc,
                                              ),
                                            ),
                                            IconButton(
                                              constraints: const BoxConstraints(),
                                              padding: const EdgeInsets.all(6),
                                              icon: Icon(Icons.delete_outline, size: 18, color: deleteColor),
                                              onPressed: () {
                                                FirebaseFirestore.instance.collection('podstawy').doc(doc.id).delete();
                                              },
                                            ),
                                          ] else
                                            TextButton(
                                              style: TextButton.styleFrom(
                                                minimumSize: Size.zero,
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              ),
                                              onPressed: () => _addToShoppingList(
                                                nazwa,
                                                ilosc,
                                                notatka: 'Podstawowy produkt',
                                              ),
                                              child: Text(
                                                AppSettings.t('+ Do listy', '+ Add'),
                                                style: TextStyle(
                                                  color: AppColors.primary,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                                if (_isEditingEssentials) ...[
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.primary,
                                        side: BorderSide(color: AppColors.primary),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      onPressed: () => _showEssentialDialog(),
                                      icon: const Icon(Icons.add, size: 18),
                                      label: Text(
                                        AppSettings.t('Dodaj produkt do podstaw', 'Add essential item'),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.eco_outlined, size: 15, color: successColor),
                    const SizedBox(width: 6),
                    Text(
                      AppSettings.t(
                        'Dobrze kupić. Mniej zmarnować.',
                        'Buy well. Waste less.',
                      ),
                      style: TextStyle(fontSize: 12, color: AppColors.subtext),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShoppingTile(QueryDocumentSnapshot doc, bool isInCart) {
    final bool isDark = AppSettings.isDark;
    final Color bodyText =
        isDark ? const Color(0xFFD8C5CB) : const Color(0xFF5A4349);
    final Color inCartBg =
        isDark ? const Color(0xFF362129) : const Color(0xFFF9E6EC);
    final Color inCartBorder =
        isDark ? const Color(0xFF6B3E4E) : const Color(0xFFF0D0DA);

    final data = doc.data() as Map<String, dynamic>;
    final String nazwa = data['nazwa'] ?? '';
    final String ilosc = data['ilosc'] ?? '';
    final String iloscDisplay = _formatAmountDisplay(ilosc);
    final String notatka = data['notatka'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isInCart ? inCartBg : AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isInCart ? inCartBorder : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Checkbox(
            value: isInCart,
            activeColor: AppColors.buttonBg,
            checkColor: Colors.white,
            side: BorderSide(color: AppColors.subtext, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            onChanged: (val) {
              FirebaseFirestore.instance.collection('zakupy').doc(doc.id).update({
                'w_koszyku': val ?? false,
              });
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nazwa,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isInCart ? AppColors.subtext : AppColors.text,
                  ),
                ),
                if (isInCart || notatka.isNotEmpty)
                  Text(
                    isInCart
                        ? AppSettings.t(
                            'Do zeskanowania do lodówki',
                            'Ready to scan to fridge',
                          )
                        : _displayNote(notatka),
                    style: TextStyle(fontSize: 12, color: AppColors.subtext),
                  ),
              ],
            ),
          ),
          Text(
            iloscDisplay,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: bodyText),
          ),
          const SizedBox(width: 4),
          // IKONKA APARATU -> przejście do dodawania z wypełnionymi danymi
          IconButton(
            icon: Icon(Icons.camera_alt_outlined, size: 20, color: AppColors.primary),
            tooltip: AppSettings.t(
              'Zeskanuj i dodaj do lodówki',
              'Scan and add to fridge',
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddProductPage(
                    title: AppSettings.t('Dodaj produkt', 'Add product'),
                    initialName: nazwa,
                    initialAmount: ilosc,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: AppColors.subtext),
            tooltip: AppSettings.t('Usuń', 'Delete'),
            onPressed: () {
              FirebaseFirestore.instance.collection('zakupy').doc(doc.id).delete();
            },
          ),
        ],
      ),
    );
  }
}