import 'package:flutter/cupertino.dart';
import 'package:my_app/data/repositories/video_repository.dart';
import 'package:my_app/ui/screens/downloads_screen.dart';
import 'package:my_app/ui/screens/player_screen.dart';
import 'package:provider/provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      tabBar: CupertinoTabBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.search),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.down_arrow),
            label: 'Downloads',
          ),
        ],
      ),
      tabBuilder: (BuildContext context, int index) {
        switch (index) {
          case 0:
            return CupertinoTabView(
              builder: (context) {
                return const SearchPage();
              },
            );
          case 1:
            return CupertinoTabView(
              builder: (context) {
                return const DownloadsScreen();
              },
            );
          default:
            return CupertinoTabView(
              builder: (context) {
                return const SearchPage();
              },
            );
        }
      },
    );
  }
}

enum SearchState { initial, loading, loaded, error }

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  var _searchState = SearchState.initial;
  List<Video> _videos = [];
  String _errorMessage = '';

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) return;

    setState(() {
      _searchState = SearchState.loading;
    });

    try {
      final repository = context.read<VideoRepository>();
      final videos = await repository.searchVideos(query);
      setState(() {
        _searchState = SearchState.loaded;
        _videos = videos;
      });
    } catch (e) {
      setState(() {
        _searchState = SearchState.error;
        _errorMessage = 'Failed to load videos: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('YouTube Music'),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: CupertinoSearchTextField(
                onSubmitted: _performSearch,
              ),
            ),
            Expanded(
              child: _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_searchState) {
      case SearchState.initial:
        return const Center(
          child: Text('Search for music to begin.'),
        );
      case SearchState.loading:
        return const Center(
          child: CupertinoActivityIndicator(),
        );
      case SearchState.loaded:
        if (_videos.isEmpty) {
          return const Center(child: Text('No results found.'));
        }
        return _buildVideoList(context, _videos);
      case SearchState.error:
        return Center(
          child: Text(_errorMessage),
        );
    }
  }

  Widget _buildVideoList(BuildContext context, List<Video> videos) {
    return ListView.builder(
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
        return GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => PlayerScreen(video: video),
              ),
            );
          },
          child: Container(
            color: const Color(0x00000000), // Transparent color
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
            child: Row(
              children: [
                SizedBox(
                  width: 120,
                  height: 67.5, // 16:9 aspect ratio
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8.0),
                    child: Image.network(
                      video.thumbnails.mediumResUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: CupertinoColors.darkBackgroundGray,
                          child: const Icon(CupertinoIcons.music_note_2, size: 40, color: CupertinoColors.lightBackgroundGray),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        video.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CupertinoColors.secondaryLabel.resolveFrom(context),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
