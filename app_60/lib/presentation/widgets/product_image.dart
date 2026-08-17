import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/services/media/product_image_cache.dart';
import '../../core/themes/app_colors.dart';

/// Shows a product image from local cache (download on miss), with icon fallback.
class ProductImage extends StatefulWidget {
  final String? imageUrl;
  final IconData placeholderIcon;
  final double iconSize;
  final BoxFit fit;

  const ProductImage({
    super.key,
    required this.imageUrl,
    this.placeholderIcon = Icons.restaurant_outlined,
    this.iconSize = 36,
    this.fit = BoxFit.cover,
  });

  @override
  State<ProductImage> createState() => _ProductImageState();
}

class _ProductImageState extends State<ProductImage> {
  File? _file;
  bool _failed = false;
  String? _loadingUrl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ProductImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _load();
    }
  }

  Future<void> _load() async {
    final url = widget.imageUrl?.trim() ?? '';
    if (url.isEmpty) {
      setState(() {
        _file = null;
        _failed = false;
        _loadingUrl = null;
      });
      return;
    }
    _loadingUrl = url;
    setState(() => _failed = false);
    final file = await ProductImageCache.getFile(url);
    if (!mounted || _loadingUrl != url) {
      return;
    }
    setState(() {
      _file = file;
      _failed = file == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.imageUrl?.trim() ?? '';
    if (url.isEmpty || _failed) {
      return Icon(widget.placeholderIcon, size: widget.iconSize, color: AppColors.brand);
    }
    if (_file != null) {
      // Decode at display size — full JPEG decode OOM/kills P9 on large Drive photos.
      return LayoutBuilder(
        builder: (context, constraints) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final logical = constraints.maxWidth.isFinite && constraints.maxWidth > 0
              ? constraints.maxWidth
              : 120.0;
          final cacheWidth = (logical * dpr).round().clamp(64, 512);
          return Image.file(
            _file!,
            fit: widget.fit,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, __, ___) =>
                Icon(widget.placeholderIcon, size: widget.iconSize, color: AppColors.brand),
          );
        },
      );
    }
    return Center(
      child: SizedBox(
        width: widget.iconSize * 0.6,
        height: widget.iconSize * 0.6,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.brand.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
