import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../helpers/app_settings.dart';
import 'profile_screen.dart';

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
      'nazwa_en': 'Tomatoes',
      'ikona': '🍅',
      'w_lodowce': false,
      'miejsce': 'Blat kuchenny (z dala od słońca)',
      'miejsce_en': 'Kitchen counter (away from sunlight)',
      'opis': 'W lodówce tracą smak, aromat i robią się mączyste. W temperaturze pokojowej dłużej zachowują soczystość.',
      'opis_en': 'In the fridge they lose flavor, aroma, and turn mealy. At room temperature they stay juicy longer.',
    },
    {
      'nazwa': 'Ziemniaki',
      'nazwa_en': 'Potatoes',
      'ikona': '🥔',
      'w_lodowce': false,
      'miejsce': 'Ciemna, chłodna szafka lub spiżarnia',
      'miejsce_en': 'Dark, cool cupboard or pantry',
      'opis': 'Niska temperatura zamienia skrobię w cukier, przez co ziemniaki stają się słodkie i ciemnieją po ugotowaniu.',
      'opis_en': 'Cold temperatures convert starch into sugar, making potatoes sweet and darker when cooked.',
    },
    {
      'nazwa': 'Cebula i czosnek',
      'nazwa_en': 'Onion & garlic',
      'ikona': '🧅',
      'w_lodowce': false,
      'miejsce': 'Suche, przewiewne miejsce',
      'miejsce_en': 'Dry, well-ventilated spot',
      'opis': 'Wilgoć w lodówce sprawia, że szybko miękną, pleśnieją i zaczynają kiełkować. Nie trzymaj ich obok ziemniaków.',
      'opis_en': 'Moisture in the fridge makes them soften, mold, and sprout quickly. Keep them away from potatoes.',
    },
    {
      'nazwa': 'Banany',
      'nazwa_en': 'Bananas',
      'ikona': '🍌',
      'w_lodowce': false,
      'miejsce': 'Blat kuchenny',
      'miejsce_en': 'Kitchen counter',
      'opis': 'W chłodzie ich skórka błyskawicznie czernieje, a proces dojrzewania zostaje zatrzymany.',
      'opis_en': 'Cold air quickly turns their peel black and stalls the ripening process.',
    },
    {
      'nazwa': 'Pieczywo',
      'nazwa_en': 'Bread',
      'ikona': '🍞',
      'w_lodowce': false,
      'miejsce': 'Chlebak lub zamrażarka',
      'miejsce_en': 'Breadbox or freezer',
      'opis': 'W lodówce chleb czerstwieje nawet kilka razy szybciej. Jeśli masz go za dużo, lepiej go zamrozić.',
      'opis_en': 'Bread goes stale several times faster in the fridge. If you have extra, freeze it instead.',
    },
    {
      'nazwa': 'Ogórki',
      'nazwa_en': 'Cucumbers',
      'ikona': '🥒',
      'w_lodowce': false,
      'miejsce': 'Chłodny blat (ok. 12–15°C)',
      'miejsce_en': 'Cool counter (~12–15°C)',
      'opis': 'W zimnej lodówce szybko miękną i robią się wodniste. Jeśli już je tam wkładasz, owiń je w ręcznik papierowy.',
      'opis_en': 'In a cold fridge they quickly turn soft and watery. If you do refrigerate them, wrap them in a paper towel.',
    },
    {
      'nazwa': 'Oliwa i oleje',
      'nazwa_en': 'Olive oil & oils',
      'ikona': '🫒',
      'w_lodowce': false,
      'miejsce': 'Ciemna szafka',
      'miejsce_en': 'Dark cupboard',
      'opis': 'W lodówce gęstnieją, mętnieją i trudno je wylać z butelki. Trzymaj je z dala od kuchenki i światła.',
      'opis_en': 'In the fridge they thicken, turn cloudy, and become hard to pour. Keep them away from heat and light.',
    },
    {
      'nazwa': 'Miód',
      'nazwa_en': 'Honey',
      'ikona': '🍯',
      'w_lodowce': false,
      'miejsce': 'Szafka kuchenna',
      'miejsce_en': 'Kitchen cabinet',
      'opis': 'W niskiej temperaturze bardzo szybko krystalizuje i twardnieje. Szczelnie zamknięty nie psuje się w temperaturze pokojowej.',
      'opis_en': 'Cold temperatures make it crystallize and harden quickly. Tightly sealed, it keeps at room temperature.',
    },
    {
      'nazwa': 'Kawa (ziarna i mielona)',
      'nazwa_en': 'Coffee (beans & ground)',
      'ikona': '☕',
      'w_lodowce': false,
      'miejsce': 'Szczelny pojemnik w szafce',
      'miejsce_en': 'Airtight container in a cabinet',
      'opis': 'Łatwo chłonie wilgoć oraz zapachy z lodówki, przez co traci swój naturalny aromat.',
      'opis_en': 'It easily absorbs moisture and fridge odors, losing its natural aroma.',
    },
    {
      'nazwa': 'Awokado (niedojrzałe)',
      'nazwa_en': 'Avocado (unripe)',
      'ikona': '🥑',
      'w_lodowce': false,
      'miejsce': 'Blat kuchenny',
      'miejsce_en': 'Kitchen counter',
      'opis': 'W lodówce nie dojrzeje. Włóż je tam dopiero wtedy, gdy jest już miękkie i chcesz przedłużyć jego świeżość o 2–3 dni.',
      'opis_en': 'It will not ripen in the fridge. Chill it only once it is soft to keep it fresh for another 2–3 days.',
    },

    // --- DO LODÓWKI ---
    {
      'nazwa': 'Jajka',
      'nazwa_en': 'Eggs',
      'ikona': '🥚',
      'w_lodowce': true,
      'miejsce': 'Środkowa półka (w oryginalnym kartonie)',
      'miejsce_en': 'Middle shelf (in original carton)',
      'opis': 'Unikaj drzwi lodówki — tam temperatura najczęściej się zmienia. Karton chroni skorupki przed chłonięciem zapachów.',
      'opis_en': 'Avoid the fridge door where temperatures fluctuate most. The carton shields shells from absorbing odors.',
    },
    {
      'nazwa': 'Mleko, jogurty i sery',
      'nazwa_en': 'Milk, yogurt & cheese',
      'ikona': '🥛',
      'w_lodowce': true,
      'miejsce': 'Środkowa lub górna półka',
      'miejsce_en': 'Middle or top shelf',
      'opis': 'Nabiał potrzebuje stałej, niskiej temperatury (ok. 4°C). Mleko lepiej trzymać na półce niż na drzwiach.',
      'opis_en': 'Dairy needs a steady, cold temperature (~4°C). Milk keeps better on a shelf than in the door.',
    },
    {
      'nazwa': 'Surowe mięso i ryby',
      'nazwa_en': 'Raw meat & fish',
      'ikona': '🍗',
      'w_lodowce': true,
      'miejsce': 'Najniższa półka (nad szufladą)',
      'miejsce_en': 'Bottom shelf (above the drawer)',
      'opis': 'To najzimniejsze miejsce w lodówce. Trzymanie ich na dole zapobiega też skapywaniu soków na inne produkty.',
      'opis_en': 'This is the coldest spot in the fridge. Storing them on the bottom also prevents drips onto other foods.',
    },
    {
      'nazwa': 'Brokuł, sałata i szpinak',
      'nazwa_en': 'Broccoli, lettuce & spinach',
      'ikona': '🥦',
      'w_lodowce': true,
      'miejsce': 'Szuflada na warzywa',
      'miejsce_en': 'Vegetable crisper drawer',
      'opis': 'Wyższa wilgotność w szufladzie utrzymuje ich chrupkość. Nie myj liści przed schowaniem — zrób to dopiero przed jedzeniem.',
      'opis_en': 'Higher humidity in the drawer keeps them crisp. Wait to wash the leaves until right before eating.',
    },
    {
      'nazwa': 'Owoce jagodowe (truskawki, borówki)',
      'nazwa_en': 'Berries (strawberries, blueberries)',
      'ikona': '🍓',
      'w_lodowce': true,
      'miejsce': 'Półka lub szuflada (w płytkim pojemniku)',
      'miejsce_en': 'Shelf or drawer (in a shallow container)',
      'opis': 'Bardzo szybko pleśnieją w cieple. Myj je dopiero tuż przed zjedzeniem i usuń od razu nadpsute sztuki.',
      'opis_en': 'They mold quickly in warm air. Wash them only right before eating and remove spoiled pieces promptly.',
    },
    {
      'nazwa': 'Jabłka (na dłużej)',
      'nazwa_en': 'Apples (long-term)',
      'ikona': '🍎',
      'w_lodowce': true,
      'miejsce': 'Szuflada na owoce (osobno)',
      'miejsce_en': 'Fruit drawer (separately)',
      'opis': 'W lodówce zachowują chrupkość nawet kilka tygodni. Trzymaj je z dala od innych warzyw, bo wydzielają etylen przyspieszający psucie.',
      'opis_en': 'They can stay crisp for weeks in the fridge. Keep them apart from other veggies as they release ethylene gas.',
    },
    {
      'nazwa': 'Masło',
      'nazwa_en': 'Butter',
      'ikona': '🧈',
      'w_lodowce': true,
      'miejsce': 'Górna półka lub zamykana półka na drzwiach',
      'miejsce_en': 'Top shelf or covered door compartment',
      'opis': 'W zamkniętej maselniczce nie jełczeje i nie przechodzi zapachami innych potraw.',
      'opis_en': 'In a covered butter dish it stays fresh and avoids picking up odors from other foods.',
    },
    {
      'nazwa': 'Otwarte sosy i przetwory',
      'nazwa_en': 'Opened sauces & preserves',
      'ikona': '🫙',
      'w_lodowce': true,
      'miejsce': 'Drzwi lodówki',
      'miejsce_en': 'Fridge door',
      'opis': 'Ketchup, musztarda, majonez czy otwarte słoiki dobrze znoszą lekkie wahania temperatury na drzwiach.',
      'opis_en': 'Ketchup, mustard, mayo, and opened jars handle slight temperature shifts in the door well.',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppSettings.isDark;
    final Color bodyText =
        isDark ? const Color(0xFFD8C5CB) : const Color(0xFF5A4349);
    final Color ecoColor =
        isDark ? const Color(0xFFA5D6A7) : const Color(0xFF3E6B48);

    final user = FirebaseAuth.instance.currentUser;
    final initial = (user?.displayName?.isNotEmpty == true
            ? user!.displayName![0]
            : (user?.email?.isNotEmpty == true ? user!.email![0] : 'A'))
        .toUpperCase();

    final filteredTips = _tips.where((tip) {
      if (_selectedFilter == 'lodowka' && tip['w_lodowce'] != true) {
        return false;
      }
      if (_selectedFilter == 'poza' && tip['w_lodowce'] != false) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = AppSettings.t(
          tip['nazwa'] as String,
          tip['nazwa_en'] as String,
        ).toLowerCase();
        final desc = AppSettings.t(
          tip['opis'] as String,
          tip['opis_en'] as String,
        ).toLowerCase();
        return name.contains(q) || desc.contains(q);
      }
      return true;
    }).toList();

    final inFridgeCount = _tips.where((t) => t['w_lodowce'] == true).length;
    final outsideCount = _tips.where((t) => t['w_lodowce'] == false).length;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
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
                          builder: (context) => const ProfileScreen(),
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

              // --- TYTUŁ ---
              Text(
                AppSettings.t('Porady przechowywania', 'Storage tips'),
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppSettings.t(
                  'Co powinno trafić do lodówki, a co lepiej trzymać poza nią.',
                  'What belongs in the fridge, and what keeps better outside.',
                ),
                style: TextStyle(fontSize: 14, color: AppColors.subtext),
              ),
              const SizedBox(height: 16),

              // --- WYSZUKIWARKA ---
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                style: TextStyle(color: AppColors.text),
                decoration: InputDecoration(
                  hintText: AppSettings.t(
                    'Sprawdź produkt (np. pomidory, jajka)...',
                    'Search item (e.g. tomatoes, eggs)...',
                  ),
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: AppColors.subtext,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: AppColors.subtext,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.inputBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: AppColors.primary,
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
                      AppSettings.t(
                        'Wszystkie (${_tips.length})',
                        'All (${_tips.length})',
                      ),
                      'wszystkie',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildFilterChip(
                      AppSettings.t(
                        '❄️ Lodówka ($inFridgeCount)',
                        '❄️ Fridge ($inFridgeCount)',
                      ),
                      'lodowka',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildFilterChip(
                      AppSettings.t(
                        '🌤️ Poza ($outsideCount)',
                        '🌤️ Outside ($outsideCount)',
                      ),
                      'poza',
                    ),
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
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    AppSettings.t(
                      'Nie znaleziono produktu pasującego do wyszukiwania.',
                      'No items match your search.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.subtext),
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
                  color: AppColors.softCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          AppSettings.t(
                            '3 szybkie zasady lodówki',
                            '3 quick fridge rules',
                          ),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppSettings.t(
                        '• Nie wkładaj ciepłych potraw — podnoszą temperaturę w całej lodówce.',
                        '• Do not store warm dishes — they raise the temperature inside.',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: bodyText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppSettings.t(
                        '• Nie przepełniaj półek — zimne powietrze musi swobodnie krążyć.',
                        '• Do not overcrowd shelves — cold air needs room to circulate.',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: bodyText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppSettings.t(
                        '• Ustaw z przodu produkty z najkrótszą datą, żeby o nich nie zapomnieć.',
                        '• Place items expiring soonest in front so you do not forget them.',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: bodyText,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.eco_outlined,
                      size: 15,
                      color: ecoColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppSettings.t(
                        'Dobrze zjeść. Mniej zmarnować.',
                        'Eat well. Waste less.',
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

  Widget _buildFilterChip(String label, String value) {
    final bool selected = _selectedFilter == value;
    final Color bodyText = AppSettings.isDark
        ? const Color(0xFFD8C5CB)
        : const Color(0xFF5A4349);

    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.buttonBg : AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.buttonBg : AppColors.border,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : bodyText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTipCard(Map<String, dynamic> tip) {
    final bool isDark = AppSettings.isDark;
    final bool inFridge = tip['w_lodowce'] == true;
    final Color bodyText =
        isDark ? const Color(0xFFD8C5CB) : const Color(0xFF5A4349);

    final Color badgeBg = inFridge
        ? (isDark ? const Color(0xFF213325) : const Color(0xFFEBF5EE))
        : (isDark ? const Color(0xFF42301A) : const Color(0xFFFFF3E6));
    final Color badgeText = inFridge
        ? (isDark ? const Color(0xFFA5D6A7) : const Color(0xFF3E6B48))
        : (isDark ? const Color(0xFFFFCC80) : const Color(0xFFB85D3B));

    return Container(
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
                      AppSettings.t(
                        tip['nazwa'] as String,
                        tip['nazwa_en'] as String,
                      ),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppSettings.t(
                        tip['miejsce'] as String,
                        tip['miejsce_en'] as String,
                      ),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.subtext,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  inFridge
                      ? AppSettings.t('W lodówce', 'In fridge')
                      : AppSettings.t('Poza lodówką', 'Outside'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            AppSettings.t(
              tip['opis'] as String,
              tip['opis_en'] as String,
            ),
            style: TextStyle(
              fontSize: 13,
              color: bodyText,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}