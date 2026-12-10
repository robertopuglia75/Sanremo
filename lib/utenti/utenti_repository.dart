import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'utente.dart';

class UtentiRepository {
  UtentiRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const bucket = 'avatars';

  Future<List<Utente>> elenco() async {
    final rows = await _client.from('utenti').select().order('nome');
    return [
      for (final row in rows) Utente.fromMap(Map<String, dynamic>.from(row)),
    ];
  }

  Future<Utente> crea({
    required String nome,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final path =
        '${DateTime.now().microsecondsSinceEpoch}.${_estensione(contentType)}';
    await _client.storage.from(bucket).uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType),
    );
    try {
      final row = await _client
          .from('utenti')
          .insert({'nome': nome.trim(), 'immagine_path': path})
          .select()
          .single();
      return Utente.fromMap(Map<String, dynamic>.from(row));
    } catch (_) {
      try {
        await _client.storage.from(bucket).remove([path]);
      } catch (_) {}
      rethrow;
    }
  }

  Future<Utente> aggiornaNome(Utente utente, String nome) async {
    final row = await _client
        .from('utenti')
        .update({'nome': nome.trim()})
        .eq('id', utente.id)
        .select()
        .single();
    return Utente.fromMap(Map<String, dynamic>.from(row));
  }

  Future<Utente> salvaImmagine({
    required Utente utente,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final path =
        '${utente.id}/${DateTime.now().millisecondsSinceEpoch}.${_estensione(contentType)}';
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType),
        );
    final previous = utente.immaginePath;
    final row = await _client
        .from('utenti')
        .update({'immagine_path': path})
        .eq('id', utente.id)
        .select()
        .single();
    if (previous != null && previous.isNotEmpty && previous != path) {
      try {
        await _client.storage.from(bucket).remove([previous]);
      } catch (_) {}
    }
    return Utente.fromMap(Map<String, dynamic>.from(row));
  }

  String? urlDi(Utente utente) {
    final path = utente.immaginePath;
    if (path == null || path.isEmpty) return null;
    return _client.storage.from(bucket).getPublicUrl(path);
  }
}

String _estensione(String contentType) {
  return switch (contentType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => 'jpg',
  };
}
