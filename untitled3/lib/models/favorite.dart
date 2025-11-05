class Favorite {
  final String id;
  final String placeId;
  final String userId;
  final DateTime createdAt;

  Favorite({
    required this.id,
    required this.placeId,
    required this.userId,
    required this.createdAt,
  });

  factory Favorite.fromJson(Map<String, dynamic> json) {
    return Favorite(
      id: json['id'],
      placeId: json['place_id'],
      userId: json['user_id'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'place_id': placeId,
      'user_id': userId,
    };
  }
}