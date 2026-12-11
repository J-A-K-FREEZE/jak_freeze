import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

// --- 1. FUNKCJA DO POBIERANIA DANYCH Z OPEN FOOD FACTS ---
Future fetchProductFromApi(String barcode) async {
  final url = Uri.parse('https://world.openfoodfacts.org/api/v0/product/$barcode.json');
  try {
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['status'] == 1) {
        final product = data['product'];
        final String name = product['product_name'] ?? 'Brak nazwy';
        final List<dynamic>? categories = product['categories_tags'];

        return {
          'name': name,
          'brand': product['brands'] ?? '',
          'image': product['image_front_url'] ?? '',
          'emoji': getEmojiForProduct(categories, name),
        };
      }
    }
  } catch (e) {
    debugPrint('Błąd połączenia: $e');
  }
  return null;
}

// --- 2. MAPOWANIE PRODUKTU NA EMOJI ---
String getEmojiForProduct(List<dynamic>? categoriesTags, String? productName) {
  final name = (productName ?? '').toLowerCase();
  final tags = (categoriesTags ?? []).join(' ').toLowerCase();

  // 1. Najpierw szukamy po samej nazwie produktu (najdokładniejsze)
  final fromName = _matchEmoji(name);
  if (fromName != null) return fromName;

  // 2. Jeśli nazwa nic nie podpowiedziała, sprawdzamy tagi z Open Food Facts
  final fromTags = _matchEmoji(tags);
  if (fromTags != null) return fromTags;

  return '🛒';
}

String? _matchEmoji(String text) {
  if (text.isEmpty) return null;

  // Pomocnicza funkcja dla krótkich słów (żeby "ser" nie łapało "deser" ani "desserts")
  bool hasWordStart(String prefix) {
    return RegExp('(^|[^a-ząćęłńóśźż])$prefix').hasMatch(text);
  }

  // NABIAŁ I JAJKA (mleko/jogurt przed serem, a "ser" bezpiecznie od początku słowa)
  if (text.contains('butter') || text.contains('masł') || text.contains('margaryn')) return '🧈';
  if (text.contains('egg') || text.contains('jaj')) return '🥚';
  if (text.contains('yogurt') || text.contains('jogur') || text.contains('serek') || text.contains('skyr')) return '🥣';
  if (text.contains('kefir') || text.contains('maślank') || text.contains('śmietan') || text.contains('milk') || text.contains('mlek')) return '🥛';
  if (text.contains('cheese') || text.contains('mozzarella') || text.contains('twaróg') || text.contains('twarog') || text.contains('feta') || text.contains('gouda') || text.contains('cheddar') || text.contains('parmezan') || hasWordStart('ser')) return '🧀';

  // MIĘSO I RYBY
  if (text.contains('chicken') || text.contains('poultry') || text.contains('kurczak') || text.contains('indyk') || text.contains('drób')) return '🍗';
  if (text.contains('fish') || text.contains('salmon') || text.contains('tuna') || text.contains('ryb') || text.contains('łosoś') || text.contains('tuńczyk') || text.contains('śledź')) return '🐟';
  if (text.contains('bacon') || text.contains('boczek')) return '🥓';
  if (text.contains('meat') || text.contains('ham') || text.contains('sausage') || text.contains('mięs') || text.contains('szynk') || text.contains('kiełbas') || text.contains('parówk') || text.contains('wołowin') || text.contains('wieprzowin')) return '🥩';

  // WARZYWA
  if (text.contains('tomato') || text.contains('pomidor')) return '🍅';
  if (text.contains('cucumber') || text.contains('ogór')) return '🥒';
  if (text.contains('pepper') || text.contains('papryk')) return '🫑';
  if (text.contains('carrot') || text.contains('marchew')) return '🥕';
  if (text.contains('potato') || text.contains('ziemniak')) return '🥔';
  if (text.contains('onion') || text.contains('cebul')) return '🧅';
  if (text.contains('garlic') || text.contains('czosn')) return '🧄';
  if (text.contains('corn') || text.contains('kukurydz')) return '🌽';
  if (text.contains('mushroom') || text.contains('pieczark') || text.contains('grzyb')) return '🍄';
  if (text.contains('avocado') || text.contains('awokado')) return '🥑';
  if (text.contains('lettuce') || text.contains('salad') || text.contains('sałat') || text.contains('szpinak') || text.contains('rukol')) return '🥬';
  if (text.contains('broccoli') || text.contains('brokuł') || text.contains('vegetable') || text.contains('warzyw')) return '🥦';

  // OWOCE
  if (text.contains('apple') || text.contains('jabłk')) return '🍎';
  if (text.contains('banana') || text.contains('banan')) return '🍌';
  if (text.contains('strawberry') || text.contains('truskawk')) return '🍓';
  if (text.contains('orange') || text.contains('pomarańcz') || text.contains('mandarynk')) return '🍊';
  if (text.contains('lemon') || text.contains('cytryn')) return '🍋';
  if (text.contains('grape') || text.contains('winogron')) return '🍇';
  if (text.contains('pear') || text.contains('gruszk')) return '🍐';
  if (text.contains('peach') || text.contains('brzoskwini')) return '🍑';
  if (text.contains('blueberry') || text.contains('borówk') || text.contains('jagod')) return '🫐';
  if (text.contains('fruit') || text.contains('owoc')) return '🍓';

  // PIECZYWO I SYPKIE
  if (text.contains('croissant') || text.contains('rogalik')) return '🥐';
  if (text.contains('bread') || text.contains('bakery') || text.contains('chleb') || text.contains('bułk') || text.contains('pieczyw') || text.contains('bagietk')) return '🍞';
  if (text.contains('pasta') || text.contains('makaron') || text.contains('spaghetti')) return '🍝';
  if (text.contains('rice') || text.contains('ryż')) return '🍚';
  if (text.contains('oat') || text.contains('owsian') || text.contains('płatk') || text.contains('mąk') || text.contains('flour')) return '🌾';
  if (text.contains('nut') || text.contains('orzech') || text.contains('migdał')) return '🥜';

  // NAPOJE
  if (text.contains('coffee') || text.contains('kaw')) return '☕';
  if (text.contains('tea') || text.contains('herbat')) return '🍵';
  if (text.contains('water') || text.contains('wod')) return '💧';
  if (text.contains('juice') || text.contains('sok')) return '🧃';
  if (text.contains('beverage') || text.contains('soda') || text.contains('napój') || text.contains('cola')) return '🥤';

  // SŁODYCZE I DODATKI
  if (text.contains('honey') || text.contains('miód') || text.contains('miod')) return '🍯';
  if (text.contains('chocolate') || text.contains('czekolad')) return '🍫';
  if (text.contains('ice cream') || text.contains('lody')) return '🍨';
  if (text.contains('cookie') || text.contains('ciastk') || text.contains('herbatnik')) return '🍪';
  if (text.contains('sweet') || text.contains('candy') || text.contains('słodycz') || text.contains('deser')) return '🍬';

  return null;
}

// --- 3. FORMATOWANIE DATY WAŻNOŚCI ---
Map<String, dynamic> formatExpirationDate(Timestamp? timestamp) {
  if (timestamp == null) {
    return {'text': 'Brak daty', 'color': Colors.grey};
  }

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final expDate = timestamp.toDate();
  final expDay = DateTime(expDate.year, expDate.month, expDate.day);

  final diff = expDay.difference(today).inDays;

  if (diff < 0) {
    return {'text': 'Przeterminowane!', 'color': Colors.red};
  } else if (diff == 0) {
    return {'text': 'Mija dzisiaj!', 'color': Colors.red};
  } else if (diff == 1) {
    return {'text': 'Za 1 dzień', 'color': Colors.deepOrange};
  } else if (diff >= 2 && diff <= 6) {
    return {'text': 'Za $diff dni', 'color': Colors.orange[800]};
  } else if (diff >= 7 && diff <= 13) {
    return {'text': 'Za tydzień', 'color': Colors.green[700]};
  } else {
    final day = expDate.day.toString().padLeft(2, '0');
    final month = expDate.month.toString().padLeft(2, '0');
    final year = expDate.year;
    return {'text': '$day.$month.$year', 'color': Colors.grey[700]};
  }
}

// --- 4. WYSZUKIWANIE PRODUKTÓW PO NAZWIE (OPEN FOOD FACTS PL) ---
Future searchProductsByName(String query) async {
  if (query.trim().length < 2) return [];

  final encoded = Uri.encodeQueryComponent(query.trim());
  final url = Uri.parse(
    'https://pl.openfoodfacts.org/cgi/search.pl?search_terms=$encoded&search_simple=1&action=process&json=1&page_size=6',
  );

  try {
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List products = data['products'] ?? [];

      return products
          .where((p) => (p['product_name'] ?? '').toString().trim().isNotEmpty)
          .map((p) {
        final String name = (p['product_name'] ?? '').toString().trim();
        final String brand = (p['brands'] ?? '').toString().trim();
        final List<dynamic>? categories = p['categories_tags'];
        final nutriments = p['nutriments'] as Map<String, dynamic>?;
        final dynamic kcalRaw = nutriments?['energy-kcal_100g'];
        final int? kcal = kcalRaw is num ? kcalRaw.round() : int.tryParse(kcalRaw?.toString() ?? '');

        return {
          'name': name,
          'brand': brand,
          'kcal': kcal,
          'image': p['image_front_url'] ?? '',
          'emoji': getEmojiForProduct(categories, name),
        };
      }).toList();
    }
  } catch (e) {
    debugPrint('Błąd wyszukiwania: $e');
  }
  return [];
}