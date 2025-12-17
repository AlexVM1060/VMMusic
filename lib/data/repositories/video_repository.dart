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

  // Search functionality remains, as it's reliable for finding videos.
  Future<List<Video>> searchVideos(String query) async {
    final searchResult = await _yt.search.search(query);
    return searchResult.toList();
  }

  // NEW STRATEGY: Following the user's advice to replicate how apps like Demus work.
  // We are now using a yt-dlp based API, which is the industry standard.
  // This function will be the single source of truth for getting a playable/downloadable URL.
  Future<String> _getStreamUrlFromApi(String videoId) async {
    final uri = Uri.https('yt-dlp-api.vercel.app', '/api/info', {
      'query': 'https://www.youtube.com/watch?v=$videoId',
      'format': 'bestaudio', // We specifically ask for the best audio format
    });

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final info = data['info'];

        // The direct URL should be at the top level when a specific format is requested.
        if (info != null && info['url'] != null) {
          return info['url'];
        }
        // Fallback for unexpected API response structure.
        throw Exception('Could not find a valid URL in the API response.');

      } else {
        // The API failed. Let's try to extract a meaningful error message.
        String errorMessage = 'The download service failed (HTTP ${response.statusCode}).';
        try {
          final errorData = jsonDecode(response.body);
          // Check for the error format we've seen before, like the "bot" error.
          if (errorData['error'] != null) {
            errorMessage = 'Download service error: ${errorData['error']}';
          }
        } catch (_) {
           // If the body is not JSON, just include the raw text.
           errorMessage += ' Body: ${response.body}';
        }
        // This will be caught by the UI and displayed correctly.
        throw Exception(errorMessage);
      }
    } on SocketException {
      // This handles DNS/network failures, like the "Failed host lookup" we saw.
      throw Exception('Network error: Could not connect to the download service. Please check your internet connection.');
    }
  }

  /// Provides a streamable URL for the player screen.
  Future<String> getAudioUrl(String videoId) async {
    return _getStreamUrlFromApi(videoId);
  }

  /// Downloads the audio stream using the robust yt-dlp API method.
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
      // Re-throw the detailed error from _getStreamUrlFromApi to the UI.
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
