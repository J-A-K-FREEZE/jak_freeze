import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/fridge_screen.dart';
import 'helpers/recipe_seed.dart';
import 'screens/quick_photo_upload_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await seedRecipesIfEmpty();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final recipeIdFromQr = Uri.base.queryParameters['przepis'];

    return MaterialApp(
      title: 'Moja Lodówka',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 119, 1, 103),
        ),
      ),
      home: (recipeIdFromQr != null && recipeIdFromQr.isNotEmpty)
          ? QuickPhotoUploadScreen(recipeId: recipeIdFromQr)
          : const FridgeScreen(),
    );
  }
}
