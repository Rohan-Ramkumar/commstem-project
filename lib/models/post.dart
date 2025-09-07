// Simple post model without Hive for now
class Post {
  String id;
  String authorId;
  String authorName;
  String authorAvatar;
  String title;
  String content;
  String? imageUrl;
  List<String> tags;
  List<String> likedBy;
  List<Comment> comments;
  DateTime createdAt;
  String type;
  String region;

  Post({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorAvatar,
    required this.title,
    required this.content,
    this.imageUrl,
    required this.tags,
    required this.likedBy,
    required this.comments,
    required this.createdAt,
    required this.type,
    required this.region,
  });

  int get likes => likedBy.length;
  int get commentsCount => comments.length;

  bool isLikedBy(String userId) => likedBy.contains(userId);

  void toggleLike(String userId) {
    if (isLikedBy(userId)) {
      likedBy.remove(userId);
    } else {
      likedBy.add(userId);
    }
  }

  void addComment(Comment comment) {
    comments.add(comment);
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }
}

class Comment {
  String id;
  String authorId;
  String authorName;
  String authorAvatar;
  String content;
  DateTime createdAt;

  Comment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorAvatar,
    required this.content,
    required this.createdAt,
  });

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }
}
