import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

Widget costruisciPlayerVideo(String videoId) {
  return _PlayerNativo(videoId: videoId);
}

class _PlayerNativo extends StatefulWidget {
  const _PlayerNativo({required this.videoId});

  final String videoId;

  @override
  State<_PlayerNativo> createState() => _PlayerNativoState();
}

class _PlayerNativoState extends State<_PlayerNativo> {
  late final YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: true,
        strictRelatedVideos: true,
        interfaceLanguage: 'it',
      ),
    );
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayer(
      controller: _controller,
      aspectRatio: 16 / 9,
      enableFullScreenOnVerticalDrag: false,
    );
  }
}
