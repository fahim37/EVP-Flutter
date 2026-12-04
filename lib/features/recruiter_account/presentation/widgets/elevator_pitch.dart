import 'package:chewie/chewie.dart';
import 'package:flutx_core/flutx_core.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter/material.dart';
import 'package:giveandtake/core/network/services/pitch_playback_service.dart';

import '../controller/recruiter_controller.dart';
import '../screens/video_upload_screen.dart';

class ElevatorPitchSection extends StatefulWidget {
  final String? videoUrl;
  final Map<String, String>? httpHeaders;
  final bool isOwnProfile;
  final bool hasPitch;
  final String? processingState;
  final Future<void> Function()? onVideoChanged;

  const ElevatorPitchSection({
    super.key,
    this.videoUrl,
    this.httpHeaders,
    this.isOwnProfile = false,
    this.hasPitch = false,
    this.processingState,
    this.onVideoChanged,
  });

  @override
  State<ElevatorPitchSection> createState() => _ElevatorPitchSectionState();
}

class _ElevatorPitchSectionState extends State<ElevatorPitchSection> {
  final recruiterController = Get.find<RecruiterController>();
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isInitialized = false;
  String? _errorMessage;
  int _initializationGeneration = 0;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  @override
  void didUpdateWidget(covariant ElevatorPitchSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoUrl != oldWidget.videoUrl) {
      DPrint.log("Video source changed");
      _disposeControllers();
      _initializeVideo();
    }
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
    _chewieController = null;
    _videoController = null;
    _isInitialized = false;
    _errorMessage = null;
  }

  int _retryCount = 0;
  final int _maxRetries = 5;

  Future<void> _initializeVideo() async {
    final generation = ++_initializationGeneration;
    _errorMessage = null;
    _isInitialized = false;

    if (widget.videoUrl != null &&
        widget.videoUrl!.isNotEmpty &&
        !widget.videoUrl!.endsWith('/')) {
      final sourceUrl = widget.videoUrl!;
      late final String playbackUrl;
      try {
        playbackUrl = await PitchPlaybackService.resolve(
          sourceUrl,
          httpHeaders: widget.httpHeaders,
        );
      } catch (error) {
        if (!mounted ||
            generation != _initializationGeneration ||
            widget.videoUrl != sourceUrl) {
          return;
        }
        setState(() {
          _errorMessage = error is PitchPlaybackException
              ? error.message
              : 'Unable to authorize video playback.';
        });
        return;
      }

      if (!mounted ||
          generation != _initializationGeneration ||
          widget.videoUrl != sourceUrl) {
        return;
      }
      DPrint.log(
        "Initializing video (attempt ${_retryCount + 1}, "
        "gated: ${Uri.parse(playbackUrl).queryParameters.containsKey('t')})",
      );

      // Private media requests use the short-lived `t` URL parameter. Never
      // forward the user's long-lived login JWT to HLS child requests.
      final mediaHeaders = Map<String, String>.from(widget.httpHeaders ?? {})
        ..removeWhere((key, _) => key.toLowerCase() == 'authorization');

      if (!mounted) return;
      _videoController =
          VideoPlayerController.networkUrl(
              Uri.parse(playbackUrl),
              formatHint: VideoFormat.hls,
              videoPlayerOptions: VideoPlayerOptions(
                mixWithOthers: true,
                allowBackgroundPlayback: false,
              ),
              httpHeaders: mediaHeaders,
            )
            ..initialize()
                .then((_) {
                  if (!mounted || generation != _initializationGeneration) {
                    return;
                  }
                  DPrint.log("Video initialized successfully!");
                  _retryCount = 0; // Reset on success
                  _isInitialized = true;
                  _chewieController = ChewieController(
                    videoPlayerController: _videoController!,
                    autoPlay: false,
                    looping: false,
                    aspectRatio: _videoController!.value.aspectRatio,
                    // Cleaner controls: brand-coloured scrubber, no options menu
                    // or speed picker clutter.
                    showOptions: false,
                    allowPlaybackSpeedChanging: false,
                    materialProgressColors: ChewieProgressColors(
                      playedColor: const Color(0xFF2B7FD0),
                      handleColor: const Color(0xFF2B7FD0),
                      bufferedColor: Colors.white24,
                      backgroundColor: Colors.white12,
                    ),
                    placeholder: Container(color: Colors.black),
                    errorBuilder: (_, __) {
                      return _buildErrorWidget(
                        'Video is processing or failed to load.',
                      );
                    },
                  );
                  setState(() {});
                })
                .catchError((_) {
                  debugPrint('Video initialization failed');
                  if (!mounted || generation != _initializationGeneration) {
                    return;
                  }

                  // Auto-retry if initialization fails (often 404 during backend processing)
                  if (_retryCount < _maxRetries) {
                    _retryCount++;
                    setState(() {
                      _errorMessage =
                          "Video is processing, please wait... (Attempt $_retryCount/$_maxRetries)";
                    });
                    DPrint.log(
                      "Retrying video initialization in 1 second... ($_retryCount/$_maxRetries)",
                    );
                    Future.delayed(const Duration(seconds: 1), () {
                      if (mounted && generation == _initializationGeneration) {
                        _disposeControllers();
                        _initializeVideo();
                      }
                    });
                  } else {
                    setState(() {
                      _errorMessage =
                          "Failed to load video after multiple attempts. It might still be processing.";
                    });
                  }
                });
    }
  }

  Widget _buildErrorWidget(String errorMessage) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.info_outline, color: Colors.white70, size: 40),
          const SizedBox(height: 8),
          Text(
            errorMessage,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              _disposeControllers();
              _initializeVideo();
              setState(() {});
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white12,
              foregroundColor: Colors.white,
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasVideo =
        widget.videoUrl != null &&
        widget.videoUrl!.isNotEmpty &&
        !widget.videoUrl!.endsWith('/');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF222A36), Color(0xFF12161D)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B7FD0).withOpacity(0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.play_circle_fill,
                  color: Color(0xFF4DA3F0),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  "Elevator Pitch",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              if (widget.isOwnProfile && (widget.hasPitch || hasVideo))
                Obx(
                  () => Material(
                    color: Colors.white.withOpacity(0.08),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: recruiterController.isVideoUploading.value
                          ? null
                          : () async {
                              final deleted = await recruiterController
                                  .deleteElevatorVideo();
                              if (deleted) await widget.onVideoChanged?.call();
                            },
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: recruiterController.isVideoUploading.value
                              ? Colors.white38
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (hasVideo)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 200,
                width: double.infinity,
                color: Colors.black,
                child: _errorMessage != null
                    ? _buildErrorWidget(_errorMessage!)
                    : (_chewieController != null && _isInitialized)
                    ? Chewie(controller: _chewieController!)
                    : const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF4DA3F0),
                        ),
                      ),
              ),
            )
          else if (widget.isOwnProfile)
            _buildUploadPrompt()
          else
            Container(
              height: 120,
              alignment: Alignment.center,
              child: const Text(
                "No pitch added yet.",
                style: TextStyle(fontSize: 15, color: Colors.white70),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUploadPrompt() {
    final processing = switch (widget.processingState) {
      'uploaded' || 'queued' || 'processing' => true,
      _ => false,
    };
    final message = switch (widget.processingState) {
      'failed' => 'This video could not be processed. Try uploading it again.',
      'pending' => 'The video upload is incomplete. Try uploading it again.',
      _ when processing => 'Your video is being processed.',
      _ => 'Add a video to your profile whenever you are ready.',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withOpacity(0.04),
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.videocam_outlined, color: Colors.white54, size: 38),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 16),
          if (processing)
            TextButton(
              onPressed: widget.onVideoChanged,
              child: const Text('Refresh video status'),
            )
          else
            ElevatedButton.icon(
              onPressed: () async {
                await Get.to(() => const VideoUploadScreen());
                if (mounted) await widget.onVideoChanged?.call();
              },
              icon: const Icon(Icons.upload, color: Colors.white, size: 18),
              label: const Text(
                "Upload New Video",
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B7FD0),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
