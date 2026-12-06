import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/l10n/bilingual.dart';
import '../../catalog/domain/course.dart';

/// In-app player for direct video files. Reports the furthest watched second
/// so the server can enforce `minimum_video_seconds` completion rules.
class LessonVideo extends StatefulWidget {
  const LessonVideo({
    super.key,
    required this.url,
    required this.onWatchedSeconds,
    this.resumeAt = 0,
    this.captions = const [],
  });
  final Uri url;
  final List<CaptionCue> captions;
  final int resumeAt;
  final ValueChanged<int> onWatchedSeconds;

  @override
  State<LessonVideo> createState() => _LessonVideoState();
}

class _LessonVideoState extends State<LessonVideo> {
  static const _reportEvery = Duration(seconds: 15);
  late final VideoPlayerController _controller;
  Timer? _reporter;
  int _furthest = 0;
  int _reported = 0;
  bool _failed = false;
  bool _captionsOn = false;

  @override
  void initState() {
    super.initState();
    _furthest = _reported = widget.resumeAt;
    _controller = VideoPlayerController.networkUrl(widget.url)
      ..addListener(_track);
    if (widget.captions.isNotEmpty) {
      _controller.setClosedCaptionFile(Future.value(_Cues(widget.captions)));
    }
    _controller.initialize().then(
      (_) async {
        final duration = _controller.value.duration.inSeconds;
        if (widget.resumeAt > 0 && widget.resumeAt < duration - 5) {
          await _controller.seekTo(Duration(seconds: widget.resumeAt));
        }
        if (mounted) setState(() {});
      },
      onError: (Object _) {
        if (mounted) setState(() => _failed = true);
      },
    );
    _reporter = Timer.periodic(_reportEvery, (_) => _report());
  }

  void _track() {
    final seconds = _controller.value.position.inSeconds;
    if (seconds > _furthest) _furthest = seconds;
  }

  void _report() {
    if (_furthest > _reported) {
      _reported = _furthest;
      widget.onWatchedSeconds(_furthest);
    }
  }

  @override
  void dispose() {
    _reporter?.cancel();
    _report();
    _controller
      ..removeListener(_track)
      ..dispose();
    super.dispose();
  }

  void _toggle() {
    final value = _controller.value;
    if (value.isPlaying) {
      _controller.pause();
      _report();
    } else {
      if (value.position >= value.duration) _controller.seekTo(Duration.zero);
      _controller.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_failed) {
      return _Frame(
        child: Center(
          child: Text(
            l10n.videoError,
            style: const TextStyle(color: Colors.white),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (!_controller.value.isInitialized) {
      return _Frame(
        child: Center(
          child: CircularProgressIndicator(
            color: Colors.white,
            semanticsLabel: l10n.loading,
          ),
        ),
      );
    }
    return _Frame(
      aspectRatio: _controller.value.aspectRatio,
      // Media controls stay left-to-right, like every native player.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(onTap: _toggle, child: VideoPlayer(_controller)),
            if (_captionsOn)
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: 56,
                child: ValueListenableBuilder(
                  valueListenable: _controller,
                  builder: (context, value, _) => value.caption.text.isEmpty
                      ? const SizedBox.shrink()
                      : Center(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xB8000000),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 2,
                              ),
                              // Caption language can differ from the UI's.
                              child: Text(
                                value.caption.text,
                                textAlign: TextAlign.center,
                                textDirection: contentDirection(
                                  value.caption.text,
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            Align(
              alignment: Alignment.bottomCenter,
              child: ValueListenableBuilder(
                valueListenable: _controller,
                builder: (context, value, _) => DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xAA000000)],
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        color: Colors.white,
                        tooltip: value.isPlaying ? l10n.pause : l10n.play,
                        onPressed: _toggle,
                        icon: Icon(
                          value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          label: l10n.videoPosition(
                            _clock(value.position),
                            _clock(value.duration),
                          ),
                          child: VideoProgressIndicator(
                            _controller,
                            allowScrubbing: true,
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            colors: VideoProgressColors(
                              playedColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                              bufferedColor: Colors.white38,
                              backgroundColor: Colors.white24,
                            ),
                          ),
                        ),
                      ),
                      if (widget.captions.isNotEmpty)
                        IconButton(
                          color: Colors.white,
                          tooltip: _captionsOn
                              ? l10n.captionsOff
                              : l10n.captionsOn,
                          isSelected: _captionsOn,
                          onPressed: () =>
                              setState(() => _captionsOn = !_captionsOn),
                          icon: const Icon(Icons.closed_caption_off_outlined),
                          selectedIcon: const Icon(Icons.closed_caption),
                        ),
                      ExcludeSemantics(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          child: Text(
                            '${_clock(value.position)} / ${_clock(value.duration)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _clock(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child, this.aspectRatio = 16 / 9});
  final Widget child;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppDimensions.radius),
    child: ColoredBox(
      color: Colors.black,
      child: AspectRatio(aspectRatio: aspectRatio, child: child),
    ),
  );
}

class _Cues extends ClosedCaptionFile {
  _Cues(List<CaptionCue> cues)
    : captions = [
        for (final (index, cue) in cues.indexed)
          Caption(
            number: index,
            start: cue.start,
            end: cue.end,
            text: cue.text,
          ),
      ];

  @override
  final List<Caption> captions;
}
