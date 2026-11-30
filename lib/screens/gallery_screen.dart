import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../services/device_service.dart';
import '../utils/colors.dart';
import '../widgets/centered_list.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/photo_image.dart';
import '../widgets/section_title.dart';

/// Week 5 - Part 3: Gallery Module (Exercise 2: name, size, history,
/// remove images, and the last three selected images).
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<Map<String, dynamic>> history = []; // every selected image, newest first
  Map<String, dynamic>? selected; // the image shown at the top

  @override
  void initState() {
    super.initState();
    loadPhotos(galleryKey).then((data) {
      if (mounted) setState(() => history = data);
    });
  }

  Future<void> selectImage() async {
    try {
      final photo = await pickPhoto(ImageSource.gallery);
      if (photo == null || !mounted) return; // cancelled

      setState(() {
        selected = photo;
        history.insert(0, photo);
      });
      await savePhotos(galleryKey, history); // dashboard history
      await addLog(activityKey, 'Image selected from gallery');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permission denied')),
      );
    }
  }

  Future<void> removeImage(Map<String, dynamic> photo) async {
    final ok = await confirmDialog(
      context,
      'Remove Image',
      'Are you sure you want to remove ${photo['name']}?',
    );
    if (!ok || !mounted) return;

    setState(() {
      history.remove(photo);
      if (identical(selected, photo)) selected = null;
    });
    await savePhotos(galleryKey, history);
    try {
      await File(photo['path']).delete();
    } catch (_) {}
    await addLog(activityKey, 'Image removed from history');
  }

  @override
  Widget build(BuildContext context) {
    final current = selected;

    return Scaffold(
      appBar: AppBar(title: const Text('Photo Gallery')),
      body: CenteredList(
        children: [
          ElevatedButton.icon(
            onPressed: selectImage,
            icon: const Icon(Icons.photo_library),
            label: const Text('Select Image'),
          ),
          const SizedBox(height: 16),
          if (current != null) ...[
            Center(child: PhotoImage(current['path'], size: 300)),
            const SizedBox(height: 8),
            Text('Name: ${current['name']}'),
            Text('Size: ${formatSize(current['size'])}'),
            Text('Selected: ${current['time']}'),
            const SizedBox(height: 16),
          ],
          SectionTitle('Last 3 Selected Images (${history.length} saved)'),
          const SizedBox(height: 8),
          if (history.isEmpty) const Text('No images in the history yet.'),
          for (final p in history.take(3))
            Card(
              child: ListTile(
                leading: PhotoImage(p['path'], size: 56),
                title: Text(p['name'], maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${formatSize(p['size'])}\n${p['time']}'),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: 'Remove image',
                  icon: const Icon(Icons.delete, color: lpuRed),
                  onPressed: () => removeImage(p),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
