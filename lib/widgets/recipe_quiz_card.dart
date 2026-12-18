import 'package:flutter/material.dart';

import '../helpers/app_settings.dart';

class RecipeQuizCard extends StatefulWidget {
  final List recipes;

  const RecipeQuizCard({super.key, required this.recipes});

  @override
  State<RecipeQuizCard> createState() => _RecipeQuizCardState();
}

class _RecipeQuizCardState extends State<RecipeQuizCard> {
  String? _taste; // 'słone' lub 'słodkie'
  int? _maxTime; // 15 lub 30
  bool _noShopping = false;
  bool _warm = false;
  bool _urgent = false;
  bool _applied = false;

  void _resetFilters() {
    setState(() {
      _taste = null;
      _maxTime = null;
      _noShopping = false;
      _warm = false;
      _urgent = false;
      _applied = false;
    });
  }

  List _getFilteredRecipes() {
    return widget.recipes.where((r) {
      if (_taste != null && r['smak'] != _taste) {
        return false;
      }
      if (_maxTime != null && ((r['czas_min'] ?? 99) as int) > _maxTime!) {
        return false;
      }
      if (_noShopping && r['bez_zakupow'] != true) {
        return false;
      }
      if (_warm && r['na_cieplo'] != true) {
        return false;
      }
      if (_urgent && r['krotki_termin'] != true) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = _applied ? _getFilteredRecipes() : [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- NAGŁÓWEK NAD KARTĄ ---
        Text(
          AppSettings.t(
            'Na co masz dziś ochotę?',
            'What are you in the mood for?',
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
            'Krótki test, lepsze dopasowanie. Zaznacz to, co pasuje do Twojego dnia.',
            'Quick quiz, better match. Pick what fits your day.',
          ),
          style: TextStyle(
            fontSize: 13,
            color: AppColors.subtext,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 14),

        // --- KARTA Z QUIZEM ---
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pytanie 1
              Text(
                AppSettings.t(
                  'Jaki smak wybierasz?',
                  'What flavor are you craving?',
                ),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildOptionChip(
                    label: AppSettings.t('Słone', 'Savory'),
                    selected: _taste == 'słone',
                    onTap: () => setState(() {
                      _taste = _taste == 'słone' ? null : 'słone';
                    }),
                  ),
                  _buildOptionChip(
                    label: AppSettings.t('Słodkie', 'Sweet'),
                    selected: _taste == 'słodkie',
                    onTap: () => setState(() {
                      _taste = _taste == 'słodkie' ? null : 'słodkie';
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Pytanie 2
              Text(
                AppSettings.t(
                  'Ile masz czasu?',
                  'How much time do you have?',
                ),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildOptionChip(
                    label: AppSettings.t('Do 15 min', 'Up to 15 min'),
                    selected: _maxTime == 15,
                    onTap: () => setState(() {
                      _maxTime = _maxTime == 15 ? null : 15;
                    }),
                  ),
                  _buildOptionChip(
                    label: AppSettings.t('Do 30 min', 'Up to 30 min'),
                    selected: _maxTime == 30,
                    onTap: () => setState(() {
                      _maxTime = _maxTime == 30 ? null : 30;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Pytanie 3
              Text(
                AppSettings.t(
                  'Co jest dla Ciebie ważne?',
                  'What matters to you?',
                ),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildOptionChip(
                    label: AppSettings.t('Bez zakupów', 'No shopping'),
                    selected: _noShopping,
                    onTap: () => setState(() => _noShopping = !_noShopping),
                  ),
                  _buildOptionChip(
                    label: AppSettings.t('Na ciepło', 'Served warm'),
                    selected: _warm,
                    onTap: () => setState(() => _warm = !_warm),
                  ),
                  _buildOptionChip(
                    label: AppSettings.t(
                      'Zużyć krótki termin',
                      'Use expiring items',
                    ),
                    selected: _urgent,
                    onTap: () => setState(() => _urgent = !_urgent),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                AppSettings.t(
                  'Tutaj możesz zaznaczyć kilka odpowiedzi.',
                  'You can select multiple options here.',
                ),
                style: TextStyle(fontSize: 12, color: AppColors.subtext),
              ),
              const SizedBox(height: 18),

              // Przycisk Dopasuj przepisy do mnie
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.buttonBg,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => setState(() => _applied = true),
                  icon: const Icon(Icons.tune, size: 18),
                  label: Text(
                    AppSettings.t(
                      'Dopasuj przepisy do mnie',
                      'Match recipes for me',
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              // --- WYNIKI QUIZU ---
              if (_applied) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        AppSettings.t(
                          'Dopasowane przepisy (${results.length})',
                          'Matching recipes (${results.length})',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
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
                      onPressed: _resetFilters,
                      child: Text(
                        AppSettings.t('Wyczyść', 'Clear'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (results.isEmpty)
                  Text(
                    AppSettings.t(
                      'Brak przepisów spełniających wszystkie wybrane kryteria. Spróbuj odznaczyć część filtrów.',
                      'No recipes match all selected criteria. Try unchecking some filters.',
                    ),
                    style: TextStyle(fontSize: 12, color: AppColors.subtext),
                  )
                else
                  ...results.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: AppColors.bg,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: item['onTap'] as VoidCallback?,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.restaurant,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (item['nazwa'] ?? '').toString(),
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.text,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item['czas_min'] ?? 15} min · ${item['bez_zakupow'] == true ? AppSettings.t('bez zakupów', 'no shopping') : AppSettings.t('brakuje 1 składnika', 'missing 1 ingredient')}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.subtext,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOptionChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final bool isDark = AppSettings.isDark;
    final Color unselectedText =
        isDark ? const Color(0xFFD8C5CB) : const Color(0xFF5A4349);
    final Color checkboxBorder =
        isDark ? const Color(0xFF7D676E) : const Color(0xFFCBBBC0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.softCard : AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected)
              Icon(Icons.check, size: 16, color: AppColors.primary)
            else
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: checkboxBorder,
                    width: 1.3,
                  ),
                ),
              ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppColors.primary : unselectedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}