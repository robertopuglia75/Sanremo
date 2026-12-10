import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<void> bloccaOrizzontale() async {
  try {
    await web.window.screen.orientation.lock('landscape').toDart;
  } catch (_) {}
}

Future<void> sbloccaOrientamento() async {
  try {
    web.window.screen.orientation.unlock();
  } catch (_) {}
}
