import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'chat_scheda.dart';
import 'commento.dart';
import 'edizione_scope.dart';
import 'edizioni_repository.dart';
import 'foto_sbiadita.dart';
import 'partecipante.dart';
import 'storia_pagina.dart';
import 'testo_pagina.dart';
import 'video_pagina.dart';
import 'voto.dart';

typedef SalvaVoto =
    Future<Voto?> Function({
      required int partecipanteId,
      required int anno,
      required String utenteId,
      required double valore,
    });

typedef SalvaCommento =
    Future<Commento> Function({
      required int partecipanteId,
      required int anno,
      required String utenteId,
      required String testo,
    });

class PartecipantePagina extends StatefulWidget {
  const PartecipantePagina({
    super.key,
    required this.partecipanteId,
    required this.utenteId,
    this.salva,
    this.commenta,
    this.player,
  });

  final int partecipanteId;
  final String utenteId;
  final SalvaVoto? salva;
  final SalvaCommento? commenta;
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
    final cancella = mezziVoto(valore) <= 0;
    final giaDato = partecipante.votoDi(widget.utenteId);
    if ((cancella && giaDato == null) || (!cancella && giaDato == valore)) {
      setState(() {
        _bozza = null;
        _trascina = false;
      });
      return;
    }
    setState(() {
      _occupato = true;
      _trascina = false;
      _bozza = cancella ? null : valore;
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
      if (voto == null || mezziVoto(voto.valore) <= 0) {
        controller.togliVoto(partecipante.id, widget.utenteId);
      } else {
        controller.impostaVoto(voto);
      }
      setState(() => _bozza = null);
    } catch (_) {
      if (!mounted) return;
      setState(() => _bozza = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cancella
                ? 'Non riesco a togliere il voto.'
                : 'Non riesco a salvare il voto.',
          ),
        ),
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

  Future<void> _commenta(String testo) async {
    final controller = EdizioneScope.maybeOf(context);
    final partecipante = _trova();
    if (controller == null || partecipante == null || controller.soloLettura) {
      return;
    }
    try {
      final salva = widget.commenta ?? EdizioniRepository().salvaCommento;
      final commento = await salva(
        partecipanteId: partecipante.id,
        anno: partecipante.anno,
        utenteId: widget.utenteId,
        testo: testo,
      );
      if (!mounted) return;
      controller.impostaCommento(commento);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a salvare il commento.')),
      );
      rethrow;
    }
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
        final haStoria = partecipante.storia?.trim().isNotEmpty ?? false;
        final path = partecipante.immaginePath;
        final url = path == null || path.isEmpty
            ? null
            : EdizioniRepository().urlFoto(path);
        final sotto = MediaQuery.viewPaddingOf(context).bottom;
        return Scaffold(
          backgroundColor: const Color(0xFF1B2430),
          body: Stack(
            fit: StackFit.expand,
            children: [
              FotoSbiadita(url: url, aTuttoSchermo: true),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 220,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xF2F6F1E7),
                        Color(0xB3F6F1E7),
                        Color(0x00F6F1E7),
                      ],
                      stops: [0, 0.46, 1],
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                      child: Row(
                        children: [
                          _IconaAzione(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Indietro',
                            colore: const Color(0xFF1B3A6B),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          if (haTesto)
                            _IconaAzione(
                              icon: Icons.lyrics_outlined,
                              tooltip: 'Testo',
                              colore: const Color(0xFFE4C36A),
                              coloreIcona: const Color(0xFF1B3A6B),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (context) =>
                                        TestoPagina(partecipante: partecipante),
                                  ),
                                );
                              },
                            ),
                          if (videoId != null) ...[
                            const SizedBox(width: 12),
                            _IconaAzione(
                              icon: Icons.smart_display_outlined,
                              tooltip: 'Videoclip',
                              colore: const Color(0xFFC62828),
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
                          if (haStoria) ...[
                            if (haTesto || videoId != null)
                              const SizedBox(width: 12),
                            _IconaAzione(
                              icon: Icons.auto_stories_outlined,
                              tooltip: 'Storia',
                              colore: const Color(0xFF5B4B8A),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (context) => StoriaPagina(
                                      partecipante: partecipante,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _ZonaCentrale(
                        titolo: partecipante.titolo,
                        autore: partecipante.autore,
                        voti: partecipante.voti,
                        commenti: partecipante.commenti,
                        utenteId: widget.utenteId,
                        puoScrivere: attivo,
                        onInvia: attivo ? _commenta : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 14 + sotto),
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
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ZonaCentrale extends StatelessWidget {
  const _ZonaCentrale({
    required this.titolo,
    required this.autore,
    required this.voti,
    required this.commenti,
    required this.utenteId,
    required this.puoScrivere,
    required this.onInvia,
  });

  final String titolo;
  final String autore;
  final List<Voto> voti;
  final List<Commento> commenti;
  final String utenteId;
  final bool puoScrivere;
  final Future<void> Function(String testo)? onInvia;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = MediaQuery.sizeOf(context);
        final disponibile = constraints.maxWidth;
        final telefono = size.width < 600;
        final listeBase = math.max(size.width / 6, 140.0);
        final liste = math.min(listeBase, disponibile * 0.42);
        final chat = telefono
            ? math.max(120.0, disponibile - liste - 8)
            : math.min(disponibile * 0.46, 300.0);
        final intestazione = <Widget>[
          const SizedBox(height: 16),
          const Padding(padding: EdgeInsets.only(left: 12), child: _RigaOro()),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              titolo,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                height: 1.05,
                color: Color(0xFF1B3A6B),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              autore,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF8A7340),
              ),
            ),
          ),
        ];
        final messaggi = ChatScheda(
          larghezza: chat,
          maxAltezza: math.max(56, constraints.maxHeight - 4),
          commenti: commenti,
          utenteId: utenteId,
          puoScrivere: puoScrivere,
          onInvia: onInvia,
        );
        if (telefono) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...intestazione,
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, zona) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SizedBox(
                          width: liste,
                          child: _Giudizi(voti: voti),
                        ),
                        const SizedBox(width: 4),
                        ChatScheda(
                          larghezza: math.max(120.0, zona.maxWidth - liste - 4),
                          maxAltezza: math.max(56, zona.maxHeight),
                          commenti: commenti,
                          utenteId: utenteId,
                          puoScrivere: puoScrivere,
                          onInvia: onInvia,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...intestazione,
                  const Spacer(),
                  SizedBox(
                    width: liste,
                    child: _Giudizi(voti: voti),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            messaggi,
          ],
        );
      },
    );
  }
}

class _Giudizi extends StatelessWidget {
  const _Giudizi({required this.voti});

  final List<Voto> voti;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ListaGiudizio(
          titolo: 'A chi piace',
          voti: chiPiace(voti),
          colore: coloreChiPiace,
          coloreTitolo: const Color(0xFF146B38),
          sfondo: const Color(0x5590C9A8),
          bordo: const Color(0x8890C9A8),
        ),
        const SizedBox(height: 8),
        _ListaGiudizio(
          titolo: 'A chi non piace',
          voti: chiNonPiace(voti),
          colore: coloreChiNonPiace,
          coloreTitolo: const Color(0xFFB71C1C),
          sfondo: const Color(0x55E09A9A),
          bordo: const Color(0x88E09A9A),
        ),
      ],
    );
  }
}

Color coloreChiPiace(double valore) {
  return Color.lerp(
    const Color(0xFF8FCBAA),
    const Color(0xFF146B38),
    intensitaPiace(valore),
  )!;
}

Color coloreChiNonPiace(double valore) {
  return Color.lerp(
    const Color(0xFFE8B0B0),
    const Color(0xFFB71C1C),
    intensitaNonPiace(valore),
  )!;
}

class _ListaGiudizio extends StatelessWidget {
  const _ListaGiudizio({
    required this.titolo,
    required this.voti,
    required this.colore,
    required this.coloreTitolo,
    required this.sfondo,
    required this.bordo,
  });

  final String titolo;
  final List<Voto> voti;
  final Color Function(double valore) colore;
  final Color coloreTitolo;
  final Color sfondo;
  final Color bordo;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: sfondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bordo),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              titolo,
              style: TextStyle(
                color: coloreTitolo,
                fontSize: 11,
                height: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            if (voti.isEmpty)
              const Text(
                'Nessuno',
                style: TextStyle(
                  color: Color(0xFF8B95A3),
                  fontSize: 11,
                  height: 1.1,
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 96),
                child: ListView.builder(
                  key: Key('lista-$titolo'),
                  shrinkWrap: true,
                  primary: false,
                  cacheExtent: 0,
                  padding: EdgeInsets.zero,
                  itemCount: voti.length,
                  itemBuilder: (context, index) {
                    final voto = voti[index];
                    final coloreRiga = colore(voto.valore);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0x99FFFFFF),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  voto.nome ?? '—',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: coloreRiga,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                formatoVoto(voto.valore),
                                style: TextStyle(
                                  color: coloreRiga,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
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

class _IconaAzione extends StatelessWidget {
  const _IconaAzione({
    required this.icon,
    required this.tooltip,
    required this.colore,
    required this.onPressed,
    this.coloreIcona = Colors.white,
  });

  final IconData icon;
  final String tooltip;
  final Color colore;
  final Color coloreIcona;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: colore,
        foregroundColor: coloreIcona,
        fixedSize: const Size(72, 72),
        iconSize: 36,
        elevation: 4,
        shadowColor: const Color(0x55101820),
      ),
    );
  }
}

/// Dal rosso fuoco allo 0, attraverso arancio e giallo, fino al verde pieno sul 10.
Color coloreVoto(double valore) {
  final t = (valore.clamp(0, 10)) / 10;
  return HSVColor.fromAHSV(1, t * 120, 1, 1 - t * 0.16).toColor();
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
    final coloreNumero = valore == null
        ? const Color(0xFFC5CAD3)
        : coloreVoto(valore!);
    final barra = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
        activeTrackColor: coloreNumero,
        inactiveTrackColor: const Color(0xFFD5D8DE),
        thumbColor: coloreNumero,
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
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x55FFFFFF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x88FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 2, 10, 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _CerchioVoto(
              testo: valore == null ? '—' : formatoVoto(valore!),
              colore: coloreNumero,
              attivo: onToccaNumero != null,
              onTap: onToccaNumero,
            ),
            const SizedBox(width: 10),
            _Freccia(
              icon: Icons.remove,
              tooltip: 'Diminuisci',
              attiva: puoScendere,
              onPressed: puoScendere ? () => onPasso?.call(-1) : null,
            ),
            Expanded(
              child: SizedBox(
                height: 68,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(height: 36, child: barra),
                    if (mediaTesto != null)
                      Positioned(
                        top: 52,
                        left: 0,
                        right: 0,
                        child: Text(
                          mediaTesto,
                          key: const Key('voto-media'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF1B3A6B),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            height: 1.1,
                          ),
                        ),
                      ),
                  ],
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
      ),
    );
  }
}

class _CerchioVoto extends StatelessWidget {
  const _CerchioVoto({
    required this.testo,
    required this.colore,
    required this.attivo,
    required this.onTap,
  });

  final String testo;
  final Color colore;
  final bool attivo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chiaro = colore.computeLuminance() > 0.6;
    return Tooltip(
      message: attivo ? 'Scrivi il voto' : 'Voto',
      child: Material(
        color: colore,
        elevation: 4,
        shadowColor: colore.withValues(alpha: 0.45),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            key: const Key('voto-valore'),
            width: 68,
            height: 68,
            child: Center(
              child: Text(
                testo,
                style: TextStyle(
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: chiaro ? const Color(0xFF1A2430) : Colors.white,
                ),
              ),
            ),
          ),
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
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.zero,
        fixedSize: const Size(36, 36),
        iconSize: 18,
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
          labelText: 'Da 0,5 a 10',
          hintText: '0 toglie il voto',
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
