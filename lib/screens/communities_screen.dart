import 'package:flutter/material.dart';
import 'dart:io';
import '../models/post.dart';
import '../services/auth_service.dart';
import 'create_post_screen.dart';
import 'post_detail_screen.dart';

class CommunitiesScreen extends StatefulWidget {
  const CommunitiesScreen({super.key});

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  final List<Post> _userPosts = [];
  final List<Map<String, dynamic>> _samplePosts = [
    {
      'author': 'GreenGrow Labs',
      'avatar': 'https://i.pravatar.cc/100?img=5',
      'title': 'Early Blight alert in coastal regions',
      'image': 'https://images.unsplash.com/photo-1530822847156-5df684ec5d8f?q=80&w=1200&auto=format&fit=crop',
      'tags': ['Disease Alerts', 'Tomato', 'Fungal'],
      'likes': 128,
      'comments': 23,
      'time': '2h',
      'region': 'Coastal',
      'type': 'Disease Alerts',
      'excerpt': 'Humidity spikes are driving early fungal growth. Consider morning-only watering and increase spacing.'
    },
    {
      'author': 'AgroTips Daily',
      'avatar': 'https://i.pravatar.cc/100?img=7',
      'title': 'Neem oil dilution that actually works',
      'image': 'https://images.unsplash.com/photo-1615114814213-a42fa1e58c4e?q=80&w=1200&auto=format&fit=crop',
      'tags': ['Tips', 'Organic', 'Fungal'],
      'likes': 254,
      'comments': 41,
      'time': '5h',
      'region': 'All',
      'type': 'Tips',
      'excerpt': 'Use 1:10 neem oil dilution with a mild soap emulsifier. Spray at dusk to protect pollinators.'
    },
    {
      'author': 'Soil & Science',
      'avatar': 'https://i.pravatar.cc/100?img=11',
      'title': 'New study: spacing reduces leaf wetness by 27%',
      'image': 'https://images.unsplash.com/photo-1519046904884-53103b34b206?q=80&w=1200&auto=format&fit=crop',
      'tags': ['Research', 'Canopy', 'Best Practices'],
      'likes': 93,
      'comments': 12,
      'time': '1d',
      'region': 'All',
      'type': 'Research',
      'excerpt': 'Airflow through canopy shown to reduce fungal pressure—especially at >75% humidity.'
    },
    {
      'author': 'FarmWatch AU',
      'avatar': 'https://i.pravatar.cc/100?img=15',
      'title': 'Aphid surge likely next week in VIC',
      'image': 'https://images.unsplash.com/photo-1563339032-97b5a5c7ca40?q=80&w=1200&auto=format&fit=crop',
      'tags': ['Pests', 'Regional', 'Victoria'],
      'likes': 176,
      'comments': 34,
      'time': '3h',
      'region': 'Victoria',
      'type': 'Regional',
      'excerpt': 'Warm spell plus low wind will increase vector activity. Prepare reflective mulch or row covers.'
    },
  ];

  final List<String> _filters = [
    'All',
    'Disease Alerts',
    'Tips',
    'Research',
    'Regional',
  ];

  String _activeFilter = 'All';
  String _query = '';

  List<dynamic> get _filteredPosts {
    // Combine user posts and sample posts
    final allPosts = <dynamic>[];
    
    // Add user posts (Post objects)
    allPosts.addAll(_userPosts);
    
    // Add sample posts (Map objects)
    allPosts.addAll(_samplePosts);
    
    // Filter by type
    final byType = _activeFilter == 'All'
        ? allPosts
        : allPosts.where((p) {
            if (p is Post) {
              return p.type == _activeFilter;
            } else {
              return p['type'] == _activeFilter;
            }
          }).toList();
    
    if (_query.trim().isEmpty) return byType;
    final q = _query.toLowerCase();
    
    return byType.where((p) {
      if (p is Post) {
        final t = p.title.toLowerCase();
        final c = p.content.toLowerCase();
        final tags = p.tags.join(' ').toLowerCase();
        return t.contains(q) || c.contains(q) || tags.contains(q);
      } else {
        final t = (p['title'] as String).toLowerCase();
        final e = (p['excerpt'] as String).toLowerCase();
        final tags = (p['tags'] as List).join(' ').toLowerCase();
        return t.contains(q) || e.contains(q) || tags.contains(q);
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Communities'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchAndFilters(),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _filteredPosts.length,
                itemBuilder: (context, index) {
                  final post = _filteredPosts[index];
                  if (post is Post) {
                    return _UserPostCard(post: post, onUpdate: () => setState(() {}));
                  } else {
                    return _SamplePostCard(post: post);
                  }
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push<Post>(
            context,
            MaterialPageRoute(
              builder: (context) => const CreatePostScreen(),
            ),
          );
          
          if (result != null) {
            setState(() {
              _userPosts.insert(0, result); // Add new post at the top
            });
          }
        },
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('New Post'),
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Search posts, tags, regions...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: const Color(0xFFF6F8F6),
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemBuilder: (context, i) {
                final f = _filters[i];
                final selected = _activeFilter == f;
                return ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  onSelected: (_) => setState(() => _activeFilter = f),
                  selectedColor: const Color(0xFF4CAF50).withOpacity(0.18),
                  labelStyle: TextStyle(
                    color: selected ? const Color(0xFF2E7D32) : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: selected ? const Color(0xFF4CAF50) : Colors.grey.shade300),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemCount: _filters.length,
            ),
          ),
        ],
      ),
    );
  }
}

// User-created posts with like/comment functionality
class _UserPostCard extends StatelessWidget {
  final Post post;
  final VoidCallback onUpdate;
  
  const _UserPostCard({required this.post, required this.onUpdate});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final user = authService.currentUser;
    final isLiked = user != null && post.isLikedBy(user.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      elevation: 3,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PostDetailScreen(post: post),
            ),
          );
          onUpdate(); // Refresh the UI after returning
        },
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _UserPostHeader(post: post),
            if (post.imageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.zero, bottom: Radius.zero),
                child: AspectRatio(
                  aspectRatio: 16/9,
                  child: post.imageUrl!.startsWith('http')
                      ? Image.network(
                          post.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFFF1F5F1),
                            child: const Center(child: Icon(Icons.broken_image_rounded, color: Colors.grey)),
                          ),
                        )
                      : Image.file(
                          File(post.imageUrl!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFFF1F5F1),
                            child: const Center(child: Icon(Icons.broken_image_rounded, color: Colors.grey)),
                          ),
                        ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    post.content,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Colors.grey.shade800,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  if (post.tags.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: -8,
                      children: post.tags.map<Widget>((t) => Chip(
                        label: Text('#$t'),
                        backgroundColor: const Color(0xFF4CAF50).withOpacity(0.08),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        labelStyle: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.w600),
                      )).toList(),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (user != null) {
                            post.toggleLike(user.id);
                            onUpdate();
                          }
                        },
                        child: Row(
                          children: [
                            Icon(
                              isLiked ? Icons.favorite : Icons.favorite_border,
                              size: 18,
                              color: isLiked ? Colors.red : Colors.grey.shade700,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${post.likes}',
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      _IconText(icon: Icons.mode_comment_outlined, text: '${post.commentsCount}'),
                      const Spacer(),
                      Text(post.timeAgo, style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Sample posts (read-only)
class _SamplePostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  const _SamplePostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      elevation: 3,
      shadowColor: Colors.black12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SamplePostHeader(post: post),
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.zero, bottom: Radius.zero),
            child: AspectRatio(
              aspectRatio: 16/9,
              child: Image.network(
                post['image'],
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFFF1F5F1),
                  child: const Center(child: Icon(Icons.broken_image_rounded, color: Colors.grey)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post['title'],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2E7D32),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  post['excerpt'],
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: -8,
                  children: (post['tags'] as List).map<Widget>((t) => Chip(
                    label: Text('#$t'),
                    backgroundColor: const Color(0xFF4CAF50).withOpacity(0.08),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    labelStyle: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.w600),
                  )).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _IconText(icon: Icons.favorite_border, text: '${post['likes']}'),
                    const SizedBox(width: 16),
                    _IconText(icon: Icons.mode_comment_outlined, text: '${post['comments']}'),
                    const Spacer(),
                    Text(post['time'], style: TextStyle(color: Colors.grey.shade600)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Header for user posts
class _UserPostHeader extends StatelessWidget {
  final Post post;
  const _UserPostHeader({required this.post});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      leading: CircleAvatar(backgroundImage: NetworkImage(post.authorAvatar)),
      title: Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(post.type),
      trailing: IconButton(
        icon: const Icon(Icons.more_horiz_rounded),
        onPressed: () {},
      ),
    );
  }
}

// Header for sample posts
class _SamplePostHeader extends StatelessWidget {
  final Map<String, dynamic> post;
  const _SamplePostHeader({required this.post});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      leading: CircleAvatar(backgroundImage: NetworkImage(post['avatar'])),
      title: Text(post['author'], style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(post['type']),
      trailing: IconButton(
        icon: const Icon(Icons.more_horiz_rounded),
        onPressed: () {},
      ),
    );
  }
}

class _IconText extends StatelessWidget {
  final IconData icon;
  final String text;
  const _IconText({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade700),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: Colors.grey.shade800, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
