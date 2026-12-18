import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../helpers/app_settings.dart';
import '../helpers/product_helpers.dart';
import 'profile_screen.dart';

class FridgeInteriorScreen extends StatefulWidget {
  const FridgeInteriorScreen({super.key});

  @override
  State<FridgeInteriorScreen> createState() => _FridgeInteriorScreenState();
}

class _FridgeInteriorScreenState extends State<FridgeInteriorScreen> {
  String _translateCategory(String cat) {
    switch (cat) {
      case 'Nabiał':
        return AppSettings.t('Nabiał', 'Dairy');
      case 'Warzywa':
        return AppSettings.t('Warzywa', 'Vegetables');
      case 'Owoce':
        return AppSettings.t('Owoce', 'Fruits');
      case 'Mięso i ryby':
        return AppSettings.t('Mięso i ryby', 'Meat & fish');
      case 'Pieczywo':
        return AppSettings.t('Pieczywo', 'Bakery');
      case 'Napoje':
        return AppSettings.t('Napoje', 'Drinks');
      default:
        return AppSettings.t('Inne', 'Other');
    }
  }

  String _translateUnit(String unit) {
    if (unit == 'szt.') return AppSettings.t('szt.', 'pcs');
    return unit;
  }

  Map<String, dynamic> _getExpirationBadge(Timestamp? timestamp) {
    final bool isDark = AppSettings.isDark;

    if (timestamp == null) {
      return {
        'hasDate': false,
        'text': AppSettings.t('Nie podano daty', 'No date provided'),
      };
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expDate = timestamp.toDate();
    final expDay = DateTime(expDate.year, expDate.month, expDate.day);
    final diff = expDay.difference(today).inDays;

    if (diff < 0) {
      return {
        'hasDate': true,
        'text': AppSettings.t('• Po terminie', '• Expired'),
        'bgColor': isDark ? const Color(0xFF421F26) : const Color(0xFFFDE8EC),
        'textColor': isDark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      };
    } else if (diff == 0) {
      return {
        'hasDate': true,
        'text': AppSettings.t('• Termin: dzisiaj', '• Expires: today'),
        'bgColor': isDark ? const Color(0xFF42291A) : const Color(0xFFFFEFE0),
        'textColor': isDark ? const Color(0xFFFFAB91) : const Color(0xFFD84315),
      };
    } else if (diff == 1) {
      return {
        'hasDate': true,
        'text': AppSettings.t('• Termin: jutro', '• Expires: tomorrow'),
        'bgColor': isDark ? const Color(0xFF42301A) : const Color(0xFFFFF1E6),
        'textColor': isDark ? const Color(0xFFFFCC80) : const Color(0xFFB85D3B),
      };
    } else if (diff <= 6) {
      return {
        'hasDate': true,
        'text': AppSettings.t('• Termin: za $diff dni', '• Expires: in $diff days'),
        'bgColor': isDark ? const Color(0xFF42301A) : const Color(0xFFFFF1E6),
        'textColor': isDark ? const Color(0xFFFFCC80) : const Color(0xFFB85D3B),
      };
    } else {
      final day = expDate.day.toString().padLeft(2, '0');
      final month = expDate.month.toString().padLeft(2, '0');
      return {
        'hasDate': true,
        'text': '• $day.$month.${expDate.year}',
        'bgColor': isDark ? const Color(0xFF213325) : const Color(0xFFF3F6F1),
        'textColor': isDark ? const Color(0xFFA5D6A7) : const Color(0xFF4A6B4E),
      };
    }
  }

  void _showProductDetails(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final String nazwa = data['nazwa'] ?? AppSettings.t('Bez nazwy', 'Unnamed');
    final String marka = data['marka'] ?? AppSettings.t('Brak', 'None');
    final String typ = data['typ'] ?? 'Inne';
    final int gramy = data['ilosc_gram'] ?? 0;
    final String jednostka = data['jednostka'] ?? 'g';
    final String ikona = data['ikona'] ?? getEmojiForProduct(null, nazwa);
    final Timestamp? dataWaznosci = data['data_waznosci'] as Timestamp?;
    final expInfo = formatExpirationDate(dataWaznosci);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ikona, style: const TextStyle(fontSize: 52)),
              const SizedBox(height: 8),
              Text(
                nazwa,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${_translateCategory(typ)} • ${AppSettings.t('Marka', 'Brand')}: $marka${gramy > 0 ? ' • $gramy ${_translateUnit(jednostka)}' : ''}',
                style: TextStyle(fontSize: 14, color: AppColors.subtext),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                '${AppSettings.t('Termin ważności', 'Expiration date')}: ${expInfo['text']}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: expInfo['color'],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFDE8EC),
                    foregroundColor: const Color(0xFFB3261E),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(
                    AppSettings.t('Usuń z lodówki', 'Remove from fridge'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('lodowka')
                        .doc(doc.id)
                        .delete();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${AppSettings.t('Usunięto', 'Removed')}: $nazwa'),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppSettings.isDark;
    final Color fridgeInteriorBg =
        isDark ? const Color(0xFF22191C) : const Color(0xFFFDF3F5);
    final Color fridgeFrameBorder =
        isDark ? const Color(0xFF5A3744) : const Color(0xFFEDAAC0);
    final Color ecoBoxBg =
        isDark ? const Color(0xFF2F2327) : const Color(0xFFF5E6E4);

    final user = FirebaseAuth.instance.currentUser;
    final initial = (user?.displayName?.isNotEmpty == true
            ? user!.displayName![0]
            : (user?.email?.isNotEmpty == true ? user!.email![0] : 'A'))
        .toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('lodowka').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  AppSettings.t('Błąd pobierania danych z bazy.', 'Error loading data.'),
                  style: TextStyle(color: AppColors.text),
                ),
              );
            }

            final allDocs = List<QueryDocumentSnapshot>.from(snapshot.data?.docs ?? []);

            final categories = [
              'Nabiał',
              'Warzywa',
              'Owoce',
              'Mięso i ryby',
              'Pieczywo',
              'Napoje',
              'Inne',
            ];

            List<QueryDocumentSnapshot> docsForCategory(String cat) {
              return allDocs.where((d) {
                final typ = ((d.data() as Map<String, dynamic>)['typ'] ?? '')
                    .toString()
                    .toLowerCase();
                if (cat == 'Inne') {
                  final known = categories
                      .where((c) => c != 'Inne')
                      .map((c) => c.toLowerCase());
                  return !known.contains(typ);
                }
                return typ == cat.toLowerCase();
              }).toList();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- GÓRNY NAGŁÓWEK ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.eco_outlined, color: AppColors.primary, size: 20),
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
                                MaterialPageRoute(builder: (context) => const ProfileScreen()),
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
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.chevron_left, color: AppColors.primary, size: 20),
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppSettings.t('Wnętrze lodówki', 'Fridge interior'),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppSettings.t(
                                  'Wszystko, co masz. Teraz z bliska.',
                                  'Everything you have. Up close.',
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.subtext,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            AppSettings.t(
                              '${allDocs.length} produktów',
                              '${allDocs.length} items',
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.subtext,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // --- PEŁNOEKRANOWA RAMKA LODÓWKI (SCROLLOWANA W ŚRODKU) ---
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: fridgeInteriorBg,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: fridgeFrameBorder,
                          width: 7,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Pasek temperatury na górze lodówki
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppSettings.t('Świeżo i na miejscu', 'Fresh & in place'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.thermostat, size: 14, color: Color(0xFF3E6B48)),
                                    SizedBox(width: 2),
                                    Text(
                                      '4°C',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF3E6B48),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Scrollowane półki wewnątrz ramki
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ...categories.map(
                                    (cat) => _buildShelf(
                                      context,
                                      _translateCategory(cat).toUpperCase(),
                                      docsForCategory(cat),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: ecoBoxBg,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(Icons.eco_outlined, size: 16, color: Color(0xFF3E6B48)),
                                            const SizedBox(width: 6),
                                            Text(
                                              AppSettings.t('Mniej marnowania', 'Less waste'),
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.text,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          AppSettings.t(
                                            'Najpierw sięgnij po produkty z krótkim terminem.',
                                            'Reach for items expiring soonest first.',
                                          ),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.subtext,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildShelf(BuildContext context, String title, List<QueryDocumentSnapshot> docs) {
    final bool isDark = AppSettings.isDark;
    final List<Widget> rows = [];
    for (int i = 0; i < docs.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(child: _buildLargeProductCard(context, docs[i])),
              const SizedBox(width: 10),
              Expanded(
                child: i + 1 < docs.length
                    ? _buildLargeProductCard(context, docs[i + 1])
                    : const SizedBox(),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.subtext,
            ),
          ),
          const SizedBox(height: 8),
          if (docs.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: AppColors.card.withOpacity(0.6),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  AppSettings.t('Pusta półka', 'Empty shelf'),
                  style: TextStyle(fontSize: 12, color: AppColors.subtext),
                ),
              ),
            )
          else
            ...rows,
          const SizedBox(height: 2),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF5A3744) : const Color(0xFFE5B5C5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLargeProductCard(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final String nazwa = data['nazwa'] ?? AppSettings.t('Bez nazwy', 'Unnamed');
    final String ikona = data['ikona'] ?? getEmojiForProduct(null, nazwa);
    final int gramy = data['ilosc_gram'] ?? 0;
    final String jednostka = data['jednostka'] ?? 'g';
    final Timestamp? ts = data['data_waznosci'] as Timestamp?;
    final badge = _getExpirationBadge(ts);

    return GestureDetector(
      onTap: () => _showProductDetails(context, doc),
      child: Container(
        constraints: const BoxConstraints(minHeight: 162),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: badge['hasDate'] == true
                ? const Color(0xFFEBD0BE)
                : AppColors.border,
            width: 1.2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(ikona, style: const TextStyle(fontSize: 38)),
            const SizedBox(height: 8),
            Text(
              nazwa,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            if (gramy > 0) ...[
              const SizedBox(height: 2),
              Text(
                '$gramy ${_translateUnit(jednostka)}',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.subtext,
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (badge['hasDate'] == true)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badge['bgColor'],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge['text'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: badge['textColor'],
                  ),
                ),
              )
            else
              Text(
                badge['text'],
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.subtext,
                ),
              ),
          ],
        ),
      ),
    );
  }
}