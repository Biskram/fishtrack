class FriendUser {
  final String id;
  final String username;
  final int xp;
  final DateTime createdAt;

  const FriendUser({
    required this.id,
    required this.username,
    required this.xp,
    required this.createdAt,
  });

  factory FriendUser.fromJson(Map<String, dynamic> json) {
    return FriendUser(
      id: json['id'] as String,
      username: json['username'] as String? ?? 'Wędkarz',
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
