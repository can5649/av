import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../pets/models/pet_model.dart';
import '../../posts/models/post_model.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;

  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  List<PetModel> _pets = [];
  List<PostModel> _posts = [];
  bool _isLoading = true;
  bool _isFollowing = false;
  int _followersCount = 0;
  int _followingCount = 0;

  String get _targetUserId => widget.userId ?? SupabaseConfig.currentUserId ?? '';
  bool get _isOwnProfile => widget.userId == null || widget.userId == SupabaseConfig.currentUserId;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profileData = await SupabaseConfig.client
          .from('profiles')
          .select()
          .eq('id', _targetUserId)
          .single();

      final petsData = await SupabaseConfig.client
          .from('pets')
          .select()
          .eq('owner_id', _targetUserId)
          .order('is_primary', ascending: false);

      final postsData = await SupabaseConfig.client
          .from('posts_with_details')
          .select()
          .eq('owner_id', _targetUserId)
          .order('created_at', ascending: false);

      final followersData = await SupabaseConfig.client
          .from('follows')
          .select('id', const FetchOptions(count: CountOption.exact))
          .eq('following_id', _targetUserId);

      final followingData = await SupabaseConfig.client
          .from('follows')
          .select('id', const FetchOptions(count: CountOption.exact))
          .eq('follower_id', _targetUserId);

      bool isFollowing = false;
      final currentUserId = SupabaseConfig.currentUserId;
      if (!_isOwnProfile && currentUserId != null) {
        final followData = await SupabaseConfig.client
            .from('follows')
            .select('id')
            .eq('follower_id', currentUserId)
            .eq('following_id', _targetUserId)
            .maybeSingle();
        isFollowing = followData != null;
      }

      if (mounted) {
        setState(() {
          _profile = profileData;
          _pets = (petsData as List).map((e) => PetModel.fromJson(e)).toList();
          _posts = (postsData as List).map((e) => PostModel.fromJson(e)).toList();
          _followersCount = followersData.count ?? 0;
          _followingCount = followingData.count ?? 0;
          _isFollowing = isFollowing;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFollow() async {
    final currentUserId = SupabaseConfig.currentUserId;
    if (currentUserId == null) return;

    setState(() {
      _isFollowing = !_isFollowing;
      _followersCount += _isFollowing ? 1 : -1;
    });

    try {
      if (_isFollowing) {
        await SupabaseConfig.client.from('follows').insert({
          'follower_id': currentUserId,
          'following_id': _targetUserId,
        });
      } else {
        await SupabaseConfig.client
            .from('follows')
            .delete()
            .eq('follower_id', currentUserId)
            .eq('following_id', _targetUserId);
      }
    } catch (_) {
      setState(() {
        _isFollowing = !_isFollowing;
        _followersCount += _isFollowing ? 1 : -1;
      });
    }
  }

  Future<void> _logout() async {
    await SupabaseConfig.client.auth.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_profile?['username'] ?? 'Profil'),
        leading: widget.userId != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                onPressed: () => context.pop(),
              )
            : null,
        actions: [
          if (_isOwnProfile)
            IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => _showSettingsSheet(context),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              onRefresh: _loadProfile,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildProfileHeader()),
                  SliverToBoxAdapter(child: _buildPetsRow()),
                  SliverToBoxAdapter(
                    child: const Padding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Divider(),
                    ),
                  ),
                  _buildPostsGrid(),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildAvatar(),
              const SizedBox(width: 24),
              Expanded(child: _buildStats()),
            ],
          ),
          const SizedBox(height: 14),
          if (_profile?['full_name'] != null)
            Text(
              _profile!['full_name'],
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary),
            ),
          if (_profile?['bio'] != null) ...[
            const SizedBox(height: 4),
            Text(
              _profile!['bio'],
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.4),
            ),
          ],
          const SizedBox(height: 14),
          _isOwnProfile ? _buildEditButton() : _buildFollowButton(),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    final avatarUrl = _profile?['avatar_url'] as String?;
    return Container(
      width: 86,
      height: 86,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: avatarUrl == null ? AppColors.storyGradient : null,
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: avatarUrl != null
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: avatarUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: AppColors.surfaceVariant),
              ),
            )
          : const Center(child: Icon(Icons.person_rounded, color: Colors.white, size: 40)),
    );
  }

  Widget _buildStats() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatItem(_posts.length.toString(), 'Gönderi'),
        _buildStatItem(_followersCount.toString(), 'Takipçi'),
        _buildStatItem(_followingCount.toString(), 'Takip'),
      ],
    );
  }

  Widget _buildStatItem(String count, String label) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildEditButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () {},
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: const BorderSide(color: AppColors.border),
          foregroundColor: AppColors.textPrimary,
        ),
        child: const Text('Profili Düzenle', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildFollowButton() {
    return SizedBox(
      width: double.infinity,
      child: _isFollowing
          ? OutlinedButton(
              onPressed: _toggleFollow,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                side: const BorderSide(color: AppColors.border),
                foregroundColor: AppColors.textPrimary,
              ),
              child: const Text('Takip Ediliyor', style: TextStyle(fontWeight: FontWeight.w600)),
            )
          : ElevatedButton(
              onPressed: _toggleFollow,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Takip Et', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
    );
  }

  Widget _buildPetsRow() {
    if (_pets.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Hayvanlarım', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              if (_isOwnProfile)
                TextButton(
                  onPressed: () => context.push('/add-pet'),
                  child: const Text('+ Ekle', style: TextStyle(color: AppColors.primary)),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 90,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            itemCount: _pets.length,
            itemBuilder: (context, index) {
              final pet = _pets[index];
              return GestureDetector(
                onTap: () => context.push('/pet/${pet.id}'),
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surfaceVariant,
                          border: Border.all(
                            color: pet.isPrimary ? AppColors.primary : AppColors.border,
                            width: pet.isPrimary ? 2 : 1,
                          ),
                          image: pet.avatarUrl != null
                              ? DecorationImage(
                                  image: CachedNetworkImageProvider(pet.avatarUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: pet.avatarUrl == null
                            ? Center(child: Text(pet.speciesEmoji, style: const TextStyle(fontSize: 24)))
                            : null,
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 56,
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
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPostsGrid() {
    if (_posts.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('📷', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 12),
              const Text('Henüz gönderi yok', style: TextStyle(color: AppColors.textSecondary)),
              if (_isOwnProfile) ...[
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => context.push('/new-post'),
                  child: const Text('İlk gönderini paylaş'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final post = _posts[index];
          return GestureDetector(
            onTap: () => context.push('/post/${post.id}'),
            child: post.thumbnailUrl != null
                ? CachedNetworkImage(
                    imageUrl: post.thumbnailUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.surfaceVariant),
                  )
                : Container(
                    color: AppColors.surfaceVariant,
                    child: const Icon(Icons.pets_rounded, color: AppColors.textHint),
                  ),
          );
        },
        childCount: _posts.length,
      ),
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Ayarlar'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.error),
              title: const Text('Çıkış Yap', style: TextStyle(color: AppColors.error)),
              onTap: () {
                Navigator.pop(context);
                _logout();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
