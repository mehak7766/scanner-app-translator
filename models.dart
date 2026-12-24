class Lang {
  final String code, name, locale;
  const Lang(this.code, this.name, this.locale);
}

const languages = <Lang>[
  Lang('auto', 'Auto Detect', ''),
  Lang('en', 'English', 'en_US'),
  Lang('ur', 'Urdu', 'ur_PK'),
  Lang('ar', 'Arabic', 'ar_SA'),
  Lang('hi', 'Hindi', 'hi_IN'),
  Lang('fr', 'French', 'fr_FR'),
  Lang('de', 'German', 'de_DE'),
  Lang('es', 'Spanish', 'es_ES'),
  Lang('tr', 'Turkish', 'tr_TR'),
  Lang('ru', 'Russian', 'ru_RU'),
  Lang('zh-cn', 'Chinese', 'zh_CN'),
  Lang('ja', 'Japanese', 'ja_JP'),
  Lang('ko', 'Korean', 'ko_KR'),
];

Lang langByCode(String? code) =>
    languages.firstWhere((l) => l.code == code, orElse: () => languages[1]);

class HistoryItem {
  final String id, source, translated, from, to;
  final DateTime time;
  bool favorite;

  HistoryItem({
    required this.id,
    required this.source,
    required this.translated,
    required this.from,
    required this.to,
    required this.time,
    this.favorite = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'translated': translated,
        'from': from,
        'to': to,
        'time': time.toIso8601String(),
        'favorite': favorite,
      };

  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
        id: j['id'] as String,
        source: j['source'] as String,
        translated: j['translated'] as String,
        from: j['from'] as String,
        to: j['to'] as String,
        time: DateTime.parse(j['time'] as String),
        favorite: j['favorite'] as bool? ?? false,
      );
}
