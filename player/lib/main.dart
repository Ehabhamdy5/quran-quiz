import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'data/supabase_game_api.dart';
import 'ui/appearance.dart';

// تُمرَّر عند البناء: flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'http://127.0.0.1:54321');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.instance.load();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  // رابط تحدي صديق: ‎?challenge=<معرّف الجولة>‎ (معرّف UUID فقط).
  final challenge = Uri.base.queryParameters['challenge'];
  final valid = challenge != null && RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(challenge);
  runApp(QuizApp(api: SupabaseGameApi(Supabase.instance.client), challengeId: valid ? challenge : null));
}
