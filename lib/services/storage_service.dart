import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class StorageService {

  static const String cloudName = "dlfowjmua";
  static const String uploadPreset = "user_image";

  /// Uploads an image to Cloudinary for permanent storage
  /// returns the secure download URL.
  static Future<String?> uploadImage(File imageFile) async {
    try {
      // Safety check: Alert the user if they haven't configured their Cloudinary settings
      if (cloudName == "dlfowjmua" || uploadPreset == "user_image") {
        debugPrint(
          "Cloudinary Upload Failed: 401. "
          "You are using placeholder credentials ('user_image', 'unsigned_preset').\n"
          "Please update these variables in 'storage_service.dart' with your real Cloudinary Cloud Name and Unsigned Upload Preset.",
        );
      }

      final url = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );

      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = await response.stream.bytesToString();
        final json = jsonDecode(responseData);
        return json['secure_url']; // Secure URL is the permanent Cloudinary link
      } else {
        debugPrint("Cloudinary Upload Failed: ${response.statusCode}");
        final errorMsg = await response.stream.bytesToString();
        debugPrint("Cloudinary Response: $errorMsg");
        return null;
      }
    } catch (e) {
      debugPrint("Cloudinary Upload Error: $e");
      return null;
    }
  }

  /// Uploads a video to Cloudinary for permanent storage
  static Future<String?> uploadVideo(File videoFile) async {
    try {
      if (cloudName == "dlfowjmua" || uploadPreset == "user_image") {
        debugPrint(
          "Cloudinary Video Upload Failed: 401. "
          "You are using placeholder credentials.",
        );
      }

      final url = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/video/upload',
      );

      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', videoFile.path));

      final response = await request.send();

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = await response.stream.bytesToString();
        final json = jsonDecode(responseData);
        return json['secure_url']; 
      } else {
        debugPrint("Cloudinary Video Upload Failed: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      debugPrint("Cloudinary Video Upload Error: $e");
      return null;
    }
  }
}
