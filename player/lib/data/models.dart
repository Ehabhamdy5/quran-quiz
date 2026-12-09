// نماذج بيانات اللعب كما تعيدها دوال الخادم.

const categoryNames = <int, String>{
  1: 'التفسير',
  2: 'معاني الكلمات',
  3: 'قصص القرآن',
  4: 'قصص الأنبياء',
  5: 'الأحكام',
  6: 'أسباب النزول',
  7: 'من القائل؟',
  8: 'غريب القرآن',
};

const levelNames = <String, String>{'beginner': 'مبتدئ', 'intermediate': 'متوسط', 'advanced': 'متقدم'};

class GameException implements Exception {
  GameException(this.message);
  final String message;
  @override
  String toString() => message;
}

class Player {
  const Player({required this.name, required this.level, this.timeLimit = 20, this.avatar, this.photoPath, this.photoStatus});
  final String name;
  final String level;

  /// وقت السؤال الذي اختاره اللاعب: 15 أو 20 أو 30 ثانية.
  final int timeLimit;

  /// صورة جاهزة (p1…p12).
  final String? avatar;

  /// الصورة المرفوعة في حاوية avatars، وحالة مراجعتها: pending | approved | rejected.
  final String? photoPath;
  final String? photoStatus;

  factory Player.fromJson(Map<String, dynamic> j) => Player(
    name: j['display_name'] as String,
    level: j['level'] as String,
    timeLimit: (j['time_limit'] as num? ?? 20).toInt(),
    avatar: j['avatar'] as String?,
    photoPath: j['photo_path'] as String?,
    photoStatus: j['photo_status'] as String?,
  );
}

class RoundStart {
  const RoundStart({required this.roundId, required this.questionCount, required this.timeLimit, this.kind = 'normal'});
  final String roundId;
  final int questionCount;
  final int timeLimit;

  /// normal | daily | challenge
  final String kind;

  factory RoundStart.fromJson(Map<String, dynamic> j) => RoundStart(
    roundId: j['round_id'] as String,
    questionCount: (j['question_count'] as num).toInt(),
    timeLimit: (j['time_limit'] as num).toInt(),
    kind: j['kind'] as String? ?? 'normal',
  );
}

class Media {
  const Media({required this.kind, required this.url, this.start, this.end, required this.alt});
  final String kind; // image | video
  final String url;
  final int? start;
  final int? end;
  final String alt;

  static Media? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    return Media(
      kind: j['kind'] as String,
      url: j['url'] as String,
      start: (j['start'] as num?)?.toInt(),
      end: (j['end'] as num?)?.toInt(),
      alt: j['alt'] as String,
    );
  }
}

List<String>? _strings(Object? j) => j is List ? j.map((e) => e.toString()).toList() : null;

class ShownQuestion {
  const ShownQuestion({
    required this.position,
    required this.questionCount,
    required this.questionId,
    required this.type,
    required this.prompt,
    required this.options,
    required this.media,
    required this.timeLimit,
    required this.timerDelay,
    required this.score,
    this.categoryId,
    this.surah,
    this.ayah,
  });
  final int position;
  final int questionCount;
  final String questionId;
  final String type; // mcq | true_false | visual | ordering
  final String prompt;
  final List<String>? options;
  final Media? media;
  final int timeLimit;
  final int timerDelay;
  final int score;
  final int? categoryId;
  final int? surah;
  final int? ayah;

  factory ShownQuestion.fromJson(Map<String, dynamic> j) => ShownQuestion(
    position: (j['position'] as num).toInt(),
    questionCount: (j['question_count'] as num).toInt(),
    questionId: j['question_id'] as String,
    type: j['type'] as String,
    prompt: j['prompt'] as String,
    options: _strings(j['options']),
    media: Media.fromJson(j['media']),
    timeLimit: (j['time_limit'] as num).toInt(),
    timerDelay: (j['timer_delay'] as num? ?? 0).toInt(),
    score: (j['score'] as num? ?? 0).toInt(),
    categoryId: (j['category_id'] as num?)?.toInt(),
    surah: (j['surah'] as num?)?.toInt(),
    ayah: (j['ayah'] as num?)?.toInt(),
  );
}

class AnswerResult {
  const AnswerResult({
    required this.isCorrect,
    required this.timedOut,
    required this.points,
    required this.streak,
    required this.score,
    required this.correctAnswer,
    required this.options,
    required this.benefit,
    required this.sourceBook,
    this.sourceVolume,
    required this.sourcePage,
    this.media,
    required this.isLast,
  });
  final bool isCorrect;
  final bool timedOut;
  final int points;
  final int streak;
  final int score;
  final Object? correctAnswer;
  final List<String>? options;
  final String benefit;
  final String sourceBook;
  final String? sourceVolume;
  final String sourcePage;
  final Media? media;
  final bool isLast;

  factory AnswerResult.fromJson(Map<String, dynamic> j) {
    final source = (j['source'] as Map).cast<String, dynamic>();
    return AnswerResult(
      isCorrect: j['is_correct'] as bool,
      timedOut: j['timed_out'] as bool,
      points: (j['points'] as num).toInt(),
      streak: (j['streak'] as num? ?? 0).toInt(),
      score: (j['score'] as num).toInt(),
      correctAnswer: j['correct_answer'],
      options: _strings(j['options']),
      benefit: j['benefit'] as String,
      sourceBook: source['book'] as String,
      sourceVolume: source['volume'] as String?,
      sourcePage: source['page'] as String,
      media: Media.fromJson(j['media']),
      isLast: j['is_last'] as bool,
    );
  }

  /// نص الإجابة الصحيحة كما يُعرض للاعب.
  String correctText(String type) {
    if (type == 'true_false') return correctAnswer == true ? 'صواب' : 'خطأ';
    if (type == 'ordering') {
      final o = options ?? const [];
      return [for (var i = 0; i < o.length; i++) '${i + 1}. ${o[i]}'].join('\n');
    }
    final i = (correctAnswer as num?)?.toInt();
    return i != null && options != null && i < options!.length ? options![i] : '';
  }

  String get sourceText => [sourceBook, if (sourceVolume != null && sourceVolume!.isNotEmpty) 'الجزء $sourceVolume', sourcePage].join('، ');
}

class RoundSummary {
  const RoundSummary({
    required this.score,
    required this.correct,
    required this.total,
    this.promotedTo,
    this.roundId,
    this.kind = 'normal',
    this.dayStreak = 0,
    this.newBadges = const [],
    this.opponent,
  });
  final int score;
  final int correct;
  final int total;
  final String? promotedTo;
  final String? roundId;
  final String kind;
  final int dayStreak;
  final List<String> newBadges;

  /// في جولة التحدي: نتيجة من أرسل التحدي.
  final ChallengeScore? opponent;

  factory RoundSummary.fromJson(Map<String, dynamic> j) => RoundSummary(
    score: (j['score'] as num).toInt(),
    correct: (j['correct'] as num).toInt(),
    total: (j['total'] as num).toInt(),
    promotedTo: j['promoted_to'] as String?,
    roundId: j['round_id'] as String?,
    kind: j['kind'] as String? ?? 'normal',
    dayStreak: (j['day_streak'] as num? ?? 0).toInt(),
    newBadges: _strings(j['new_badges']) ?? const [],
    opponent: j['challenge'] is Map ? ChallengeScore.fromJson((j['challenge'] as Map).cast<String, dynamic>()) : null,
  );
}

class ChallengeScore {
  const ChallengeScore({required this.name, required this.score, required this.correct, required this.total});
  final String name;
  final int score;
  final int correct;
  final int total;

  factory ChallengeScore.fromJson(Map<String, dynamic> j) => ChallengeScore(
    name: j['name'] as String? ?? '',
    score: (j['score'] as num).toInt(),
    correct: (j['correct'] as num).toInt(),
    total: (j['total'] as num).toInt(),
  );
}

/// بيانات رابط التحدي قبل قبوله.
class ChallengeInfo {
  const ChallengeInfo({
    required this.roundId,
    required this.sender,
    required this.categoryId,
    required this.isMine,
    required this.played,
    this.myScore,
  });
  final String roundId;
  final ChallengeScore sender;
  final int? categoryId;
  final bool isMine;
  final bool played;
  final int? myScore;

  factory ChallengeInfo.fromJson(Map<String, dynamic> j) => ChallengeInfo(
    roundId: j['round_id'] as String,
    sender: ChallengeScore.fromJson(j),
    categoryId: (j['category_id'] as num?)?.toInt(),
    isMine: j['is_mine'] as bool? ?? false,
    played: j['played'] as bool? ?? false,
    myScore: (j['my_score'] as num?)?.toInt(),
  );
}

class DailyStatus {
  const DailyStatus({required this.played, required this.inProgress, this.score, required this.dayStreak, required this.secondsToReset});
  final bool played;
  final bool inProgress;
  final int? score;
  final int dayStreak;
  final int secondsToReset;

  factory DailyStatus.fromJson(Map<String, dynamic> j) => DailyStatus(
    played: j['played'] as bool? ?? false,
    inProgress: j['in_progress'] as bool? ?? false,
    score: (j['score'] as num?)?.toInt(),
    dayStreak: (j['day_streak'] as num? ?? 0).toInt(),
    secondsToReset: (j['seconds_to_reset'] as num? ?? 0).toInt(),
  );
}

class EarnedBadge {
  const EarnedBadge(this.id, this.earnedAt);
  final String id;
  final DateTime? earnedAt;
}

class PlayerProfile {
  const PlayerProfile({
    required this.name,
    required this.level,
    required this.promoteProgress,
    required this.promoteNeeded,
    required this.dayStreak,
    required this.bestDayStreak,
    required this.rounds,
    required this.bestScore,
    required this.answered,
    required this.correct,
    required this.avgSeconds,
    required this.badges,
    this.avatar,
    this.photoPath,
    this.correctByCategory = const {},
    this.masterNeeded = 30,
  });
  final String name;
  final String level;
  final String? avatar;
  final String? photoPath;

  /// الجولات الجيدة المتتالية نحو الترقية؛ null في أعلى مستوى.
  final int? promoteProgress;
  final int promoteNeeded;
  final int dayStreak;
  final int bestDayStreak;
  final int rounds;
  final int? bestScore;
  final int answered;
  final int correct;
  final double? avgSeconds;
  final List<EarnedBadge> badges;

  /// الإجابات الصحيحة في كل تصنيف (لتقدّم شارات الإتقان).
  final Map<int, int> correctByCategory;
  final int masterNeeded;

  double get accuracy => answered == 0 ? 0 : correct / answered;

  factory PlayerProfile.fromJson(Map<String, dynamic> j) => PlayerProfile(
    name: j['name'] as String,
    level: j['level'] as String,
    avatar: j['avatar'] as String?,
    photoPath: j['photo_path'] as String?,
    promoteProgress: (j['promote_progress'] as num?)?.toInt(),
    promoteNeeded: (j['promote_needed'] as num? ?? 3).toInt(),
    dayStreak: (j['day_streak'] as num? ?? 0).toInt(),
    bestDayStreak: (j['best_day_streak'] as num? ?? 0).toInt(),
    rounds: (j['rounds'] as num? ?? 0).toInt(),
    bestScore: (j['best_score'] as num?)?.toInt(),
    answered: (j['answered'] as num? ?? 0).toInt(),
    correct: (j['correct'] as num? ?? 0).toInt(),
    avgSeconds: (j['avg_seconds'] as num?)?.toDouble(),
    correctByCategory: {
      for (final e in ((j['correct_by_category'] as Map?) ?? const {}).entries) int.parse('${e.key}'): (e.value as num).toInt(),
    },
    masterNeeded: (j['master_needed'] as num? ?? 30).toInt(),
    badges: [
      for (final b in (j['badges'] as List? ?? const []))
        EarnedBadge((b as Map)['badge'] as String, DateTime.tryParse(b['earned_at'] as String? ?? '')),
    ],
  );
}

/// سؤال أخطأ فيه اللاعب، بإجابته الصحيحة وفائدته.
class NotebookEntry {
  const NotebookEntry({
    required this.questionId,
    required this.prompt,
    required this.correctText,
    required this.benefit,
    required this.sourceText,
    required this.categoryId,
  });
  final String questionId;
  final String prompt;
  final String correctText;
  final String benefit;
  final String sourceText;
  final int? categoryId;

  factory NotebookEntry.fromJson(Map<String, dynamic> j) {
    final source = (j['source'] as Map).cast<String, dynamic>();
    final type = j['type'] as String;
    final options = _strings(j['options']);
    final answer = j['correct_answer'];
    String correct;
    if (type == 'true_false') {
      correct = answer == true ? 'صواب' : 'خطأ';
    } else if (type == 'ordering') {
      final o = options ?? const [];
      correct = [for (var i = 0; i < o.length; i++) '${i + 1}. ${o[i]}'].join('\n');
    } else {
      final i = (answer as num?)?.toInt();
      correct = i != null && options != null && i < options.length ? options[i] : '';
    }
    final volume = source['volume'] as String?;
    return NotebookEntry(
      questionId: j['question_id'] as String,
      prompt: j['prompt'] as String,
      correctText: correct,
      benefit: j['benefit'] as String,
      sourceText: [source['book'], if (volume != null && volume.isNotEmpty) 'الجزء $volume', source['page']].join('، '),
      categoryId: (j['category_id'] as num?)?.toInt(),
    );
  }
}

class LeaderboardEntry {
  const LeaderboardEntry({required this.rank, required this.name, required this.points, required this.isMe, this.avatar, this.photoPath});
  final int rank;
  final String name;
  final int points;
  final bool isMe;
  final String? avatar;
  final String? photoPath;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
    rank: (j['rank'] as num).toInt(),
    name: j['display_name'] as String,
    points: (j['points'] as num).toInt(),
    isMe: j['is_me'] as bool,
    avatar: j['avatar'] as String?,
    photoPath: j['photo_path'] as String?,
  );
}

/// الشارات المعروفة: الاسم، والوصف، والأيقونة تُختار في الواجهة.
const badgeInfo = <String, (String, String)>{
  'first_round': ('البداية', 'أنهيت أول جولة'),
  'perfect_round': ('جولة كاملة', 'أجبت عن كل أسئلة جولة بلا خطأ'),
  'daily_player': ('تحدي اليوم', 'أنهيت تحدي اليوم'),
  'challenger': ('المتحدّي', 'خضت تحديًا من صديق'),
  'streak_3': ('ثلاثة أيام', 'لعبت ثلاثة أيام متتالية'),
  'streak_7': ('أسبوع كامل', 'لعبت سبعة أيام متتالية'),
  'streak_30': ('شهر من المواظبة', 'لعبت ثلاثين يومًا متتالية'),
  'rounds_10': ('عشر جولات', 'أنهيت عشر جولات'),
  'rounds_50': ('خمسون جولة', 'أنهيت خمسين جولة'),
  'master_1': ('متقن التفسير', 'ثلاثون إجابة صحيحة في التفسير'),
  'master_2': ('متقن معاني الكلمات', 'ثلاثون إجابة صحيحة في معاني الكلمات'),
  'master_3': ('متقن قصص القرآن', 'ثلاثون إجابة صحيحة في قصص القرآن'),
  'master_4': ('متقن قصص الأنبياء', 'ثلاثون إجابة صحيحة في قصص الأنبياء'),
  'master_5': ('متقن الأحكام', 'ثلاثون إجابة صحيحة في الأحكام'),
  'master_6': ('متقن أسباب النزول', 'ثلاثون إجابة صحيحة في أسباب النزول'),
  'master_7': ('متقن «من القائل؟»', 'ثلاثون إجابة صحيحة في «من القائل؟»'),
  'master_8': ('متقن غريب القرآن', 'ثلاثون إجابة صحيحة في غريب القرآن'),
};

/// تصنيف في الرئيسية: عدد أسئلته المنشورة، وما أتقنه اللاعب منها.
class CategoryStat {
  const CategoryStat({required this.id, required this.name, required this.available, required this.mastered});
  final int id;
  final String name;
  final int available;
  final int mastered;

  factory CategoryStat.fromJson(Map<String, dynamic> j) => CategoryStat(
    id: (j['id'] as num).toInt(),
    name: j['name'] as String,
    available: (j['available'] as num? ?? 0).toInt(),
    mastered: (j['mastered'] as num? ?? 0).toInt(),
  );
}

/// أسماء السور لعرض موضع الآية.
const surahNames = <String>[
  'الفاتحة', 'البقرة', 'آل عمران', 'النساء', 'المائدة', 'الأنعام', 'الأعراف', 'الأنفال', 'التوبة', 'يونس', //
  'هود', 'يوسف', 'الرعد', 'إبراهيم', 'الحجر', 'النحل', 'الإسراء', 'الكهف', 'مريم', 'طه', //
  'الأنبياء', 'الحج', 'المؤمنون', 'النور', 'الفرقان', 'الشعراء', 'النمل', 'القصص', 'العنكبوت', 'الروم', //
  'لقمان', 'السجدة', 'الأحزاب', 'سبأ', 'فاطر', 'يس', 'الصافات', 'ص', 'الزمر', 'غافر', //
  'فصلت', 'الشورى', 'الزخرف', 'الدخان', 'الجاثية', 'الأحقاف', 'محمد', 'الفتح', 'الحجرات', 'ق', //
  'الذاريات', 'الطور', 'النجم', 'القمر', 'الرحمن', 'الواقعة', 'الحديد', 'المجادلة', 'الحشر', 'الممتحنة', //
  'الصف', 'الجمعة', 'المنافقون', 'التغابن', 'الطلاق', 'التحريم', 'الملك', 'القلم', 'الحاقة', 'المعارج', //
  'نوح', 'الجن', 'المزمل', 'المدثر', 'القيامة', 'الإنسان', 'المرسلات', 'النبأ', 'النازعات', 'عبس', //
  'التكوير', 'الانفطار', 'المطففين', 'الانشقاق', 'البروج', 'الطارق', 'الأعلى', 'الغاشية', 'الفجر', 'البلد', //
  'الشمس', 'الليل', 'الضحى', 'الشرح', 'التين', 'العلق', 'القدر', 'البينة', 'الزلزلة', 'العاديات', //
  'القارعة', 'التكاثر', 'العصر', 'الهمزة', 'الفيل', 'قريش', 'الماعون', 'الكوثر', 'الكافرون', 'النصر', //
  'المسد', 'الإخلاص', 'الفلق', 'الناس',
];

String? surahName(int? n) => n == null || n < 1 || n > surahNames.length ? null : surahNames[n - 1];

/// رابط الآية في مصحف تطبيق «سورة» على الويب (من منتجات مركز تفسير).
Uri surahAppAyahUrl(int surah, int ayah) => Uri.https('web.surahapp.com', '/ar/quran/', {'surah': '$surah', 'aya': '$ayah'});
