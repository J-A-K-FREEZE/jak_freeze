import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../helpers/app_settings.dart';

class QuickPhotoUploadScreen extends StatefulWidget {
  final String recipeId;

  const QuickPhotoUploadScreen({super.key, required this.recipeId});

  @override
  State<QuickPhotoUploadScreen> createState() => _QuickPhotoUploadScreenState();
}

class _QuickPhotoUploadScreenState extends State<QuickPhotoUploadScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _authorController = TextEditingController();

  bool _isUploading = false;
  bool _uploaded = false;
  Uint8List? _previewBytes;

  @override
  void dispose() {
    _authorController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 60,
      );
      if (picked == null) return;

      setState(() => _isUploading = true);

      final Uint8List bytes = await picked.readAsBytes();
      final String base64Image = base64Encode(bytes);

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

      final author = _authorController.text.trim().isEmpty
          ? AppSettings.t('Użytkownik', 'User')
          : _authorController.text.trim();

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
        setState(() {
          _previewBytes = bytes;
          _uploaded = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${AppSettings.t('Nie udało się wysłać zdjęcia', 'Failed to upload image')}: $e',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color successColor =
        AppSettings.isDark ? const Color(0xFFA5D6A7) : const Color(0xFF3E6B48);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('przepisy')
                    .doc(widget.recipeId)
                    .get(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  final data =
                      snapshot.data?.data() as Map<String, dynamic>? ?? {};
                  final String recipeName = (data['nazwa'] ??
                          AppSettings.t('Wybrany przepis', 'Selected recipe'))
                      .toString();
                  final String icon = (data['ikona'] ?? '🍽️').toString();

                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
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
                        const SizedBox(height: 18),
                        Text(icon, style: const TextStyle(fontSize: 44)),
                        const SizedBox(height: 10),
                        Text(
                          recipeName,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppSettings.t(
                            'Dodaj zdjęcie swojego wykonania tego dania.',
                            'Add a photo of your dish.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.subtext,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_uploaded && _previewBytes != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.memory(
                              _previewBytes!,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: successColor,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  AppSettings.t(
                                    'Zdjęcie zostało dodane do aplikacji!',
                                    'Photo added to the app!',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: successColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _uploaded = false;
                                _previewBytes = null;
                              });
                            },
                            child: Text(
                              AppSettings.t(
                                'Dodaj kolejne zdjęcie',
                                'Add another photo',
                              ),
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ] else ...[
                          TextField(
                            controller: _authorController,
                            textCapitalization: TextCapitalization.words,
                            style: TextStyle(color: AppColors.text),
                            decoration: InputDecoration(
                              hintText: AppSettings.t(
                                'Twoje imię (opcjonalnie)',
                                'Your name (optional)',
                              ),
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: AppColors.subtext,
                              ),
                              filled: true,
                              fillColor: AppColors.inputBg,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: AppColors.border,
                                ),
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
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.buttonBg,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _isUploading ? null : _pickAndUpload,
                              icon: _isUploading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.add_a_photo_outlined,
                                      size: 20,
                                    ),
                              label: Text(
                                _isUploading
                                    ? AppSettings.t(
                                        'Wysyłanie...',
                                        'Uploading...',
                                      )
                                    : AppSettings.t(
                                        'Wybierz lub zrób zdjęcie',
                                        'Choose or take a photo',
                                      ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}