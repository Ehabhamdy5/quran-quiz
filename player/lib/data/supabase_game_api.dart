import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'game_api.dart';
import 'models.dart';

class SupabaseGameApi implements GameApi {
  SupabaseGameApi(this.client);
  final SupabaseClient client;

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on PostgrestException catch (e) {
      throw GameException(e.message);
    } on AuthException catch (e) {
      throw GameException(e.message);
    }
  }

  Future<Map<String, dynamic>> _rpc(String fn, Map<String, dynamic> params) => _call(() async {
    final r = await client.rpc(fn, params: params);
    return (r as Map).cast<String, dynamic>();
  });

  @override
  Future<void> ensureSession() => _call(() async {
    if (client.auth.currentSession == null) await client.auth.signInAnonymously();
  });

  @override
  Future<Player?> currentPlayer() => _call(() async {
    final row = await client.from('players').select('display_name, level, time_limit, avatar, photo_path, photo_status').maybeSingle();
    return row == null ? null : Player.fromJson(row);
  });

  @override
  Future<Player> register(String name) async => Player.fromJson(await _rpc('register_player', {'name': name}));

  @override
  Future<RoundStart> startRound(int? categoryId) async => RoundStart.fromJson(await _rpc('start_round', {'p_category': categoryId}));

  @override
  Future<ShownQuestion> showQuestion(String roundId, int position) async =>
      ShownQuestion.fromJson(await _rpc('show_question', {'p_round': roundId, 'p_position': position}));

  @override
  Future<AnswerResult> answer(String roundId, int position, Object? answer) async =>
      AnswerResult.fromJson(await _rpc('answer_question', {'p_round': roundId, 'p_position': position, 'p_answer': answer}));

  @override
  Future<RoundSummary> finishRound(String roundId) async => RoundSummary.fromJson(await _rpc('finish_round', {'p_round': roundId}));

  @override
  Future<List<LeaderboardEntry>> leaderboard({required String kind, int? categoryId}) => _call(() async {
    final rows = await client.rpc('leaderboard', params: {'p_kind': kind, 'p_category': categoryId}) as List;
    return rows.map((r) => LeaderboardEntry.fromJson((r as Map).cast<String, dynamic>())).toList();
  });

  @override
  Future<void> report(String questionId, String reason) =>
      _call(() => client.rpc('report_question', params: {'p_question': questionId, 'p_reason': reason}));

  @override
  Future<RoundStart> startDailyRound() async => RoundStart.fromJson(await _rpc('start_daily_round', {}));

  @override
  Future<DailyStatus> dailyStatus() async => DailyStatus.fromJson(await _rpc('daily_status', {}));

  @override
  Future<ChallengeInfo> challengeInfo(String sourceRoundId) async =>
      ChallengeInfo.fromJson(await _rpc('challenge_info', {'p_source': sourceRoundId}));

  @override
  Future<RoundStart> startChallenge(String sourceRoundId) async =>
      RoundStart.fromJson(await _rpc('start_challenge', {'p_source': sourceRoundId}));

  @override
  Future<PlayerProfile> myProfile() async => PlayerProfile.fromJson(await _rpc('my_profile', {}));

  @override
  Future<List<NotebookEntry>> myNotebook() => _call(() async {
    final rows = await client.rpc('my_notebook') as List;
    return rows.map((r) => NotebookEntry.fromJson((r as Map).cast<String, dynamic>())).toList();
  });

  @override
  Future<Player> updateSettings({int? timeLimit, String? avatar, bool clearAvatar = false}) async =>
      Player.fromJson(await _rpc('update_player_settings', {'p_time_limit': timeLimit, 'p_avatar': avatar, 'p_clear_avatar': clearAvatar}));

  @override
  Future<Player> uploadPhoto(List<int> pngBytes) => _call(() async {
    final uid = client.auth.currentUser!.id;
    // اسم جديد لكل رفع، فلا تبقى نسخة قديمة في ذاكرة المتصفحات.
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.png';
    try {
      await client.storage
          .from('avatars')
          .uploadBinary(path, Uint8List.fromList(pngBytes), fileOptions: const FileOptions(contentType: 'image/png', upsert: true));
    } on StorageException catch (e) {
      throw GameException('تعذّر رفع الصورة: ${e.message}');
    }
    return Player.fromJson(await _rpc('set_player_photo', {'p_path': path}));
  });

  @override
  Future<Player> clearPhoto() async => Player.fromJson(await _rpc('clear_player_photo', {}));

  @override
  Future<List<CategoryStat>> categoryStats() => _call(() async {
    final rows = await client.rpc('category_stats') as List;
    return rows.map((r) => CategoryStat.fromJson((r as Map).cast<String, dynamic>())).toList();
  });

  @override
  Future<void> saveBenefit(String questionId, {bool saved = true}) =>
      _call(() => client.rpc('save_benefit', params: {'p_question': questionId, 'p_saved': saved}));

  @override
  String photoUrl(String path) => client.storage.from('avatars').getPublicUrl(path);

  @override
  String? get accountEmail {
    final e = client.auth.currentUser?.email;
    return e == null || e.isEmpty ? null : e;
  }

  @override
  Future<void> saveAccount(String email, String password) async {
    final invalid = validateAccount(email, password);
    if (invalid != null) throw GameException(invalid);
    try {
      await client.functions.invoke('claim-account', body: {'email': email.trim(), 'password': password});
    } on FunctionException catch (e) {
      final d = e.details;
      throw GameException(d is Map && d['error'] is String ? d['error'] as String : 'تعذّر حفظ الحساب، تحقق من الاتصال وحاول مرة أخرى');
    }
    await _call(() => client.auth.refreshSession());
  }

  @override
  Future<void> signInWithEmail(String email, String password) async {
    final invalid = validateAccount(email, password);
    if (invalid != null) throw GameException(invalid);
    try {
      await client.auth.signInWithPassword(email: email.trim(), password: password);
    } on AuthException catch (e) {
      final wrong = e.code == 'invalid_credentials' || e.statusCode == '400';
      throw GameException(wrong ? 'البريد أو كلمة المرور غير صحيحة' : e.message);
    }
  }

  @override
  Future<void> signOut() => _call(() => client.auth.signOut());

  @override
  Future<void> deleteMyData() async {
    try {
      await client.functions.invoke('delete-account');
    } on FunctionException catch (e) {
      final d = e.details;
      throw GameException(d is Map && d['error'] is String ? d['error'] as String : 'تعذّر حذف بياناتك، تحقق من الاتصال وحاول مرة أخرى');
    }
    // الحساب حُذف من الخادم، فيكفي مسح الجلسة من هذا الجهاز.
    try {
      await client.auth.signOut(scope: SignOutScope.local);
    } on AuthException {
      // الجلسة لم تعد صالحة على الخادم، وقد مُسحت محليًّا.
    }
  }
}
