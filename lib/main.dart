import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'screens/fridge_screen.dart';
import 'screens/login_screen.dart';
import 'helpers/recipe_seed.dart';
import 'helpers/app_settings.dart';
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

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeMode,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<String>(
          valueListenable: AppSettings.language,
          builder: (context, _, __) {
            return MaterialApp(
              title: 'Moja Lodówka',
              debugShowCheckedModeBanner: false,
              themeMode: themeMode,
              theme: ThemeData(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color.fromARGB(255, 119, 1, 103),
                  brightness: Brightness.light,
                ),
              ),
              darkTheme: ThemeData(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color.fromARGB(255, 119, 1, 103),
                  brightness: Brightness.dark,
                ),
              ),
              home: (recipeIdFromQr != null && recipeIdFromQr.isNotEmpty)
                  ? QuickPhotoUploadScreen(recipeId: recipeIdFromQr)
                  : StreamBuilder<User?>(
                      stream: FirebaseAuth.instance.authStateChanges(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Scaffold(
                            body: Center(child: CircularProgressIndicator()),
                          );
                        }
                        if (snapshot.hasData) {
                          return const FridgeScreen();
                        }
                        return const LoginScreen();
                      },
                    ),
            );
          },
        );
      },
    );
  }
}