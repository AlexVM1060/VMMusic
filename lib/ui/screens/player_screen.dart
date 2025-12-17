import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:just_audio/just_audio.dart';
import 'package:my_app/data/repositories/video_repository.dart';
import 'package:provider/provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class PlayerScreen extends StatefulWidget {
  final Video? video;
  final String? localPath;
  final String? trackTitle;
  final String? trackAuthor;
  final String? thumbnailUrl;

  const PlayerScreen({
    super.key,
    this.video,
    this.localPath,
    this.trackTitle,
    this.trackAuthor,
    this.thumbnailUrl,
  }) : assert(video != null || localPath != null, 'Either video or localPath must be provided.');

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    if (widget.localPath != null) {
      _audioPlayer.setFilePath(widget.localPath!).then((_) {
        _audioPlayer.play();
      });
    } else {
      _getAudioUrl().then((url) {
        if (mounted) {
          _audioPlayer.setUrl(url);
          _audioPlayer.play();
        }
      }).catchError((e) {
        if (mounted) {
          _showErrorDialog('Playback Failed', e);
        }
      });
    }
  }

  Future<String> _getAudioUrl() async {
    final repository = context.read<VideoRepository>();
    return await repository.getAudioUrl(widget.video!.id.value);
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _showErrorDialog(String title, Object e) {
    String errorMessage = e.toString();

    if (errorMessage.contains('VideoUnplayableException') || errorMessage.contains('is unplayable') || errorMessage.contains('unavailable')) {
      errorMessage = 'This video cannot be played or downloaded. It may be private, age-restricted, or unavailable in your country.';
    } else if (errorMessage.contains('SocketException') || errorMessage.contains('Network error') || errorMessage.contains('Failed host lookup')) {
      errorMessage = 'A network error occurred. Please check your internet connection and try again.';
    } else {
      // CRITICAL FIX: No more generic messages. Show the actual error from the repository.
      // This will allow us to see the real reason for the failure.
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    }

    showCupertinoDialog(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(errorMessage),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () {
              Navigator.of(context).pop(); // Dismiss dialog
              if (title == 'Playback Failed') {
                Navigator.of(context).pop();
              }
            },
          )
        ],
      ),
    );
  }

  void _handleDownload(DownloadType type) async {
    if (widget.video == null) return; // Cannot download a local file
    try {
      final repository = context.read<VideoRepository>();
      final file = await repository.downloadStream(widget.video!.id.value, widget.video!.title, type);
      showCupertinoDialog(
        context: context,
        builder: (BuildContext context) => CupertinoAlertDialog(
          title: const Text('Download Complete'),
          content: Text('Song saved to: ${file.path}'),
          actions: [
            CupertinoDialogAction(
              child: const Text('OK'),
              onPressed: () => Navigator.of(context).pop(),
            )
          ],
        ),
      );
    } catch (e) {
      _showErrorDialog('Download Failed', e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.trackTitle ?? widget.video!.title;
    final author = widget.trackAuthor ?? widget.video!.author;
    final imageUrl = widget.thumbnailUrl ?? widget.video!.thumbnails.maxResUrl;
    final isLocalFile = widget.localPath != null;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(title),
        trailing: isLocalFile
            ? null // Hide download button for local files
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () {
                  showCupertinoModalPopup(
                    context: context,
                    builder: (BuildContext context) => CupertinoActionSheet(
                      title: const Text('Download Options'),
                      message: const Text('Select the format you want to download.'),
                      actions: <CupertinoActionSheetAction>[
                        CupertinoActionSheetAction(
                          child: const Text('Audio Only'),
                          onPressed: () {
                            Navigator.pop(context);
                            _handleDownload(DownloadType.audio);
                          },
                        ),
                        CupertinoActionSheetAction(
                          child: const Text('Video'),
                          onPressed: () {
                            Navigator.pop(context);
                            _handleDownload(DownloadType.video);
                          },
                        ),
                      ],
                      cancelButton: CupertinoActionSheetAction(
                        isDefaultAction: true,
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                  );
                },
                child: const Icon(CupertinoIcons.down_arrow),
              ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(imageUrl),
            ),
            const SizedBox(height: 32),
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(author, style: const TextStyle(fontSize: 16, color: CupertinoColors.inactiveGray)),
            const SizedBox(height: 32),
            _buildControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return StreamBuilder<PlayerState>(
      stream: _audioPlayer.playerStateStream,
      builder: (context, snapshot) {
        final playerState = snapshot.data;
        final processingState = playerState?.processingState;
        final playing = playerState?.playing;

        if (processingState == ProcessingState.loading || processingState == ProcessingState.buffering) {
          return const CupertinoActivityIndicator();
        } else if (playing != true) {
          return CupertinoButton(
            onPressed: _audioPlayer.play,
            child: const Icon(CupertinoIcons.play_arrow_solid, size: 64),
          );
        } else if (processingState != ProcessingState.completed) {
          return CupertinoButton(
            onPressed: _audioPlayer.pause,
            child: const Icon(CupertinoIcons.pause_solid, size: 64),
          );
        } else {
          return CupertinoButton(
            onPressed: () => _audioPlayer.seek(Duration.zero),
            child: const Icon(CupertinoIcons.refresh_bold, size: 64),
          );
        }
      },
    );
  }
}
