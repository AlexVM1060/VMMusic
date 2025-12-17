import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:my_app/data/repositories/video_repository.dart';
import 'package:my_app/ui/screens/player_screen.dart';
import 'package:provider/provider.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late Future<List<File>> _downloadedFilesFuture;

  @override
  void initState() {
    super.initState();
    _loadDownloadedFiles();
  }

  void _loadDownloadedFiles() {
    final repository = context.read<VideoRepository>();
    setState(() {
      _downloadedFilesFuture = repository.getDownloadedFiles();
    });
  }

  Future<void> _deleteFile(File file) async {
    try {
      await file.delete();
      _loadDownloadedFiles(); // Refresh the list
    } catch (e) {
      // Handle error
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Downloads'),
      ),
      child: FutureBuilder<List<File>>(
        future: _downloadedFilesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CupertinoActivityIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final files = snapshot.data;
          if (files == null || files.isEmpty) {
            return const Center(child: Text('No downloads yet.'));
          }

          return ListView.builder(
            itemCount: files.length,
            itemBuilder: (context, index) {
              final file = files[index];
              final fileName = file.path.split('/').last.replaceAll('.mp4', '').replaceAll('.mp3', '');
              final isAudio = file.path.endsWith('.mp3');

              return CupertinoListTile(
                leading: Icon(isAudio ? CupertinoIcons.music_note : CupertinoIcons.video_camera),
                title: Text(fileName, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => _deleteFile(file),
                  child: const Icon(CupertinoIcons.delete, color: CupertinoColors.destructiveRed),
                ),
                onTap: () {
                   Navigator.of(context).push(
                     CupertinoPageRoute(
                       builder: (_) => PlayerScreen(
                         localPath: file.path,
                         trackTitle: fileName,
                         trackAuthor: "Downloaded File", // Placeholder
                         thumbnailUrl: isAudio
                            ? 'https://placehold.co/600x400.png?text=Audio' 
                            : 'https://placehold.co/600x400.png?text=Video',
                       ),
                     ),
                   );
                },
              );
            },
          );
        },
      ),
    );
  }
}

// A basic implementation of CupertinoListTile as it's not in the standard library
class CupertinoListTile extends StatelessWidget {
  final Widget leading;
  final Widget title;
  final Widget? trailing;
  final VoidCallback? onTap;

  const CupertinoListTile({
    super.key,
    required this.leading,
    required this.title,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: CupertinoColors.white,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 16),
            Expanded(child: title),
            if (trailing != null) ...[
              const SizedBox(width: 16),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
