import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

final _registrati = <String>{};

Widget costruisciPlayerVideo(String videoId) {
  final tipo = 'sanremo-youtube-$videoId';
  if (_registrati.add(tipo)) {
    ui_web.platformViewRegistry.registerViewFactory(tipo, (int viewId) {
      return web.HTMLIFrameElement()
        ..src = 'https://www.youtube.com/embed/$videoId?rel=0&playsinline=1'
        ..referrerPolicy = 'strict-origin-when-cross-origin'
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allow =
            'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share'
        ..allowFullscreen = true
        ..title = 'Videoclip';
    });
  }
  return HtmlElementView(viewType: tipo);
}
