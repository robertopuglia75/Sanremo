import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'orientamento_schermo_mobile.dart'
    if (dart.library.ui_web) 'orientamento_schermo_web.dart';
import 'partecipante.dart';
import 'player_video.dart';

class VideoPagina extends StatefulWidget {
  const VideoPagina({
    super.key,
    required this.partecipante,
    required this.videoId,
    this.player,
  });

  final Partecipante partecipante;
  final String videoId;
  final Widget Function(String videoId)? player;

  @override
  State<VideoPagina> createState() => _VideoPaginaState();
}

class _VideoPaginaState extends State<VideoPagina> {
  var _orizzontale = false;

  @override
  void dispose() {
    if (_orizzontale) sbloccaOrientamento();
    super.dispose();
  }

  void _cambiaOrientamento() {
    final prossimo = !_orizzontale;
    setState(() => _orizzontale = prossimo);
    if (prossimo) {
      bloccaOrizzontale();
    } else {
      sbloccaOrientamento();
    }
  }

  Future<void> _apriSuYoutube(BuildContext context) async {
    final indirizzo = widget.partecipante.url?.trim();
    final uri = Uri.tryParse(
      indirizzo != null && indirizzo.isNotEmpty
          ? indirizzo
          : 'https://www.youtube.com/watch?v=${widget.videoId}',
    );
    final aperto =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!aperto && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco ad aprire il video.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = KeyedSubtree(
      key: const Key('video-player'),
      child: widget.player?.call(widget.videoId) ?? playerVideo(widget.videoId),
    );
    if (_orizzontale) return _aTuttoSchermo(context, player);
    return Scaffold(
      backgroundColor: const Color(0xFF101820),
      appBar: AppBar(
        backgroundColor: const Color(0xFF101820),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Indietro',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(widget.partecipante.titolo),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(aspectRatio: 16 / 9, child: player),
              ),
              const SizedBox(height: 18),
              Text(
                widget.partecipante.autore,
                style: const TextStyle(
                  color: Color(0xFFE7D7A8),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 4,
                  children: [
                    TextButton.icon(
                      onPressed: () => _apriSuYoutube(context),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Apri su YouTube'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE7D7A8),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _cambiaOrientamento,
                      icon: const Icon(Icons.stay_current_landscape),
                      label: const Text('Orizzontale'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE7D7A8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aTuttoSchermo(BuildContext context, Widget player) {
    final size = MediaQuery.sizeOf(context);
    final pagina = _Orizzontale(
      titolo: widget.partecipante.titolo,
      autore: widget.partecipante.autore,
      player: player,
      onApri: () => _apriSuYoutube(context),
      onVerticale: _cambiaOrientamento,
    );
    if (size.width >= size.height) return pagina;
    return RotatedBox(quarterTurns: 1, child: pagina);
  }
}

class _Orizzontale extends StatelessWidget {
  const _Orizzontale({
    required this.titolo,
    required this.autore,
    required this.player,
    required this.onApri,
    required this.onVerticale,
  });

  final String titolo;
  final String autore;
  final Widget player;
  final VoidCallback onApri;
  final VoidCallback onVerticale;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101820),
      body: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final lato = _rettangolo16a9(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              return Center(
                child: SizedBox(
                  width: lato.width,
                  height: lato.height,
                  child: player,
                ),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Indietro',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          titolo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Verticale',
                        onPressed: onVerticale,
                        icon: const Icon(Icons.stay_current_portrait),
                        color: Colors.white,
                      ),
                      IconButton(
                        tooltip: 'Apri su YouTube',
                        onPressed: onApri,
                        icon: const Icon(Icons.open_in_new_rounded),
                        color: const Color(0xFFE7D7A8),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12, bottom: 4),
                      child: Text(
                        autore,
                        style: const TextStyle(
                          color: Color(0xFFE7D7A8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Size _rettangolo16a9(double larghezza, double altezza) {
  if (larghezza <= 0 || altezza <= 0) return Size.zero;
  final perAltezza = altezza * 16 / 9;
  if (perAltezza <= larghezza) return Size(perAltezza, altezza);
  return Size(larghezza, larghezza * 9 / 16);
}
