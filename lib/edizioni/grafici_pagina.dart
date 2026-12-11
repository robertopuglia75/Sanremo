import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'classifica.dart';
import 'edizione_scope.dart';
import 'edizioni_repository.dart';
import 'partecipante.dart';
import 'partecipante_pagina.dart';

enum _Vista { generale, ponderata, personale }

/// Classifiche dell'edizione. Altre sezioni dei grafici arriveranno dopo.
class GraficiPagina extends StatefulWidget {
  const GraficiPagina({
    super.key,
    required this.utenteId,
    required this.nomeUtente,
  });

  final String utenteId;
  final String nomeUtente;

  @override
  State<GraficiPagina> createState() => _GraficiPaginaState();
}

class _GraficiPaginaState extends State<GraficiPagina> {
  var _vista = _Vista.generale;
  String? _giudiceId;

  void _apri(Partecipante partecipante) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PartecipantePagina(
          partecipanteId: partecipante.id,
          utenteId: widget.utenteId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = EdizioneScope.maybeOf(context);
    return ListenableBuilder(
      listenable: controller ?? Listenable.merge(const []),
      builder: (context, _) {
        final dati = controller?.dati;
        final partecipanti = dati?.partecipanti ?? const <Partecipante>[];
        final giudici = giudiciEdizione(
          partecipanti,
          utenteId: widget.utenteId,
          nomeUtente: widget.nomeUtente,
        );
        final giudiceId = _giudiceScelto(giudici);
        final voci = _voci(partecipanti, giudiceId);
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF6E8), Color(0xFFE7EEF8), Color(0xFFF7F1E7)],
            ),
          ),
          child: Stack(
            children: [
              const Positioned(
                top: -30,
                right: -20,
                child: _Chiazza(colore: Color(0x55E4C36A), diametro: 180),
              ),
              const Positioned(
                top: 120,
                left: -40,
                child: _Chiazza(colore: Color(0x331B3A6B), diametro: 140),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: _Sezioni()),
                        const SizedBox(height: 6),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFD9D3C7),
                        ),
                        const SizedBox(height: 8),
                        _Viste(
                          vista: _vista,
                          onScelta: (vista) => setState(() => _vista = vista),
                        ),
                        if (_vista == _Vista.personale) ...[
                          const SizedBox(height: 8),
                          _Giudici(
                            giudici: giudici,
                            scelto: giudiceId,
                            onScelta: (id) => setState(() => _giudiceId = id),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _Elenco(
                      voci: voci,
                      vuoto: _vista == _Vista.personale && giudici.isEmpty,
                      contaVoti: _vista != _Vista.personale,
                      onTap: _apri,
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

  String? _giudiceScelto(List<Giudice> giudici) {
    if (giudici.isEmpty) return null;
    for (final giudice in giudici) {
      if (giudice.id == _giudiceId) return giudice.id;
    }
    return giudici.first.id;
  }

  List<VoceClassifica> _voci(
    List<Partecipante> partecipanti,
    String? giudiceId,
  ) {
    return switch (_vista) {
      _Vista.generale => vociClassifica(partecipanti, (p) => p.media),
      _Vista.ponderata => vociClassifica(
        partecipanti,
        (p) => mediaPonderata(p.voti.map((voto) => voto.valore)),
      ),
      _Vista.personale => vociClassifica(
        partecipanti,
        (p) => giudiceId == null ? null : p.votoDi(giudiceId),
      ),
    };
  }
}

class _Sezioni extends StatelessWidget {
  const _Sezioni();

  @override
  Widget build(BuildContext context) {
    return const _VoceSezione(etichetta: 'Classifiche');
  }
}

/// Sezione dei grafici: rettangolo con la riga sotto, non una pillola.
class _VoceSezione extends StatelessWidget {
  const _VoceSezione({required this.etichetta});

  final String etichetta;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE4C36A), width: 3)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 5),
        child: Text(
          etichetta,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: Color(0xFF1B3A6B),
          ),
        ),
      ),
    );
  }
}

class _Viste extends StatelessWidget {
  const _Viste({required this.vista, required this.onScelta});

  final _Vista vista;
  final ValueChanged<_Vista> onScelta;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        _Pillola(
          etichetta: 'Generale',
          scelta: vista == _Vista.generale,
          colore: const Color(0xFF1F8A4C),
          onTap: () => onScelta(_Vista.generale),
        ),
        _Pillola(
          etichetta: 'Ponderata',
          scelta: vista == _Vista.ponderata,
          colore: const Color(0xFFC47B12),
          onTap: () => onScelta(_Vista.ponderata),
        ),
        _Pillola(
          etichetta: 'Per utente',
          scelta: vista == _Vista.personale,
          colore: const Color(0xFF1B3A6B),
          onTap: () => onScelta(_Vista.personale),
        ),
      ],
    );
  }
}

class _Pillola extends StatelessWidget {
  const _Pillola({
    required this.etichetta,
    required this.scelta,
    required this.colore,
    this.onTap,
  });

  final String etichetta;
  final bool scelta;
  final Color colore;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: scelta ? colore : Colors.white,
      elevation: scelta ? 3 : 1,
      shadowColor: colore.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            etichetta,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: scelta ? Colors.white : colore,
            ),
          ),
        ),
      ),
    );
  }
}

class _Giudici extends StatelessWidget {
  const _Giudici({
    required this.giudici,
    required this.scelto,
    required this.onScelta,
  });

  final List<Giudice> giudici;
  final String? scelto;
  final ValueChanged<String> onScelta;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF7F4FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD9D0E6)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Utente',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: Color(0xFF5C3D8F),
              ),
            ),
            const SizedBox(height: 8),
            if (giudici.isEmpty)
              const Text(
                'Nessuno ha ancora votato.',
                style: TextStyle(color: Color(0xFF5C6B80)),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final giudice in giudici)
                    _VoceUtente(
                      nome: giudice.nome,
                      scelta: giudice.id == scelto,
                      onTap: () => onScelta(giudice.id),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _VoceUtente extends StatelessWidget {
  const _VoceUtente({
    required this.nome,
    required this.scelta,
    required this.onTap,
  });

  final String nome;
  final bool scelta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const viola = Color(0xFF5C3D8F);
    const forma = BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      side: BorderSide(color: viola),
    );
    return Material(
      color: scelta ? viola : Colors.white,
      shape: forma,
      child: InkWell(
        onTap: onTap,
        customBorder: forma,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            nome,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: scelta ? Colors.white : viola,
            ),
          ),
        ),
      ),
    );
  }
}

class _Elenco extends StatelessWidget {
  const _Elenco({
    required this.voci,
    required this.vuoto,
    required this.contaVoti,
    required this.onTap,
  });

  final List<VoceClassifica> voci;
  final bool vuoto;
  final bool contaVoti;
  final ValueChanged<Partecipante> onTap;

  @override
  Widget build(BuildContext context) {
    if (vuoto || voci.isEmpty) {
      return const Center(
        child: Text(
          'Non c\'è ancora una classifica.',
          style: TextStyle(color: Color(0xFF5C6B80), fontSize: 15),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final telefono = constraints.maxWidth < 600;
        final meta = (voci.length / 2).ceil();
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
          child: telefono
              ? _Colonna(voci: voci, contaVoti: contaVoti, onTap: onTap)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Colonna(
                        voci: voci.sublist(0, meta),
                        contaVoti: contaVoti,
                        onTap: onTap,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Colonna(
                        voci: voci.sublist(meta),
                        contaVoti: contaVoti,
                        onTap: onTap,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _Colonna extends StatelessWidget {
  const _Colonna({
    required this.voci,
    required this.contaVoti,
    required this.onTap,
  });

  final List<VoceClassifica> voci;
  final bool contaVoti;
  final ValueChanged<Partecipante> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < voci.length; index++)
          Padding(
            padding: EdgeInsets.only(bottom: index == voci.length - 1 ? 0 : 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return _RigaClassifica(
                  voce: voci[index],
                  contaVoti: contaVoti,
                  misure: _misure(constraints.maxWidth),
                  onTap: () => onTap(voci[index].partecipante),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _Taglio {
  const _Taglio({
    required this.padV,
    required this.raggio,
    required this.medaglia,
    required this.medagliaForte,
  });

  final double padV;
  final double raggio;
  final Color? medaglia;
  final Color? medagliaForte;
}

const _oro = Color(0xFFFFC107);
const _oroForte = Color(0xFFE08A00);
const _argento = Color(0xFFB0BEC5);
const _argentoForte = Color(0xFF78909C);
const _bronzo = Color(0xFFD4A373);
const _bronzoForte = Color(0xFFA67C52);

_Taglio _taglio(int? posto) {
  final Color? medaglia;
  final Color? forte;
  switch (posto) {
    case 1:
      medaglia = _oro;
      forte = _oroForte;
    case 2:
      medaglia = _argento;
      forte = _argentoForte;
    case 3:
      medaglia = _bronzo;
      forte = _bronzoForte;
    default:
      medaglia = null;
      forte = null;
  }
  return _Taglio(
    padV: 12,
    raggio: 16,
    medaglia: medaglia,
    medagliaForte: forte,
  );
}

class _Misure {
  const _Misure({
    required this.stella,
    required this.avatar,
    required this.voto,
    required this.titolo,
    required this.artista,
    required this.pad,
    required this.gap,
  });

  final double stella;
  final double avatar;
  final double voto;
  final double titolo;
  final double artista;
  final double pad;
  final double gap;

  double get altezza {
    final righe = titolo * 1.05 * 2 + gap / 2 + artista * 1.05 * 2 + 4;
    return math.max(righe, math.max(stella, math.max(avatar, voto)));
  }
}

/// Su una colonna stretta le parole tengono metà card. Stella e voto
/// restano i più grandi che ci stanno, e il numero del voto riempie il tondo.
_Misure _misure(double larga) {
  if (larga >= 260) {
    return const _Misure(
      stella: 62,
      avatar: 66,
      voto: 58,
      titolo: 17,
      artista: 12,
      pad: 10,
      gap: 8,
    );
  }
  final pad = 6.0;
  final gap = 4.0;
  final utile = math.max(0.0, larga - pad * 2 - gap * 3);
  final parole = utile * 0.5;
  final icone = utile - parole;
  return _Misure(
    stella: icone * 0.34,
    avatar: icone * 0.30,
    voto: icone * 0.36,
    titolo: 13,
    artista: 11,
    pad: pad,
    gap: gap,
  );
}

class _RigaClassifica extends StatelessWidget {
  const _RigaClassifica({
    required this.voce,
    required this.contaVoti,
    required this.misure,
    required this.onTap,
  });

  final VoceClassifica voce;
  final bool contaVoti;
  final _Misure misure;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final taglio = _taglio(voce.posto);
    final medaglia = taglio.medaglia;
    final voti = voce.partecipante.voti.length;
    final dettaglio = !contaVoti || voti == 0
        ? voce.partecipante.autore
        : '${voce.partecipante.autore} · $voti ${voti == 1 ? 'voto' : 'voti'}';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(taglio.raggio),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(taglio.raggio),
            gradient: medaglia == null
                ? null
                : LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [medaglia.withValues(alpha: 0.28), Colors.white],
                  ),
            color: medaglia == null
                ? Colors.white.withValues(alpha: 0.92)
                : null,
            border: Border.all(
              color:
                  medaglia?.withValues(alpha: 0.55) ?? const Color(0xFFE4E0D6),
            ),
            boxShadow: [
              BoxShadow(
                color:
                    medaglia?.withValues(alpha: 0.2) ?? const Color(0x14101820),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: misure.pad,
              vertical: taglio.padV,
            ),
            child: Row(
              children: [
                _StellaPosto(
                  posto: voce.posto,
                  lato: misure.stella,
                  medaglia: medaglia,
                  forte: taglio.medagliaForte,
                ),
                SizedBox(width: misure.gap),
                _Avatar(
                  nome: voce.partecipante.autore,
                  url: _url(voce.partecipante),
                  size: misure.avatar,
                  bordo: medaglia,
                ),
                SizedBox(width: misure.gap),
                Expanded(
                  child: SizedBox(
                    height: misure.altezza,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          voce.partecipante.titolo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: misure.titolo,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1B3A6B),
                          ),
                        ),
                        SizedBox(height: misure.gap / 2),
                        Text(
                          dettaglio,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: misure.artista,
                            height: 1.05,
                            color: const Color(0xFF5C6B80),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: misure.gap),
                _Punteggio(valore: voce.punteggio, diametro: misure.voto),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _url(Partecipante partecipante) {
    final path = partecipante.immaginePath;
    if (path == null || path.isEmpty) return null;
    return EdizioniRepository().urlFoto(path);
  }
}

class _StellaPosto extends StatelessWidget {
  const _StellaPosto({
    required this.posto,
    required this.lato,
    required this.medaglia,
    required this.forte,
  });

  final int? posto;
  final double lato;
  final Color? medaglia;
  final Color? forte;

  @override
  Widget build(BuildContext context) {
    final colore = medaglia ?? const Color(0xFFD5DCE8);
    final etichetta = posto == null ? '–' : '$posto';
    final font = lato * (etichetta.length > 1 ? 0.28 : 0.4);
    return SizedBox(
      width: lato,
      height: lato,
      child: CustomPaint(
        painter: _PittoreStella(colore: colore, forte: forte),
        child: Center(
          child: Text(
            etichetta,
            style: TextStyle(
              fontSize: etichetta.length > 1 ? font * 0.72 : font,
              fontWeight: FontWeight.w900,
              height: 1,
              color: medaglia == null ? const Color(0xFF1B3A6B) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _PittoreStella extends CustomPainter {
  const _PittoreStella({required this.colore, required this.forte});

  final Color colore;
  final Color? forte;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _tracciaStella(size);
    canvas.drawPath(
      path.shift(const Offset(0, 2)),
      Paint()
        ..color = colore.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    final paint = Paint();
    if (forte != null) {
      paint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colore, forte!],
      ).createShader(Offset.zero & size);
    } else {
      paint.color = colore;
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PittoreStella oldDelegate) {
    return oldDelegate.colore != colore || oldDelegate.forte != forte;
  }
}

Path _tracciaStella(Size size) {
  final path = Path();
  final centro = size.center(Offset.zero);
  final esterno = size.shortestSide / 2;
  final interno = esterno * 0.48;
  const punte = 5;
  for (var i = 0; i < punte * 2; i++) {
    final raggio = i.isEven ? esterno : interno;
    final angolo = -math.pi / 2 + i * math.pi / punte;
    final punto = centro + Offset(math.cos(angolo), math.sin(angolo)) * raggio;
    if (i == 0) {
      path.moveTo(punto.dx, punto.dy);
    } else {
      path.lineTo(punto.dx, punto.dy);
    }
  }
  path.close();
  return path;
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.nome,
    required this.url,
    required this.size,
    required this.bordo,
  });

  final String nome;
  final String? url;
  final double size;
  final Color? bordo;

  @override
  Widget build(BuildContext context) {
    final iniziale = nome.trim().isEmpty ? '?' : nome.trim()[0].toUpperCase();
    final tinta = bordo ?? const Color(0xFF1B3A6B);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: tinta.withValues(alpha: 0.85),
          width: bordo == null ? 0 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: tinta.withValues(alpha: 0.28),
            blurRadius: bordo == null ? 6 : 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: url == null
            ? _Iniziale(iniziale: iniziale, size: size, colore: tinta)
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _Iniziale(iniziale: iniziale, size: size, colore: tinta),
              ),
      ),
    );
  }
}

class _Iniziale extends StatelessWidget {
  const _Iniziale({
    required this.iniziale,
    required this.size,
    required this.colore,
  });

  final String iniziale;
  final double size;
  final Color colore;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colore, colore.withValues(alpha: 0.65)],
        ),
      ),
      child: Center(
        child: Text(
          iniziale,
          style: TextStyle(
            fontSize: size * 0.38,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _Punteggio extends StatelessWidget {
  const _Punteggio({required this.valore, required this.diametro});

  final double? valore;
  final double diametro;

  @override
  Widget build(BuildContext context) {
    final colore = valore == null
        ? const Color(0xFF8B95A3)
        : coloreVoto(valore!);
    final chiaro = colore.computeLuminance() > 0.6;
    final testo = valore == null ? '—' : formatoPunteggio(valore!);
    return Container(
      width: diametro,
      height: diametro,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: diametro * 0.12),
      decoration: BoxDecoration(
        color: valore == null ? const Color(0xFFE7ECF4) : colore,
        shape: BoxShape.circle,
        boxShadow: valore == null
            ? null
            : [
                BoxShadow(
                  color: colore.withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          testo,
          style: TextStyle(
            fontSize: diametro * 0.46,
            fontWeight: FontWeight.w800,
            height: 1,
            color: valore == null
                ? const Color(0xFF5C6B80)
                : (chiaro ? const Color(0xFF1A2430) : Colors.white),
          ),
        ),
      ),
    );
  }
}

class _Chiazza extends StatelessWidget {
  const _Chiazza({required this.colore, required this.diametro});

  final Color colore;
  final double diametro;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: diametro,
        height: diametro,
        decoration: BoxDecoration(shape: BoxShape.circle, color: colore),
      ),
    );
  }
}
