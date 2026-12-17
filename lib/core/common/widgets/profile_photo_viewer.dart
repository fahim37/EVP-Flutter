import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../network/services/profile_image_service.dart';
import '../../services/media_crop_service.dart';

enum ProfilePhotoAction { change, remove }

/// One profile picture, full screen. Pinch or double-tap to zoom. The owner
/// also gets Change and Remove; the choice is returned to the caller.
class ProfilePhotoViewer extends StatefulWidget {
  const ProfilePhotoViewer({
    super.key,
    required this.url,
    required this.title,
    this.canEdit = false,
  });

  final String url;
  final String title;
  final bool canEdit;

  static Future<ProfilePhotoAction?> open(
    BuildContext context, {
    required String url,
    required String title,
    bool canEdit = false,
  }) => Navigator.of(context).push<ProfilePhotoAction>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          ProfilePhotoViewer(url: url, title: title, canEdit: canEdit),
    ),
  );

  @override
  State<ProfilePhotoViewer> createState() => _ProfilePhotoViewerState();
}

class _ProfilePhotoViewerState extends State<ProfilePhotoViewer> {
  final _zoom = TransformationController();
  Offset _tap = Offset.zero;

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    const scale = 2.5;
    _zoom.value = _zoom.value.getMaxScaleOnAxis() > 1.01
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_tap.dx * (scale - 1),
              -_tap.dy * (scale - 1),
              0,
              1,
            )
            ..scaleByDouble(scale, scale, scale, 1));
  }

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: Colors.white12,
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      shape: const StadiumBorder(),
    );
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
      body: GestureDetector(
        onDoubleTapDown: (details) => _tap = details.localPosition,
        onDoubleTap: _toggleZoom,
        child: InteractiveViewer(
          transformationController: _zoom,
          maxScale: 4,
          child: SizedBox.expand(
            child: CachedNetworkImage(
              imageUrl: widget.url,
              fit: BoxFit.contain,
              placeholder: (_, __) => const Center(
                child: CircularProgressIndicator(color: Colors.white70),
              ),
              errorWidget: (_, __, ___) => const Center(
                child: Text(
                  "This photo couldn't be loaded.",
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: !widget.canEdit
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    TextButton.icon(
                      style: style,
                      onPressed: () =>
                          Navigator.of(context).pop(ProfilePhotoAction.change),
                      icon: const Icon(Icons.photo_camera_outlined, size: 20),
                      label: const Text('Change'),
                    ),
                    TextButton.icon(
                      style: style,
                      onPressed: () =>
                          Navigator.of(context).pop(ProfilePhotoAction.remove),
                      icon: const Icon(Icons.delete_outline, size: 20),
                      label: const Text('Remove'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Opens someone's picture full screen when tapped. Does nothing without one.
class ProfilePhotoTap extends StatelessWidget {
  const ProfilePhotoTap({
    super.key,
    required this.url,
    required this.title,
    required this.child,
  });

  final String? url;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final photo = url?.trim() ?? '';
    if (photo.isEmpty) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => ProfilePhotoViewer.open(context, url: photo, title: title),
      child: child,
    );
  }
}

/// The signed-in user's own picture: tap to view it, then change or remove it.
/// With no picture yet, a tap goes straight to choosing one.
class OwnProfilePhoto extends StatefulWidget {
  const OwnProfilePhoto({
    super.key,
    required this.role,
    required this.kind,
    required this.url,
    required this.onChanged,
    required this.child,
    this.service,
  });

  final ProfileImageRole role;
  final ProfileImageKind kind;
  final String? url;

  /// Reloads the profile after the picture was saved or removed.
  final Future<void> Function() onChanged;
  final Widget child;
  final ProfileImageService? service;

  @override
  State<OwnProfilePhoto> createState() => _OwnProfilePhotoState();
}

class _OwnProfilePhotoState extends State<OwnProfilePhoto> {
  bool _busy = false;

  String get _title => widget.kind == ProfileImageKind.cover
      ? 'Cover photo'
      : widget.role == ProfileImageRole.company
      ? 'Company logo'
      : 'Profile photo';

  Future<void> _onTap() async {
    final url = widget.url?.trim() ?? '';
    if (url.isEmpty) return _change();
    final action = await ProfilePhotoViewer.open(
      context,
      url: url,
      title: _title,
      canEdit: true,
    );
    if (!mounted) return;
    if (action == ProfilePhotoAction.change) await _change();
    if (action == ProfilePhotoAction.remove) await _remove();
  }

  Future<void> _change() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(sheet).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(sheet).pop(ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final file = await Get.find<MediaCropService>().pickAndCropImage(
      source: source,
      preset: widget.kind == ProfileImageKind.cover
          ? MediaCropPreset.banner
          : MediaCropPreset.profilePhoto,
    );
    if (file == null || !mounted) return;
    await _run(
      (service) => service.save(widget.role, widget.kind, file),
      '$_title updated.',
    );
  }

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Remove ${_title.toLowerCase()}?'),
        content: const Text('You can add a new one at any time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      (service) => service.remove(widget.role, widget.kind),
      '$_title removed.',
    );
  }

  Future<void> _run(
    Future<void> Function(ProfileImageService service) action,
    String done,
  ) async {
    setState(() => _busy = true);
    // Reloading may rebuild the page, so keep what is needed afterwards.
    final messenger = ScaffoldMessenger.of(context);
    final onChanged = widget.onChanged;
    String message = done;
    try {
      await action(widget.service ?? ProfileImageService());
      await onChanged();
    } on ProfileImageException catch (error) {
      message = error.message;
    } catch (_) {
      message = 'Something went wrong. Please try again.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: (widget.url?.trim().isEmpty ?? true)
          ? 'Add ${_title.toLowerCase()}'
          : 'View ${_title.toLowerCase()}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _busy ? null : _onTap,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            if (_busy)
              const Positioned.fill(
                child: ColoredBox(
                  color: Colors.black45,
                  child: Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
