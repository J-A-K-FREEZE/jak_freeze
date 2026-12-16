import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
            const SnackBar(
              content: Text('Zdjęcie jest za duże. Wybierz mniejszy plik.'),
            ),
          );
        }
        return;
      }

      final author = _authorController.text.trim().isEmpty
          ? 'Użytkownik'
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
          SnackBar(content: Text('Nie udało się wysłać zdjęcia: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F6),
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
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF9E4263),
                      ),
                    );
                  }

                  final data =
                      snapshot.data?.data() as Map<String, dynamic>? ?? {};
                  final String recipeName = (data['nazwa'] ?? 'Wybrany przepis')
                      .toString();
                  final String icon = (data['ikona'] ?? '🍽️').toString();

                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFF2DCE2)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.eco_outlined,
                              color: Color(0xFF9E4263),
                              size: 20,
                            ),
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
                        const SizedBox(height: 18),
                        Text(icon, style: const TextStyle(fontSize: 44)),
                        const SizedBox(height: 10),
                        Text(
                          recipeName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3A262B),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Dodaj zdjęcie swojego wykonania tego dania.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8A7278),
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
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: Color(0xFF3E6B48),
                                size: 20,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Zdjęcie zostało dodane do aplikacji!',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF3E6B48),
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
                            child: const Text(
                              'Dodaj kolejne zdjęcie',
                              style: TextStyle(
                                color: Color(0xFF9E4263),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ] else ...[
                          TextField(
                            controller: _authorController,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: 'Twoje imię (opcjonalnie)',
                              hintStyle: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF9E878D),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFFDF8F6),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Color(0xFFF2DCE2),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Color(0xFF9E4263),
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
                                backgroundColor: const Color(0xFF9E4263),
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
                                    ? 'Wysyłanie...'
                                    : 'Wybierz lub zrób zdjęcie',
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
