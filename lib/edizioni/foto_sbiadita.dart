import 'package:flutter/material.dart';

/// Foto in bianco e nero, abbastanza presente da riconoscere l'artista
/// e abbastanza velata da lasciare leggere quello che ci sta sopra.
class FotoSbiadita extends StatelessWidget {
  const FotoSbiadita({
    super.key,
    required this.url,
    this.velatura = 0,
    this.inAlto = false,
    this.aTuttoSchermo = false,
  });

  final String? url;

  /// 0 lascia la foto visibile, 1 la copre di crema.
  final double velatura;

  /// La foto occupa la parte alta e sfuma in crema verso il basso.
  final bool inAlto;

  /// La foto copre tutto lo schermo, desaturata, senza chiudersi in crema.
  final bool aTuttoSchermo;

  static const crema = Color(0xFFF6F1E7);

  static const _grigio = ColorFilter.matrix(<double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF1B2430)),
        if (url != null)
          ColorFiltered(
            colorFilter: _grigio,
            child: Image.network(
              url!,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (context, error, stackTrace) =>
                  const SizedBox.shrink(),
            ),
          ),
        DecoratedBox(
          decoration: aTuttoSchermo
              ? const BoxDecoration(color: Color(0x26F6F1E7))
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: inAlto
                        ? [
                            crema.withValues(alpha: 0.42),
                            const Color(0x00F6F1E7),
                            crema.withValues(alpha: 0.2),
                            crema,
                          ]
                        : [
                            crema,
                            crema.withValues(alpha: 0.72),
                            crema.withValues(alpha: 0.18),
                            const Color(0x66101820),
                          ],
                    stops: inAlto
                        ? const [0, 0.2, 0.62, 1]
                        : const [0, 0.22, 0.55, 1],
                  ),
                ),
        ),
        if (velatura > 0)
          ColoredBox(color: crema.withValues(alpha: velatura.clamp(0, 1))),
      ],
    );
  }
}
