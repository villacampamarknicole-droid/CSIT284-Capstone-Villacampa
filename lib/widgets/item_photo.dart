import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class ItemPhoto extends StatelessWidget {
  final String? imageUrl;
  final double? height;
  final double width;
  final BoxFit fit;

  const ItemPhoto({
    super.key,
    required this.imageUrl,
    this.height,
    this.width = double.infinity,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final raw = imageUrl?.trim() ?? '';

    if (raw.startsWith('data:image')) {
      final commaIndex = raw.indexOf(',');
      if (commaIndex != -1 && commaIndex < raw.length - 1) {
        final base64Part = raw.substring(commaIndex + 1);
        try {
          final Uint8List bytes = base64Decode(base64Part);
          return Image.memory(
            bytes,
            height: height,
            width: width,
            fit: fit,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => _placeholder(context),
          );
        } catch (_) {
          return _placeholder(context);
        }
      }
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return Image.network(
        raw,
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(context),
      );
    }

    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: height ?? 160,
      width: width,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_not_supported_outlined,
        size: 32,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}