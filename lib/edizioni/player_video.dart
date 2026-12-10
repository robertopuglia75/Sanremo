import 'package:flutter/widgets.dart';

import 'player_video_mobile.dart'
    if (dart.library.ui_web) 'player_video_web.dart';

Widget playerVideo(String videoId) => costruisciPlayerVideo(videoId);
