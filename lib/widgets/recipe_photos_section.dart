import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../helpers/app_settings.dart';

class RecipePhotosSection extends StatefulWidget {
  final String recipeId;
  final String recipeName;

  const RecipePhotosSection({
    super.key,
    required this.recipeId,
    required this.recipeName,
  });

  @override
  State<RecipePhotosSection> createState() => _RecipePhotosSectionState();
}

class _RecipePhotosSectionState extends State<RecipePhotosSection> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  String get _qrData =>
      'https://jak-freeze.web.app/?przepis=${widget.recipeId}';

  String _formatDate(Timestamp? ts) {
    if (ts == null) return AppSettings.t('przed chwilą', 'just now');
    final d = ts.toDate();
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day.$month.${d.year}';
  }

  Future<String?> _askForAuthorName() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppSettings.t('Podpisz zdjęcie', 'Sign your photo'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          style: TextStyle(color: AppColors.text),
          decoration: InputDecoration(
            hintText: AppSettings.t(
              'Twoje imię (np. Justyna)',
              'Your name (e.g. Anna)',
            ),
            hintStyle: TextStyle(fontSize: 13, color: AppColors.subtext),
            filled: true,
            fillColor: AppColors.inputBg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppColors.primary,
                width: 1.3,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppSettings.t('Anuluj', 'Cancel'),
              style: TextStyle(color: AppColors.subtext),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.buttonBg,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              final name = controller.text.trim();
              Navigator.pop(
                ctx,
                name.isEmpty ? AppSettings.t('Użytkownik', 'User') : name,
              );
            },
            child: Text(AppSettings.t('Dodaj', 'Add')),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadPhoto() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 60,
      );
      if (picked == null) return;

      final String? author = await _askForAuthorName();
      if (author == null) return;

      setState(() => _isUploading = true);

      final Uint8List bytes = await picked.readAsBytes();
      final String base64Image = base64Encode(bytes);

      // Zabezpieczenie przed limitem 1 MB na dokument w Firestore
      if (base64Image.length > 900000) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppSettings.t(
                  'Zdjęcie jest za duże. Wybierz mniejszy plik.',
                  'The image is too large. Choose a smaller file.',
                ),
              ),
            ),
          );
        }
        return;
      }

      await FirebaseFirestore.instance
          .collection('przepisy')
          .doc(widget.recipeId)
          .collection('zdjecia')
          .add({
            'imageBase64': base64Image,
            'autor': author,
            'utworzono': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppSettings.t(
                'Dodano zdjęcie Twojego dania!',
                'Added a photo of your dish!',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${AppSettings.t('Nie udało się dodać zdjęcia', 'Failed to add photo')}: $e',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showEnlargedQr() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.recipeName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppSettings.t(
                  'Zeskanuj kod QR, aby przejść do przepisu i dodać zdjęcie.',
                  'Scan the QR code to open the recipe and add a photo.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.subtext),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: QrImageView(
                  data: _qrData,
                  version: QrVersions.auto,
                  size: 210,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF3A262B),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF3A262B),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  AppSettings.t('Zamknij', 'Close'),
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEnlargedPhoto(
    Uint8List bytes,
    String docId,
    String author,
    String dateText,
  ) {
    final Color deleteColor = AppSettings.isDark
        ? const Color(0xFFFF8A80)
        : const Color(0xFFB3261E);

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  height: 320,
                  width: double.infinity,
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      author,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    Text(
                      dateText,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.subtext,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('przepisy')
                          .doc(widget.recipeId)
                          .collection('zdjecia')
                          .doc(docId)
                          .delete();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: deleteColor,
                    ),
                    label: Text(
                      AppSettings.t('Usuń', 'Delete'),
                      style: TextStyle(color: deleteColor),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      AppSettings.t('Zamknij', 'Close'),
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, color: AppColors.border),
        const SizedBox(height: 20),

        // --- KARTA Z KODEM QR ---
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: _showEnlargedQr,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: QrImageView(
                    data: _qrData,
                    version: QrVersions.auto,
                    size: 74,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Color(0xFF3A262B),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Color(0xFF3A262B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppSettings.t('Kod QR przepisu', 'Recipe QR code'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppSettings.t(
                        'Udostępnij przepis lub zeskanuj, aby dodać zdjęcie swojego dania.',
                        'Share this recipe or scan to add a photo of your dish.',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.subtext,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _showEnlargedQr,
                      child: Text(
                        AppSettings.t(
                          'Powiększ kod QR →',
                          'Enlarge QR code →',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // --- GALERIA ZDJĘĆ SPOŁECZNOŚCI ---
        Text(
          AppSettings.t('Zdjęcia społeczności', 'Community photos'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppSettings.t(
            'Ugotowałaś to danie? Pochwal się efektem!',
            'Made this dish? Share the result!',
          ),
          style: TextStyle(fontSize: 12, color: AppColors.subtext),
        ),
        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.buttonBg,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _isUploading ? null : _pickAndUploadPhoto,
            icon: _isUploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.add_a_photo_outlined, size: 18),
            label: Text(
              _isUploading
                  ? AppSettings.t('Dodawanie zdjęcia...', 'Uploading photo...')
                  : AppSettings.t(
                      'Dodaj zdjęcie swojego dania',
                      'Add a photo of your dish',
                    ),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),

        const SizedBox(height: 14),

        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('przepisy')
              .doc(widget.recipeId)
              .collection('zdjecia')
              .orderBy('utworzono', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  AppSettings.t(
                    'Brak zdjęć — ugotuj to danie i dodaj pierwsze zdjęcie!',
                    'No photos yet — cook this dish and add the first one!',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.subtext),
                ),
              );
            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: docs.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.0,
              ),
              itemBuilder: (context, index) {
                final doc = docs[index];
                final data = doc.data() as Map<String, dynamic>;
                final String? base64Str = data['imageBase64'] as String?;
                final String author =
                    (data['autor'] ?? AppSettings.t('Użytkownik', 'User'))
                        .toString();
                final String dateText = _formatDate(
                  data['utworzono'] as Timestamp?,
                );

                if (base64Str == null || base64Str.isEmpty) {
                  return const SizedBox.shrink();
                }

                final Uint8List bytes = base64Decode(base64Str);
                return GestureDetector(
                  onTap: () =>
                      _showEnlargedPhoto(bytes, doc.id, author, dateText),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(bytes, fit: BoxFit.cover),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black87],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  author,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  dateText,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}