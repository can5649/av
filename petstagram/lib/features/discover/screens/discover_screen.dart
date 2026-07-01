import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../posts/models/post_model.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchController = TextEditingController();
  List<PostModel> _posts = [];
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  bool _isSearching = false;
  String _selectedFilter = 'Tümü';

  final List<String> _filters = ['Tümü', 'Kedi 🐱', 'Köpek 🐶', 'Kuş 🐦', 'Tavşan 🐰', 'Diğer 🐾'];

  @override
  void initState() {
    super.initState();
    _loadDiscover();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_searchController.text.isEmpty) {
      setState(() => _isSearching = false);
      _loadDiscover();
    } else {
      setState(() => _isSearching = true);
      _search(_searchController.text);
    }
  }

  Future<void> _loadDiscover() async {
    try {
      var query = SupabaseConfig.client
          .from('posts_with_details')
          .select()
          .order('likes_count', ascending: false);

      if (_selectedFilter != 'Tümü') {
        query = query.ilike('pet_species', '%${_selectedFilter.split(' ').first}%');
      }

      final data = await query.limit(30);

      if (mounted) {
        setState(() {
          _posts = (data as List).map((e) => PostModel.fromJson(e)).toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _search(String query) async {
    try {
      final usersData = await SupabaseConfig.client
          .from('profiles')
          .select()
          .or('username.ilike.%$query%,full_name.ilike.%$query%')
          .limit(10);

      if (mounted) {
        setState(() => _users = (usersData as List).cast<Map<String, dynamic>>());
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: _buildSearchBar(),
        titleSpacing: 16,
      ),
      body: _isSearching ? _buildSearchResults() : _buildGrid(),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Kullanıcı veya hayvan ara...',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary, size: 20),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  _searchController.clear();
                  FocusScope.of(context).unfocus();
                },
              )
            : null,
        filled: true,
        fillColor: AppColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_users.isEmpty) {
      return const Center(child: Text('Sonuç bulunamadı', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.builder(
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final user = _users[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: user['avatar_url'] != null
                ? CachedNetworkImageProvider(user['avatar_url'])
                : null,
            backgroundColor: AppColors.surfaceVariant,
            child: user['avatar_url'] == null
                ? const Icon(Icons.person_outline, color: AppColors.textSecondary)
                : null,
          ),
          title: Text(user['username'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: user['full_name'] != null ? Text(user['full_name']) : null,
          onTap: () => context.push('/profile/${user['id']}'),
        );
      },
    );
  }

  Widget _buildGrid() {
    return Column(
      children: [
        _buildFilters(),
        Expanded(
          child: _isLoading
              ? _buildLoadingSkeleton()
              : _posts.isEmpty
                  ? const Center(child: Text('Henüz gönderi yok 🐾'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(2),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 2,
                        crossAxisSpacing: 2,
                      ),
                      itemCount: _posts.length,
                      itemBuilder: (context, index) {
                        final post = _posts[index];
                        return GestureDetector(
                          onTap: () => context.push('/post/${post.id}'),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              post.thumbnailUrl != null
                                  ? CachedNetworkImage(
                                      imageUrl: post.thumbnailUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Container(color: AppColors.surfaceVariant),
                                    )
                                  : Container(
                                      color: AppColors.surfaceVariant,
                                      child: const Icon(Icons.pets_rounded, color: AppColors.textHint),
                                    ),
                              if (post.mediaUrls.length > 1)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: const Icon(Icons.collections_outlined, color: Colors.white, size: 16),
                                ),
                              Positioned(
                                bottom: 4,
                                left: 6,
                                child: Row(
                                  children: [
                                    const Icon(Icons.favorite, color: Colors.white, size: 13),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${post.likesCount}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 48,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = _selectedFilter == filter;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedFilter = filter);
              _loadDiscover();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                filter,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceVariant,
      highlightColor: AppColors.border,
      child: GridView.builder(
        padding: const EdgeInsets.all(2),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
        ),
        itemCount: 12,
        itemBuilder: (_, __) => Container(color: Colors.white),
      ),
    );
  }
}
