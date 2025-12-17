import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_app/data/repositories/video_repository.dart';
import 'package:my_app/ui/screens/home_screen.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final yt = YoutubeExplode();
  runApp(MyApp(yt: yt));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.yt});

  final YoutubeExplode yt;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider(
      // The API key is no longer passed to the repository
      create: (context) => VideoRepository(yt),
      child: const CupertinoApp(
        title: 'YouTube Music',
        debugShowCheckedModeBanner: false,
        home: HomeScreen(),
        theme: CupertinoThemeData(
          brightness: Brightness.dark,
          primaryColor: CupertinoColors.systemRed,
        ),
      ),
    );
  }
}
