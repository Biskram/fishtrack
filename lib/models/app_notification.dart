class AppNotificationPost {
  final String id;
  final String fish;
  final String photoUrl;
  final String spotName;

  const AppNotificationPost({
    required this.id,
    required this.fish,
    required this.photoUrl,
    required this.spotName,
  });

  factory AppNotificationPost.fromJson(Map<String, dynamic> json) {
    return AppNotificationPost(
      id: json['id'] as String,
      fish: json['fish'] as String? ?? '',
      photoUrl: json['photoUrl'] as String? ?? '',
      spotName: json['spotName'] as String? ?? '',
    );
  }
}

class AppNotification {
  final String id;
  final String type; // LIKE / COMMENT
  final DateTime createdAt;
  final DateTime? readAt;
  final String actorUsername;
  final String? postId;
  final AppNotificationPost? post;

  const AppNotification({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.readAt,
    required this.actorUsername,
    required this.postId,
    required this.post,
  });

  bool get unread => readAt == null;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final postJson = json['post'];
    return AppNotification(
      id: json['id'] as String,
      type: (json['type'] as String?) ?? 'LIKE',
      createdAt: DateTime.parse(json['createdAt'] as String),
      readAt: (json['readAt'] as String?) == null
          ? null
          : DateTime.parse(json['readAt'] as String),
      actorUsername: (json['actorUsername'] as String?) ?? 'Ktoś',
      postId: json['postId'] as String?,
      post: postJson is Map
          ? AppNotificationPost.fromJson(postJson.cast<String, dynamic>())
          : null,
    );
  }
}
