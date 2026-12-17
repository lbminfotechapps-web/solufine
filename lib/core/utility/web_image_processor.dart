
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class WebImageProcessor {
  WebImageProcessor._();

  // =========================================================================
  // IMAGE RESIZE, CROP AND COMPRESSION
  // =========================================================================

  static Uint8List prepareImage(
    Uint8List bytes, {
    int maxWidth = 1200,
    int maxHeight = 1200,
    int quality = 85,
    double sidePercent = 0.0,
  }) {
    final decoded = img.decodeImage(bytes);

    if (decoded == null) {
      throw Exception('Unable to decode captured image');
    }

    img.Image image = img.bakeOrientation(decoded);

    // Resize while maintaining aspect ratio.
    if (image.width > maxWidth || image.height > maxHeight) {
      final widthRatio = maxWidth / image.width;
      final heightRatio = maxHeight / image.height;

      final ratio = widthRatio < heightRatio
          ? widthRatio
          : heightRatio;

      image = img.copyResize(
        image,
        width: (image.width * ratio).round().clamp(1, maxWidth).toInt(),
        height: (image.height * ratio).round().clamp(1, maxHeight).toInt(),
        interpolation: img.Interpolation.linear,
      );
    }

    // Optional left and right side cropping.
    if (sidePercent > 0 && sidePercent < 0.5) {
      final cropSize = (image.width * sidePercent).round();

      final croppedWidth = image.width - (cropSize * 2);

      if (croppedWidth > 0) {
        image = img.copyCrop(
          image,
          x: cropSize,
          y: 0,
          width: croppedWidth,
          height: image.height,
        );
      }
    }

    return Uint8List.fromList(
      img.encodeJpg(
        image,
        quality: quality,
      ),
    );
  }

  // =========================================================================
  // ADD GPS, ADDRESS AND DATE TIME STAMP
  // =========================================================================

  static Uint8List addLocation({
    required Uint8List imageBytes,
    required String latitude,
    required String longitude,
    required String address,
    required String dateTime,
    int quality = 85,
  }) {
    final decoded = img.decodeImage(imageBytes);

    if (decoded == null) {
      throw Exception('Unable to decode image for GPS stamping');
    }

    // Ensure enough width for the verification text.
    final image = decoded.width < 600
        ? img.copyResize(decoded, width: 600)
        : decoded;

    final font = img.arial24;

    // Wrap long addresses.
    final maxCharacters =
        ((image.width - 32) ~/ 25).clamp(12, 70).toInt();

    final addressLines = _wrapText(
      'Address: $address',
      maxCharacters,
    );

    final lines = <String>[
      'Date: $dateTime',
      'Latitude: $latitude',
      'Longitude: $longitude',
      ...addressLines,
    ];

    const int lineHeight = 36;
    const int padding = 16;

    final int stampHeight =
        (lines.length * lineHeight) + (padding * 2);

    // Create an output image with a separate information panel.
    final outputImage = img.Image(
      width: image.width,
      height: image.height + stampHeight,
      numChannels: 3,
    );

    // Black background for the GPS stamp.
    img.fill(
      outputImage,
      color: img.ColorRgb8(0, 0, 0),
    );

    // Copy the captured image.
    img.compositeImage(
      outputImage,
      image,
      dstX: 0,
      dstY: 0,
    );

    int y = image.height + padding;

    for (final line in lines) {
      img.drawString(
        outputImage,
        line,
        font: font,
        x: padding,
        y: y,
        color: img.ColorRgb8(255, 255, 255),
      );

      y += lineHeight;
    }

    return Uint8List.fromList(
      img.encodeJpg(
        outputImage,
        quality: quality,
      ),
    );
  }

  // =========================================================================
  // ADDRESS TEXT WRAPPING
  // =========================================================================

  static List<String> _wrapText(
    String text,
    int maxCharacters,
  ) {
    final normalized =
        text.replaceAll(RegExp(r'\s+'), ' ').trim();

    if (normalized.isEmpty) {
      return [''];
    }

    final lines = <String>[];
    String currentLine = '';

    for (final word in normalized.split(' ')) {
      if (word.length > maxCharacters) {
        if (currentLine.isNotEmpty) {
          lines.add(currentLine);
          currentLine = '';
        }

        for (int i = 0; i < word.length; i += maxCharacters) {
          final end = (i + maxCharacters)
              .clamp(0, word.length)
              .toInt();

          lines.add(word.substring(i, end));
        }

        continue;
      }

      final nextLine = currentLine.isEmpty
          ? word
          : '$currentLine $word';

      if (nextLine.length <= maxCharacters) {
        currentLine = nextLine;
      } else {
        lines.add(currentLine);
        currentLine = word;
      }
    }

    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines;
  }
}
