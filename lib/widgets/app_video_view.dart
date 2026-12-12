import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '/data/models/content_item.dart';
import 'app_exercise_thumb.dart';
import 'app_icon.dart';

/// Looping video that plays while [isActive]. Tap to pause or resume.
class AppVideoView extends StatefulWidget {
  final ContentItem item;
  final bool isActive;
  final bool muted;

  /// Fill the space and crop, instead of showing the whole frame.
  final bool cover;

  const AppVideoView({
    super.key,
    required this.item,
    this.isActive = true,
    this.muted = false,
    this.cover = false,
  });

  @override
  State<AppVideoView> createState() => _AppVideoViewState();
}

class _AppVideoViewState extends State<AppVideoView> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _failed = false;
  bool _pausedByUser = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uri = Uri.tryParse(widget.item.fileUrl);
    if (uri == null || !uri.hasScheme) {
      setState(() => _failed = true);
      return;
    }
    final controller = VideoPlayerController.networkUrl(uri);
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted) return;
      setState(() => _ready = true);
      _sync();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _sync() {
    final controller = _controller;
    if (!_ready || controller == null) return;
    controller.setVolume(widget.muted ? 0 : 1);
    widget.isActive && !_pausedByUser ? controller.play() : controller.pause();
  }

  @override
  void didUpdateWidget(AppVideoView old) {
    super.didUpdateWidget(old);
    if (old.isActive && !widget.isActive) _pausedByUser = false;
    _sync();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return Stack(
        fit: StackFit.expand,
        children: [
          AppContentCover(item: widget.item),
          Center(
            child: _failed
                ? Text(
                    'This video could not be played'.tr,
                    style: const TextStyle(color: Colors.white),
                  )
                : const CircularProgressIndicator(color: Colors.white),
          ),
        ],
      );
    }
    final controller = _controller!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _pausedByUser = !_pausedByUser);
        _sync();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: widget.cover ? BoxFit.cover : BoxFit.contain,
            clipBehavior: Clip.hardEdge,
            child: SizedBox.fromSize(
              size: controller.value.size,
              child: VideoPlayer(controller),
            ),
          ),
          if (_pausedByUser)
            Center(
              child: Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  AppIcons.play,
                  size: 28,
                  color: Colors.white,
                  filled: true,
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: VideoProgressIndicator(
              controller,
              allowScrubbing: false,
              padding: EdgeInsets.zero,
              colors: VideoProgressColors(
                playedColor: Colors.white,
                bufferedColor: Colors.white.withValues(alpha: 0.3),
                backgroundColor: Colors.white.withValues(alpha: 0.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
