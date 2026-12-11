import 'package:flutter/material.dart';

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F6),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- GÓRNY PASEK (J.A.K. Freeze + Avatar) ---
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.eco_outlined, color: Color(0xFF9E4263), size: 20),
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

              // --- POWRÓT: < Moja lodówka ---
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_left, color: Color(0xFF9E4263), size: 20),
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

              // --- TYTUŁ I PODTYTUŁ Z MAKIETY ---
              const Text(
                'Przepisy',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3A262B),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Coś pysznego z tego, co już masz.',
                style: TextStyle(fontSize: 14, color: Color(0xFF8A7278)),
              ),
              const SizedBox(height: 24),

              // --- MIEJSCE NA KOLEJNE SEKCJE (ALERGIE, PRZEPISY, KOŁO FORTUNY) ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF2DCE2)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.restaurant_menu, size: 40, color: Color(0xFF9E4263)),
                    SizedBox(height: 12),
                    Text(
                      'Tu zaraz pojawią się przepisy',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3A262B),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Dopasowane do Twojej lodówki i wybranych alergii.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Color(0xFF8A7278)),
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
}