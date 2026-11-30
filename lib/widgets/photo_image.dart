import 'dart:io';

import 'package:material_ui/material_ui.dart';
import '../utils/colors.dart';

/// Rounded square picture loaded from a saved file path.
class PhotoImage extends StatelessWidget {
  final String path;
  final double size;

  const PhotoImage(this.path, {super.key, this.size = 100});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 3).round(), // keeps big photos light on memory
        errorBuilder: (context, error, stackTrace) => Container(
          width: size,
          height: size,
          color: lpuRedLight,
          child: const Icon(Icons.broken_image, color: lpuRed),
        ),
      ),
    );
  }
}
