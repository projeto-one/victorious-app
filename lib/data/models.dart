class Devotional {
  final String id;
  final DateTime publishDate;
  final int? dayNumber;
  final String title;
  final String? theme;
  final String? summary;
  final String? verseText;
  final String? verseRef;
  final String? audioUrl;
  final String? imageUrl;
  final int? durationSeconds;

  Devotional({
    required this.id,
    required this.publishDate,
    required this.title,
    this.dayNumber,
    this.theme,
    this.summary,
    this.verseText,
    this.verseRef,
    this.audioUrl,
    this.imageUrl,
    this.durationSeconds,
  });

  factory Devotional.fromMap(Map<String, dynamic> m) => Devotional(
        id: m['id'] as String,
        publishDate: DateTime.parse(m['publish_date'] as String),
        dayNumber: m['day_number'] as int?,
        title: (m['title'] ?? '') as String,
        theme: m['theme'] as String?,
        summary: m['summary'] as String?,
        verseText: m['verse_text'] as String?,
        verseRef: m['verse_ref'] as String?,
        audioUrl: m['audio_url'] as String?,
        imageUrl: m['image_url'] as String?,
        durationSeconds: m['duration_seconds'] as int?,
      );

  /// "Dia 12 de 365": usa o número cadastrado ou o dia do ano da publicação.
  int get dayOfYear =>
      dayNumber ?? publishDate.difference(DateTime(publishDate.year, 1, 1)).inDays + 1;

  String get dateLabel {
    const months = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];
    return '${publishDate.day} ${months[publishDate.month - 1]}';
  }
}

class Profile {
  final String id;
  final String? name;
  final String? email;
  final String? phone;
  final String? avatarUrl;

  Profile({required this.id, this.name, this.email, this.phone, this.avatarUrl});

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        name: m['name'] as String?,
        email: m['email'] as String?,
        phone: m['phone'] as String?,
        avatarUrl: m['avatar_url'] as String?,
      );

  String get firstName {
    final n = (name ?? '').trim();
    if (n.isEmpty) return 'corredor';
    return n.split(RegExp(r'\s+')).first;
  }
}

class UserStats {
  final int streak;
  final Set<int> weekDays; // 0 = domingo ... 6 = sábado
  int get weekCount => weekDays.length;

  UserStats({required this.streak, required this.weekDays});

  factory UserStats.fromMap(Map<String, dynamic> m) => UserStats(
        streak: (m['streak'] ?? 0) as int,
        weekDays: ((m['week_days'] ?? []) as List).map((e) => (e as num).toInt()).toSet(),
      );

  static UserStats empty() => UserStats(streak: 0, weekDays: {});
}

class InProgress {
  final Devotional devotional;
  final int positionSeconds;
  InProgress(this.devotional, this.positionSeconds);

  double get fraction {
    final d = devotional.durationSeconds;
    if (d == null || d <= 0) return 0.3;
    return (positionSeconds / d).clamp(0.0, 1.0);
  }
}
