import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<({String url, String anonKey})> _loadSupabaseConfig() async {
  if (_supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty) {
    return (url: _supabaseUrl, anonKey: _supabaseAnonKey);
  }

  await dotenv.load(fileName: '.env');
  final url = dotenv.env['SUPABASE_URL'];
  final anonKey = dotenv.env['SUPABASE_ANON_KEY'];
  if (url == null || anonKey == null || url.isEmpty || anonKey.isEmpty) {
    throw StateError(
      'SUPABASE_URL e SUPABASE_ANON_KEY mancanti. '
      'In locale usa .env; in produzione passa --dart-define.',
    );
  }
  return (url: url, anonKey: anonKey);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = await _loadSupabaseConfig();
  await Supabase.initialize(
    url: config.url,
    publishableKey: config.anonKey,
  );
  runApp(const SanremoApp());
}

class SanremoApp extends StatelessWidget {
  const SanremoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sanremo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B3A6B)),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const SanremoHomePage(),
    );
  }
}

class SanremoHomePage extends StatelessWidget {
  const SanremoHomePage({super.key});

  static const _bannerAsset = 'assets/branding/banner_strip.png';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 64,
        centerTitle: true,
        titleSpacing: 0,
        title: const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Image(
            image: AssetImage(_bannerAsset),
            height: 44,
            fit: BoxFit.contain,
          ),
        ),
      ),
      body: const SizedBox.expand(),
    );
  }
}
