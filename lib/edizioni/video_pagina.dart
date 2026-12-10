import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'partecipante.dart';
import 'player_video.dart';

class VideoPagina extends StatelessWidget {
  const VideoPagina({
    super.key,
    required this.partecipante,
    required this.videoId,
    this.player,
  });

  final Partecipante partecipante;
  final String videoId;
  final Widget Function(String videoId)? player;

  Future<void> _apriSuYoutube(BuildContext context) async {
    final indirizzo = partecipante.url?.trim();
    final uri = Uri.tryParse(
      indirizzo != null && indirizzo.isNotEmpty
          ? indirizzo
          : 'https://www.youtube.com/watch?v=$videoId',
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
        title: Text(partecipante.titolo),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: player?.call(videoId) ?? playerVideo(videoId),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                partecipante.autore,
                style: const TextStyle(
                  color: Color(0xFFE7D7A8),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _apriSuYoutube(context),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Apri su YouTube'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFE7D7A8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
