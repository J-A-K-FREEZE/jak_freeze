import 'package:cloud_firestore/cloud_firestore.dart';

/// Lista alergenów dopasowana 1:1 do tagów w przepisach
final availableAllergens = [
  {'id': 'orzechy', 'nazwa': 'Orzechy', 'ikona': '🥜'},
  {'id': 'laktoza', 'nazwa': 'Laktoza', 'ikona': '🥛'},
  {'id': 'gluten', 'nazwa': 'Gluten', 'ikona': '🌾'},
  {'id': 'jajka', 'nazwa': 'Jajka', 'ikona': '🥚'},
  {'id': 'ryby', 'nazwa': 'Ryby', 'ikona': '🐟'},
];

/// Dokument w Firebase, w którym zapisujemy alergie użytkownika
DocumentReference get _userSettingsDoc =>
    FirebaseFirestore.instance.collection('ustawienia').doc('uzytkownik');

/// Strumień na żywo z wybranymi alergiami użytkownika
Stream<List<String>> userAllergensStream() {
  return _userSettingsDoc.snapshots().map((doc) {
    if (!doc.exists) return <String>[];
    final data = doc.data() as Map<String, dynamic>?;
    final list = data?['alergeny'] as List<dynamic>? ?? [];
    return list.map((e) => e.toString()).toList();
  });
}

/// Zapisuje listę alergii w Firebase (tworzy kolekcję 'ustawienia' automatycznie)
Future<void> saveUserAllergens(List<String> allergens) async {
  await _userSettingsDoc.set(
    {'alergeny': allergens},
    SetOptions(merge: true),
  );
}

/// Dodaje lub usuwa pojedynczy alergen po kliknięciu kafelka
Future<void> toggleUserAllergen(String allergenId, List<String> current) async {
  final updated = List<String>.from(current);
  if (updated.contains(allergenId)) {
    updated.remove(allergenId);
  } else {
    updated.add(allergenId);
  }
  await saveUserAllergens(updated);
}

/// Sprawdza, czy przepis zawiera którykolwiek z alergenów użytkownika
bool hasForbiddenAllergen(
  List<dynamic>? recipeAllergens,
  List<String> userAllergens,
) {
  if (recipeAllergens == null || userAllergens.isEmpty) return false;
  for (final item in recipeAllergens) {
    if (userAllergens.contains(item.toString())) {
      return true;
    }
  }
  return false;
}