import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../services/device_service.dart';
import '../utils/colors.dart';
import '../widgets/centered_list.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/photo_image.dart';
import '../widgets/section_title.dart';

/// Week 5 - Part 2: Camera Module (Exercise 1: many photos, latest image,
/// timestamp, and the image path saved in local storage).
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  List<Map<String, dynamic>> photos = []; // newest first

  @override
  void initState() {
    super.initState();
    loadPhotos(cameraKey).then((data) {
      if (mounted) setState(() => photos = data);
    });
  }

  Future<void> takePhoto() async {
    try {
      final photo = await pickPhoto(ImageSource.camera);
      if (photo == null || !mounted) return; // cancelled

      setState(() => photos.insert(0, photo));
      await savePhotos(cameraKey, photos); // saves the image paths
      await addLog(activityKey, 'Photo captured');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera permission required')),
      );
    }
  }

  Future<void> deletePhoto(Map<String, dynamic> photo) async {
    final ok = await confirmDialog(
      context,
      'Delete Photo',
      'Are you sure you want to delete this photo?',
    );
    if (!ok || !mounted) return;

    setState(() => photos.remove(photo));
    await savePhotos(cameraKey, photos);
    try {
      await File(photo['path']).delete();
    } catch (_) {}
    await addLog(activityKey, 'Photo deleted');
  }

  @override
  Widget build(BuildContext context) {
    final latest = photos.isEmpty ? null : photos.first;

    return Scaffold(
      appBar: AppBar(title: Text('Camera (${photos.length} photos)')),
      body: CenteredList(
        children: [
          ElevatedButton.icon(
            onPressed: takePhoto,
            icon: const Icon(Icons.camera_alt),
            label: const Text('Take Photo'),
          ),
          const SizedBox(height: 16),
          if (latest == null) const Center(child: Text('No photos yet.')),
          if (latest != null) ...[
            const SectionTitle('Latest Photo'),
            const SizedBox(height: 8),
            Center(child: PhotoImage(latest['path'], size: 300)),
            const SizedBox(height: 8),
            Text('Captured: ${latest['time']}'),
            Text(
              'Saved path: ${latest['path']}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            const SectionTitle('All Photos'),
            const SizedBox(height: 8),
            for (final p in photos)
              Card(
                child: ListTile(
                  leading: PhotoImage(p['path'], size: 56),
                  title: Text('${p['time']}'),
                  trailing: IconButton(
                    tooltip: 'Delete photo',
                    icon: const Icon(Icons.delete, color: lpuRed),
                    onPressed: () => deletePhoto(p),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
