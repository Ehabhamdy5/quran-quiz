import 'models.dart';

/// كل ما يحتاجه التطبيق من الخادم. التصحيح والوقت والنقاط تُحسب هناك.
abstract class GameApi {
  /// يضمن جلسة (دخول مجهول عند أول تشغيل).
  Future<void> ensureSession();
  Future<Player?> currentPlayer();
  Future<Player> register(String name);
  Future<RoundStart> startRound(int? categoryId);
  Future<ShownQuestion> showQuestion(String roundId, int position);

  /// [answer]: رقم الخيار، أو true/false، أو قائمة العناصر بترتيب اللاعب، أو null عند انتهاء الوقت.
  Future<AnswerResult> answer(String roundId, int position, Object? answer);
  Future<RoundSummary> finishRound(String roundId);
  Future<List<LeaderboardEntry>> leaderboard({required String kind, int? categoryId});
  Future<void> report(String questionId, String reason);

  /// تحدي اليوم: خمسة أسئلة موحدة لكل اللاعبين، مرة في اليوم، بنقاط مضاعفة.
  Future<RoundStart> startDailyRound();
  Future<DailyStatus> dailyStatus();

  /// تحدي صديق برابط جولته.
  Future<ChallengeInfo> challengeInfo(String sourceRoundId);
  Future<RoundStart> startChallenge(String sourceRoundId);

  Future<PlayerProfile> myProfile();
  Future<List<NotebookEntry>> myNotebook();

  /// إعدادات الحساب: وقت السؤال والصورة الجاهزة.
  Future<Player> updateSettings({int? timeLimit, String? avatar, bool clearAvatar = false});

  /// يرفع صورة (PNG مصغّرة) ويضعها بانتظار المراجعة.
  Future<Player> uploadPhoto(List<int> pngBytes);
  Future<Player> clearPhoto();

  /// التصنيفات بعدد أسئلتها المنشورة وما أتقنه اللاعب.
  Future<List<CategoryStat>> categoryStats();

  /// يضيف فائدة سؤال إلى الدفتر أو يزيلها.
  Future<void> saveBenefit(String questionId, {bool saved = true});

  /// رابط عرض صورة مرفوعة.
  String photoUrl(String path);
}
