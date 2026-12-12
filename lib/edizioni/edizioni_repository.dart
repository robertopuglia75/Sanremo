import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'edizione.dart';
import 'edizione_dati.dart';
import 'commento.dart';
import 'partecipante.dart';
import 'voto.dart';

class EdizioniRepository {
  EdizioniRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const bucketFoto = 'partecipanti';

  /// Select unico di [carica]. Ogni tabella legata all'edizione si aggiunge
  /// qui e in [EdizioneDati]: al cambio edizione si ricarica tutto il blocco.
  static const blocco =
      'anno, descrizione, corrente, partecipanti(*, voti(*, utenti(nome)), commenti(*, utenti(nome, immagine_path)))';

  Future<List<Edizione>> elenco() async {
    final rows = await _client
        .from('edizioni')
        .select()
        .order('anno', ascending: false);
    return [
      for (final row in rows) Edizione.fromMap(Map<String, dynamic>.from(row)),
    ];
  }

  Future<EdizioneDati> carica(int anno) async {
    final row = await _client
        .from('edizioni')
        .select(blocco)
        .eq('anno', anno)
        .single();
    return EdizioneDati.fromMap(Map<String, dynamic>.from(row));
  }

  String? urlFoto(String? path) {
    if (path == null || path.isEmpty) return null;
    return _client.storage.from(bucketFoto).getPublicUrl(path);
  }

  /// Nuova riga per l'edizione [anno]. La foto, se c'è, usa l'id appena creato.
  /// Poi l'ordine di uscita mette il nuovo cantante in fondo.
  Future<void> inserisci({
    required int anno,
    required String nome,
    required String? cognome,
    required String titolo,
    required String? testo,
    required String? url,
    Uint8List? foto,
    String? contentType,
    required List<int> idsPrima,
  }) async {
    final row = await _client
        .from('partecipanti')
        .insert({
          'anno': anno,
          'nome': nome.trim(),
          'cognome': _vuoto(cognome),
          'titolo': titolo.trim(),
          'testo': _vuoto(testo),
          'url': _vuoto(url),
        })
        .select('id')
        .single();
    final id = (Map<String, dynamic>.from(row)['id'] as num).toInt();
    if (foto != null) {
      final path =
          '$id/${DateTime.now().millisecondsSinceEpoch}.${_estensione(contentType)}';
      try {
        await _client.storage
            .from(bucketFoto)
            .uploadBinary(
              path,
              foto,
              fileOptions: FileOptions(
                contentType: contentType ?? 'image/jpeg',
              ),
            );
        await _client
            .from('partecipanti')
            .update({'immagine_path': path})
            .eq('id', id);
      } catch (_) {
        try {
          await _client.storage.from(bucketFoto).remove([path]);
        } catch (_) {}
        try {
          await _client.from('partecipanti').delete().eq('id', id);
        } catch (_) {}
        rethrow;
      }
    }
    await riordina(anno, [...idsPrima, id]);
  }

  Future<void> aggiorna({
    required Partecipante partecipante,
    required String nome,
    required String? cognome,
    required String titolo,
    required String? testo,
    required String? url,
    Uint8List? foto,
    String? contentType,
  }) async {
    var path = partecipante.immaginePath;
    String? precedente;
    if (foto != null) {
      precedente = path;
      path =
          '${partecipante.id}/${DateTime.now().millisecondsSinceEpoch}.${_estensione(contentType)}';
      await _client.storage
          .from(bucketFoto)
          .uploadBinary(
            path,
            foto,
            fileOptions: FileOptions(contentType: contentType ?? 'image/jpeg'),
          );
    }
    try {
      await _client
          .from('partecipanti')
          .update({
            'nome': nome.trim(),
            'cognome': _vuoto(cognome),
            'titolo': titolo.trim(),
            'testo': _vuoto(testo),
            'url': _vuoto(url),
            'immagine_path': path,
            // storia non si tocca: una modifica di nome o testo non la cancella.
          })
          .eq('id', partecipante.id);
    } catch (_) {
      if (foto != null && path != null) {
        try {
          await _client.storage.from(bucketFoto).remove([path]);
        } catch (_) {}
      }
      rethrow;
    }
    if (precedente != null && precedente.isNotEmpty && precedente != path) {
      try {
        await _client.storage.from(bucketFoto).remove([precedente]);
      } catch (_) {}
    }
  }

  /// Cancella la riga. I voti, quando esisteranno, li porta via la cascata.
  /// La foto va tolta dallo storage, che non segue la foreign key.
  Future<void> elimina(Partecipante partecipante) async {
    await _client.from('partecipanti').delete().eq('id', partecipante.id);
    final path = partecipante.immaginePath;
    if (path != null && path.isNotEmpty) {
      try {
        await _client.storage.from(bucketFoto).remove([path]);
      } catch (_) {}
    }
    final restanti = await _client
        .from('partecipanti')
        .select('id, ordine')
        .eq('anno', partecipante.anno);
    final righe =
        [for (final riga in restanti) Map<String, dynamic>.from(riga as Map)]
          ..sort((a, b) {
            final ordineA = (a['ordine'] as num?)?.toInt();
            final ordineB = (b['ordine'] as num?)?.toInt();
            if (ordineA == null && ordineB == null) {
              return (a['id'] as num).compareTo(b['id'] as num);
            }
            if (ordineA == null) return 1;
            if (ordineB == null) return -1;
            final perOrdine = ordineA.compareTo(ordineB);
            if (perOrdine != 0) return perOrdine;
            return (a['id'] as num).compareTo(b['id'] as num);
          });
    await riordina(partecipante.anno, [
      for (final riga in righe) (riga['id'] as num).toInt(),
    ]);
  }

  /// Un solo voto per utente e partecipante: se c'è già, lo sostituisce.
  /// Lo 0 non è un punteggio: cancella il voto, se c'era.
  Future<Voto?> salvaVoto({
    required int partecipanteId,
    required int anno,
    required String utenteId,
    required double valore,
  }) async {
    if (mezziVoto(valore) <= 0) {
      await _client
          .from('voti')
          .delete()
          .eq('partecipante_id', partecipanteId)
          .eq('utente_id', utenteId);
      return null;
    }
    final row = await _client
        .from('voti')
        .upsert({
          'partecipante_id': partecipanteId,
          'anno': anno,
          'utente_id': utenteId,
          'voto': valore,
        }, onConflict: 'partecipante_id,utente_id')
        .select('id, partecipante_id, anno, utente_id, voto, utenti(nome)')
        .single();
    return Voto.fromMap(Map<String, dynamic>.from(row));
  }

  Future<Commento> salvaCommento({
    required int partecipanteId,
    required int anno,
    required String utenteId,
    required String testo,
  }) async {
    final row = await _client
        .from('commenti')
        .insert({
          'partecipante_id': partecipanteId,
          'anno': anno,
          'utente_id': utenteId,
          'testo': testo.trim(),
        })
        .select(
          'id, partecipante_id, anno, utente_id, testo, creato_il, utenti(nome, immagine_path)',
        )
        .single();
    return Commento.fromMap(Map<String, dynamic>.from(row));
  }

  /// [idsInOrdine] è l'ordine di uscita, dal primo all'ultimo.
  Future<void> riordina(int anno, List<int> idsInOrdine) async {
    await _client
        .from('partecipanti')
        .update({'ordine': null})
        .eq('anno', anno);
    for (var i = 0; i < idsInOrdine.length; i++) {
      await _client
          .from('partecipanti')
          .update({'ordine': i + 1})
          .eq('id', idsInOrdine[i])
          .eq('anno', anno);
    }
  }
}

String? _vuoto(String? valore) {
  final testo = valore?.trim();
  if (testo == null || testo.isEmpty) return null;
  return testo;
}

String _estensione(String? contentType) {
  return switch (contentType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => 'jpg',
  };
}
