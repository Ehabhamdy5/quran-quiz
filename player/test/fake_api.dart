import 'package:quran_quiz/data/game_api.dart';
import 'package:quran_quiz/data/models.dart';

/// خادم وهمي بقواعد مبسطة: الإجابة الصحيحة للاختيار هي الخيار الأول، وللترتيب ترتيبه الأصلي.
class FakeGameApi implements GameApi {
  FakeGameApi({this.player, List<ShownQuestion>? questions, this.promoteTo}) : questions = questions ?? defaultQuestions;

  Player? player;
  final List<ShownQuestion> questions;
  final String? promoteTo;
  final answers = <Object?>[];
  final reports = <String>[];
  int score = 0;
  int correct = 0;

  static final defaultQuestions = [
    _q(
      1,
      'mcq',
      'ما معنى «الصمد» في قوله تعالى: ﴿الله الصمد﴾؟',
      ['السيد الذي تصمد إليه الخلائق', 'الخالق', 'الرزاق', 'القريب'],
      surah: 112,
      ayah: 2,
    ),
    _q(2, 'true_false', 'نفت الآية أن يكون لله ولد أو والد.', null),
    _q(3, 'ordering', 'رتّب الأحداث', ['الأول', 'الثاني', 'الثالث']),
  ];

  static ShownQuestion _q(int pos, String type, String prompt, List<String>? options, {int? surah, int? ayah}) =>
      q(pos, type, prompt, options, surah: surah, ayah: ayah);

  static ShownQuestion q(int pos, String type, String prompt, List<String>? options, {int? surah, int? ayah, int count = 3}) =>
      ShownQuestion(
        position: pos,
        questionCount: count,
        questionId: 'q$pos',
        type: type,
        prompt: prompt,
        options: options,
        media: null,
        timeLimit: 20,
        timerDelay: 0,
        score: 0,
        categoryId: 8,
        surah: surah,
        ayah: ayah,
      );

  String? email;
  final accounts = <String, String>{};

  @override
  String? get accountEmail => email;

  @override
  Future<void> saveAccount(String e, String password) async {
    final invalid = validateAccount(e, password);
    if (invalid != null) throw GameException(invalid);
    if (accounts.containsKey(e)) throw GameException('هذا البريد مسجّل في حساب آخر؛ استخدم «لدي حساب» للدخول به');
    accounts[e] = password;
    email = e;
  }

  @override
  Future<void> signInWithEmail(String e, String password) async {
    if (accounts[e] != password) throw GameException('البريد أو كلمة المرور غير صحيحة');
    email = e;
    player = const Player(name: 'لاعب محفوظ', level: 'intermediate');
  }

  @override
  Future<void> signOut() async {
    email = null;
    player = null;
  }

  bool deleted = false;
  String? deleteError;

  @override
  Future<void> deleteMyData() async {
    if (deleteError != null) throw GameException(deleteError!);
    deleted = true;
    email = null;
    player = null;
    accounts.clear();
  }

  @override
  Future<void> ensureSession() async {}

  @override
  Future<Player?> currentPlayer() async => player;

  @override
  Future<Player> register(String name) async {
    if (name.trim().length < 2) throw GameException('الاسم من حرفين إلى 24 حرفًا');
    return player = Player(name: name.trim(), level: 'beginner');
  }

  @override
  Future<RoundStart> startRound(int? categoryId) async => RoundStart(roundId: 'r1', questionCount: questions.length, timeLimit: 20);

  @override
  Future<ShownQuestion> showQuestion(String roundId, int position) async => questions[position - 1];

  @override
  Future<AnswerResult> answer(String roundId, int position, Object? answer) async {
    answers.add(answer);
    final q = questions[position - 1];
    final ok = switch (q.type) {
      'true_false' => answer == true,
      'ordering' => answer is List && answer.join('|') == q.options!.join('|'),
      _ => answer == 0,
    };
    final pts = ok ? 15 : 0;
    score += pts;
    if (ok) correct++;
    return AnswerResult(
      isCorrect: ok,
      timedOut: answer == null,
      points: pts,
      streak: ok ? correct : 0,
      score: score,
      correctAnswer: q.type == 'true_false' ? true : (q.type == 'ordering' ? null : 0),
      options: q.options,
      benefit: 'فائدة السؤال $position',
      sourceBook: 'تفسير السعدي',
      sourcePage: 'تفسير الآية 112:$position',
      isLast: position == q.questionCount || position == questions.length,
    );
  }

  @override
  Future<RoundSummary> finishRound(String roundId) async {
    final daily = roundId == 'daily';
    if (daily) dailyPlayed = true;
    return RoundSummary(
      score: daily ? score * 2 : score,
      correct: correct,
      total: questions.length,
      promotedTo: promoteTo,
      roundId: roundId,
      kind: daily ? 'daily' : (roundId == 'challenge' ? 'challenge' : 'normal'),
      dayStreak: 2,
      newBadges: const ['first_round'],
      opponent: roundId == 'challenge' ? const ChallengeScore(name: 'خالد', score: 20, correct: 1, total: 3) : null,
    );
  }

  bool dailyPlayed = false;

  @override
  Future<RoundStart> startDailyRound() async {
    if (dailyPlayed) throw GameException('خضت تحدي اليوم، عد غدًا لتحدٍّ جديد');
    return RoundStart(roundId: 'daily', questionCount: questions.length, timeLimit: 20, kind: 'daily');
  }

  @override
  Future<DailyStatus> dailyStatus() async =>
      DailyStatus(played: dailyPlayed, inProgress: false, score: dailyPlayed ? score * 2 : null, dayStreak: 2, secondsToReset: 5 * 3600);

  @override
  Future<ChallengeInfo> challengeInfo(String sourceRoundId) async => ChallengeInfo(
    roundId: sourceRoundId,
    sender: const ChallengeScore(name: 'خالد', score: 20, correct: 1, total: 3),
    categoryId: 1,
    isMine: false,
    played: false,
  );

  @override
  Future<RoundStart> startChallenge(String sourceRoundId) async =>
      RoundStart(roundId: 'challenge', questionCount: questions.length, timeLimit: 20, kind: 'challenge');

  @override
  Future<PlayerProfile> myProfile() async => PlayerProfile(
    name: player?.name ?? 'أنا',
    level: player?.level ?? 'beginner',
    promoteProgress: 1,
    promoteNeeded: 3,
    dayStreak: 2,
    bestDayStreak: 4,
    rounds: 5,
    bestScore: 120,
    answered: 40,
    correct: 30,
    avgSeconds: 6.5,
    badges: [EarnedBadge('first_round', DateTime(2026, 12, 1)), EarnedBadge('streak_3', DateTime(2026, 12, 3))],
  );

  @override
  Future<List<NotebookEntry>> myNotebook() async => const [
    NotebookEntry(
      questionId: 'q1',
      prompt: 'ما معنى ﴿الصمد﴾؟',
      correctText: 'السيد الذي تصمد إليه الخلائق',
      benefit: 'فائدة الصمد',
      sourceText: 'تفسير السعدي، 112:2',
      categoryId: 2,
    ),
  ];

  @override
  Future<List<LeaderboardEntry>> leaderboard({required String kind, int? categoryId}) async => [
    const LeaderboardEntry(rank: 1, name: 'عبد الله', points: 300, isMe: false),
    LeaderboardEntry(rank: 2, name: kind == 'weekly' ? 'أنا' : 'أنا دائمًا', points: 120, isMe: true),
  ];

  @override
  Future<void> report(String questionId, String reason) async => reports.add('$questionId: $reason');

  int timeLimit = 20;
  String? avatar;
  String? photoPath;

  Player get _me => Player(
    name: player?.name ?? 'أنا',
    level: player?.level ?? 'beginner',
    timeLimit: timeLimit,
    avatar: avatar,
    photoPath: photoPath,
    photoStatus: photoPath == null ? null : 'pending',
  );

  @override
  Future<Player> updateSettings({int? timeLimit, String? avatar, bool clearAvatar = false}) async {
    if (timeLimit != null) this.timeLimit = timeLimit;
    if (avatar != null) this.avatar = avatar;
    if (clearAvatar) this.avatar = null;
    return player = _me;
  }

  @override
  Future<Player> uploadPhoto(List<int> pngBytes) async {
    photoPath = 'me/1.png';
    return player = _me;
  }

  @override
  Future<Player> clearPhoto() async {
    photoPath = null;
    return player = _me;
  }

  final saved = <String>{};

  @override
  Future<void> saveBenefit(String questionId, {bool saved = true}) async =>
      saved ? this.saved.add(questionId) : this.saved.remove(questionId);

  @override
  Future<List<CategoryStat>> categoryStats() async => [
    for (final e in categoryNames.entries)
      CategoryStat(id: e.key, name: e.value, available: e.key == 6 ? 0 : 40 + e.key, mastered: e.key * 2),
  ];

  @override
  String photoUrl(String path) => 'https://example.invalid/$path';
}
