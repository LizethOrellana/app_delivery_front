import 'dart:io';
import 'package:image_picker/image_picker.dart';

class MediaService {
  final ImagePicker _picker = ImagePicker();

  Future<File?> pickImageFromGallery() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    return image != null ? File(image.path) : null;
  }

  Future<File?> takePhoto() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    return image != null ? File(image.path) : null;
  }

  Future<File?> pickVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 1));
    return video != null ? File(video.path) : null;
  }

  Future<File?> recordVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(minutes: 1));
    return video != null ? File(video.path) : null;
  }
}
