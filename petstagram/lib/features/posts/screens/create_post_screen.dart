import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../pets/models/pet_model.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _captionController = TextEditingController();
  final _locationController = TextEditingController();
  final List<XFile> _mediaFiles = [];
  final _picker = ImagePicker();
  bool _isLoading = false;
  List<PetModel> _pets = [];
  PetModel? _selectedPet;

  @override
  void initState() {
    super.initState();
    _loadPets();
  }

  @override
  void dispose() {
    _captionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _loadPets() async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null) return;

    final data = await SupabaseConfig.client
        .from('pets')
        .select()
        .eq('owner_id', userId)
        .order('is_primary', ascending: false);

    if (mounted) {
      setState(() {
        _pets = (data as List).map((e) => PetModel.fromJson(e)).toList();
        if (_pets.isNotEmpty) _selectedPet = _pets.first;
      });
    }
  }

  Future<void> _pickMedia() async {
    final files = await _picker.pickMultiImage(imageQuality: 85);
    if (files.isNotEmpty) {
      setState(() {
        _mediaFiles.addAll(files.take(10 - _mediaFiles.length));
      });
    }
  }

  Future<void> _pickFromCamera() async {
    final file = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
    if (file != null) setState(() => _mediaFiles.add(file));
  }

  Future<void> _publish() async {
    if (_mediaFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('En az 1 fotoğraf ekleyin')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId = SupabaseConfig.currentUserId!;
      final postId = const Uuid().v4();

      // Create post
      await SupabaseConfig.client.from('posts').insert({
        'id': postId,
        'owner_id': userId,
        'pet_id': _selectedPet?.id,
        'caption': _captionController.text.trim().isEmpty ? null : _captionController.text.trim(),
        'location': _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
      });

      // Upload media
      final mediaInserts = <Map<String, dynamic>>[];
      for (int i = 0; i < _mediaFiles.length; i++) {
        final file = _mediaFiles[i];
        final bytes = await File(file.path).readAsBytes();
        final ext = file.path.split('.').last;
        final mediaPath = '$userId/$postId/${i}_${DateTime.now().millisecondsSinceEpoch}.$ext';

        await SupabaseConfig.client.storage.from('posts').uploadBinary(mediaPath, bytes);
        final url = SupabaseConfig.client.storage.from('posts').getPublicUrl(mediaPath);

        mediaInserts.add({
          'post_id': postId,
          'url': url,
          'media_type': 'image',
          'sort_order': i,
        });
      }

      await SupabaseConfig.client.from('post_media').insert(mediaInserts);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gönderi paylaşıldı! 🎉'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Yeni Gönderi'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _publish,
            child: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  )
                : const Text(
                    'Paylaş',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 16),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMediaSection(),
            const Divider(height: 1),
            _buildCaptionSection(),
            const Divider(height: 1),
            _buildPetSelector(),
            const Divider(height: 1),
            _buildLocationField(),
            const Divider(height: 1),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaSection() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Fotoğraflar', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                GestureDetector(
                  onTap: _pickMedia,
                  child: Container(
                    width: 100,
                    height: 100,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border, style: BorderStyle.solid),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary, size: 28),
                        SizedBox(height: 4),
                        Text('Galeriden', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _pickFromCamera,
                  child: Container(
                    width: 100,
                    height: 100,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt_outlined, color: AppColors.secondary, size: 28),
                        SizedBox(height: 4),
                        Text('Kamera', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
                ..._mediaFiles.asMap().entries.map((entry) {
                  return Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                            image: FileImage(File(entry.value.path)),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 12,
                        child: GestureDetector(
                          onTap: () => setState(() => _mediaFiles.removeAt(entry.key)),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, color: Colors.white, size: 14),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaptionSection() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _captionController,
        maxLines: 4,
        maxLength: 2200,
        decoration: const InputDecoration(
          hintText: 'Bir şeyler yaz...',
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          counterText: '',
          fillColor: Colors.transparent,
        ),
      ),
    );
  }

  Widget _buildPetSelector() {
    if (_pets.isEmpty) return const SizedBox.shrink();
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.pets_rounded, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 12),
          const Text('Hayvan etiketle', style: TextStyle(fontSize: 15, color: AppColors.textPrimary)),
          const Spacer(),
          DropdownButton<PetModel?>(
            value: _selectedPet,
            underline: const SizedBox.shrink(),
            isDense: true,
            items: [
              const DropdownMenuItem(value: null, child: Text('Yok')),
              ..._pets.map((pet) => DropdownMenuItem(
                    value: pet,
                    child: Text('${pet.speciesEmoji} ${pet.name}'),
                  )),
            ],
            onChanged: (pet) => setState(() => _selectedPet = pet),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationField() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _locationController,
              decoration: const InputDecoration(
                hintText: 'Konum ekle',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                fillColor: Colors.transparent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
