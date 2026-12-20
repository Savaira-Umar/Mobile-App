import 'package:flutter/material.dart';

/// Full-screen dark zoomable profile picture viewer (WhatsApp-style).
/// Supports pinch-to-zoom and double-tap to zoom in/out.
class ProfileImageViewer extends StatefulWidget {
  final ImageProvider imageProvider;
  final String title;
  final String? heroTag;

  const ProfileImageViewer({
    super.key,
    required this.imageProvider,
    required this.title,
    this.heroTag,
  });

  static Future<void> show(
    BuildContext context, {
    required ImageProvider imageProvider,
    required String title,
    String? heroTag,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, _, _) => ProfileImageViewer(
          imageProvider: imageProvider,
          title: title,
          heroTag: heroTag,
        ),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  State<ProfileImageViewer> createState() => _ProfileImageViewerState();
}

class _ProfileImageViewerState extends State<ProfileImageViewer> {
  final TransformationController _controller = TransformationController();
  bool _isZoomed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    setState(() {
      if (_isZoomed) {
        _controller.value = Matrix4.identity();
        _isZoomed = false;
      } else {
        _controller.value = Matrix4.diagonal3Values(2.5, 2.5, 1.0);
        _isZoomed = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final imageWidget = Image(
      image: widget.imageProvider,
      fit: BoxFit.contain,
    );

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.6),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: GestureDetector(
        onDoubleTap: _handleDoubleTap,
        child: Center(
          child: InteractiveViewer(
            transformationController: _controller,
            minScale: 1.0,
            maxScale: 4.5,
            onInteractionEnd: (_) {
              final scale = _controller.value.getMaxScaleOnAxis();
              if (mounted) {
                setState(() => _isZoomed = scale > 1.05);
              }
            },
            child: widget.heroTag != null
                ? Hero(tag: widget.heroTag!, child: imageWidget)
                : imageWidget,
          ),
        ),
      ),
    );
  }
}
