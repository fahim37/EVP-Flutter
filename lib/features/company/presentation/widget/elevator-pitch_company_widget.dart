import 'package:chewie/chewie.dart';
import 'package:flutx_core/flutx_core.dart';
import 'package:flutter/material.dart';
import 'package:giveandtake/core/network/services/pitch_playback_service.dart';
import 'package:video_player/video_player.dart';

class ElevatorPitchCompanySection extends StatefulWidget {
  final String? videoUrl;
  final Map<String, String>? httpHeaders;

  const ElevatorPitchCompanySection({
    super.key,
    this.videoUrl,
    this.httpHeaders,
  });

  @override
  State<ElevatorPitchCompanySection> createState() =>
      _ElevatorPitchCompanySectionState();
}

class _ElevatorPitchCompanySectionState
    extends State<ElevatorPitchCompanySection> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _hasError = false;
  int _initializationGeneration = 0;

  @override
  void initState() {
    super.initState();

    DPrint.log("Initializing elevator pitch video");

    if (widget.videoUrl != null && widget.videoUrl!.isNotEmpty) {
      _initializeVideo();
    }
  }

  @override
  void didUpdateWidget(covariant ElevatorPitchCompanySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoUrl != oldWidget.videoUrl) {
      _disposeControllers();
      _hasError = false;
      if (widget.videoUrl != null && widget.videoUrl!.isNotEmpty) {
        _initializeVideo();
      }
    }
  }

  Future<void> _initializeVideo() async {
    final generation = ++_initializationGeneration;
    final sourceUrl = widget.videoUrl!;
    try {
      final playbackUrl = await PitchPlaybackService.resolve(
        sourceUrl,
        httpHeaders: widget.httpHeaders,
      );
      final mediaHeaders = Map<String, String>.from(widget.httpHeaders ?? {})
        ..removeWhere((key, _) => key.toLowerCase() == 'authorization');

      if (!mounted ||
          generation != _initializationGeneration ||
          widget.videoUrl != sourceUrl) {
        return;
      }
      final videoController = VideoPlayerController.networkUrl(
        Uri.parse(playbackUrl),
        formatHint: VideoFormat.hls,
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
        httpHeaders: mediaHeaders,
      );
      _videoController = videoController;

      await videoController.initialize();

      if (!mounted ||
          generation != _initializationGeneration ||
          widget.videoUrl != sourceUrl) {
        await videoController.dispose();
        return;
      }

      _chewieController = ChewieController(
        videoPlayerController: videoController,
        autoPlay: false,
        looping: false,
        aspectRatio: _videoController!.value.aspectRatio,
        showControls: true,
        showOptions: false,
        allowPlaybackSpeedChanging: false,
        materialProgressColors: ChewieProgressColors(
          playedColor: const Color(0xFF2B7FD0),
          handleColor: const Color(0xFF2B7FD0),
          bufferedColor: Colors.white24,
          backgroundColor: Colors.white12,
        ),
        placeholder: Container(color: Colors.black),
        errorBuilder: (context, errorMessage) {
          return _errorWidget(errorMessage);
        },
      );

      if (mounted) setState(() {});
    } catch (_) {
      debugPrint("Video initialization failed");
      if (!mounted || generation != _initializationGeneration) return;
      _hasError = true;
      setState(() {});
    }
  }

  Widget _errorWidget(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.error_outline, color: Colors.red, size: 40),
          SizedBox(height: 12),
          Text(
            'Failed to load video',
            style: TextStyle(color: Colors.white, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _initializationGeneration++;
    _chewieController?.dispose();
    _videoController?.dispose();
    _videoController = null;
    _chewieController = null;
  }

  @override
  Widget build(BuildContext context) {
    // No video URL
    if (widget.videoUrl == null || widget.videoUrl!.isEmpty) {
      return const Center(
        child: Text(
          "No pitch added yet.",
          style: TextStyle(fontSize: 15, color: Colors.white70),
        ),
      );
    }

    // Error state
    if (_hasError) {
      return _errorWidget("Unable to load video");
    }

    // Loading state
    if (_videoController == null ||
        _chewieController == null ||
        !_videoController!.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    // SUCCESS — Video Player
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: AspectRatio(
        aspectRatio: _videoController!.value.aspectRatio,
        child: Chewie(controller: _chewieController!),
      ),
    );
  }
}
