import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'edizioni_repository.dart';
import 'partecipante.dart';

class PartecipanteModifica {
  const PartecipanteModifica({
    required this.nome,
    required this.cognome,
    required this.titolo,
    required this.testo,
    required this.url,
    this.foto,
    this.contentType,
  });

  final String nome;
  final String? cognome;
  final String titolo;
  final String? testo;
  final String? url;
  final Uint8List? foto;
  final String? contentType;
}

Future<PartecipanteModifica?> mostraSchedaPartecipante(
  BuildContext context, [
  Partecipante? partecipante,
]) {
  return showDialog<PartecipanteModifica>(
    context: context,
    builder: (context) => _SchedaPartecipante(partecipante: partecipante),
  );
}

class _SchedaPartecipante extends StatefulWidget {
  const _SchedaPartecipante({this.partecipante});

  final Partecipante? partecipante;

  @override
  State<_SchedaPartecipante> createState() => _SchedaPartecipanteState();
}

class _SchedaPartecipanteState extends State<_SchedaPartecipante> {
  final _picker = ImagePicker();
  late final TextEditingController _nome;
  late final TextEditingController _cognome;
  late final TextEditingController _titolo;
  late final TextEditingController _testo;
  late final TextEditingController _url;
  Uint8List? _foto;
  String? _tipoFoto;

  @override
  void initState() {
    super.initState();
    final partecipante = widget.partecipante;
    _nome = TextEditingController(text: partecipante?.nome ?? '');
    _cognome = TextEditingController(text: partecipante?.cognome ?? '');
    _titolo = TextEditingController(text: partecipante?.titolo ?? '');
    _testo = TextEditingController(text: partecipante?.testo ?? '');
    _url = TextEditingController(text: partecipante?.url ?? '');
  }

  @override
  void dispose() {
    _nome.dispose();
    _cognome.dispose();
    _titolo.dispose();
    _testo.dispose();
    _url.dispose();
    super.dispose();
  }

  bool get _pronto =>
      _nome.text.trim().isNotEmpty && _titolo.text.trim().isNotEmpty;

  Future<void> _scegliFoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (!mounted || file == null) return;
    final tipo = _tipo(file);
    if (tipo != 'image/jpeg' && tipo != 'image/png' && tipo != 'image/webp') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usa una foto JPG, PNG o WebP.')),
      );
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _foto = bytes;
      _tipoFoto = tipo;
    });
  }

  void _salva() {
    if (!_pronto) return;
    Navigator.pop(
      context,
      PartecipanteModifica(
        nome: _nome.text.trim(),
        cognome: _cognome.text.trim(),
        titolo: _titolo.text.trim(),
        testo: _testo.text.trim(),
        url: _url.text.trim(),
        foto: _foto,
        contentType: _tipoFoto,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.partecipante?.immaginePath;
    final url = (_foto == null && path != null && path.isNotEmpty)
        ? EdizioniRepository().urlFoto(path)
        : null;
    final larghezza = MediaQuery.sizeOf(context).width - 160;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.partecipante == null ? 'Nuovo partecipante' : 'Modifica',
      ),
      content: SizedBox(
        width: larghezza > 480 ? 480 : larghezza,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                child: InkWell(
                  onTap: _scegliFoto,
                  borderRadius: BorderRadius.circular(16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 120,
                      height: 160,
                      child: _foto != null
                          ? Image.memory(_foto!, fit: BoxFit.cover)
                          : url != null
                          ? Image.network(url, fit: BoxFit.cover)
                          : const ColoredBox(
                              color: Color(0xFF12284A),
                              child: Icon(
                                Icons.photo_library_outlined,
                                color: Colors.white70,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _scegliFoto,
                child: const Text('Scegli dalla galleria'),
              ),
              TextField(
                controller: _nome,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome'),
                onChanged: (_) => setState(() {}),
              ),
              TextField(
                controller: _cognome,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Cognome'),
              ),
              TextField(
                controller: _titolo,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Titolo'),
                onChanged: (_) => setState(() {}),
              ),
              TextField(
                controller: _testo,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Testo',
                  alignLabelWithHint: true,
                ),
              ),
              TextField(
                controller: _url,
                decoration: const InputDecoration(labelText: 'Video'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: _pronto ? _salva : null,
          child: const Text('Salva'),
        ),
      ],
    );
  }
}

String _tipo(XFile file) {
  final mime = file.mimeType;
  if (mime == 'image/jpeg' || mime == 'image/png' || mime == 'image/webp') {
    return mime!;
  }
  final name = file.name.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.webp')) return 'image/webp';
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
  return mime ?? 'application/octet-stream';
}
