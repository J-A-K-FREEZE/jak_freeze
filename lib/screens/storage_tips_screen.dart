import 'package:flutter/material.dart';

class StorageTipsScreen extends StatefulWidget {
  const StorageTipsScreen({super.key});

  @override
  State<StorageTipsScreen> createState() => _StorageTipsScreenState();
}

class _StorageTipsScreenState extends State<StorageTipsScreen> {
  String _selectedFilter = 'wszystkie'; // 'wszystkie', 'lodowka', 'poza'
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  static const List _tips = [
    // --- POZA LODÓWKĄ ---
    {
      'nazwa': 'Pomidory',
      'ikona': '🍅',
      'w_lodowce': false,
      'miejsce': 'Blat kuchenny (z dala od słońca)',
      'opis': 'W lodówce tracą smak, aromat i robią się mączyste. W temperaturze pokojowej dłużej zachowują soczystość.',
    },
    {
      'nazwa': 'Ziemniaki',
      'ikona': '🥔',
      'w_lodowce': false,
      'miejsce': 'Ciemna, chłodna szafka lub spiżarnia',
      'opis': 'Niska temperatura zamienia skrobię w cukier, przez co ziemniaki stają się słodkie i ciemnieją po ugotowaniu.',
    },
    {
      'nazwa': 'Cebula i czosnek',
      'ikona': '🧅',
      'w_lodowce': false,
      'miejsce': 'Suche, przewiewne miejsce',
      'opis': 'Wilgoć w lodówce sprawia, że szybko miękną, pleśnieją i zaczynają kiełkować. Nie trzymaj ich obok ziemniaków.',
    },
    {
      'nazwa': 'Banany',
      'ikona': '🍌',
      'w_lodowce': false,
      'miejsce': 'Blat kuchenny',
      'opis': 'W chłodzie ich skórka błyskawicznie czernieje, a proces dojrzewania zostaje zatrzymany.',
    },
    {
      'nazwa': 'Pieczywo',
      'ikona': '🍞',
      'w_lodowce': false,
      'miejsce': 'Chlebak lub zamrażarka',
      'opis': 'W lodówce chleb czerstwieje nawet kilka razy szybciej. Jeśli masz go za dużo, lepiej go zamrozić.',
    },
    {
      'nazwa': 'Ogórki',
      'ikona': '🥒',
      'w_lodowce': false,
      'miejsce': 'Chłodny blat (ok. 12–15°C)',
      'opis': 'W zimnej lodówce szybko miękną i robią się wodniste. Jeśli już je tam wkładasz, owiń je w ręcznik papierowy.',
    },
    {
      'nazwa': 'Oliwa i oleje',
      'ikona': '🫒',
      'w_lodowce': false,
      'miejsce': 'Ciemna szafka',
      'opis': 'W lodówce gęstnieją, mętnieją i trudno je wylać z butelki. Trzymaj je z dala od kuchenki i światła.',
    },
    {
      'nazwa': 'Miód',
      'ikona': '🍯',
      'w_lodowce': false,
      'miejsce': 'Szafka kuchenna',
      'opis': 'W niskiej temperaturze bardzo szybko krystalizuje i twardnieje. Szczelnie zamknięty nie psuje się w temperaturze pokojowej.',
    },
    {
      'nazwa': 'Kawa (ziarna i mielona)',
      'ikona': '☕',
      'w_lodowce': false,
      'miejsce': 'Szczelny pojemnik w szafce',
      'opis': 'Łatwo chłonie wilgoć oraz zapachy z lodówki, przez co traci swój naturalny aromat.',
    },
    {
      'nazwa': 'Awokado (niedojrzałe)',
      'ikona': '🥑',
      'w_lodowce': false,
      'miejsce': 'Blat kuchenny',
      'opis': 'W lodówce nie dojrzeje. Włóż je tam dopiero wtedy, gdy jest już miękkie i chcesz przedłużyć jego świeżość o 2–3 dni.',
    },

    // --- DO LODÓWKI ---
    {
      'nazwa': 'Jajka',
      'ikona': '🥚',
      'w_lodowce': true,
      'miejsce': 'Środkowa półka (w oryginalnym kartonie)',
      'opis': 'Unikaj drzwi lodówki — tam temperatura najczęściej się zmienia. Karton chroni skorupki przed chłonięciem zapachów.',
    },
    {
      'nazwa': 'Mleko, jogurty i sery',
      'ikona': '🥛',
      'w_lodowce': true,
      'miejsce': 'Środkowa lub górna półka',
      'opis': 'Nabiał potrzebuje stałej, niskiej temperatury (ok. 4°C). Mleko lepiej trzymać na półce niż na drzwiach.',
    },
    {
      'nazwa': 'Surowe mięso i ryby',
      'ikona': '🍗',
      'w_lodowce': true,
      'miejsce': 'Najniższa półka (nad szufladą)',
      'opis': 'To najzimniejsze miejsce w lodówce. Trzymanie ich na dole zapobiega też skapywaniu soków na inne produkty.',
    },
    {
      'nazwa': 'Brokuł, sałata i szpinak',
      'ikona': '🥦',
      'w_lodowce': true,
      'miejsce': 'Szuflada na warzywa',
      'opis': 'Wyższa wilgotność w szufladzie utrzymuje ich chrupkość. Nie myj liści przed schowaniem — zrób to dopiero przed jedzeniem.',
    },
    {
      'nazwa': 'Owoce jagodowe (truskawki, borówki)',
      'ikona': '🍓',
      'w_lodowce': true,
      'miejsce': 'Półka lub szuflada (w płytkim pojemniku)',
      'opis': 'Bardzo szybko pleśnieją w cieple. Myj je dopiero tuż przed zjedzeniem i usuń od razu nadpsute sztuki.',
    },
    {
      'nazwa': 'Jabłka (na dłużej)',
      'ikona': '🍎',
      'w_lodowce': true,
      'miejsce': 'Szuflada na owoce (osobno)',
      'opis': 'W lodówce zachowują chrupkość nawet kilka tygodni. Trzymaj je z dala od innych warzyw, bo wydzielają etylen przyspieszający psucie.',
    },
    {
      'nazwa': 'Masło',
      'ikona': '🧈',
      'w_lodowce': true,
      'miejsce': 'Górna półka lub zamykana półka na drzwiach',
      'opis': 'W zamkniętej maselniczce nie jełczeje i nie przechodzi zapachami innych potraw.',
    },
    {
      'nazwa': 'Otwarte sosy i przetwory',
      'ikona': '🫙',
      'w_lodowce': true,
      'miejsce': 'Drzwi lodówki',
      'opis': 'Ketchup, musztarda, majonez czy otwarte słoiki dobrze znoszą lekkie wahania temperatury na drzwiach.',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredTips = _tips.where((tip) {
      if (_selectedFilter == 'lodowka' && tip['w_lodowce'] != true) {
        return false;
      }
      if (_selectedFilter == 'poza' && tip['w_lodowce'] != false) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = (tip['nazwa'] as String).toLowerCase();
        final desc = (tip['opis'] as String).toLowerCase();
        return name.contains(q) || desc.contains(q);
      }
      return true;
    }).toList();

    final inFridgeCount = _tips.where((t) => t['w_lodowce'] == true).length;
    final outsideCount = _tips.where((t) => t['w_lodowce'] == false).length;

    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F6),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- GÓRNY PASEK ---
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.eco_outlined,
                        color: Color(0xFF9E4263),
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'J.A.K. Freeze',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF9E4263),
                        ),
                      ),
                    ],
                  ),
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Color(0xFFF3D4DE),
                    child: Text(
                      'A',
                      style: TextStyle(
                        color: Color(0xFF9E4263),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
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
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chevron_left,
                        color: Color(0xFF9E4263),
                        size: 20,
                      ),
                      SizedBox(width: 2),
                      Text(
                        'Moja lodówka',
                        style: TextStyle(
                          color: Color(0xFF9E4263),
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
              const Text(
                'Porady przechowywania',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3A262B),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Co powinno trafić do lodówki, a co lepiej trzymać poza nią.',
                style: TextStyle(fontSize: 14, color: Color(0xFF8A7278)),
              ),
              const SizedBox(height: 16),

              // --- WYSZUKIWARKA ---
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'Sprawdź produkt (np. pomidory, jajka)...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF9E878D),
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 20,
                    color: Color(0xFF9E4263),
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: Color(0xFF8A7278),
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFF2DCE2)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: Color(0xFF9E4263),
                      width: 1.3,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // --- FILTRY ---
              Row(
                children: [
                  Expanded(
                    child: _buildFilterChip(
                      'Wszystkie (${_tips.length})',
                      'wszystkie',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildFilterChip(
                      '❄️ Lodówka ($inFridgeCount)',
                      'lodowka',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildFilterChip('🌤️ Poza ($outsideCount)', 'poza'),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // --- LISTA PORAD ---
              if (filteredTips.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFF2DCE2)),
                  ),
                  child: const Text(
                    'Nie znaleziono produktu pasującego do wyszukiwania.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF8A7278)),
                  ),
                )
              else
                ...filteredTips.map((tip) => _buildTipCard(tip)),

              const SizedBox(height: 14),

              // --- ZŁOTE ZASADY LODÓWKI ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCEFF3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF3DAE2)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 18,
                          color: Color(0xFF9E4263),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '3 szybkie zasady lodówki',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3A262B),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    Text(
                      '• Nie wkładaj ciepłych potraw — podnoszą temperaturę w całej lodówce.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF5A4349),
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '• Nie przepełniaj półek — zimne powietrze musi swobodnie krążyć.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF5A4349),
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '• Ustaw z przodu produkty z najkrótszą datą, żeby o nich nie zapomnieć.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF5A4349),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),
              const Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.eco_outlined,
                      size: 15,
                      color: Color(0xFF3E6B48),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Dobrze zjeść. Mniej zmarnować.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF8A7278)),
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

  Widget _buildFilterChip(String label, String value) {
    final bool selected = _selectedFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF9E4263) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF9E4263) : const Color(0xFFE8DCE0),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : const Color(0xFF5A4349),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTipCard(Map<String, dynamic> tip) {
    final bool inFridge = tip['w_lodowce'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF2DCE2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tip['ikona'].toString(),
                style: const TextStyle(fontSize: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tip['nazwa'].toString(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3A262B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tip['miejsce'].toString(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF8A7278),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: inFridge
                      ? const Color(0xFFEBF5EE)
                      : const Color(0xFFFFF3E6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  inFridge ? 'W lodówce' : 'Poza lodówką',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: inFridge
                        ? const Color(0xFF3E6B48)
                        : const Color(0xFFB85D3B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            tip['opis'].toString(),
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF5A4349),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
