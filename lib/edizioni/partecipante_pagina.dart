import 'package:flutter/material.dart';

import 'edizione_scope.dart';
import 'edizioni_repository.dart';
import 'foto_sbiadita.dart';
import 'partecipante.dart';
import 'testo_pagina.dart';
import 'video_pagina.dart';
import 'voto.dart';

typedef SalvaVoto =
    Future<Voto> Function({
      required int partecipanteId,
      required int anno,
      required String utenteId,
      required double valore,
    });

class PartecipantePagina extends StatefulWidget {
  const PartecipantePagina({
    super.key,
    required this.partecipanteId,
    required this.utenteId,
    this.salva,
    this.player,
  });

  final int partecipanteId;
  final String utenteId;
  final SalvaVoto? salva;
  final Widget Function(String videoId)? player;

  @override
  State<PartecipantePagina> createState() => _PartecipantePaginaState();
}

class _PartecipantePaginaState extends State<PartecipantePagina> {
  double? _bozza;
  bool _trascina = false;
  bool _occupato = false;

  Partecipante? _trova() {
    final dati = EdizioneScope.maybeOf(context)?.dati;
    if (dati == null) return null;
    for (final partecipante in dati.partecipanti) {
      if (partecipante.id == widget.partecipanteId) return partecipante;
    }
    return null;
  }

  double? _visibile(Partecipante partecipante) {
    if (_trascina || _occupato) return _bozza;
    return partecipante.votoDi(widget.utenteId);
  }

  Future<void> _salva(double valore) async {
    final controller = EdizioneScope.maybeOf(context);
    final partecipante = _trova();
    if (controller == null || partecipante == null || controller.soloLettura) {
      return;
    }
    if (partecipante.votoDi(widget.utenteId) == valore) {
      setState(() {
        _bozza = null;
        _trascina = false;
      });
      return;
    }
    setState(() {
      _occupato = true;
      _trascina = false;
      _bozza = valore;
    });
    try {
      final salva = widget.salva ?? EdizioniRepository().salvaVoto;
      final voto = await salva(
        partecipanteId: partecipante.id,
        anno: partecipante.anno,
        utenteId: widget.utenteId,
        valore: valore,
      );
      if (!mounted) return;
      controller.impostaVoto(voto);
      setState(() => _bozza = null);
    } catch (_) {
      if (!mounted) return;
      setState(() => _bozza = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a salvare il voto.')),
      );
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  void _passo(int direzione) {
    final partecipante = _trova();
    if (partecipante == null) return;
    final prossimo = votoSuccessivo(_visibile(partecipante), direzione);
    if (prossimo == null || prossimo == _visibile(partecipante)) return;
    _salva(prossimo);
  }

  Future<void> _scrivi() async {
    final partecipante = _trova();
    if (partecipante == null) return;
    final attuale = _visibile(partecipante);
    final scritto = await showDialog<String>(
      context: context,
      builder: (context) =>
          _DialogoVoto(iniziale: attuale == null ? '' : formatoVoto(attuale)),
    );
    if (!mounted || scritto == null) return;
    final valore = leggiVoto(scritto);
    if (valore == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scrivi un voto da 0 a 10.')),
      );
      return;
    }
    await _salva(valore);
  }

  @override
  Widget build(BuildContext context) {
    final controller = EdizioneScope.maybeOf(context);
    return ListenableBuilder(
      listenable: controller ?? Listenable.merge(const []),
      builder: (context, _) {
        final partecipante = _trova();
        if (controller == null || controller.caricamentoDati) {
          return const Scaffold(
            backgroundColor: FotoSbiadita.crema,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (partecipante == null) {
          return Scaffold(
            backgroundColor: FotoSbiadita.crema,
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Indietro',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            body: const Center(child: Text('Partecipante non trovato.')),
          );
        }
        final attivo = !controller.soloLettura;
        final visibile = _visibile(partecipante);
        final videoId = idVideoYoutube(partecipante.url);
        final haTesto = partecipante.testo?.trim().isNotEmpty ?? false;
        final path = partecipante.immaginePath;
        final url = path == null || path.isEmpty
            ? null
            : EdizioniRepository().urlFoto(path);
        final sotto = MediaQuery.viewPaddingOf(context).bottom;
        return Scaffold(
          backgroundColor: FotoSbiadita.crema,
          body: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FotoSbiadita(url: url, inAlto: true),
                    SafeArea(
                      bottom: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: 'Indietro',
                                      onPressed: () =>
                                          Navigator.of(context).pop(),
                                      icon: const Icon(
                                        Icons.arrow_back_rounded,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (haTesto)
                                      _IconaAzione(
                                        icon: Icons.lyrics_outlined,
                                        tooltip: 'Testo',
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (context) => TestoPagina(
                                                partecipante: partecipante,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    if (videoId != null) ...[
                                      const SizedBox(width: 8),
                                      _IconaAzione(
                                        icon: Icons.smart_display_outlined,
                                        tooltip: 'Videoclip',
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (context) => VideoPagina(
                                                partecipante: partecipante,
                                                videoId: videoId,
                                                player: widget.player,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                                const Spacer(),
                                const _RigaOro(),
                                const SizedBox(height: 14),
                                Text(
                                  partecipante.titolo,
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w700,
                                    height: 1.02,
                                    color: Color(0xFF1B3A6B),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  partecipante.autore,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF8A7340),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + sotto),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: _SchedaVoto(
                      valore: visibile,
                      media: partecipante.media,
                      quanti: partecipante.voti.length,
                      attivo: attivo && !_occupato,
                      onToccaNumero: attivo ? _scrivi : null,
                      onTrascina: attivo
                          ? (valore) => setState(() {
                              _trascina = true;
                              _bozza = valore;
                            })
                          : null,
                      onRilascia: attivo
                          ? (valore) {
                              setState(() => _trascina = false);
                              _salva(valore);
                            }
                          : null,
                      onPasso: attivo ? _passo : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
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

class _IconaAzione extends StatelessWidget {
  const _IconaAzione({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1B3A6B),
        fixedSize: const Size(56, 56),
        iconSize: 30,
        elevation: 3,
        shadowColor: const Color(0x33101820),
      ),
    );
  }
}

class _SchedaVoto extends StatelessWidget {
  const _SchedaVoto({
    required this.valore,
    required this.media,
    required this.quanti,
    required this.attivo,
    required this.onToccaNumero,
    required this.onTrascina,
    required this.onRilascia,
    required this.onPasso,
  });

  final double? valore;
  final double? media;
  final int quanti;
  final bool attivo;
  final VoidCallback? onToccaNumero;
  final ValueChanged<double>? onTrascina;
  final ValueChanged<double>? onRilascia;
  final void Function(int direzione)? onPasso;

  @override
  Widget build(BuildContext context) {
    final mostrato = valore ?? 0;
    final puoScendere = attivo && valore != null && valore! > 0;
    final puoSalire = attivo && (valore == null || valore! < 10);
    final mediaTesto = media == null
        ? null
        : 'Media ${formatoVoto(media!)} · $quanti ${quanti == 1 ? 'voto' : 'voti'}';
    return Material(
      color: Colors.white,
      elevation: 8,
      shadowColor: const Color(0x331B3A6B),
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Il tuo voto',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: Color(0xFF5C6B80),
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.center,
              child: InkWell(
                onTap: onToccaNumero,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  key: const Key('voto-valore'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    valore == null ? '—' : formatoVoto(valore!),
                    style: TextStyle(
                      fontSize: 64,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: valore == null
                          ? const Color(0xFFC5CAD3)
                          : const Color(0xFF1F8A4C),
                    ),
                  ),
                ),
              ),
            ),
            Text(
              attivo ? 'Tocca il numero per scriverlo' : '',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF8B95A3)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _Freccia(
                  icon: Icons.remove,
                  tooltip: 'Diminuisci',
                  attiva: puoScendere,
                  onPressed: puoScendere ? () => onPasso?.call(-1) : null,
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: const Color(0xFF1F8A4C),
                      inactiveTrackColor: const Color(0xFFD5D8DE),
                      thumbColor: valore == null
                          ? const Color(0xFFC5CAD3)
                          : const Color(0xFF1F8A4C),
                      overlayColor: const Color(0x331F8A4C),
                    ),
                    child: Slider(
                      min: 0,
                      max: 10,
                      divisions: 20,
                      value: mostrato.clamp(0, 10),
                      label: valore == null ? null : formatoVoto(mostrato),
                      onChanged: onTrascina,
                      onChangeEnd: onRilascia,
                    ),
                  ),
                ),
                _Freccia(
                  icon: Icons.add,
                  tooltip: 'Aumenta',
                  attiva: puoSalire,
                  onPressed: puoSalire ? () => onPasso?.call(1) : null,
                ),
              ],
            ),
            if (mediaTesto != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  mediaTesto,
                  key: const Key('voto-media'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF1B3A6B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Freccia extends StatelessWidget {
  const _Freccia({
    required this.icon,
    required this.tooltip,
    required this.attiva,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool attiva;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: attiva
            ? const Color(0xFF1F8A4C)
            : const Color(0xFFE6E8EC),
        foregroundColor: attiva ? Colors.white : const Color(0xFF9AA3B2),
        fixedSize: const Size(48, 48),
      ),
    );
  }
}

class _DialogoVoto extends StatefulWidget {
  const _DialogoVoto({required this.iniziale});

  final String iniziale;

  @override
  State<_DialogoVoto> createState() => _DialogoVotoState();
}

class _DialogoVotoState extends State<_DialogoVoto> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.iniziale);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pronto = leggiVoto(_controller.text) != null;
    return AlertDialog(
      title: const Text('Voto'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Da 0 a 10',
          hintText: 'Per esempio 7,5',
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: pronto ? (testo) => Navigator.pop(context, testo) : null,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: pronto
              ? () => Navigator.pop(context, _controller.text)
              : null,
          child: const Text('Salva'),
        ),
      ],
    );
  }
}
