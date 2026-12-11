import 'package:flutter/material.dart';

import 'edizioni_repository.dart';
import 'foto_sbiadita.dart';
import 'partecipante.dart';

class StoriaPagina extends StatelessWidget {
  const StoriaPagina({super.key, required this.partecipante});

  final Partecipante partecipante;

  @override
  Widget build(BuildContext context) {
    final path = partecipante.immaginePath;
    final url = path == null || path.isEmpty
        ? null
        : EdizioniRepository().urlFoto(path);
    final paragrafi = (partecipante.storia ?? '')
        .split(RegExp(r'\n\s*\n'))
        .map((paragrafo) => paragrafo.trim())
        .where((paragrafo) => paragrafo.isNotEmpty);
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
                            Icons.auto_stories_outlined,
                            color: Color(0xFF5B4B8A),
                            size: 28,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            partecipante.autore,
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              height: 1.05,
                              color: Color(0xFF1B3A6B),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            partecipante.titolo,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF5B4B8A),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const _RigaViola(),
                          const SizedBox(height: 22),
                          for (final paragrafo in paragrafi) ...[
                            Text(
                              paragrafo,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.65,
                                color: Color(0xFF243044),
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],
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

class _RigaViola extends StatelessWidget {
  const _RigaViola();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: 42,
        height: 3,
        decoration: BoxDecoration(
          color: const Color(0xFF5B4B8A),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
