import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/common/widgets/app_scaffold.dart';
import 'package:giveandtake/core/common/widgets/video_upload_error_box.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:video_player/video_player.dart';

import '../controller/recruiter_controller.dart';
import '../controller/upload_elevator_pitch.dart';

/// Choose or record a video pitch, check it, then upload it. Pops with the
/// local video path once the upload is complete.
class VideoUploadScreen extends StatefulWidget {
  const VideoUploadScreen({super.key, this.replacing = false});

  /// The profile already has a video that this one will replace.
  final bool replacing;

  @override
  State<VideoUploadScreen> createState() => _VideoUploadScreenState();
}

class _VideoUploadScreenState extends State<VideoUploadScreen> {
  static const _blue = Color(0xFF2B7FD0);

  final ElevatorPitchController picker = Get.put(ElevatorPitchController());
  final recruiterController = Get.find<RecruiterController>();
  Worker? _videoChangedWorker;

  @override
  void initState() {
    super.initState();
    // A rejection or video from an earlier visit doesn't belong to this one,
    // unless that video is still being uploaded.
    if (!recruiterController.isVideoUploading.value) {
      recruiterController.videoUploadError.value = null;
      picker.clearSelection();
    }
    _videoChangedWorker = ever<String>(
      picker.selectedVideoPath,
      (_) => recruiterController.videoUploadError.value = null,
    );
  }

  @override
  void dispose() {
    _videoChangedWorker?.dispose();
    picker.videoPlayerController?.pause();
    super.dispose();
  }

  Future<void> _upload() async {
    picker.videoPlayerController?.pause();
    picker.isPlaying.value = false;
    final videoPath = await recruiterController.uploadVideo(picker);
    if (!mounted || videoPath == null) return;
    Navigator.of(context).pop(videoPath);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      removePadding: true,
      appBar: AppBar(
        backgroundColor: _blue,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.replacing ? 'Update video' : 'Video pitch',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Obx(
            () => picker.selectedVideoPath.value.isEmpty
                ? _buildEmpty()
                : _buildSelected(),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F8FE),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBBD8F3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.videocam_outlined, size: 48, color: _blue),
              const SizedBox(height: 12),
              const Text(
                'Add your video pitch',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              const Text(
                'Up to 60 seconds, depending on your plan.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Color(0xFF666666)),
              ),
              const SizedBox(height: 24),
              _primaryButton(
                icon: Icons.video_library_outlined,
                label: 'Choose from gallery',
                onPressed: () => picker.pickVideo(ImageSource.gallery),
              ),
              const SizedBox(height: 12),
              _secondaryButton(
                icon: Icons.videocam_outlined,
                label: 'Record a video',
                onPressed: () => picker.pickVideo(ImageSource.camera),
              ),
            ],
          ),
        ),
        if (widget.replacing) ...[
          const SizedBox(height: 16),
          _note('Your current video stays until you press Upload video.'),
        ],
      ],
    );
  }

  Widget _buildSelected() {
    final uploading = recruiterController.isVideoUploading.value;
    final tooLong = picker.isTooLong;
    final error = tooLong
        ? 'This video is ${picker.formatDuration(picker.totalDuration.value)} '
              'long. Please choose one of 60 seconds or less.'
        : recruiterController.videoUploadError.value;
    final file = File(picker.selectedVideoPath.value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: _buildPreview(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(Icons.movie_outlined, size: 20, color: _blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                path.basename(file.path),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            if (picker.totalDuration.value > Duration.zero)
              Text(
                picker.formatDuration(picker.totalDuration.value),
                style: const TextStyle(color: Color(0xFF666666)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (uploading)
          _buildProgress()
        else if (error != null)
          VideoUploadErrorBox(
            message: error,
            onChooseAnother: picker.pickAndUploadVideo,
          ),
        if (!uploading && !tooLong) ...[
          if (error != null) const SizedBox(height: 12),
          _primaryButton(
            icon: Icons.cloud_upload_outlined,
            label: error == null ? 'Upload video' : 'Try again',
            onPressed: _upload,
          ),
        ],
        if (!uploading && error == null) ...[
          const SizedBox(height: 12),
          _secondaryButton(
            icon: Icons.refresh,
            label: 'Choose a different video',
            onPressed: picker.pickAndUploadVideo,
          ),
          if (widget.replacing) ...[
            const SizedBox(height: 16),
            _note('Uploading this video replaces your current one.'),
          ],
        ],
      ],
    );
  }

  Widget _buildPreview() {
    final player = picker.videoPlayerController;
    final ready = picker.isVideoInitialized.value && player != null;
    final height = MediaQuery.sizeOf(context).height * 0.42;
    return GestureDetector(
      onTap: ready ? picker.togglePlayPause : null,
      child: Container(
        height: height,
        color: Colors.black,
        alignment: Alignment.center,
        child: picker.previewFailed.value
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  "This video can't be previewed here, but you can still upload it.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              )
            : !ready
            ? const CircularProgressIndicator(color: Colors.white)
            : Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: player.value.aspectRatio,
                    child: VideoPlayer(player),
                  ),
                  if (!picker.isPlaying.value)
                    const Icon(
                      Icons.play_circle_fill,
                      color: Colors.white,
                      size: 64,
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: VideoProgressIndicator(
                      player,
                      allowScrubbing: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      colors: const VideoProgressColors(playedColor: _blue),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildProgress() {
    final sent = recruiterController.videoUploadProgress.value;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F8FE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  sent >= 1 ? 'Almost done…' : 'Uploading your video…',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text('${(sent * 100).floor()}%'),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: sent,
              minHeight: 8,
              color: _blue,
              backgroundColor: const Color(0xFFD5E6F7),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Keep the app open until the upload finishes.',
            style: TextStyle(fontSize: 12, color: Color(0xFF666666)),
          ),
        ],
      ),
    );
  }

  Widget _note(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
  );

  Widget _primaryButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) => ElevatedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 20),
    label: Text(label),
    style: ElevatedButton.styleFrom(
      backgroundColor: _blue,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );

  Widget _secondaryButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 20),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      foregroundColor: _blue,
      side: const BorderSide(color: _blue),
      minimumSize: const Size.fromHeight(48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
