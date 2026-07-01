import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../posts/models/post_model.dart';
import '../models/pet_model.dart';

class PetProfileScreen extends StatefulWidget {
  final String petId;

  const PetProfileScreen({super.key, required this.petId});

  @override
  State<PetProfileScreen> createState() => _PetProfileScreenState();
}

class _PetProfileScreenState extends State<PetProfileScreen> {
  PetModel? _pet;
  List<PostModel> _posts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final petData = await SupabaseConfig.client
          .from('pets')
          .select()
          .eq('id', widget.petId)
          .single();

      final postsData = await SupabaseConfig.client
          .from('posts_with_details')
          .select()
          .eq('pet_id', widget.petId)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _pet = PetModel.fromJson(petData);
          _posts = (postsData as List).map((e) => PostModel.fromJson(e)).toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_pet?.name ?? ''),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _pet == null
              ? const Center(child: Text('Hayvan bulunamadı'))
              : CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _buildPetHeader()),
                    SliverGrid(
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
                                ? CachedNetworkImage(imageUrl: post.thumbnailUrl!, fit: BoxFit.cover)
                                : Container(color: AppColors.surfaceVariant),
                          );
                        },
                        childCount: _posts.length,
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildPetHeader() {
    final pet = _pet!;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: pet.avatarUrl == null ? AppColors.storyGradient : null,
              border: Border.all(color: AppColors.border, width: 2),
              image: pet.avatarUrl != null
                  ? DecorationImage(
                      image: CachedNetworkImageProvider(pet.avatarUrl!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: pet.avatarUrl == null
                ? Center(child: Text(pet.speciesEmoji, style: const TextStyle(fontSize: 48)))
                : null,
          ),
          const SizedBox(height: 12),
          Text(
            pet.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(pet.speciesEmoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 4),
              Text(
                pet.breed ?? pet.species,
                style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
              ),
              if (pet.ageInYears != null) ...[
                const Text(' · ', style: TextStyle(color: AppColors.textSecondary)),
                Text(
                  '${pet.ageInYears} yaşında',
                  style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
          if (pet.bio != null) ...[
            const SizedBox(height: 10),
            Text(
              pet.bio!,
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStatItem('${_posts.length}', 'Gönderi'),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }
}
