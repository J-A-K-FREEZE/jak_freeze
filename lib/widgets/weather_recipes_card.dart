import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class WeatherRecipesCard extends StatefulWidget {
  final List readyRecipes;
  final List missingOneRecipes;

  const WeatherRecipesCard({
    super.key,
    required this.readyRecipes,
    required this.missingOneRecipes,
  });

  @override
  State<WeatherRecipesCard> createState() => _WeatherRecipesCardState();
}

class _WeatherRecipesCardState extends State<WeatherRecipesCard> {
  int _temperature = 12;
  String _weatherDesc = 'deszczowo';
  IconData _weatherIcon = Icons.umbrella_outlined;
  bool _weatherLoaded = false;

  @override
  void initState() {
    super.initState();
    _fetchWeather();
  }

  /// Pobiera aktualną pogodę z darmowego API Open-Meteo (bez klucza API)
  Future<void> _fetchWeather() async {
    try {
      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=51.7592&longitude=19.4560&current=temperature_2m,weather_code',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final current = data['current'];
        final double temp = (current['temperature_2m'] as num).toDouble();
        final int code = (current['weather_code'] as num).toInt();

        String desc = 'pochmurno';
        IconData icon = Icons.cloud_outlined;
        if (code == 0) {
          desc = 'słonecznie';
          icon = Icons.wb_sunny_outlined;
        } else if (code <= 3) {
          desc = 'częściowo pochmurno';
          icon = Icons.wb_cloudy_outlined;
        } else if (code >= 51 && code <= 67) {
          desc = 'deszczowo';
          icon = Icons.umbrella_outlined;
        } else if (code >= 71 && code <= 77) {
          desc = 'śnieżnie';
          icon = Icons.ac_unit;
        } else if (code >= 80) {
          desc = 'przelotne opady';
          icon = Icons.grain;
        }

        if (mounted) {
          setState(() {
            _temperature = temp.round();
            _weatherDesc = desc;
            _weatherIcon = icon;
            _weatherLoaded = true;
          });
        }
      }
    } catch (_) {
      // W razie braku sieci zostaje domyślna przykładowa pogoda
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool preferWarm = _temperature <= 15;

    final readyMatches = widget.readyRecipes
        .where((r) => (r['na_cieplo'] == true) == preferWarm)
        .take(2)
        .toList();

    final bool fromFridgeOnly = readyMatches.isNotEmpty;
    final List suggestions = fromFridgeOnly
        ? readyMatches
        : [...widget.readyRecipes, ...widget.missingOneRecipes]
              .where((r) => (r['na_cieplo'] == true) == preferWarm)
              .take(2)
              .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFCEFF3),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3DAE2), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- TYTUŁ NA CAŁĄ SZEROKOŚĆ ---
          const Text(
            'Proponowane przepisy na dziś ze względu na pogodę',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3A262B),
              height: 1.25,
            ),
          ),
          const SizedBox(height: 14),

          // --- WIERSZ Z POGODĄ (BIAŁY KWADRAT + TEMPERATURA) ---
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _weatherIcon,
                  size: 26,
                  color: const Color(0xFF7B5B63),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_temperature°C · $_weatherDesc',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3A262B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _weatherLoaded
                          ? 'Aktualna pogoda · na żywo'
                          : 'Przykładowa pogoda · bez lokalizacji',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFA25A71),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // --- OPIS ---
          Text(
            preferWarm
                ? 'Na chłodniejszy dzień: coś ciepłego i rozgrzewającego.${fromFridgeOnly ? ' Oba pomysły zrobisz bez zakupów.' : ''}'
                : 'Na cieplejszy dzień: coś lekkiego i orzeźwiającego.${fromFridgeOnly ? ' Oba pomysły zrobisz bez zakupów.' : ''}',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF7B6369),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),

          // --- KAFELKI PRZEPISÓW ---
          if (suggestions.isEmpty)
            const Text(
              'Dodaj więcej produktów do lodówki, aby dobrać przepisy do pogody.',
              style: TextStyle(fontSize: 12, color: Color(0xFF8A7278)),
            )
          else
            ...suggestions.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: item['onTap'] as VoidCallback?,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.restaurant,
                            size: 20,
                            color: Color(0xFF9E4263),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                  '${item['czas_min'] ?? 15} min',
                                  style: const TextStyle(
                                    fontSize: 12,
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
      ),
    );
  }
}
