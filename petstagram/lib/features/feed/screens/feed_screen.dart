import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../pets/models/pet_model.dart';
import '../../posts/models/post_model.dart';
import '../../posts/widgets/post_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<PostModel> _posts = [];
  List<PetModel> _storyPets = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _page = 0;
  static const int _pageSize = 10;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadFeed();
    _loadStories();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels > _scrollController.position.maxScrollExtent - 300) {
      if (!_isLoadingMore) _loadMore();
    }
  }

  Future<void> _loadStories() async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null) return;

    // Load pets from followed users + own pets
    final data = await SupabaseConfig.client
        .from('pets')
        .select()
        .order('created_at', ascending: false)
        .limit(20);

    if (mounted) {
      setState(() => _storyPets = (data as List).map((e) => PetModel.fromJson(e)).toList());
    }
  }

  Future<void> _loadFeed() async {
    final userId = SupabaseConfig.currentUserId;

    try {
      final data = await SupabaseConfig.client
          .from('posts_with_details')
          .select()
          .order('created_at', ascending: false)
          .range(0, _pageSize - 1);

      List<PostModel> posts = (data as List).map((e) => PostModel.fromJson(e)).toList();

      if (userId != null && posts.isNotEmpty) {
        final postIds = posts.map((p) => p.id).toList();
        final likes = await SupabaseConfig.client
            .from('likes')
            .select('post_id')
            .eq('user_id', userId)
            .inFilter('post_id', postIds);

        final likedIds = (likes as List).map((l) => l['post_id'] as String).toSet();
        posts = posts.map((p) => p.copyWith(isLiked: likedIds.contains(p.id))).toList();
      }

      if (mounted) setState(() {
        _posts = posts;
        _isLoading = false;
        _page = 1;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);

    try {
      final data = await SupabaseConfig.client
          .from('posts_with_details')
          .select()
          .order('created_at', ascending: false)
          .range(_page * _pageSize, (_page + 1) * _pageSize - 1);

      final newPosts = (data as List).map((e) => PostModel.fromJson(e)).toList();
      if (mounted) {
        setState(() {
          _posts.addAll(newPosts);
          _page++;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _refresh() async {
    _page = 0;
    await _loadFeed();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: AppColors.primary,
        child: _isLoading ? _buildSkeleton() : _buildFeed(),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🐾', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 6),
          const Text(
            'Petstagram',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.favorite_border_rounded),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.send_outlined),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildFeed() {
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(child: _buildStories()),
        SliverToBoxAdapter(child: const Divider(height: 1)),
        if (_posts.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🐾', style: TextStyle(fontSize: 60)),
                  const SizedBox(height: 16),
                  const Text(
                    'Henüz gönderi yok',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'İlk paylaşımı sen yap!',
                    style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/new-post'),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Gönderi Oluştur'),
                  ),
                ],
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index == _posts.length) {
                  return _isLoadingMore
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                        )
                      : const SizedBox.shrink();
                }
                return PostCard(
                  post: _posts[index],
                  onLikeChanged: _loadFeed,
                );
              },
              childCount: _posts.length + 1,
            ),
          ),
      ],
    );
  }

  Widget _buildStories() {
    return SizedBox(
      height: 100,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        scrollDirection: Axis.horizontal,
        children: [
          _buildAddStory(),
          ..._storyPets.map((pet) => _buildStoryItem(pet)),
        ],
      ),
    );
  }

  Widget _buildAddStory() {
    return GestureDetector(
      onTap: () => context.push('/new-post'),
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceVariant,
                    border: Border.all(color: AppColors.border, width: 2),
                  ),
                  child: const Icon(Icons.add_rounded, color: AppColors.primary, size: 28),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text('Paylaş', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildStoryItem(PetModel pet) {
    return GestureDetector(
      onTap: () => context.push('/pet/${pet.id}'),
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.storyGradient,
              ),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  color: AppColors.surfaceVariant,
                  image: pet.avatarUrl != null
                      ? DecorationImage(
                          image: CachedNetworkImageProvider(pet.avatarUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: pet.avatarUrl == null
                    ? Center(
                        child: Text(pet.speciesEmoji, style: const TextStyle(fontSize: 24)),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 60,
              child: Text(
                pet.name,
                style: const TextStyle(fontSize: 11, color: AppColors.textPrimary),
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceVariant,
      highlightColor: AppColors.border,
      child: ListView.builder(
        itemCount: 3,
        itemBuilder: (context, index) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const CircleAvatar(radius: 20, backgroundColor: Colors.white),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(width: 120, height: 12, color: Colors.white),
                      const SizedBox(height: 4),
                      Container(width: 80, height: 10, color: Colors.white),
                    ],
                  ),
                ],
              ),
            ),
            Container(height: 300, color: Colors.white),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
