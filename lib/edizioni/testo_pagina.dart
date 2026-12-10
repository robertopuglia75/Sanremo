import 'package:flutter/material.dart';

import 'edizioni_repository.dart';
import 'foto_sbiadita.dart';
import 'partecipante.dart';

class TestoPagina extends StatelessWidget {
  const TestoPagina({super.key, required this.partecipante});

  final Partecipante partecipante;

  @override
  Widget build(BuildContext context) {
    final path = partecipante.immaginePath;
    final url = path == null || path.isEmpty
        ? null
        : EdizioniRepository().urlFoto(path);
    final testo = partecipante.testo?.trim() ?? '';
    return Scaffold(
      backgroundColor: FotoSbiadita.crema,
      body: Stack(
        fit: StackFit.expand,
        children: [
          FotoSbiadita(url: url, velatura: 0.9),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Indietro',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(28, 8, 28, 40),
                        children: [
                          const Icon(
                            Icons.music_note_rounded,
                            color: Color(0xFFC4A15A),
                            size: 28,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            partecipante.titolo,
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              height: 1.05,
                              color: Color(0xFF1B3A6B),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            partecipante.autore,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF8A7340),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const _RigaOro(),
                          const SizedBox(height: 22),
                          Text(
                            testo,
                            style: const TextStyle(
                              fontSize: 18,
                              height: 1.65,
                              color: Color(0xFF243044),
                            ),
                          ),
                          const SizedBox(height: 28),
                          const Icon(
                            Icons.auto_awesome,
                            color: Color(0xFFC4A15A),
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RigaOro extends StatelessWidget {
  const _RigaOro();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: 42,
        height: 3,
        decoration: BoxDecoration(
          color: const Color(0xFFE4C36A),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
