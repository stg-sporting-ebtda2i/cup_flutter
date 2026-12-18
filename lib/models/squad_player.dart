class SquadPlayerModel {
  final int playerId;
  final String name;
  final String? imgLink;
  final String? imgKey;
  final int rating;
  final String position;
  final String nationality;
  final String club;
  final String league;

  const SquadPlayerModel({
    required this.playerId,
    required this.name,
    required this.imgLink,
    required this.imgKey,
    required this.rating,
    required this.position,
    required this.nationality,
    required this.club,
    required this.league,
  });

  factory SquadPlayerModel.fromJson(Map<String, dynamic> json) {
    return SquadPlayerModel(
      playerId: (json['playerId'] as num).toInt(),
      name: json['name'] as String? ?? 'Unknown',
      imgLink: json['imgLink'] as String?,
      imgKey: json['imgKey'] as String?,
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      position: json['position'] as String? ?? '',
      nationality: json['nationality'] as String? ?? '',
      club: json['club'] as String? ?? '',
      league: json['league'] as String? ?? '',
    );
  }
}