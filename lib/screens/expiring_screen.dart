import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../helpers/app_settings.dart';
import '../helpers/product_helpers.dart';

class ExpiringScreen extends StatelessWidget {
  const ExpiringScreen({super.key});

  String _translateUnit(String unit) {
    if (unit == 'szt.') return AppSettings.t('szt.', 'pcs');
    return unit;
  }

  // Formatowanie terminu dokładnie pod makietę z Figmy (+ tryb ciemny i PL/EN)
  Map<String, dynamic> _getFigmaExpirationStyle(Timestamp? timestamp) {
    final bool isDark = AppSettings.isDark;

    if (timestamp == null) {
      return {
        'label': AppSettings.t('Brak daty', 'No date'),
        'sublabel': null,
        'bgColor': isDark ? const Color(0xFF33282C) : const Color(0xFFF3ECEF),
        'textColor': AppColors.subtext,
      };
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expDate = timestamp.toDate();
    final expDay = DateTime(expDate.year, expDate.month, expDate.day);
    final diff = expDay.difference(today).inDays;

    if (diff < -1) {
      return {
        'label': AppSettings.t('Po terminie', 'Expired'),
        'sublabel': AppSettings.t('${-diff} dni temu', '${-diff} days ago'),
        'bgColor': isDark ? const Color(0xFF421F26) : const Color(0xFFFDE8EC),
        'textColor': isDark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      };
    } else if (diff == -1) {
      return {
        'label': AppSettings.t('Po terminie', 'Expired'),
        'sublabel': AppSettings.t('Wczoraj', 'Yesterday'),
        'bgColor': isDark ? const Color(0xFF421F26) : const Color(0xFFFDE8EC),
        'textColor': isDark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      };
    } else if (diff == 0) {
      return {
        'label': AppSettings.t('Dzisiaj', 'Today'),
        'sublabel': null,
        'bgColor': isDark ? const Color(0xFF42291A) : const Color(0xFFFFEFE0),
        'textColor': isDark ? const Color(0xFFFFAB91) : const Color(0xFFD84315),
      };
    } else if (diff == 1) {
      return {
        'label': AppSettings.t('Jutro', 'Tomorrow'),
        'sublabel': null,
        'bgColor': isDark ? const Color(0xFF42301A) : const Color(0xFFFFF4E5),
        'textColor': isDark ? const Color(0xFFFFCC80) : const Color(0xFFE65100),
      };
    } else if (diff <= 7) {
      return {
        'label': AppSettings.t('Za $diff dni', 'In $diff days'),
        'sublabel': null,
        'bgColor': isDark ? const Color(0xFF3E351A) : const Color(0xFFFFF8E1),
        'textColor': isDark ? const Color(0xFFFFE082) : const Color(0xFF9E6B00),
      };
    } else {
      final day = expDate.day.toString().padLeft(2, '0');
      final month = expDate.month.toString().padLeft(2, '0');
      return {
        'label': AppSettings.t('Za $diff dni', 'In $diff days'),
        'sublabel': '$day.$month.${expDate.year}',
        'bgColor': isDark ? const Color(0xFF213325) : const Color(0xFFF3F6F1),
        'textColor': isDark ? const Color(0xFFA5D6A7) : const Color(0xFF4A6B4E),
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: AppColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppSettings.t('Moja lodówka', 'My fridge'),
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        titleSpacing: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nagłówek ekranu
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppSettings.t('Kończy się ważność', 'Expiring soon'),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppSettings.t(
                    'Wszystkie terminy w jednym miejscu.',
                    'All expiration dates in one place.',
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.subtext,
                  ),
                ),
              ],
            ),
          ),

          // Nagłówki tabeli: PRODUKT | TERMIN WAŻNOŚCI
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppSettings.t('PRODUKT', 'PRODUCT'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.subtext,
                  ),
                ),
                Text(
                  AppSettings.t('TERMIN WAŻNOŚCI', 'EXPIRATION DATE'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.subtext,
                  ),
                ),
              ],
            ),
          ),

          // Lista produktów z Firebase
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('lodowka').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      AppSettings.t('Błąd pobierania danych.', 'Error loading data.'),
                      style: TextStyle(color: AppColors.text),
                    ),
                  );
                }

                final docs = List<QueryDocumentSnapshot>.from(snapshot.data?.docs ?? []);

                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      AppSettings.t('Brak produktów w lodówce.', 'No items in your fridge.'),
                      style: TextStyle(color: AppColors.subtext, fontSize: 16),
                    ),
                  );
                }

                // Sortowanie od najkrótszej daty ważności (brak daty na sam koniec)
                docs.sort((a, b) {
                  final dataA = a.data() as Map<String, dynamic>;
                  final dataB = b.data() as Map<String, dynamic>;
                  final tsA = dataA['data_waznosci'] as Timestamp?;
                  final tsB = dataB['data_waznosci'] as Timestamp?;

                  if (tsA == null && tsB == null) return 0;
                  if (tsA == null) return 1;
                  if (tsB == null) return -1;
                  return tsA.compareTo(tsB);
                });

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final String nazwa = data['nazwa'] ?? AppSettings.t('Bez nazwy', 'Unnamed');
                    final String ikona = data['ikona'] ?? getEmojiForProduct(null, nazwa);
                    final int gramy = data['ilosc_gram'] ?? 0;
                    final String jednostka = data['jednostka'] ?? 'g';
                    final Timestamp? dataWaznosci = data['data_waznosci'] as Timestamp?;
                    final expStyle = _getFigmaExpirationStyle(dataWaznosci);

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: Row(
                        children: [
                          Text(ikona, style: const TextStyle(fontSize: 28)),
                          const SizedBox(width: 14),
                          // Nazwa i ilość
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nazwa,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                                ),
                                if (gramy > 0) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '$gramy ${_translateUnit(jednostka)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.subtext,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          // Pigułka z terminem ważności
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: expStyle['bgColor'],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  expStyle['label'],
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: expStyle['textColor'],
                                  ),
                                ),
                                if (expStyle['sublabel'] != null)
                                  Text(
                                    expStyle['sublabel'],
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: expStyle['textColor'],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}