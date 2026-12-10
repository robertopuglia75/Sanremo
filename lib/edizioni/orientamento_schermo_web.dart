import 'dart:js_interop';

import 'package:web/web.dart' as web;

var _schermoIntero = false;

Future<void> bloccaOrizzontale() async {
  try {
    if (web.document.fullscreenElement == null) {
      await web.document.documentElement?.requestFullscreen().toDart;
      _schermoIntero = web.document.fullscreenElement != null;
    }
  } catch (_) {}
  try {
    await web.window.screen.orientation.lock('landscape').toDart;
  } catch (_) {}
}

Future<void> sbloccaOrientamento() async {
  try {
    web.window.screen.orientation.unlock();
  } catch (_) {}
  if (!_schermoIntero) return;
  _schermoIntero = false;
  try {
    await web.document.exitFullscreen().toDart;
  } catch (_) {}
}
