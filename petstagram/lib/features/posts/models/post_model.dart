class PostModel {
  final String id;
  final String ownerId;
  final String? petId;
  final String? caption;
  final String? location;
  final double? lat;
  final double? lng;
  final DateTime createdAt;

  // From view
  final String username;
  final String? ownerAvatar;
  final String? ownerName;
  final String? petName;
  final String? petSpecies;
  final String? petAvatar;
  final int likesCount;
  final int commentsCount;
  final String? thumbnailUrl;
  final List<String> mediaUrls;
  bool isLiked;

  PostModel({
    required this.id,
    required this.ownerId,
    this.petId,
    this.caption,
    this.location,
    this.lat,
    this.lng,
    required this.createdAt,
    required this.username,
    this.ownerAvatar,
    this.ownerName,
    this.petName,
    this.petSpecies,
    this.petAvatar,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.thumbnailUrl,
    this.mediaUrls = const [],
    this.isLiked = false,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    List<String> urls = [];
    if (json['media_urls'] != null) {
      if (json['media_urls'] is List) {
        urls = (json['media_urls'] as List).map((e) => e.toString()).toList();
      }
    }

    return PostModel(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      petId: json['pet_id'] as String?,
      caption: json['caption'] as String?,
      location: json['location'] as String?,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
      username: json['username'] as String? ?? '',
      ownerAvatar: json['owner_avatar'] as String?,
      ownerName: json['owner_name'] as String?,
      petName: json['pet_name'] as String?,
      petSpecies: json['pet_species'] as String?,
      petAvatar: json['pet_avatar'] as String?,
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      commentsCount: (json['comments_count'] as num?)?.toInt() ?? 0,
      thumbnailUrl: json['thumbnail_url'] as String?,
      mediaUrls: urls,
      isLiked: json['is_liked'] as bool? ?? false,
    );
  }

  PostModel copyWith({bool? isLiked, int? likesCount}) {
    return PostModel(
      id: id,
      ownerId: ownerId,
      petId: petId,
      caption: caption,
      location: location,
      lat: lat,
      lng: lng,
      createdAt: createdAt,
      username: username,
      ownerAvatar: ownerAvatar,
      ownerName: ownerName,
      petName: petName,
      petSpecies: petSpecies,
      petAvatar: petAvatar,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount,
      thumbnailUrl: thumbnailUrl,
      mediaUrls: mediaUrls,
      isLiked: isLiked ?? this.isLiked,
    );
  }
}

class CommentModel {
  final String id;
  final String postId;
  final String userId;
  final String content;
  final String? parentId;
  final DateTime createdAt;
  final String username;
  final String? userAvatar;

  const CommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.content,
    this.parentId,
    required this.createdAt,
    required this.username,
    this.userAvatar,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      userId: json['user_id'] as String,
      content: json['content'] as String,
      parentId: json['parent_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      username: json['profiles']?['username'] as String? ?? '',
      userAvatar: json['profiles']?['avatar_url'] as String?,
    );
  }
}
