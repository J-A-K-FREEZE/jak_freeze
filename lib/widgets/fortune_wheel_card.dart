import 'dart:math';

import 'package:flutter/material.dart';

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
          content: Text('Wylosowano: ${winner['nazwa']}!'),
          duration: const Duration(seconds: 2),
        ),
      );
      final onTap = winner['onTap'] as VoidCallback?;
      onTap?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pool = widget.recipes.take(6).toList();
    final totalShown = pool.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- NAGŁÓWEK NAD KARTĄ ---
        const Text(
          'Nie wiesz? Zakręć!',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3A262B),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Koło fortuny wybierze za Ciebie jeden ze wszystkich $totalShown przepisów z tego ekranu.',
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF8A7278),
            height: 1.35,
          ),
        ),
        const SizedBox(height: 14),

        // --- BIAŁA KARTA Z KOŁEM ---
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF2DCE2), width: 1.2),
          ),
          child: pool.length < 2
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Potrzebujesz co najmniej 2 dopasowanych przepisów, aby zakręcić kołem.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF8A7278)),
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
                              ),
                            ),
                          ),
                          // Bordowy trójkątny wskaźnik u góry
                          Positioned(
                            top: 2,
                            child: CustomPaint(
                              size: const Size(22, 24),
                              painter: _PointerPainter(),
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
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFEBD0D9),
                                    width: 1.8,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x14000000),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.shuffle,
                                  color: Color(0xFF9E4263),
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
                        const Icon(
                          Icons.auto_awesome,
                          size: 16,
                          color: Color(0xFF9E4263),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${widget.readyCount} bez zakupów + ${widget.missingCount} z jednym zakupem',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF8A7278),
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
                          backgroundColor: const Color(0xFF9E4263),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isSpinning ? null : () => _spin(pool),
                        icon: const Icon(Icons.shuffle, size: 18),
                        label: Text(
                          _isSpinning ? 'Losuję...' : 'Wylosuj przepis',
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

  _FortuneWheelPainter({required this.labels, required this.rotationAngle});

  static const _sliceColors = [
    Color(0xFFF6D5DF), // pastelowy róż
    Color(0xFFFAF0F3), // bardzo jasny róż
    Color(0xFFECA8BE), // mocniejszy róż
    Color(0xFFF8DEE7), // jasny pudrowy róż
    Color(0xFFF1DFD1), // ciepły beż
    Color(0xFFF2C6D5), // dodatkowy róż przy 6 wycinkach
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2;
    final sliceRadius = outerRadius - 6;
    final sliceAngle = (2 * pi) / labels.length;

    // Zewnętrzny delikatny pierścień
    final outerRing = Paint()
      ..color = const Color(0xFFEBD0D9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, outerRadius - 1, outerRing);

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    for (int i = 0; i < labels.length; i++) {
      final startAngle =
          -pi / 2 - sliceAngle / 2 + i * sliceAngle + rotationAngle;
      final paint = Paint()
        ..color = _sliceColors[i % _sliceColors.length]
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
          style: const TextStyle(
            color: Color(0xFF3A262B),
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
      oldDelegate.labels != labels;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF9E4263);
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PointerPainter oldDelegate) => false;
}
