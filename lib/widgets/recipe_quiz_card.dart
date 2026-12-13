import 'package:flutter/material.dart';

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
        const Text(
          'Na co masz dziś ochotę?',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3A262B),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Krótki test, lepsze dopasowanie. Zaznacz to, co pasuje do Twojego dnia.',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF8A7278),
            height: 1.35,
          ),
        ),
        const SizedBox(height: 14),

        // --- BIAŁA KARTA Z QUIZEM ---
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF2DCE2), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pytanie 1
              const Text(
                'Jaki smak wybierasz?',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3A262B),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildOptionChip(
                    label: 'Słone',
                    selected: _taste == 'słone',
                    onTap: () => setState(() {
                      _taste = _taste == 'słone' ? null : 'słone';
                    }),
                  ),
                  _buildOptionChip(
                    label: 'Słodkie',
                    selected: _taste == 'słodkie',
                    onTap: () => setState(() {
                      _taste = _taste == 'słodkie' ? null : 'słodkie';
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Pytanie 2
              const Text(
                'Ile masz czasu?',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3A262B),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildOptionChip(
                    label: 'Do 15 min',
                    selected: _maxTime == 15,
                    onTap: () => setState(() {
                      _maxTime = _maxTime == 15 ? null : 15;
                    }),
                  ),
                  _buildOptionChip(
                    label: 'Do 30 min',
                    selected: _maxTime == 30,
                    onTap: () => setState(() {
                      _maxTime = _maxTime == 30 ? null : 30;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Pytanie 3
              const Text(
                'Co jest dla Ciebie ważne?',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3A262B),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildOptionChip(
                    label: 'Bez zakupów',
                    selected: _noShopping,
                    onTap: () => setState(() => _noShopping = !_noShopping),
                  ),
                  _buildOptionChip(
                    label: 'Na ciepło',
                    selected: _warm,
                    onTap: () => setState(() => _warm = !_warm),
                  ),
                  _buildOptionChip(
                    label: 'Zużyć krótki termin',
                    selected: _urgent,
                    onTap: () => setState(() => _urgent = !_urgent),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Tutaj możesz zaznaczyć kilka odpowiedzi.',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A7278)),
              ),
              const SizedBox(height: 18),

              // Przycisk Dopasuj przepisy do mnie
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9E4263),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => setState(() => _applied = true),
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text(
                    'Dopasuj przepisy do mnie',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              // --- WYNIKI QUIZU ---
              if (_applied) ...[
                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFF2E2E6)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Dopasowane przepisy (${results.length})',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3A262B),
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
                      child: const Text(
                        'Wyczyść',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF9E4263),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (results.isEmpty)
                  const Text(
                    'Brak przepisów spełniających wszystkie wybrane kryteria. Spróbuj odznaczyć część filtrów.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF8A7278)),
                  )
                else
                  ...results.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: const Color(0xFFFDF8F6),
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
                                color: const Color(0xFFF2E2E6),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.restaurant,
                                  size: 18,
                                  color: Color(0xFF9E4263),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (item['nazwa'] ?? '').toString(),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF3A262B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item['czas_min'] ?? 15} min · ${item['bez_zakupow'] == true ? 'bez zakupów' : 'brakuje 1 składnika'}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF8A7278),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: Color(0xFF9E4263),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFCEFF3) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF9E4263) : const Color(0xFFE8DCE0),
            width: selected ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected)
              const Icon(Icons.check, size: 16, color: Color(0xFF9E4263))
            else
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: const Color(0xFFCBBBC0),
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
                color: selected
                    ? const Color(0xFF9E4263)
                    : const Color(0xFF5A4349),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
