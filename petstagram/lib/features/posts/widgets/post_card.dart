import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/constants/app_colors.dart';
import '../../../core/supabase/supabase_config.dart';
import '../models/post_model.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final VoidCallback? onLikeChanged;

  const PostCard({super.key, required this.post, this.onLikeChanged});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> with SingleTickerProviderStateMixin {
  late bool _isLiked;
  late int _likesCount;
  late AnimationController _heartController;
  bool _showHeart = false;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.post.isLiked;
    _likesCount = widget.post.likesCount;
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    timeago.setLocaleMessages('tr', timeago.TrMessages());
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  Future<void> _toggleLike() async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null) return;

    setState(() {
      _isLiked = !_isLiked;
      _likesCount += _isLiked ? 1 : -1;
    });

    try {
      if (_isLiked) {
        await SupabaseConfig.client.from('likes').insert({
          'post_id': widget.post.id,
          'user_id': userId,
        });
      } else {
        await SupabaseConfig.client
            .from('likes')
            .delete()
            .eq('post_id', widget.post.id)
            .eq('user_id', userId);
      }
      widget.onLikeChanged?.call();
    } catch (_) {
      setState(() {
        _isLiked = !_isLiked;
        _likesCount += _isLiked ? 1 : -1;
      });
    }
  }

  void _onDoubleTap() {
    if (!_isLiked) _toggleLike();
    setState(() => _showHeart = true);
    _heartController.forward(from: 0).then((_) {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          _buildImageSection(),
          _buildActions(),
          _buildLikesAndCaption(),
          _buildCommentsPreview(),
          _buildTimestamp(),
          const Divider(height: 1),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.push('/profile/${widget.post.ownerId}'),
            child: _buildAvatar(widget.post.ownerAvatar, 36),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () => context.push('/profile/${widget.post.ownerId}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        widget.post.username,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (widget.post.petName != null) ...[
                        const SizedBox(width: 4),
                        const Text('·', style: TextStyle(color: AppColors.textSecondary)),
                        const SizedBox(width: 4),
                        Text(
                          widget.post.petName!,
                          style: const TextStyle(fontSize: 13, color: AppColors.primary),
                        ),
                      ],
                    ],
                  ),
                  if (widget.post.location != null)
                    Text(
                      widget.post.location!,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.more_horiz, color: AppColors.textPrimary),
            onPressed: () => _showPostOptions(context),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    final urls = widget.post.mediaUrls;
    if (urls.isEmpty) return const SizedBox.shrink();

    return GestureDetector(
      onDoubleTap: _onDoubleTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: PageView.builder(
              itemCount: urls.length,
              onPageChanged: (i) => setState(() => _currentImageIndex = i),
              itemBuilder: (context, index) {
                return CachedNetworkImage(
                  imageUrl: urls[index],
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Shimmer.fromColors(
                    baseColor: AppColors.surfaceVariant,
                    highlightColor: AppColors.border,
                    child: Container(color: AppColors.surfaceVariant),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: AppColors.surfaceVariant,
                    child: const Icon(Icons.broken_image_outlined, color: AppColors.textHint, size: 48),
                  ),
                );
              },
            ),
          ),
          if (urls.length > 1)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_currentImageIndex + 1}/${urls.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          if (_showHeart)
            AnimatedBuilder(
              animation: _heartController,
              builder: (context, child) => Opacity(
                opacity: (1 - _heartController.value).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.5 + _heartController.value * 1.0,
                  child: const Icon(Icons.favorite, color: Colors.white, size: 80),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _isLiked ? AppColors.error : AppColors.textPrimary,
              size: 26,
            ),
            onPressed: _toggleLike,
          ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 24, color: AppColors.textPrimary),
            onPressed: () => context.push('/post/${widget.post.id}'),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined, size: 24, color: AppColors.textPrimary),
            onPressed: () {},
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.bookmark_border_rounded, size: 24, color: AppColors.textPrimary),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildLikesAndCaption() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_likesCount > 0)
            Text(
              '$_likesCount beğeni',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
            ),
          if (widget.post.caption != null && widget.post.caption!.isNotEmpty) ...[
            const SizedBox(height: 4),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '${widget.post.username} ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextSpan(
                    text: widget.post.caption,
                    style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCommentsPreview() {
    if (widget.post.commentsCount == 0) return const SizedBox(height: 4);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: GestureDetector(
        onTap: () => context.push('/post/${widget.post.id}'),
        child: Text(
          '${widget.post.commentsCount} yorumun tümünü gör',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Widget _buildTimestamp() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Text(
        timeago.format(widget.post.createdAt, locale: 'tr'),
        style: const TextStyle(fontSize: 11, color: AppColors.textHint),
      ),
    );
  }

  Widget _buildAvatar(String? url, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: url == null ? AppColors.storyGradient : null,
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: url != null
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (ctx, _) => Container(color: AppColors.surfaceVariant),
                errorWidget: (ctx, _, __) => const Icon(Icons.pets, size: 18, color: Colors.white),
              ),
            )
          : const Icon(Icons.pets, size: 18, color: Colors.white),
    );
  }

  void _showPostOptions(BuildContext context) {
    final isOwner = widget.post.ownerId == SupabaseConfig.currentUserId;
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
            const SizedBox(height: 16),
            if (isOwner) ...[
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                title: const Text('Gönderiyi Sil', style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(context);
                  _deletePost();
                },
              ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Şikayet Et'),
                onTap: () => Navigator.pop(context),
              ),
            ],
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Paylaş'),
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _deletePost() async {
    try {
      await SupabaseConfig.client.from('posts').delete().eq('id', widget.post.id);
    } catch (_) {}
  }
}
