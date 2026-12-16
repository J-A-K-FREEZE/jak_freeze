import 'package:cloud_firestore/cloud_firestore.dart';

/// Wgrywa gotową bazę przepisów do kolekcji 'przepisy' w Firestore,
/// a jeśli przepisy już istnieją, uzupełnia w nich brakujące pole 'zdjecie_url'.
Future<void> seedRecipesIfEmpty() async {
  final collection = FirebaseFirestore.instance.collection('przepisy');
  final snap = await collection.get();

  if (snap.docs.isEmpty) {
    final batch = FirebaseFirestore.instance.batch();
    for (final recipe in defaultRecipes) {
      final docRef = collection.doc();
      batch.set(docRef, recipe);
    }
    await batch.commit();
    return;
  }

  // Jeśli baza już istnieje, dopisz brakujące linki do zdjęć po nazwie przepisu
  final imageByName = <String, String>{
    for (final r in defaultRecipes)
      r['nazwa'] as String: r['zdjecie_url'] as String,
  };

  final batch = FirebaseFirestore.instance.batch();
  bool hasUpdates = false;

  for (final doc in snap.docs) {
    final data = doc.data();
    final name = data['nazwa'] as String?;
    final currentImage = data['zdjecie_url'] as String?;

    if (name != null &&
        imageByName.containsKey(name) &&
        (currentImage == null || currentImage.isEmpty)) {
      batch.update(doc.reference, {'zdjecie_url': imageByName[name]});
      hasUpdates = true;
    }
  }

  if (hasUpdates) {
    await batch.commit();
  }
}

final defaultRecipes = [
  // --- 5 PRZEPISÓW Z WASZEJ MAKIETY ---
  {
    'nazwa': 'Sałatka brokułowa z jogurtem',
    'krotka_nazwa': 'Sałatka\nbrokułowa',
    'ikona': '🥦',
    'zdjecie_url': 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=600&q=80',
    'czas_min': 15,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': false,
    'alergeny': ['laktoza'],
    'skladniki': [
      {'nazwa': '1/2 brokułu', 'klucz': 'brokuł', 'ilosc': '1 szt.'},
      {'nazwa': '150 g jogurtu', 'klucz': 'jogurt', 'ilosc': '150 g'},
      {'nazwa': '1 pomidor', 'klucz': 'pomidor', 'ilosc': '1 szt.'},
    ],
    'kroki': [
      'Podziel brokuł na różyczki i ugotuj al dente w osolonej wodzie (ok. 5–6 min).',
      'Pokrój pomidora w kostkę.',
      'Wymieszaj przestudzony brokuł z pomidorem i polej jogurtem. Dopraw solą i pieprzem.',
    ],
  },
  {
    'nazwa': 'Frittata z brokułem i fetą',
    'krotka_nazwa': 'Frittata\nz brokułem',
    'ikona': '🍳',
    'zdjecie_url': 'https://images.unsplash.com/photo-1510693206972-df098062cb71?auto=format&fit=crop&w=600&q=80',
    'czas_min': 25,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': ['jajka', 'laktoza'],
    'skladniki': [
      {'nazwa': '2 jajka', 'klucz': 'jajk', 'ilosc': '2 szt.'},
      {'nazwa': '1/2 brokułu', 'klucz': 'brokuł', 'ilosc': '1 szt.'},
      {'nazwa': '50 g fety', 'klucz': 'fet', 'ilosc': '50 g'},
      {'nazwa': '50 ml mleka', 'klucz': 'mlek', 'ilosc': '50 ml'},
    ],
    'kroki': [
      'Podgotuj krótko różyczki brokułu (4 minuty).',
      'Roztrzep jajka z mlekiem, solą i pieprzem.',
      'Wrzuć brokuł na patelnię, zalej masą jajeczną, posyp pokruszoną fetą i smaż pod przykryciem ok. 10 min na małym ogniu.',
    ],
  },
  {
    'nazwa': 'Jajka w pomidorach z fetą',
    'krotka_nazwa': 'Jajka\nw pomidorach',
    'ikona': '🍅',
    'zdjecie_url': 'https://images.unsplash.com/photo-1590412200988-a436970781fa?auto=format&fit=crop&w=600&q=80',
    'czas_min': 20,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': ['jajka', 'laktoza'],
    'skladniki': [
      {'nazwa': '2 jajka', 'klucz': 'jajk', 'ilosc': '2 szt.'},
      {'nazwa': '2 pomidory', 'klucz': 'pomidor', 'ilosc': '2 szt.'},
      {'nazwa': '50 g fety', 'klucz': 'fet', 'ilosc': '50 g'},
    ],
    'kroki': [
      'Pokrój pomidory w kostkę i duś na patelni ok. 8 minut, aż puszczą sok.',
      'Zrób w sosie dwa wgłębienia i wbij do nich jajka.',
      'Posyp pokruszoną fetą i duś pod przykryciem, aż białka się zetną.',
    ],
  },
  {
    'nazwa': 'Makaron z brokułem i fetą',
    'krotka_nazwa': 'Makaron\nz brokułem',
    'ikona': '🍝',
    'zdjecie_url': 'https://images.unsplash.com/photo-1473093295043-cdd812d0e601?auto=format&fit=crop&w=600&q=80',
    'czas_min': 20,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': ['gluten', 'laktoza'],
    'skladniki': [
      {'nazwa': '100 g makaronu', 'klucz': 'makaron', 'ilosc': '100 g'},
      {'nazwa': '1/2 brokułu', 'klucz': 'brokuł', 'ilosc': '1 szt.'},
      {'nazwa': '50 g fety', 'klucz': 'fet', 'ilosc': '50 g'},
    ],
    'kroki': [
      'Ugotuj makaron według instrukcji na opakowaniu.',
      'Na ostatnie 4 minuty gotowania dorzuć do garnka różyczki brokułu.',
      'Odcedź, wymieszaj z pokruszoną fetą i odrobiną oliwy lub masła.',
    ],
  },
  {
    'nazwa': 'Jogurt z bananem',
    'krotka_nazwa': 'Jogurt\nz bananem',
    'ikona': '🍌',
    'zdjecie_url': 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=600&q=80',
    'czas_min': 5,
    'porcje': 1,
    'smak': 'słodkie',
    'na_cieplo': false,
    'alergeny': ['laktoza'],
    'skladniki': [
      {'nazwa': '150 g jogurtu', 'klucz': 'jogurt', 'ilosc': '150 g'},
      {'nazwa': '1 banan', 'klucz': 'banan', 'ilosc': '1 szt.'},
    ],
    'kroki': [
      'Przełóż jogurt do miseczki.',
      'Pokrój banana w plasterki i ułóż na wierzchu.',
    ],
  },

  // --- DODATKOWE PRZEPISY (RÓŻNE ALERGENY, SŁODKIE/SŁONE, CIEPŁO/ZIMNO) ---
  {
    'nazwa': 'Owsianka z bananem i orzechami',
    'krotka_nazwa': 'Owsianka\nz orzechami',
    'ikona': '🥣',
    'zdjecie_url': 'https://images.unsplash.com/photo-1517673132405-a56a62b18caf?auto=format&fit=crop&w=600&q=80',
    'czas_min': 10,
    'porcje': 1,
    'smak': 'słodkie',
    'na_cieplo': true,
    'alergeny': ['gluten', 'laktoza', 'orzechy'],
    'skladniki': [
      {'nazwa': '200 ml mleka', 'klucz': 'mlek', 'ilosc': '200 ml'},
      {'nazwa': '50 g płatków owsianych', 'klucz': 'owsian', 'ilosc': '50 g'},
      {'nazwa': '1 banan', 'klucz': 'banan', 'ilosc': '1 szt.'},
      {'nazwa': '20 g orzechów', 'klucz': 'orzech', 'ilosc': '20 g'},
    ],
    'kroki': [
      'Zagotuj mleko z płatkami owsianymi i gotuj 5 minut, mieszając.',
      'Przełóż do miski, dodaj pokrojonego banana i posiekane orzechy.',
    ],
  },
  {
    'nazwa': 'Jajecznica na maśle',
    'krotka_nazwa': 'Jajecznica\nna maśle',
    'ikona': '🥚',
    'zdjecie_url': 'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=600&q=80',
    'czas_min': 10,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': ['jajka', 'laktoza'],
    'skladniki': [
      {'nazwa': '3 jajka', 'klucz': 'jajk', 'ilosc': '3 szt.'},
      {'nazwa': '1 łyżeczka masła', 'klucz': 'masł', 'ilosc': '10 g'},
    ],
    'kroki': [
      'Rozpuść masło na patelni na małym ogniu.',
      'Wbij jajka, dopraw solą i mieszaj powoli do ulubionej konsystencji.',
    ],
  },
  {
    'nazwa': 'Tosty z serem i szynką',
    'krotka_nazwa': 'Tosty\nz serem',
    'ikona': '🥪',
    'zdjecie_url': 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?auto=format&fit=crop&w=600&q=80',
    'czas_min': 10,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': ['gluten', 'laktoza'],
    'skladniki': [
      {'nazwa': '2 kromki pieczywa', 'klucz': 'chleb', 'ilosc': '2 szt.'},
      {'nazwa': '2 plastry sera żółtego', 'klucz': 'ser', 'ilosc': '40 g'},
      {'nazwa': '2 plastry szynki', 'klucz': 'szynk', 'ilosc': '40 g'},
      {'nazwa': '1 łyżeczka masła', 'klucz': 'masł', 'ilosc': '10 g'},
    ],
    'kroki': [
      'Posmaruj pieczywo cienko masłem, włóż ser i szynkę do środka.',
      'Zapiekaj w opiekaczu lub na suchej patelni ok. 3–4 minuty z każdej strony.',
    ],
  },
  {
    'nazwa': 'Kanapki z twarogiem i pomidorem',
    'krotka_nazwa': 'Kanapki\nz twarogiem',
    'ikona': '🍞',
    'zdjecie_url': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=600&q=80',
    'czas_min': 5,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': false,
    'alergeny': ['gluten', 'laktoza'],
    'skladniki': [
      {'nazwa': '2 kromki pieczywa', 'klucz': 'chleb', 'ilosc': '2 szt.'},
      {'nazwa': '100 g twarogu', 'klucz': 'twaróg', 'ilosc': '100 g'},
      {'nazwa': '1 pomidor', 'klucz': 'pomidor', 'ilosc': '1 szt.'},
    ],
    'kroki': [
      'Rozgnieć twaróg widelcem ze szczyptą soli i pieprzu.',
      'Posmaruj pieczywo i ułóż na wierzchu plastry pomidora.',
    ],
  },
  {
    'nazwa': 'Kurczak z ryżem i brokułem',
    'krotka_nazwa': 'Kurczak\nz ryżem',
    'ikona': '🍗',
    'zdjecie_url': 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=600&q=80',
    'czas_min': 30,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': [],
    'skladniki': [
      {
        'nazwa': '150 g piersi z kurczaka',
        'klucz': 'kurczak',
        'ilosc': '150 g',
      },
      {'nazwa': '100 g ryżu', 'klucz': 'ryż', 'ilosc': '100 g'},
      {'nazwa': '1/2 brokułu', 'klucz': 'brokuł', 'ilosc': '1 szt.'},
    ],
    'kroki': [
      'Ugotuj ryż i osobno różyczki brokułu.',
      'Pokrój kurczaka w kostkę, dopraw ulubionymi przyprawami i usmaż na patelni (ok. 8–10 min).',
      'Połącz wszystko na talerzu.',
    ],
  },
  {
    'nazwa': 'Sałatka z kurczakiem i ogórkiem',
    'krotka_nazwa': 'Sałatka\nz kurczakiem',
    'ikona': '🥗',
    'zdjecie_url': 'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=600&q=80',
    'czas_min': 15,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': false,
    'alergeny': [],
    'skladniki': [
      {'nazwa': '120 g kurczaka', 'klucz': 'kurczak', 'ilosc': '120 g'},
      {'nazwa': '1 pomidor', 'klucz': 'pomidor', 'ilosc': '1 szt.'},
      {'nazwa': '1 ogórek', 'klucz': 'ogór', 'ilosc': '1 szt.'},
      {'nazwa': 'garść sałaty', 'klucz': 'sałat', 'ilosc': '50 g'},
    ],
    'kroki': [
      'Podsmaż pokrojonego kurczaka i odstaw na chwilę do przestudzenia.',
      'Porwij sałatę, pokrój pomidora i ogórka w kostkę.',
      'Wymieszaj warzywa z kurczakiem i skrop oliwą.',
    ],
  },
  {
    'nazwa': 'Makaron pomidorowy z serem',
    'krotka_nazwa': 'Makaron\npomidorowy',
    'ikona': '🍝',
    'zdjecie_url': 'https://images.unsplash.com/photo-1551183053-bf91a1d81141?auto=format&fit=crop&w=600&q=80',
    'czas_min': 20,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': ['gluten', 'laktoza'],
    'skladniki': [
      {'nazwa': '100 g makaronu', 'klucz': 'makaron', 'ilosc': '100 g'},
      {'nazwa': '2 pomidory', 'klucz': 'pomidor', 'ilosc': '2 szt.'},
      {'nazwa': '40 g sera żółtego', 'klucz': 'ser', 'ilosc': '40 g'},
    ],
    'kroki': [
      'Ugotuj makaron al dente.',
      'Pokrój pomidory i podsmażaj na patelni ok. 8 minut z przyprawami, aż powstanie sos.',
      'Wrzuć makaron do sosu i posyp startym serem.',
    ],
  },
  {
    'nazwa': 'Koktajl bananowo-truskawkowy',
    'krotka_nazwa': 'Koktajl\nowocowy',
    'ikona': '🍓',
    'zdjecie_url': 'https://images.unsplash.com/photo-1553530666-ba11a7da3888?auto=format&fit=crop&w=600&q=80',
    'czas_min': 5,
    'porcje': 1,
    'smak': 'słodkie',
    'na_cieplo': false,
    'alergeny': ['laktoza'],
    'skladniki': [
      {'nazwa': '1 banan', 'klucz': 'banan', 'ilosc': '1 szt.'},
      {'nazwa': '100 g truskawek', 'klucz': 'truskawk', 'ilosc': '100 g'},
      {'nazwa': '200 ml mleka lub kefiru', 'klucz': 'mlek', 'ilosc': '200 ml'},
    ],
    'kroki': [
      'Wrzuć owoce do blendera i zalej mlekiem.',
      'Zblenduj na gładko i przelej do szklanki.',
    ],
  },
  {
    'nazwa': 'Łosoś pieczony z ziemniakami',
    'krotka_nazwa': 'Łosoś\nz ziemniakami',
    'ikona': '🐟',
    'zdjecie_url': 'https://images.unsplash.com/photo-1467003909585-2f8a72700288?auto=format&fit=crop&w=600&q=80',
    'czas_min': 30,
    'porcje': 1,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': ['ryby'],
    'skladniki': [
      {'nazwa': '150 g łososia', 'klucz': 'łosoś', 'ilosc': '150 g'},
      {'nazwa': '200 g ziemniaków', 'klucz': 'ziemniak', 'ilosc': '200 g'},
      {'nazwa': '1 marchewka', 'klucz': 'marchew', 'ilosc': '1 szt.'},
    ],
    'kroki': [
      'Pokrój ziemniaki i marchewkę w cienkie plastry i piecz 15 minut w 200°C.',
      'Dołóż doprawionego łososia i piecz kolejne 12–15 minut.',
    ],
  },
  {
    'nazwa': 'Sałatka owocowa z orzechami',
    'krotka_nazwa': 'Sałatka\nowocowa',
    'ikona': '🍎',
    'zdjecie_url': 'https://images.unsplash.com/photo-1519996529931-28324d5a630e?auto=format&fit=crop&w=600&q=80',
    'czas_min': 10,
    'porcje': 1,
    'smak': 'słodkie',
    'na_cieplo': false,
    'alergeny': ['orzechy'],
    'skladniki': [
      {'nazwa': '1 jabłko', 'klucz': 'jabłk', 'ilosc': '1 szt.'},
      {'nazwa': '1 banan', 'klucz': 'banan', 'ilosc': '1 szt.'},
      {'nazwa': '20 g orzechów', 'klucz': 'orzech', 'ilosc': '20 g'},
    ],
    'kroki': [
      'Pokrój jabłko i banana w kostkę.',
      'Posyp posiekanymi orzechami i delikatnie wymieszaj.',
    ],
  },
  {
    'nazwa': 'Omlet na słodko z bananem',
    'krotka_nazwa': 'Omlet\nz bananem',
    'ikona': '🥞',
    'zdjecie_url': 'https://images.unsplash.com/photo-1567620905732-2d1ec7ab7445?auto=format&fit=crop&w=600&q=80',
    'czas_min': 15,
    'porcje': 1,
    'smak': 'słodkie',
    'na_cieplo': true,
    'alergeny': ['jajka', 'laktoza'],
    'skladniki': [
      {'nazwa': '2 jajka', 'klucz': 'jajk', 'ilosc': '2 szt.'},
      {'nazwa': '1 banan', 'klucz': 'banan', 'ilosc': '1 szt.'},
      {'nazwa': '2 łyżki mleka', 'klucz': 'mlek', 'ilosc': '30 ml'},
      {'nazwa': '1 łyżeczka masła', 'klucz': 'masł', 'ilosc': '10 g'},
    ],
    'kroki': [
      'Rozgnieć połowę banana widelcem i wymieszaj dokładnie z jajkami oraz mlekiem.',
      'Smaż na maśle pod przykryciem po 3 minuty z każdej strony.',
      'Podawaj z resztą pokrojonego banana na wierzchu.',
    ],
  },
  {
    'nazwa': 'Naleśniki z jabłkiem',
    'krotka_nazwa': 'Naleśniki\nz jabłkiem',
    'ikona': '🍏',
    'zdjecie_url': 'https://images.unsplash.com/photo-1519676867240-f03562e64548?auto=format&fit=crop&w=600&q=80',
    'czas_min': 25,
    'porcje': 2,
    'smak': 'słodkie',
    'na_cieplo': true,
    'alergeny': ['gluten', 'jajka', 'laktoza'],
    'skladniki': [
      {'nazwa': '1 jajko', 'klucz': 'jajk', 'ilosc': '1 szt.'},
      {'nazwa': '150 ml mleka', 'klucz': 'mlek', 'ilosc': '150 ml'},
      {'nazwa': '100 g mąki', 'klucz': 'mąk', 'ilosc': '100 g'},
      {'nazwa': '1 jabłko', 'klucz': 'jabłk', 'ilosc': '1 szt.'},
    ],
    'kroki': [
      'Zmiksuj jajko, mleko i mąkę na gładkie ciasto i usmaż cienkie naleśniki.',
      'Zetrzyj jabłko na tarce i podsmaż 3 minuty na patelni (możesz dodać cynamon).',
      'Zawiń jabłka w naleśniki.',
    ],
  },
  {
    'nazwa': 'Zupa krem z pomidorów',
    'krotka_nazwa': 'Zupa\npomidorowa',
    'ikona': '🥣',
    'zdjecie_url': 'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=600&q=80',
    'czas_min': 25,
    'porcje': 2,
    'smak': 'słone',
    'na_cieplo': true,
    'alergeny': ['laktoza'],
    'skladniki': [
      {'nazwa': '4 pomidory', 'klucz': 'pomidor', 'ilosc': '4 szt.'},
      {'nazwa': '1 cebula', 'klucz': 'cebul', 'ilosc': '1 szt.'},
      {
        'nazwa': '2 łyżki śmietany lub jogurtu',
        'klucz': 'śmietan',
        'ilosc': '50 g',
      },
    ],
    'kroki': [
      'Posiekaj cebulę i zeszklij w garnku, dodaj pokrojone pomidory i pół szklanki wody.',
      'Gotuj 15 minut, dopraw solą i zblenduj na gładki krem.',
      'Podaj z kleksem śmietany lub jogurtu.',
    ],
  },
];
