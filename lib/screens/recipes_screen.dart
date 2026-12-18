import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../helpers/allergen_helpers.dart';
import '../helpers/app_settings.dart';
import '../widgets/weather_recipes_card.dart';
import '../widgets/fortune_wheel_card.dart';
import '../widgets/recipe_quiz_card.dart';
import '../widgets/recipe_photos_section.dart';
import 'profile_screen.dart';

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  late final Stream<List<String>> _allergensStream;
  late final Stream<QuerySnapshot> _fridgeStream;
  late final Stream<QuerySnapshot> _recipesStream;

  bool _allergiesExpanded = false;

  static const Map<String, String> _prettyNames = {
    'masł': 'Masło',
    'jajk': 'Jajka',
    'mlek': 'Mleko',
    'fet': 'Ser feta',
    'owsian': 'Płatki owsiane',
    'orzech': 'Orzechy',
    'szynk': 'Szynka',
    'ogór': 'Ogórek',
    'sałat': 'Sałata',
    'truskawk': 'Truskawki',
    'jabłk': 'Jabłko',
    'mąk': 'Mąka',
    'cebul': 'Cebula',
    'śmietan': 'Śmietana',
    'ser': 'Ser żółty',
    'makaron': 'Makaron',
    'banan': 'Banan',
    'brokuł': 'Brokuł',
    'pomidor': 'Pomidory',
    'jogurt': 'Jogurt',
    'chleb': 'Pieczywo',
    'twaróg': 'Twaróg',
    'kurczak': 'Kurczak',
    'ryż': 'Ryż',
    'łosoś': 'Łosoś',
    'ziemniak': 'Ziemniaki',
    'marchew': 'Marchewka',
  };

  static const Map<String, String> _prettyNamesEn = {
    'masł': 'Butter',
    'jajk': 'Eggs',
    'mlek': 'Milk',
    'fet': 'Feta cheese',
    'owsian': 'Oats',
    'orzech': 'Nuts',
    'szynk': 'Ham',
    'ogór': 'Cucumber',
    'sałat': 'Lettuce',
    'truskawk': 'Strawberries',
    'jabłk': 'Apple',
    'mąk': 'Flour',
    'cebul': 'Onion',
    'śmietan': 'Sour cream',
    'ser': 'Yellow cheese',
    'makaron': 'Pasta',
    'banan': 'Banana',
    'brokuł': 'Broccoli',
    'pomidor': 'Tomatoes',
    'jogurt': 'Yogurt',
    'chleb': 'Bread',
    'twaróg': 'Cottage cheese',
    'kurczak': 'Chicken',
    'ryż': 'Rice',
    'łosoś': 'Salmon',
    'ziemniak': 'Potatoes',
    'marchew': 'Carrot',
  };

  @override
  void initState() {
    super.initState();
    _allergensStream = userAllergensStream();
    _fridgeStream = FirebaseFirestore.instance
        .collection('lodowka')
        .snapshots();
    _recipesStream = FirebaseFirestore.instance
        .collection('przepisy')
        .snapshots();
  }

  String _pluralize(int count, String one, String few, String many) {
    if (count == 1) return '$count $one';
    final mod10 = count % 10;
    final mod100 = count % 100;
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$count $few';
    }
    return '$count $many';
  }

  String _pluralizeEn(int count, String one, String many) {
    return count == 1 ? '$count $one' : '$count $many';
  }

  String _ideasLabel(int count) {
    if (AppSettings.isEnglish) {
      return '${_pluralizeEn(count, 'idea', 'ideas')} for you';
    }
    return '${_pluralize(count, 'pomysł', 'pomysły', 'pomysłów')} dla Ciebie';
  }

  String _recipesCountLabel(int count) {
    if (AppSettings.isEnglish) {
      return _pluralizeEn(count, 'recipe', 'recipes');
    }
    return _pluralize(count, 'przepis', 'przepisy', 'przepisów');
  }

  String _productsCountLabel(int count) {
    if (AppSettings.isEnglish) {
      return _pluralizeEn(count, 'item', 'items');
    }
    return _pluralize(count, 'produkt', 'produkty', 'produktów');
  }

  String _portionsLabel(int porcje) {
    if (AppSettings.isEnglish) {
      return '$porcje ${porcje == 1 ? 'serving' : 'servings'}';
    }
    return '$porcje ${porcje == 1 ? 'porcja' : 'porcje'}';
  }

  String _capitalize(String text) {
    final t = text.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }

  /// Polska nazwa do zapisu w Firestore (zgodna z rozpoznawaniem kategorii)
  String _prettyIngredientName(dynamic klucz, dynamic fallback) {
    final k = (klucz ?? '').toString().toLowerCase().trim();
    if (_prettyNames.containsKey(k)) {
      return _prettyNames[k]!;
    }
    final text = (fallback ?? k).toString().trim();
    return _capitalize(text);
  }

  /// Nazwa wyświetlana w interfejsie (PL / EN)
  String _displayIngredientName(dynamic klucz, dynamic fallback) {
    final k = (klucz ?? '').toString().toLowerCase().trim();
    if (AppSettings.isEnglish && _prettyNamesEn.containsKey(k)) {
      return _prettyNamesEn[k]!;
    }
    return _prettyIngredientName(klucz, fallback);
  }

  /// Dopisuje pojedynczy brakujący składnik do kolekcji 'zakupy'
  Future<void> _addMissingToShoppingList(
    String nazwa,
    String ilosc,
    String recipeName, {
    String? displayLabel,
    bool showSnack = true,
  }) async {
    final cleanName = _capitalize(nazwa);
    if (cleanName.isEmpty) return;
    final label = displayLabel ?? cleanName;

    await FirebaseFirestore.instance.collection('zakupy').add({
      'nazwa': cleanName,
      'ilosc': ilosc.trim().isEmpty ? '1' : ilosc.trim(),
      'notatka': 'Do: $recipeName',
      'w_koszyku': false,
      'utworzono': FieldValue.serverTimestamp(),
    });

    if (showSnack && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Dopisano do listy zakupów: $label',
              'Added to shopping list: $label',
            ),
          ),
        ),
      );
    }
  }

  /// Dopisuje wszystkie brakujące produkty naraz
  Future<void> _addAllMissingToShoppingList(List items) async {
    if (items.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    final col = FirebaseFirestore.instance.collection('zakupy');

    for (final item in items) {
      final docRef = col.doc();
      batch.set(docRef, {
        'nazwa': _capitalize(item['nazwa'].toString()),
        'ilosc': (item['ilosc'] ?? '1').toString(),
        'notatka': 'Do: ${item['przepis']}',
        'w_koszyku': false,
        'utworzono': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.isEnglish
                ? 'Added ${_productsCountLabel(items.length)} to shopping list!'
                : 'Dodano ${_productsCountLabel(items.length)} do listy zakupów!',
          ),
        ),
      );
    }
  }

  /// Analizuje przepis względem produktów w lodówce
  _MatchedRecipe _evaluateRecipe(
    Map<String, dynamic> recipe,
    List fridgeItems,
  ) {
    final rawIngredients = (recipe['skladniki'] as List? ?? []);
    final List matched = [];
    final List missing = [];

    int? soonestDays;
    String? soonestProductName;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final raw in rawIngredients) {
      final ing = Map<String, dynamic>.from(raw as Map);
      final klucz = (ing['klucz'] ?? '').toString().toLowerCase().trim();

      final matchingFridgeItems = fridgeItems.where((f) {
        final fName = (f['nazwa'] ?? '').toString().toLowerCase();
        return klucz.isNotEmpty && fName.contains(klucz);
      }).toList();

      if (matchingFridgeItems.isNotEmpty) {
        matched.add(ing);

        for (final f in matchingFridgeItems) {
          final ts = f['data_waznosci'] as Timestamp?;
          if (ts != null) {
            final exp = ts.toDate();
            final expDay = DateTime(exp.year, exp.month, exp.day);
            final diff = expDay.difference(today).inDays;

            if (soonestDays == null || diff < soonestDays) {
              soonestDays = diff;
              soonestProductName = (f['nazwa'] ?? '').toString();
            }
          }
        }
      } else {
        missing.add(ing);
      }
    }

    return _MatchedRecipe(
      data: recipe,
      matchedIngredients: matched,
      missingIngredients: missing,
      soonestExpiryDays: soonestDays,
      soonestProductName: soonestProductName,
    );
  }

  String _formatUrgencyLabel(String productName, int days) {
    if (days < 0) {
      return AppSettings.t(
        '$productName: po terminie',
        '$productName: expired',
      );
    }
    if (days == 0) {
      return AppSettings.t(
        '$productName: termin dzisiaj',
        '$productName: expires today',
      );
    }
    if (days == 1) {
      return AppSettings.t(
        '$productName: termin jutro',
        '$productName: expires tomorrow',
      );
    }
    return AppSettings.t(
      '$productName: za $days dni',
      '$productName: in $days days',
    );
  }

  /// Wysuwany panel ze szczegółami przepisu i krokami przygotowania
  void _showRecipeDetails(_MatchedRecipe item) {
    final recipe = item.data;
    final String nazwa = recipe['nazwa'] ?? AppSettings.t('Przepis', 'Recipe');
    final String recipeId = (recipe['id'] ?? nazwa).toString();
    final String ikona = recipe['ikona'] ?? '🍽️';
    final String? zdjecieUrl = recipe['zdjecie_url'] as String?;
    final int czas = recipe['czas_min'] ?? 15;
    final int porcje = recipe['porcje'] ?? 1;
    final List kroki = recipe['kroki'] ?? [];
    final List alergeny = recipe['alergeny'] ?? [];

    final bool isDark = AppSettings.isDark;
    final Color successColor =
        isDark ? const Color(0xFFA5D6A7) : const Color(0xFF3E6B48);
    final Color warningColor =
        isDark ? const Color(0xFFFFAB91) : const Color(0xFFB85D3B);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildRecipeImage(
                zdjecieUrl,
                ikona,
                width: double.infinity,
                height: 180,
                borderRadius: 18,
                emojiSize: 48,
              ),
              const SizedBox(height: 14),
              Text(
                nazwa,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$czas min · ${_portionsLabel(porcje)}',
                style: TextStyle(fontSize: 13, color: AppColors.subtext),
              ),
              if (alergeny.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: alergeny
                      .map(
                        (a) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softCard,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            AppSettings.t('Alergen: $a', 'Allergen: $a'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                AppSettings.t('Składniki', 'Ingredients'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              ...item.matchedIngredients.map(
                (ing) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 18,
                        color: successColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ing['nazwa'] ?? '',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ...item.missingIngredients.map(
                (ing) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.add_shopping_cart,
                        size: 18,
                        color: warningColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppSettings.t(
                            '${ing['nazwa'] ?? ''} (brak w lodówce)',
                            '${ing['nazwa'] ?? ''} (missing)',
                          ),
                          style: TextStyle(
                            fontSize: 14,
                            color: warningColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          _addMissingToShoppingList(
                            _prettyIngredientName(ing['klucz'], ing['nazwa']),
                            ing['ilosc'] ?? '1',
                            nazwa,
                            displayLabel: _displayIngredientName(
                              ing['klucz'],
                              ing['nazwa'],
                            ),
                          );
                        },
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
              ),
              const SizedBox(height: 20),
              Text(
                AppSettings.t('Przygotowanie', 'Instructions'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              ...kroki.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.softCard,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${entry.key + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          entry.value.toString(),
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.text,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              RecipePhotosSection(recipeId: recipeId, recipeName: nazwa),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppSettings.isDark;
    final Color successColor =
        isDark ? const Color(0xFFA5D6A7) : const Color(0xFF3E6B48);

    final user = FirebaseAuth.instance.currentUser;
    final initial = (user?.displayName?.isNotEmpty == true
            ? user!.displayName![0]
            : (user?.email?.isNotEmpty == true ? user!.email![0] : 'A'))
        .toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: StreamBuilder<List<String>>(
          stream: _allergensStream,
          builder: (context, allergenSnap) {
            final userAllergens = allergenSnap.data ?? [];

            return StreamBuilder<QuerySnapshot>(
              stream: _fridgeStream,
              builder: (context, fridgeSnap) {
                final fridgeItems = (fridgeSnap.data?.docs ?? [])
                    .map((d) => d.data() as Map<String, dynamic>)
                    .toList();

                return StreamBuilder<QuerySnapshot>(
                  stream: _recipesStream,
                  builder: (context, recipesSnap) {
                    final allRecipes = (recipesSnap.data?.docs ?? [])
                        .map((d) {
                          final data = Map<String, dynamic>.from(
                            d.data() as Map,
                          );
                          data['id'] = d.id;
                          return data;
                        })
                        .where(
                          (r) => !hasForbiddenAllergen(
                            r['alergeny'] as List?,
                            userAllergens,
                          ),
                        )
                        .map((r) => _evaluateRecipe(r, fridgeItems))
                        .toList();

                    // 1. Przepisy bez zakupów (0 brakujących)
                    final readyToCook =
                        allRecipes
                            .where((r) => r.missingIngredients.isEmpty)
                            .toList()
                          ..sort((a, b) {
                            final aDays = a.soonestExpiryDays ?? 9999;
                            final bDays = b.soonestExpiryDays ?? 9999;
                            return aDays.compareTo(bDays);
                          });

                    // 2. Brakuje dokładnie 1 składnika
                    final missingOne =
                        allRecipes
                            .where((r) => r.missingIngredients.length == 1)
                            .toList()
                          ..sort((a, b) {
                            final aDays = a.soonestExpiryDays ?? 9999;
                            final bDays = b.soonestExpiryDays ?? 9999;
                            return aDays.compareTo(bDays);
                          });

                    final int totalIdeas =
                        readyToCook.length + missingOne.length;

                    // Zbiorcza lista unikalnych produktów do dokupienia
                    final List toBuySummary = [];
                    final Set<String> seenKeys = {};
                    for (final item in missingOne) {
                      final missing = item.missingIngredients.first;
                      final key = (missing['klucz'] ?? missing['nazwa'] ?? '')
                          .toString()
                          .toLowerCase();
                      if (key.isNotEmpty && !seenKeys.contains(key)) {
                        seenKeys.add(key);
                        toBuySummary.add({
                          'nazwa': _prettyIngredientName(
                            missing['klucz'],
                            missing['nazwa'],
                          ),
                          'displayName': _displayIngredientName(
                            missing['klucz'],
                            missing['nazwa'],
                          ),
                          'ilosc': (missing['ilosc'] ?? '1').toString(),
                          'przepis': (item.data['nazwa'] ?? '').toString(),
                        });
                      }
                    }

                    return SingleChildScrollView(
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
                                  Icon(
                                    Icons.eco_outlined,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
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
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const ProfileScreen(),
                                    ),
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
                                  Icon(
                                    Icons.chevron_left,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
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

                          // --- TYTUŁ + LICZNIK POMYSŁÓW ---
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppSettings.t('Przepisy', 'Recipes'),
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppSettings.t(
                                        'Coś pysznego z tego, co już masz.',
                                        'Something tasty from what you have.',
                                      ),
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.subtext,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (recipesSnap.hasData)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.softCard,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _ideasLabel(totalIdeas),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // --- ZWIJANY PASEK ALERGII ---
                          _buildAllergiesBar(userAllergens),
                          const SizedBox(height: 22),

                          if (!fridgeSnap.hasData || !recipesSnap.hasData)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(32),
                                child: CircularProgressIndicator(),
                              ),
                            )
                          else ...[
                            // --- SEKCJA 1: MASZ WSZYSTKO POD RĘKĄ ---
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  AppSettings.t(
                                    'Masz wszystko pod ręką',
                                    'Ready to cook',
                                  ),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.text,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.softCard,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _recipesCountLabel(readyToCook.length),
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
                              AppSettings.isEnglish
                                  ? '${_recipesCountLabel(readyToCook.length)} with no shopping needed. Use items expiring soonest first.'
                                  : '${_recipesCountLabel(readyToCook.length)} bez zakupów. Najpierw zużyj to, co ma najkrótszy termin.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.subtext,
                              ),
                            ),
                            const SizedBox(height: 12),

                            if (readyToCook.isEmpty)
                              _buildEmptyBox(
                                AppSettings.t(
                                  'Brak przepisów do zrobienia w 100% z obecnej zawartości lodówki.',
                                  'No recipes you can make completely from what is in your fridge.',
                                ),
                              )
                            else ...[
                              ...readyToCook.asMap().entries.map(
                                (entry) => _buildReadyRecipeCard(
                                  entry.value,
                                  isFirst: entry.key == 0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    size: 15,
                                    color: AppColors.subtext,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      AppSettings.t(
                                        'To alternatywne pomysły, nie wspólny jadłospis. Każdy przepis mieści się w zapasach Twojej lodówki.',
                                        'These are alternative ideas, not a combined meal plan. Each recipe fits within your fridge stock.',
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.subtext,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            const SizedBox(height: 26),

                            // --- SEKCJA 2: BRAKUJE TYLKO JEDNEJ RZECZY ---
                            Text(
                              AppSettings.t(
                                'Brakuje tylko jednej rzeczy',
                                'Missing just one thing',
                              ),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppSettings.t(
                                'Mały zakup, nowy pomysł na coś dobrego.',
                                'One small trip, a fresh meal idea.',
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.subtext,
                              ),
                            ),
                            const SizedBox(height: 12),

                            if (missingOne.isEmpty)
                              _buildEmptyBox(
                                AppSettings.t(
                                  'Brak przepisów, którym brakuje tylko jednego składnika.',
                                  'No recipes missing just one ingredient.',
                                ),
                              )
                            else ...[
                              ...missingOne.map(
                                (item) => _buildMissingOneCard(item),
                              ),
                              const SizedBox(height: 10),
                              _buildToBuySummaryCard(toBuySummary),
                            ],

                            const SizedBox(height: 26),
                            WeatherRecipesCard(
                              readyRecipes: readyToCook
                                  .map(
                                    (item) => {
                                      'nazwa': item.data['nazwa'],
                                      'ikona': item.data['ikona'],
                                      'czas_min': item.data['czas_min'],
                                      'na_cieplo': item.data['na_cieplo'],
                                      'onTap': () => _showRecipeDetails(item),
                                    },
                                  )
                                  .toList(),
                              missingOneRecipes: missingOne
                                  .map(
                                    (item) => {
                                      'nazwa': item.data['nazwa'],
                                      'ikona': item.data['ikona'],
                                      'czas_min': item.data['czas_min'],
                                      'na_cieplo': item.data['na_cieplo'],
                                      'onTap': () => _showRecipeDetails(item),
                                    },
                                  )
                                  .toList(),
                            ),

                            const SizedBox(height: 26),
                            FortuneWheelCard(
                              recipes: [...readyToCook, ...missingOne]
                                  .map(
                                    (item) => {
                                      'nazwa': item.data['nazwa'],
                                      'krotka_nazwa': item.data['krotka_nazwa'],
                                      'onTap': () => _showRecipeDetails(item),
                                    },
                                  )
                                  .toList(),
                              readyCount: readyToCook.length,
                              missingCount: missingOne.length,
                            ),

                            const SizedBox(height: 26),
                            RecipeQuizCard(
                              recipes: [...readyToCook, ...missingOne]
                                  .map(
                                    (item) => {
                                      'nazwa': item.data['nazwa'],
                                      'czas_min': item.data['czas_min'],
                                      'smak': item.data['smak'],
                                      'na_cieplo': item.data['na_cieplo'],
                                      'bez_zakupow':
                                          item.missingIngredients.isEmpty,
                                      'krotki_termin':
                                          item.soonestExpiryDays != null &&
                                          item.soonestExpiryDays! <= 3,
                                      'onTap': () => _showRecipeDetails(item),
                                    },
                                  )
                                  .toList(),
                            ),

                            const SizedBox(height: 28),
                            Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.eco_outlined,
                                    size: 15,
                                    color: successColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    AppSettings.t(
                                      'Dobrze zjeść. Mniej zmarnować.',
                                      'Eat well. Waste less.',
                                    ),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.subtext,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// Zwijany pasek alergii
  Widget _buildAllergiesBar(List<String> userAllergens) {
    final bool isDark = AppSettings.isDark;
    final Color bodyText =
        isDark ? const Color(0xFFD8C5CB) : const Color(0xFF5A4349);

    final activeLabels = availableAllergens
        .where((a) => userAllergens.contains(a['id']))
        .map((a) => '${a['ikona']} ${a['nazwa']}')
        .toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: userAllergens.isNotEmpty
              ? (isDark ? const Color(0xFF7D4B5D) : const Color(0xFFE6BAC7))
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () =>
                setState(() => _allergiesExpanded = !_allergiesExpanded),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.health_and_safety_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppSettings.t('Alergie:', 'Allergies:'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      activeLabels.isEmpty
                          ? AppSettings.t(
                              'Brak (wszystkie przepisy)',
                              'None (all recipes)',
                            )
                          : activeLabels.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: activeLabels.isEmpty
                            ? FontWeight.normal
                            : FontWeight.w600,
                        color: activeLabels.isEmpty
                            ? AppColors.subtext
                            : AppColors.primary,
                      ),
                    ),
                  ),
                  Icon(
                    _allergiesExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
          if (_allergiesExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableAllergens.map((a) {
                      final id = a['id']!;
                      final isSelected = userAllergens.contains(id);
                      return GestureDetector(
                        onTap: () => toggleUserAllergen(id, userAllergens),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.buttonBg
                                : AppColors.bg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.buttonBg
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            '${a['ikona']} ${a['nazwa']}',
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
            ),
        ],
      ),
    );
  }

  /// Karta przepisu "Masz wszystko pod ręką"
  Widget _buildReadyRecipeCard(_MatchedRecipe item, {bool isFirst = false}) {
    final bool isDark = AppSettings.isDark;
    final Color bodyText =
        isDark ? const Color(0xFFD8C5CB) : const Color(0xFF5A4349);

    final recipe = item.data;
    final String nazwa = recipe['nazwa'] ?? AppSettings.t('Przepis', 'Recipe');
    final String ikona = recipe['ikona'] ?? '🍽️';
    final String? zdjecieUrl = recipe['zdjecie_url'] as String?;
    final int czas = recipe['czas_min'] ?? 15;
    final int porcje = recipe['porcje'] ?? 1;

    final ingredientsText = item.matchedIngredients
        .map((i) => (i['nazwa'] ?? '').toString())
        .join(' · ');

    final bool hasUrgent =
        item.soonestExpiryDays != null && item.soonestExpiryDays! <= 3;

    final Color urgentBg = (hasUrgent && item.soonestExpiryDays! <= 0)
        ? (isDark ? const Color(0xFF421F26) : const Color(0xFFFDE8E8))
        : (isDark ? const Color(0xFF42301A) : const Color(0xFFFFF3E6));
    final Color urgentText = (hasUrgent && item.soonestExpiryDays! <= 0)
        ? (isDark ? const Color(0xFFFF8A80) : const Color(0xFFC62828))
        : (isDark ? const Color(0xFFFFCC80) : const Color(0xFFB85D3B));

    return GestureDetector(
      onTap: () => _showRecipeDetails(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isFirst
              ? (isDark ? const Color(0xFF2D2025) : const Color(0xFFFFFBF9))
              : AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isFirst
                ? (isDark ? const Color(0xFFA65874) : const Color(0xFFD88CA4))
                : (hasUrgent
                      ? (isDark
                            ? const Color(0xFF8A5542)
                            : const Color(0xFFE8B4A0))
                      : AppColors.border),
            width: isFirst ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isFirst || (hasUrgent && item.soonestProductName != null)) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (isFirst)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.buttonBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        AppSettings.t('Zacznij od tego', 'Start here'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  if (hasUrgent && item.soonestProductName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: urgentBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _formatUrgencyLabel(
                          item.soonestProductName!,
                          item.soonestExpiryDays!,
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: urgentText,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            if (isFirst) ...[
              _buildRecipeImage(
                zdjecieUrl,
                ikona,
                width: double.infinity,
                height: 150,
                borderRadius: 16,
                emojiSize: 44,
              ),
              const SizedBox(height: 12),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isFirst) ...[
                  _buildRecipeImage(
                    zdjecieUrl,
                    ikona,
                    width: 64,
                    height: 64,
                    borderRadius: 14,
                    emojiSize: 30,
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nazwa,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ingredientsText,
                        style: TextStyle(
                          fontSize: 12,
                          color: bodyText,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$czas min · ${_portionsLabel(porcje)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.subtext,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Icon(Icons.chevron_right, color: AppColors.primary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Karta przepisu "Brakuje tylko jednej rzeczy" (z Masz / Dokup)
  Widget _buildMissingOneCard(_MatchedRecipe item) {
    final bool isDark = AppSettings.isDark;
    final Color bodyText =
        isDark ? const Color(0xFFD8C5CB) : const Color(0xFF5A4349);

    final recipe = item.data;
    final String nazwa = recipe['nazwa'] ?? AppSettings.t('Przepis', 'Recipe');
    final String ikona = recipe['ikona'] ?? '🍽️';
    final String? zdjecieUrl = recipe['zdjecie_url'] as String?;
    final int czas = recipe['czas_min'] ?? 15;
    final int porcje = recipe['porcje'] ?? 1;

    final matchedText = item.matchedIngredients
        .map((i) => (i['nazwa'] ?? '').toString())
        .join(', ');
    final missing = item.missingIngredients.first;
    final prettyMissing = _prettyIngredientName(
      missing['klucz'],
      missing['nazwa'],
    );
    final displayMissing = _displayIngredientName(
      missing['klucz'],
      missing['nazwa'],
    );
    final missingLabel = '$displayMissing · ${missing['ilosc'] ?? '1'}';

    return GestureDetector(
      onTap: () => _showRecipeDetails(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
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
              children: [
                _buildRecipeImage(
                  zdjecieUrl,
                  ikona,
                  width: 58,
                  height: 58,
                  borderRadius: 14,
                  emojiSize: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nazwa,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$czas min · ${_portionsLabel(porcje)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.subtext,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 12, color: bodyText),
                children: [
                  TextSpan(
                    text: AppSettings.t('Masz: ', 'Have: '),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: matchedText),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.softCard,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.text,
                        ),
                        children: [
                          TextSpan(
                            text: AppSettings.t('Dokup: ', 'Buy: '),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          TextSpan(text: missingLabel),
                        ],
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      _addMissingToShoppingList(
                        prettyMissing,
                        missing['ilosc'] ?? '1',
                        nazwa,
                        displayLabel: displayMissing,
                      );
                    },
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
          ],
        ),
      ),
    );
  }

  /// Karta zbiorcza "Do dokupienia" (jak w makiecie)
  Widget _buildToBuySummaryCard(List toBuySummary) {
    if (toBuySummary.isEmpty) return const SizedBox.shrink();

    final Color bodyText = AppSettings.isDark
        ? const Color(0xFFD8C5CB)
        : const Color(0xFF5A4349);

    return Container(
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
              Text(
                AppSettings.t('Do dokupienia', 'To buy'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              Text(
                _productsCountLabel(toBuySummary.length),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...toBuySummary.map((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['displayName'].toString(),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          AppSettings.t(
                            'Do: ${item['przepis']}',
                            'For: ${item['przepis']}',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.subtext,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    item['ilosc'].toString(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: bodyText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => _addMissingToShoppingList(
                      item['nazwa'].toString(),
                      item['ilosc'].toString(),
                      item['przepis'].toString(),
                      displayLabel: item['displayName'].toString(),
                    ),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.softCard,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.add,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.buttonBg,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => _addAllMissingToShoppingList(toBuySummary),
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                AppSettings.isEnglish
                    ? 'Add ${_productsCountLabel(toBuySummary.length)} to shopping list'
                    : 'Dodaj ${_productsCountLabel(toBuySummary.length)} do listy zakupów',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.subtext, fontSize: 13),
      ),
    );
  }

  Widget _buildRecipeImage(
    String? imageUrl,
    String fallbackEmoji, {
    double width = 64,
    double height = 64,
    double borderRadius = 14,
    double emojiSize = 30,
  }) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.softCard,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Text(fallbackEmoji, style: TextStyle(fontSize: emojiSize)),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: width,
            height: height,
            alignment: Alignment.center,
            color: AppColors.softCard,
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: width,
            height: height,
            alignment: Alignment.center,
            color: AppColors.softCard,
            child: Text(fallbackEmoji, style: TextStyle(fontSize: emojiSize)),
          );
        },
      ),
    );
  }
}

class _MatchedRecipe {
  final Map<String, dynamic> data;
  final List matchedIngredients;
  final List missingIngredients;
  final int? soonestExpiryDays;
  final String? soonestProductName;

  _MatchedRecipe({
    required this.data,
    required this.matchedIngredients,
    required this.missingIngredients,
    this.soonestExpiryDays,
    this.soonestProductName,
  });
}