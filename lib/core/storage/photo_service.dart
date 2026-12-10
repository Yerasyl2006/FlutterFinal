import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class PhotoService {
  Future<String?> pick(BuildContext context, {bool camera = false}) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Persistent photo import is available in the Android and iOS app.',
          ),
        ),
      );
      return null;
    }
    final permission =
        camera
            ? Permission.camera
            : Platform.isIOS
            ? Permission.photos
            : null;
    if (permission != null) {
      final status = await permission.request();
      if (status.isPermanentlyDenied || status.isRestricted) {
        if (context.mounted) {
          await showDialog<void>(
            context: context,
            builder:
                (dialog) => AlertDialog(
                  title: const Text('Photo access needed'),
                  content: const Text(
                    'Allow access in system settings to choose your photo.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(dialog);
                        await openAppSettings();
                      },
                      child: const Text('Open settings'),
                    ),
                  ],
                ),
          );
        }
        return null;
      }
      if (!status.isGranted && !status.isLimited) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Permission denied. You can try again when ready.'),
            ),
          );
        }
        return null;
      }
    }
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final target =
        '${dir.path}/qadam_photo_${DateTime.now().microsecondsSinceEpoch}.jpg';
    await File(file.path).copy(target);
    return target;
  }
}
