class ActiveMatch {
  final int id;
  final String status;
  final DateTime createdAt;
  final DateTime startsAt;
  final int durationSeconds;
  final int? maxGameMinute;

  const ActiveMatch({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.startsAt,
    required this.durationSeconds,
    this.maxGameMinute,
  });

  bool get isLive => status.toUpperCase() == 'IN_PROGRESS';
  bool get isFinished =>
      status.toUpperCase() == 'FINISHED' || status.toUpperCase() == 'COMPLETED';

  DateTime get endsAt => startsAt.add(Duration(seconds: durationSeconds));

  int get effectiveDurationSeconds =>
      durationSeconds > 0 ? durationSeconds : 180;

  int get effectiveMaxGameMinute =>
      (maxGameMinute != null && maxGameMinute! > 0) ? maxGameMinute! : 90;

  factory ActiveMatch.fromJson(Map<String, dynamic> json) =>
      ActiveMatch(
        id: json['id'] as int,
        status: json['status'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
        durationSeconds: json['durationSeconds'] as int,
        maxGameMinute: (json['maxGameMinute'] as num?)?.toInt(),
      );
}