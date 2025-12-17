import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:path/path.dart' as p;

enum DownloadType { audio, video }

class VideoRepository {
  final YoutubeExplode _yt;

  VideoRepository(this._yt);

  Future<List<Video>> searchVideos(String query) async {
    final searchResult = await _yt.search.search(query);
    return searchResult.toList();
  }

  // FINAL & DEFINITIVE STRATEGY: Using our own self-hosted Vercel server.
  // This provides a clean IP address and avoids YouTube's bot detection on public APIs.
  Future<String> _getStreamUrlFromApi(String videoId) async {
    // Using the user's deployed Vercel server URL!
    final uri = Uri.https('vm-music-flame.vercel.app', '/api/info', {
      'query': 'https://www.youtube.com/watch?v=$videoId',
    });

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Our server returns {"info": {"url": "..."}}
        final info = data['info'];

        if (info != null && info['url'] != null) {
          return info['url'];
        }
        throw Exception('Could not find a valid URL in the server response.');

      } else {
        String errorMessage = 'Our server failed (HTTP ${response.statusCode}).';
        try {
          final errorData = jsonDecode(response.body);
          if (errorData['error'] != null) {
            errorMessage = 'Server error: ${errorData['error']}';
          }
        } catch (_) {
           errorMessage += ' Body: ${response.body}';
        }
        throw Exception(errorMessage);
      }
    } on SocketException {
      throw Exception('Network error: Could not connect to our server. Please check your internet connection.');
    }
  }

  Future<String> getAudioUrl(String videoId) async {
    return _getStreamUrlFromApi(videoId);
  }

  Future<File> downloadStream(String videoId, String title, DownloadType type) async {
    try {
      final downloadUrl = await _getStreamUrlFromApi(videoId);

      final response = await http.get(Uri.parse(downloadUrl));

      if (response.statusCode != 200) {
        throw Exception('The file server returned an error: ${response.statusCode}');
      }

      final appDir = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory(p.join(appDir.path, 'downloads'));
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final sanitizedTitle = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final file = File(p.join(downloadsDir.path, '$sanitizedTitle.mp3'));
      
      await file.writeAsBytes(response.bodyBytes);
      return file;

    } catch (e) {
      rethrow;
    }
  }

  Future<List<File>> getDownloadedFiles() async {
    final appDir = await getApplicationDocumentsDirectory();
    final downloadsDir = Directory(p.join(appDir.path, 'downloads'));

    if (await downloadsDir.exists()) {
      final files = downloadsDir.listSync();
      return files.whereType<File>().toList();
    } else {
      return [];
    }
  }
}
