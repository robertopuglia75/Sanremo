import 'dart:async';

import 'package:flutter/material.dart';

import 'card_size_controller.dart';
import 'card_size_layout.dart';
import 'edizioni/ordine_lista.dart';

/// Stato condiviso per il pannello slider dimensione card: auto-chiusura dopo inattività.
mixin CardSizeSliderMixin<T extends StatefulWidget> on State<T> {
  static const autoCloseDuration = Duration(seconds: 2);

  bool sizeSliderOpen = false;
  Timer? _sizeSliderAutoCloseTimer;

  @mustCallSuper
  void disposeCardSizeSliderMixin() {
    _sizeSliderAutoCloseTimer?.cancel();
  }

  void toggleCardSizeSlider() {
    if (sizeSliderOpen) {
      closeCardSizeSlider();
    } else {
      setState(() => sizeSliderOpen = true);
      _armCardSizeSliderAutoClose();
    }
  }

  void closeCardSizeSlider() {
    _sizeSliderAutoCloseTimer?.cancel();
    if (!sizeSliderOpen) return;
    setState(() => sizeSliderOpen = false);
  }

  void bumpCardSizeSliderAutoClose() {
    if (!sizeSliderOpen) return;
    _armCardSizeSliderAutoClose();
  }

  void _armCardSizeSliderAutoClose() {
    _sizeSliderAutoCloseTimer?.cancel();
    _sizeSliderAutoCloseTimer = Timer(autoCloseDuration, () {
      if (!mounted) return;
      closeCardSizeSlider();
    });
  }
}

class CardSizeSliderPanel extends StatelessWidget {
  const CardSizeSliderPanel({
    super.key,
    required this.contentWidth,
    this.onInteraction,
  });

  final double contentWidth;
  final VoidCallback? onInteraction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxCols = CardSizeLayout.maxColumns(contentWidth);
    return ListenableBuilder(
      listenable: CardSizeController.instance,
      builder: (context, _) {
        final scale = CardSizeController.instance.scale.clamp(0.0, 1.0);
        return Material(
          elevation: 4,
          shadowColor: scheme.shadow.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(28),
          color: scheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Icon(
                  Icons.photo_size_select_small,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 1,
                    divisions: maxCols > 1 ? maxCols - 1 : null,
                    value: scale,
                    onChangeStart: (_) => onInteraction?.call(),
                    onChanged: (v) {
                      CardSizeController.instance.setScale(v);
                      onInteraction?.call();
                    },
                  ),
                ),
                Icon(
                  Icons.photo_size_select_large,
                  size: 22,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Barra in basso: pulsante per lo slider della dimensione delle card.
class GridFabBar extends StatelessWidget {
  const GridFabBar({
    super.key,
    required this.sizeSliderOpen,
    required this.onToggleSizeSlider,
    required this.onSliderInteraction,
    required this.onAggiorna,
    this.onAggiungi,
  });

  final bool sizeSliderOpen;
  final VoidCallback onToggleSizeSlider;
  final VoidCallback onSliderInteraction;
  final VoidCallback onAggiorna;
  final VoidCallback? onAggiungi;

  /// Larghezza utile griglia (padding orizzontale 16+16).
  static double contentWidth(BuildContext context) {
    final media = MediaQuery.of(context);
    return media.size.width -
        32 -
        media.viewPadding.left -
        media.viewPadding.right;
  }

  @override
  Widget build(BuildContext context) {
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final bottom = 16 + viewPadding.bottom;
    final contentWidth = GridFabBar.contentWidth(context);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 16 + viewPadding.left,
          right: 16 + viewPadding.right,
          bottom: bottom + 56 + 12,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: sizeSliderOpen
                ? CardSizeSliderPanel(
                    key: const ValueKey('size_slider_open'),
                    contentWidth: contentWidth,
                    onInteraction: onSliderInteraction,
                  )
                : const SizedBox.shrink(key: ValueKey('size_slider_closed')),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: bottom,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _SquareFab(
                icon: Icons.refresh_rounded,
                tooltip: 'Aggiorna',
                onPressed: onAggiorna,
              ),
              const SizedBox(width: 12),
              _SquareFab(
                icon: Icons.grid_view_rounded,
                tooltip: 'Dimensione card',
                onPressed: onToggleSizeSlider,
              ),
              const SizedBox(width: 12),
              const _PulsanteOrdine(),
            ],
          ),
        ),
        if (onAggiungi != null)
          Positioned(
            left: 16 + viewPadding.left,
            bottom: bottom,
            child: _SquareFab(
              icon: Icons.add,
              tooltip: 'Nuovo partecipante',
              onPressed: onAggiungi!,
            ),
          ),
      ],
    );
  }
}

class _PulsanteOrdine extends StatelessWidget {
  const _PulsanteOrdine();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: OrdineListaController.instance,
      builder: (context, _) {
        final scelto = OrdineListaController.instance.ordine;
        return PopupMenuButton<OrdineLista>(
          tooltip: 'Ordina',
          initialValue: scelto,
          onSelected: OrdineListaController.instance.seleziona,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: Colors.white,
          itemBuilder: (context) => [
            for (final ordine in OrdineLista.values)
              PopupMenuItem(
                value: ordine,
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: ordine == scelto
                          ? const Icon(
                              Icons.check,
                              color: Color(0xFF1B3A6B),
                              size: 20,
                            )
                          : null,
                    ),
                    Text(
                      ordine.etichetta,
                      style: TextStyle(
                        color: const Color(0xFF1B3A6B),
                        fontWeight: ordine == scelto
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          child: Material(
            elevation: 4,
            shadowColor: scheme.shadow.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(14),
            color: scheme.primaryContainer,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(
                Icons.sort_rounded,
                color: scheme.onPrimaryContainer,
                size: 26,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SquareFab extends StatelessWidget {
  const _SquareFab({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        elevation: 4,
        shadowColor: scheme.shadow.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(14),
        color: scheme.primaryContainer,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(icon, color: scheme.onPrimaryContainer, size: 26),
          ),
        ),
      ),
    );
  }
}
