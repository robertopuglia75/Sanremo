import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utenti/utente.dart';
import '../utenti/utenti_repository.dart';
import 'commento.dart';

class ChatScheda extends StatefulWidget {
  const ChatScheda({
    super.key,
    required this.larghezza,
    required this.maxAltezza,
    required this.commenti,
    required this.utenteId,
    required this.puoScrivere,
    required this.onInvia,
  });

  final double larghezza;
  final double maxAltezza;
  final List<Commento> commenti;
  final String utenteId;
  final bool puoScrivere;
  final Future<void> Function(String testo)? onInvia;

  @override
  State<ChatScheda> createState() => _ChatSchedaState();
}

class _ChatSchedaState extends State<ChatScheda> {
  final _bozza = TextEditingController();
  final _focus = FocusNode();
  var _occupato = false;

  @override
  void dispose() {
    _bozza.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _invia() async {
    final invia = widget.onInvia;
    final testo = _bozza.text.trim();
    if (invia == null || testo.isEmpty || _occupato) return;
    setState(() => _occupato = true);
    try {
      await invia(testo);
      if (!mounted) return;
      _bozza.clear();
    } catch (_) {
      // Il genitore mostra l'errore e la bozza resta.
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stretta = widget.larghezza < 200;
    final ordinati = commentiInOrdine(widget.commenti);
    final raggioAvatar = stretta ? 11.0 : 13.0;
    final font = stretta ? 12.0 : 13.5;
    final maxBolla = math.max(72.0, widget.larghezza - raggioAvatar * 2 - 40);
    return SizedBox(
      key: const Key('chat'),
      width: widget.larghezza,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxAltezza),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0x55F0CC4A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x88F0CC4A)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const riservaCampo = 48.0;
                final maxLista = math.max(
                  0.0,
                  constraints.maxHeight -
                      (widget.puoScrivere ? riservaCampo : 0),
                );
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (ordinati.isNotEmpty)
                      ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: maxLista),
                        child: ListView(
                          key: const Key('chat-messaggi'),
                          shrinkWrap: true,
                          reverse: true,
                          padding: EdgeInsets.zero,
                          children: [
                            for (final commento in ordinati.reversed)
                              _Bolla(
                                commento: commento,
                                mio: commento.utenteId == widget.utenteId,
                                raggioAvatar: raggioAvatar,
                                font: font,
                                maxBolla: maxBolla,
                              ),
                          ],
                        ),
                      )
                    else if (!widget.puoScrivere)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Nessun messaggio',
                          style: TextStyle(
                            color: Color(0xFF5C6570),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    if (widget.puoScrivere)
                      _Compositore(
                        controller: _bozza,
                        focus: _focus,
                        occupato: _occupato,
                        font: font,
                        stretta: stretta,
                        onChanged: () => setState(() {}),
                        onInvia: _bozza.text.trim().isEmpty || _occupato
                            ? null
                            : _invia,
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Compositore extends StatelessWidget {
  const _Compositore({
    required this.controller,
    required this.focus,
    required this.occupato,
    required this.font,
    required this.stretta,
    required this.onChanged,
    required this.onInvia,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final bool occupato;
  final double font;
  final bool stretta;
  final VoidCallback onChanged;
  final VoidCallback? onInvia;

  @override
  Widget build(BuildContext context) {
    final pronto = onInvia != null;
    final lato = stretta ? 30.0 : 34.0;
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('commento-testo'),
            controller: controller,
            focusNode: focus,
            enabled: !occupato,
            minLines: 1,
            maxLines: 3,
            maxLength: 1000,
            textInputAction: TextInputAction.send,
            style: TextStyle(fontSize: font, height: 1.25),
            decoration: InputDecoration(
              hintText: 'Messaggio',
              isDense: true,
              filled: true,
              fillColor: const Color(0xF2FFFFFF),
              counterText: '',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (_) => onChanged(),
            onSubmitted: (_) => onInvia?.call(),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: pronto ? 'Invia' : 'Scrivi',
          onPressed: occupato
              ? null
              : pronto
              ? onInvia
              : () => focus.requestFocus(),
          icon: Icon(pronto ? Icons.send_rounded : Icons.add_rounded),
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFF1B3A6B),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFF1B3A6B),
            disabledForegroundColor: Colors.white,
            fixedSize: Size(lato, lato),
            iconSize: stretta ? 18 : 20,
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }
}

class _Bolla extends StatelessWidget {
  const _Bolla({
    required this.commento,
    required this.mio,
    required this.raggioAvatar,
    required this.font,
    required this.maxBolla,
  });

  final Commento commento;
  final bool mio;
  final double raggioAvatar;
  final double font;
  final double maxBolla;

  @override
  Widget build(BuildContext context) {
    final nome = commento.nome?.trim();
    final etichetta = nome == null || nome.isEmpty ? '—' : nome;
    final iniziale = etichetta == '—'
        ? '?'
        : etichetta.substring(0, 1).toUpperCase();
    final bolla = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxBolla),
      child: Align(
        alignment: mio ? Alignment.centerRight : Alignment.centerLeft,
        child: DecoratedBox(
          key: Key('bolla-${commento.id}'),
          decoration: BoxDecoration(
            color: mio ? const Color(0xFFD8EEDD) : const Color(0xFFF7FFFB),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(12),
              topRight: const Radius.circular(12),
              bottomLeft: Radius.circular(mio ? 12 : 3),
              bottomRight: Radius.circular(mio ? 3 : 12),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!mio)
                  Text(
                    etichetta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF1B3A6B),
                      fontSize: 10,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                Text(
                  commento.testo,
                  style: TextStyle(
                    color: const Color(0xFF243044),
                    fontSize: font,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final avatar = _Avatar(
      key: Key('avatar-${commento.id}'),
      raggio: raggioAvatar,
      iniziale: iniziale,
      path: commento.immaginePath,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        mainAxisAlignment: mio
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: mio
            ? [bolla, const SizedBox(width: 4), avatar]
            : [avatar, const SizedBox(width: 4), bolla],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    super.key,
    required this.raggio,
    required this.iniziale,
    required this.path,
  });

  final double raggio;
  final String iniziale;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final vuoto = path == null || path!.isEmpty;
    final url = vuoto
        ? null
        : UtentiRepository().urlDi(
            Utente(id: '', nome: '', immaginePath: path, amministratore: false),
          );
    return CircleAvatar(
      radius: raggio,
      backgroundColor: const Color(0xFF1B3A6B),
      foregroundImage: url == null ? null : NetworkImage(url),
      child: Text(
        iniziale,
        style: TextStyle(
          color: Colors.white,
          fontSize: raggio,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
