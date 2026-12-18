import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../helpers/app_settings.dart';
import '../helpers/product_helpers.dart';
import 'add_product_page.dart';
import 'expiring_screen.dart';
import 'fridge_interior_screen.dart';
import 'shopping_list_screen.dart';
import 'recipes_screen.dart';
import 'storage_tips_screen.dart';
import 'profile_screen.dart';

class FridgeScreen extends StatefulWidget {
  const FridgeScreen({super.key});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _FridgeScreenState extends State<FridgeScreen> {
  final Set<String> _dismissedAlertIds = {};
  late final Stream<QuerySnapshot> _fridgeStream =
      FirebaseFirestore.instance.collection('lodowka').snapshots();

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

  String _shortExpirationLabel(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expDate = timestamp.toDate();
    final expDay = DateTime(expDate.year, expDate.month, expDate.day);
    final diff = expDay.difference(today).inDays;

    if (diff < 0) return AppSettings.t('Po terminie', 'Expired');
    if (diff == 0) return AppSettings.t('Dzisiaj', 'Today');
    if (diff == 1) return AppSettings.t('Jutro', 'Tomorrow');
    if (diff <= 6) return AppSettings.t('Za $diff dni', 'In $diff days');
    final day = expDate.day.toString().padLeft(2, '0');
    final month = expDate.month.toString().padLeft(2, '0');
    return '$day.$month';
  }

  bool _isExpiringSoon(Timestamp? timestamp) {
    if (timestamp == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expDate = timestamp.toDate();
    final expDay = DateTime(expDate.year, expDate.month, expDate.day);
    return expDay.difference(today).inDays <= 3;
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
                          content: Text(
                            '${AppSettings.t('Usunięto', 'Removed')}: $nazwa',
                          ),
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

  void _showAlertsSheet(
    BuildContext context,
    List<QueryDocumentSnapshot> activeAlerts,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final visibleAlerts = activeAlerts
                .where((d) => !_dismissedAlertIds.contains(d.id))
                .toList();

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.notifications_active_outlined,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${AppSettings.t('Alerty ważności', 'Expiration alerts')} (${visibleAlerts.length})',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppSettings.t(
                      'Kliknij ✓, aby oznaczyć alert jako przeczytany i ukryć go.',
                      'Tap ✓ to mark an alert as read and hide it.',
                    ),
                    style: TextStyle(fontSize: 12.5, color: AppColors.subtext),
                  ),
                  const SizedBox(height: 16),

                  if (visibleAlerts.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          const Text('🎉', style: TextStyle(fontSize: 32)),
                          const SizedBox(height: 8),
                          Text(
                            AppSettings.t(
                              'Brak nowych alertów!',
                              'No new alerts!',
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppSettings.t(
                              'Wszystkie powiadomienia zostały odczytane lub produkty są świeże.',
                              'All notifications have been read or your items are fresh.',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.subtext,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: visibleAlerts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final doc = visibleAlerts[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final nazwa =
                              data['nazwa'] ?? AppSettings.t('Bez nazwy', 'Unnamed');
                          final ikona =
                              data['ikona'] ?? getEmojiForProduct(null, nazwa);
                          final ts = data['data_waznosci'] as Timestamp?;
                          final expInfo = formatExpirationDate(ts);

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  ikona,
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nazwa,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.text,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        expInfo['text'],
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: expInfo['color'],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: AppSettings.t(
                                    'Oznacz jako przeczytane',
                                    'Mark as read',
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _dismissedAlertIds.add(doc.id);
                                    });
                                    setModalState(() {});
                                  },
                                  icon: Icon(
                                    Icons.check_circle_outline,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.buttonBg,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ExpiringScreen(),
                          ),
                        );
                      },
                      child: Text(
                        AppSettings.t(
                          'Zobacz wszystkie terminy',
                          'See all expiration dates',
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppSettings.isDark;
    final Color fridgeInteriorBg =
        isDark ? const Color(0xFF22191C) : const Color(0xFFFDF3F5);
    final Color fridgeDoorBg =
        isDark ? const Color(0xFF2B1E23) : const Color(0xFFF9E1E8);
    final Color fridgeFrameBorder =
        isDark ? const Color(0xFF5A3744) : const Color(0xFFEDAAC0);
    final Color ecoBoxBg =
        isDark ? const Color(0xFF2F2327) : const Color(0xFFF5E6E4);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: _fridgeStream,
          builder: (context, snapshot) {
            if (!snapshot.hasData &&
                snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  AppSettings.t(
                    'Błąd pobierania danych z bazy.',
                    'Error loading data.',
                  ),
                  style: TextStyle(color: AppColors.text),
                ),
              );
            }

            final allDocs = List<QueryDocumentSnapshot>.from(
              snapshot.data?.docs ?? [],
            );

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

            final withDates = allDocs.where((d) {
              final ts = (d.data() as Map<String, dynamic>)['data_waznosci'];
              return ts is Timestamp;
            }).toList();

            withDates.sort((a, b) {
              final tsA =
                  (a.data() as Map<String, dynamic>)['data_waznosci']
                      as Timestamp;
              final tsB =
                  (b.data() as Map<String, dynamic>)['data_waznosci']
                      as Timestamp;
              return tsA.compareTo(tsB);
            });

            final top3Expiring = withDates.take(3).toList();
            final urgentDocs = withDates.where((d) {
              final ts =
                  (d.data() as Map<String, dynamic>)['data_waznosci']
                      as Timestamp?;
              return _isExpiringSoon(ts);
            }).toList();

            final activeAlerts = urgentDocs
                .where((d) => !_dismissedAlertIds.contains(d.id))
                .toList();
            final unseenCount = activeAlerts.length;

            return Column(
              children: [
                // --- GÓRNY NAGŁÓWEK ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                          Row(
                            children: [
                              // --- DZWONECZEK Z ALERTAMI ---
                              InkWell(
                                onTap: () =>
                                    _showAlertsSheet(context, activeAlerts),
                                borderRadius: BorderRadius.circular(20),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: unseenCount > 0
                                            ? AppColors.softCard
                                            : AppColors.card,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.border,
                                        ),
                                      ),
                                      child: Icon(
                                        unseenCount > 0
                                            ? Icons.notifications_active_outlined
                                            : Icons.notifications_none_outlined,
                                        color: AppColors.primary,
                                        size: 19,
                                      ),
                                    ),
                                    if (unseenCount > 0)
                                      Positioned(
                                        right: -2,
                                        top: -2,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFB3261E),
                                            shape: BoxShape.circle,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 17,
                                            minHeight: 17,
                                          ),
                                          child: Text(
                                            '$unseenCount',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              height: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              // --- AWATAR -> MÓJ PROFIL ---
                              InkWell(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const ProfileScreen(),
                                    ),
                                  );
                                  if (mounted) setState(() {});
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.avatarBg,
                                  child: Text(
                                    (FirebaseAuth.instance.currentUser?.displayName?.isNotEmpty == true
                                            ? FirebaseAuth.instance.currentUser!.displayName![0]
                                            : (FirebaseAuth.instance.currentUser?.email?.isNotEmpty == true
                                                ? FirebaseAuth.instance.currentUser!.email![0]
                                                : 'A'))
                                        .toUpperCase(),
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
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppSettings.t('Moja lodówka', 'My fridge'),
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
                                  'Dobre rzeczy masz pod ręką.',
                                  'Good things at your fingertips.',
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

                // --- GŁÓWNA LODÓWKA (WNĘTRZE + DRZWICZKI) ---
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // LEWA STRONA: WNĘTRZE LODÓWKI (przewijane w środku)
                        Expanded(
                          flex: 6,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: fridgeInteriorBg,
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: fridgeFrameBorder,
                                width: 6,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Pasek temperatury u góry lodówki
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppSettings.t(
                                        'Świeżo i na miejscu',
                                        'Fresh & in place',
                                      ),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.card,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        '4°C',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF3E6B48),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                // Scrollowane półki wewnątrz ramki
                                Expanded(
                                  child: SingleChildScrollView(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ...categories.map(
                                          (cat) => _buildShelf(
                                            context,
                                            _translateCategory(cat).toUpperCase(),
                                            docsForCategory(cat),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: ecoBoxBg,
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.eco_outlined,
                                                    size: 14,
                                                    color: Color(0xFF3E6B48),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Expanded(
                                                    child: Text(
                                                      AppSettings.t(
                                                        'Mniej marnowania',
                                                        'Less waste',
                                                      ),
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: AppColors.text,
                                                      ),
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
                                                  fontSize: 10,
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

                                // PRZYCISK: Zobacz wszystko -> (otwiera pełne Wnętrze lodówki)
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const FridgeInteriorScreen(),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                      horizontal: 2,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          AppSettings.t(
                                            'Zobacz wszystko',
                                            'See all',
                                          ),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        Icon(
                                          Icons.arrow_forward,
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        // PRAWA STRONA: DRZWICZKI LODÓWKI
                        Expanded(
                          flex: 4,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: fridgeDoorBg,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: fridgeFrameBorder,
                                width: 5,
                              ),
                            ),
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppSettings.t('POD RĘKĄ', 'AT HAND'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // Półka 1: PRZEPISY
                                  InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const RecipesScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Icon(
                                                Icons.restaurant_menu,
                                                color: AppColors.primary,
                                                size: 22,
                                              ),
                                              Icon(
                                                Icons.chevron_right,
                                                color: AppColors.primary,
                                                size: 18,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            AppSettings.t(
                                              'Przepisy',
                                              'Recipes',
                                            ),
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            AppSettings.t(
                                              'Z tego, co masz\nw lodówce',
                                              'From what you have\nin your fridge',
                                            ),
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.subtext,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  _buildDoorShelfDivider(),
                                  const SizedBox(height: 16),

                                  // Półka 2: LISTA ZAKUPÓW
                                  InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const ShoppingListScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Icon(
                                                Icons.shopping_basket_outlined,
                                                color: AppColors.primary,
                                                size: 22,
                                              ),
                                              Icon(
                                                Icons.chevron_right,
                                                color: AppColors.primary,
                                                size: 18,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            AppSettings.t(
                                              'Lista zakupów',
                                              'Shopping list',
                                            ),
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            AppSettings.t(
                                              'Odhaczaj w sklepie',
                                              'Check off in store',
                                            ),
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.subtext,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Półka 3: KOŃCZY SIĘ WAŻNOŚĆ
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Icon(
                                        Icons.schedule,
                                        color: AppColors.primary,
                                        size: 22,
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.buttonBg,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          '${top3Expiring.length}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    AppSettings.t(
                                      'Kończy się\nważność',
                                      'Expiring\nsoon',
                                    ),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.text,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  if (top3Expiring.isEmpty)
                                    Text(
                                      AppSettings.t(
                                        'Brak produktów z datą',
                                        'No dated items',
                                      ),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.subtext,
                                      ),
                                    )
                                  else
                                    ...top3Expiring.map((doc) {
                                      final data =
                                          doc.data() as Map<String, dynamic>;
                                      final nazwa = data['nazwa'] ?? '';
                                      final ts =
                                          data['data_waznosci'] as Timestamp?;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 6,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                nazwa,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.text,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              _shortExpirationLabel(ts),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFFB85D3B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),

                                  const SizedBox(height: 8),
                                  InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const ExpiringScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            AppSettings.t(
                                              'Zobacz wszystkie',
                                              'See all',
                                            ),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          Icon(
                                            Icons.arrow_forward,
                                            size: 13,
                                            color: AppColors.primary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  _buildDoorShelfDivider(),

                                  const SizedBox(height: 16),

                                  // Półka 4: PORADY
                                  InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const StorageTipsScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Icon(
                                                Icons.lightbulb_outline,
                                                color: AppColors.primary,
                                                size: 22,
                                              ),
                                              Icon(
                                                Icons.chevron_right,
                                                color: AppColors.primary,
                                                size: 18,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            AppSettings.t('Porady', 'Tips'),
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            AppSettings.t(
                                              'Co do lodówki,\na co poza nią',
                                              'What goes in the fridge,\nand what stays out',
                                            ),
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.subtext,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  _buildDoorShelfDivider(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // --- DOLNA SEKCJA Z PRZYCISKIEM ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                  child: Column(
                    children: [
                      Text(
                        AppSettings.t(
                          'Dotknij produktu, aby zobaczyć szczegóły',
                          'Tap a product to see details',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.subtext,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.buttonBg,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AddProductPage(
                                  title: AppSettings.t(
                                    'Dodaj produkt',
                                    'Add product',
                                  ),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add, size: 20),
                          label: Text(
                            AppSettings.t('Dodaj produkt', 'Add product'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppSettings.t(
                          'Zeskanuj kod lub wpisz nazwę produktu',
                          'Scan a barcode or enter product name',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.subtext,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildShelf(
    BuildContext context,
    String title,
    List<QueryDocumentSnapshot> docs,
  ) {
    final bool isDark = AppSettings.isDark;
    final List<Widget> rows = [];
    for (int i = 0; i < docs.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Expanded(child: _buildProductCard(context, docs[i])),
              const SizedBox(width: 6),
              Expanded(
                child: i + 1 < docs.length
                    ? _buildProductCard(context, docs[i + 1])
                    : const SizedBox(),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.subtext,
            ),
          ),
          const SizedBox(height: 6),
          if (docs.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.card.withOpacity(0.6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  AppSettings.t('Pusta półka', 'Empty shelf'),
                  style: TextStyle(fontSize: 11, color: AppColors.subtext),
                ),
              ),
            )
          else
            ...rows,
          const SizedBox(height: 2),
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF5A3744) : const Color(0xFFE5B5C5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final String nazwa = data['nazwa'] ?? AppSettings.t('Bez nazwy', 'Unnamed');
    final String ikona = data['ikona'] ?? getEmojiForProduct(null, nazwa);
    final int gramy = data['ilosc_gram'] ?? 0;
    final String jednostka = data['jednostka'] ?? 'g';
    final Timestamp? ts = data['data_waznosci'] as Timestamp?;
    final shortDate = _shortExpirationLabel(ts);
    final urgent = _isExpiringSoon(ts);

    String subtitle = '';
    if (gramy > 0) subtitle += '$gramy ${_translateUnit(jednostka)}';
    if (shortDate.isNotEmpty) {
      subtitle += subtitle.isEmpty ? shortDate : ' · $shortDate';
    }

    return GestureDetector(
      onTap: () => _showProductDetails(context, doc),
      child: Container(
        height: 92,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: urgent ? const Color(0xFFE6B89C) : AppColors.border,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(ikona, style: const TextStyle(fontSize: 26)),
            const SizedBox(height: 4),
            Text(
              nazwa,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: urgent ? FontWeight.w600 : FontWeight.normal,
                  color: urgent
                      ? const Color(0xFFB85D3B)
                      : AppColors.subtext,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDoorShelfDivider() {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: AppSettings.isDark
            ? const Color(0xFF6B4251)
            : const Color(0xFFDF9EB4),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}