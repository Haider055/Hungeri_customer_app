import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

/// Asks for a photo from the camera or the gallery. Shrinks it and turns it
/// into a JPEG, which the server takes. Answers its path, or null.
Future<String?> pickPhoto() async {
  final source = await Get.bottomSheet<ImageSource>(
    SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            onTap: () => Get.back(result: ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from your photos'),
            onTap: () => Get.back(result: ImageSource.gallery),
          ),
        ],
      ),
    ),
    backgroundColor: Colors.white,
  );
  if (source == null) return null;
  try {
    final photo = await ImagePicker().pickImage(
        source: source, maxWidth: 1280, maxHeight: 1280, imageQuality: 85);
    return photo?.path;
  } on PlatformException catch (e) {
    debugPrint('[Photo] $e');
    Get.snackbar('Can\'t open your photos',
        'Allow Hungeri to use the camera and photos in your phone\'s settings.',
        snackPosition: SnackPosition.BOTTOM);
    return null;
  }
}
