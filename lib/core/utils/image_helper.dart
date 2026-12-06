import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PickedImage {
  final Uint8List bytes;
  final String contentType;

  const PickedImage(this.bytes, {this.contentType = 'image/jpeg'});

  String get dataUri => 'data:$contentType;base64,${base64Encode(bytes)}';
}

ImageProvider<Object> imageProviderFor(String value) {
  if (value.startsWith('data:image/')) {
    return MemoryImage(base64Decode(value.substring(value.indexOf(',') + 1)));
  }
  return NetworkImage(value);
}

/// Opens the gallery and returns the chosen image (resized to save bandwidth).
Future<PickedImage?> pickImage({ImageSource source = ImageSource.gallery}) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 800,
    maxHeight: 800,
    imageQuality: 65,
  );
  if (file == null) return null;
  final contentType = file.mimeType ?? _contentTypeFromName(file.name);
  return PickedImage(
    await file.readAsBytes(),
    contentType: contentType.startsWith('image/') ? contentType : 'image/jpeg',
  );
}

String _contentTypeFromName(String name) {
  final extension = name.split('.').last.toLowerCase();
  return switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'heic' => 'image/heic',
    'heif' => 'image/heif',
    _ => 'image/jpeg',
  };
}
