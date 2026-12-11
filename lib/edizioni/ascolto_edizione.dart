import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Apre il canale e restituisce un oggetto da chiudere, oppure null.
typedef AperturaAscolto =
    Object? Function(
      int anno,
      void Function() onCambio,
      void Function() onCaduta,
    );

/// Avvisa quando i voti, i commenti o i partecipanti di un'edizione cambiano.
class AscoltoEdizione {
  AscoltoEdizione._(this._apriCanale, this._chiudiCanale);

  /// Non apre socket. Serve ai test al posto di Supabase.
  factory AscoltoEdizione.silenzioso() {
    return AscoltoEdizione._((anno, onCambio, onCaduta) => null, (_) {});
  }

  /// [apri] collega l'anno. [chiudiCanale] libera ciò che [apri] ha restituito.
  factory AscoltoEdizione.manuale({
    required AperturaAscolto apri,
    required void Function(Object canale) chiudiCanale,
  }) {
    return AscoltoEdizione._(apri, chiudiCanale);
  }

  factory AscoltoEdizione.supabase([SupabaseClient? client]) {
    var apertura = 0;
    return AscoltoEdizione._(
      (anno, onCambio, onCaduta) {
        final supabase = client ?? Supabase.instance.client;
        apertura += 1;
        return supabase
            .channel('sanremo-edizione-$anno-$apertura')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'voti',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'anno',
                value: anno,
              ),
              callback: (_) => onCambio(),
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'commenti',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'anno',
                value: anno,
              ),
              callback: (_) => onCambio(),
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'partecipanti',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'anno',
                value: anno,
              ),
              callback: (_) => onCambio(),
            )
            .subscribe((status, _) {
              if (status == RealtimeSubscribeStatus.channelError ||
                  status == RealtimeSubscribeStatus.timedOut) {
                onCaduta();
              }
            });
      },
      (canale) {
        final supabase = client ?? Supabase.instance.client;
        supabase.removeChannel(canale as RealtimeChannel);
      },
    );
  }

  final AperturaAscolto _apriCanale;
  final void Function(Object canale) _chiudiCanale;

  static const _pausaCaduta = Duration(seconds: 2);

  int? _anno;
  void Function()? _onCambio;
  Object? _canale;
  Timer? _riprova;
  var _generazione = 0;
  var _aperto = false;

  void ascolta(int anno, void Function() onCambio) {
    if (_aperto && _anno == anno) return;
    _chiudiCanaleAttivo();
    _anno = anno;
    _onCambio = onCambio;
    _aperto = true;
    _apri();
  }

  void chiudi() {
    _aperto = false;
    _anno = null;
    _onCambio = null;
    _chiudiCanaleAttivo();
  }

  void _apri() {
    final anno = _anno;
    final onCambio = _onCambio;
    if (anno == null || onCambio == null) return;
    final generazione = _generazione;
    _canale = _apriCanale(
      anno,
      () {
        if (generazione != _generazione) return;
        _onCambio?.call();
      },
      () {
        if (generazione != _generazione || !_aperto) return;
        _riprova?.cancel();
        _riprova = Timer(_pausaCaduta, () {
          if (generazione != _generazione || !_aperto) return;
          _generazione++;
          final vecchio = _canale;
          _canale = null;
          if (vecchio != null) _chiudiCanale(vecchio);
          _apri();
        });
      },
    );
  }

  void _chiudiCanaleAttivo() {
    _generazione++;
    _riprova?.cancel();
    _riprova = null;
    final canale = _canale;
    _canale = null;
    if (canale != null) _chiudiCanale(canale);
  }
}
