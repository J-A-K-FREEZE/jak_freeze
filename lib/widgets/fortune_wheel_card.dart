import 'dart:math';

import 'package:flutter/material.dart';

import '../helpers/app_settings.dart';

class FortuneWheelCard extends StatefulWidget {
  final List recipes;
  final int readyCount;
  final int missingCount;

  const FortuneWheelCard({
    super.key,
    required this.recipes,
    required this.readyCount,
    required this.missingCount,
  });

  @override
  State<FortuneWheelCard> createState() => _FortuneWheelCardState();
}

class _FortuneWheelCardState extends State<FortuneWheelCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Animation<double>? _animation;
  double _currentAngle = 0.0;
  bool _isSpinning = false;
  Map<String, dynamic>? _pendingWinner;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _controller.addListener(() {
      if (_animation != null) {
        setState(() {
          _currentAngle = _animation!.value;
        });
      }
    });
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && _isSpinning) {
        setState(() => _isSpinning = false);
        _onSpinFinished();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _spin(List pool) {
    if (_isSpinning || pool.length < 2) return;

    final random = Random();
    final int winnerIndex = random.nextInt(pool.length);
    _pendingWinner = Map<String, dynamic>.from(pool[winnerIndex] as Map);

    final double sliceAngle = (2 * pi) / pool.length;

    // Wyliczamy kąt tak, żeby środek wylosowanego wycinka stanął idealnie pod strzałką
    double desiredMod = (-winnerIndex * sliceAngle) % (2 * pi);
    if (desiredMod < 0) desiredMod += 2 * pi;

    double currentMod = _currentAngle % (2 * pi);
    if (currentMod < 0) currentMod += 2 * pi;

    double delta = desiredMod - currentMod;
    if (delta <= 0) delta += 2 * pi;

    final double extraSpins = (4 + random.nextInt(3)) * 2 * pi;
    final double targetAngle = _currentAngle + extraSpins + delta;

    _animation = Tween<double>(
      begin: _currentAngle,
      end: targetAngle,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    setState(() => _isSpinning = true);
    _controller.forward(from: 0);
  }

  void _onSpinFinished() {
    final winner = _pendingWinner;
    if (winner == null) return;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Wylosowano: ${winner['nazwa']}!',
              'Picked: ${winner['nazwa']}!',
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      final onTap = winner['onTap'] as VoidCallback?;
      onTap?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppSettings.isDark;
    final Color ringColor =
        isDark ? const Color(0xFF6B4251) : const Color(0xFFEBD0D9);

    final pool = widget.recipes.take(6).toList();
    final totalShown = pool.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- NAGŁÓWEK NAD KARTĄ ---
        Text(
          AppSettings.t('Nie wiesz? Zakręć!', "Can't decide? Spin!"),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppSettings.t(
            'Koło fortuny wybierze za Ciebie jeden ze wszystkich $totalShown przepisów z tego ekranu.',
            'The wheel will pick one of the $totalShown recipes on this screen for you.',
          ),
          style: TextStyle(
            fontSize: 13,
            color: AppColors.subtext,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 14),

        // --- KARTA Z KOŁEM ---
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border, width: 1.2),
          ),
          child: pool.length < 2
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    AppSettings.t(
                      'Potrzebujesz co najmniej 2 dopasowanych przepisów, aby zakręcić kołem.',
                      'You need at least 2 matching recipes to spin the wheel.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.subtext),
                  ),
                )
              : Column(
                  children: [
                    SizedBox(
                      width: 264,
                      height: 276,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: 12,
                            child: CustomPaint(
                              size: const Size(256, 256),
                              painter: _FortuneWheelPainter(
                                labels: pool
                                    .map(
                                      (r) =>
                                          (r['krotka_nazwa'] ??
                                                  r['nazwa'] ??
                                                  '')
                                              .toString(),
                                    )
                                    .toList(),
                                rotationAngle: _currentAngle,
                                isDark: isDark,
                                textColor: AppColors.text,
                                ringColor: ringColor,
                                borderColor: AppColors.card,
                              ),
                            ),
                          ),
                          // Bordowy trójkątny wskaźnik u góry
                          Positioned(
                            top: 2,
                            child: CustomPaint(
                              size: const Size(22, 24),
                              painter: _PointerPainter(color: AppColors.primary),
                            ),
                          ),
                          // Środkowe kółko z ikoną losowania
                          Positioned(
                            top: 116,
                            child: GestureDetector(
                              onTap: () => _spin(pool),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: ringColor,
                                    width: 1.8,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isDark
                                          ? const Color(0x40000000)
                                          : const Color(0x14000000),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.shuffle,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Statystyka pod kołem
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            AppSettings.t(
                              '${widget.readyCount} bez zakupów + ${widget.missingCount} z jednym zakupem',
                              '${widget.readyCount} no shopping + ${widget.missingCount} missing one',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.subtext,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Przycisk Wylosuj przepis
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
                        onPressed: _isSpinning ? null : () => _spin(pool),
                        icon: const Icon(Icons.shuffle, size: 18),
                        label: Text(
                          _isSpinning
                              ? AppSettings.t('Losuję...', 'Spinning...')
                              : AppSettings.t(
                                  'Wylosuj przepis',
                                  'Pick a recipe',
                                ),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _FortuneWheelPainter extends CustomPainter {
  final List<String> labels;
  final double rotationAngle;
  final bool isDark;
  final Color textColor;
  final Color ringColor;
  final Color borderColor;

  _FortuneWheelPainter({
    required this.labels,
    required this.rotationAngle,
    required this.isDark,
    required this.textColor,
    required this.ringColor,
    required this.borderColor,
  });

  static const _lightSliceColors = [
    Color(0xFFF6D5DF), // pastelowy róż
    Color(0xFFFAF0F3), // bardzo jasny róż
    Color(0xFFECA8BE), // mocniejszy róż
    Color(0xFFF8DEE7), // jasny pudrowy róż
    Color(0xFFF1DFD1), // ciepły beż
    Color(0xFFF2C6D5), // dodatkowy róż przy 6 wycinkach
  ];

  static const _darkSliceColors = [
    Color(0xFF4A2B36),
    Color(0xFF312227),
    Color(0xFF5D3443),
    Color(0xFF3E262E),
    Color(0xFF42322D),
    Color(0xFF522E3B),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final sliceColors = isDark ? _darkSliceColors : _lightSliceColors;
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2;
    final sliceRadius = outerRadius - 6;
    final sliceAngle = (2 * pi) / labels.length;

    // Zewnętrzny delikatny pierścień
    final outerRing = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, outerRadius - 1, outerRing);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    for (int i = 0; i < labels.length; i++) {
      final startAngle =
          -pi / 2 - sliceAngle / 2 + i * sliceAngle + rotationAngle;
      final paint = Paint()
        ..color = sliceColors[i % sliceColors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: sliceRadius),
        startAngle,
        sliceAngle,
        true,
        paint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: sliceRadius),
        startAngle,
        sliceAngle,
        true,
        borderPaint,
      );

      // Etykieta zawsze poziomo na środku wycinka
      final midAngle = startAngle + sliceAngle / 2;
      final textRadius = sliceRadius * 0.62;
      final offset = Offset(
        center.dx + textRadius * cos(midAngle),
        center.dy + textRadius * sin(midAngle),
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: textColor,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 74);

      textPainter.paint(
        canvas,
        Offset(
          offset.dx - textPainter.width / 2,
          offset.dy - textPainter.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FortuneWheelPainter oldDelegate) =>
      oldDelegate.rotationAngle != rotationAngle ||
      oldDelegate.labels != labels ||
      oldDelegate.isDark != isDark ||
      oldDelegate.textColor != textColor ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.borderColor != borderColor;
}

class _PointerPainter extends CustomPainter {
  final Color color;

  const _PointerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PointerPainter oldDelegate) =>
      oldDelegate.color != color;
}