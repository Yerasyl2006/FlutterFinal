import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../env.dart';

class EventArtwork extends StatelessWidget {
  const EventArtwork({
    super.key,
    required this.seed,
    this.cover,
    this.height = 200,
    this.label,
  });
  final String seed;
  final String? cover, label;
  final double height;
  @override
  Widget build(BuildContext context) {
    final graphic = _graphic(context);
    final source = cover;
    if (source != null && source.isNotEmpty) {
      if (source.startsWith('https://') && !Env.useFakes) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: Image.network(
            source,
            fit: BoxFit.cover,
            errorBuilder: (_, error, stack) => graphic,
          ),
        );
      }
      if (!kIsWeb && !source.startsWith('http')) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: Image.file(
            File(source),
            fit: BoxFit.cover,
            errorBuilder: (_, error, stack) => graphic,
          ),
        );
      }
    }
    return graphic;
  }

  Widget _graphic(BuildContext context) {
    final palettes = [
      [const Color(0xFF5C35D8), const Color(0xFF171B4B)],
      [const Color(0xFF116E7A), const Color(0xFF102D50)],
      [const Color(0xFFEF8F5B), const Color(0xFF8F3A74)],
    ];
    final colors =
        palettes[seed.codeUnits.fold(0, (a, b) => a + b) % palettes.length];
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Positioned(
            right: -35,
            top: -55,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: 35,
                  color: Colors.white.withValues(alpha: .12),
                ),
              ),
            ),
          ),
          Positioned(
            right: 24,
            bottom: -25,
            child: Transform.rotate(
              angle: -.45,
              child: Container(
                width: 115,
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: .6),
                      Colors.white.withValues(alpha: .02),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (height >= 120)
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Q / COMMUNITY',
                    style: TextStyle(
                      color: Colors.white70,
                      letterSpacing: 3,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label ?? 'Ideas meet.\nThings happen.',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 31,
                          height: .98,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            const Center(
              child: Icon(Icons.event_rounded, color: Colors.white70, size: 28),
            ),
        ],
      ),
    );
  }
}
