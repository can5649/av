import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/supabase/supabase_config.dart';

class AddPetScreen extends StatefulWidget {
  final bool isOnboarding;

  const AddPetScreen({super.key, this.isOnboarding = false});

  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _bioController = TextEditingController();
  String? _selectedSpecies;
  DateTime? _birthDate;
  XFile? _avatarFile;
  bool _isLoading = false;
  final _picker = ImagePicker();

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file != null) setState(() => _avatarFile = file);
  }

  Future<void> _pickBirthDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365)),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (date != null) setState(() => _birthDate = date);
  }

  Future<String?> _uploadAvatar(String petId) async {
    if (_avatarFile == null) return null;
    final bytes = await File(_avatarFile!.path).readAsBytes();
    final ext = _avatarFile!.path.split('.').last;
    final path = '$petId/avatar.$ext';
    await SupabaseConfig.client.storage.from('pet-avatars').uploadBinary(path, bytes);
    return SupabaseConfig.client.storage.from('pet-avatars').getPublicUrl(path);
  }

  Future<void> _savePet() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSpecies == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tür seçin')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final petId = const Uuid().v4();
      final avatarUrl = await _uploadAvatar(petId);
      final userId = SupabaseConfig.currentUserId!;

      await SupabaseConfig.client.from('pets').insert({
        'id': petId,
        'owner_id': userId,
        'name': _nameController.text.trim(),
        'species': _selectedSpecies,
        'breed': _breedController.text.trim().isEmpty ? null : _breedController.text.trim(),
        'bio': _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
        'birth_date': _birthDate?.toIso8601String().split('T').first,
        'avatar_url': avatarUrl,
        'is_primary': true,
      });

      if (mounted) {
        if (widget.isOnboarding) {
          context.go('/home');
        } else {
          context.pop(true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: AppColors.error,
          ),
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
        title: Text(widget.isOnboarding ? 'Hayvanını Tanıt!' : AppStrings.addPet),
        leading: widget.isOnboarding
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => context.pop(),
              ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _savePet,
            child: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  )
                : const Text(
                    'Kaydet',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 16),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.isOnboarding) ...[
                _buildOnboardingHeader(),
                const SizedBox(height: 28),
              ],
              _buildAvatarPicker(),
              const SizedBox(height: 28),
              _buildNameField(),
              const SizedBox(height: 20),
              _buildSpeciesPicker(),
              const SizedBox(height: 20),
              _buildBreedField(),
              const SizedBox(height: 20),
              _buildBirthDatePicker(),
              const SizedBox(height: 20),
              _buildBioField(),
              const SizedBox(height: 32),
              if (widget.isOnboarding)
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _savePet,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            'Hadi Başlayalım! 🐾',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOnboardingHeader() {
    return Column(
      children: [
        const Text('🐾', style: TextStyle(fontSize: 48))
            .animate()
            .scale(begin: const Offset(0, 0))
            .then()
            .shake(),
        const SizedBox(height: 12),
        const Text(
          'Evcil hayvanını ekle',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        const Text(
          'Profilin hayvanın üzerine kurulu olacak.\nHemen tanıtalım!',
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAvatarPicker() {
    return Center(
      child: GestureDetector(
        onTap: _pickImage,
        child: Stack(
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceVariant,
                border: Border.all(color: AppColors.border, width: 2),
                image: _avatarFile != null
                    ? DecorationImage(
                        image: FileImage(File(_avatarFile!.path)),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: _avatarFile == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.pets_rounded, color: AppColors.textHint, size: 32),
                        SizedBox(height: 4),
                        Text('Fotoğraf', style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                      ],
                    )
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('İsim *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(
            hintText: 'Hayvanının adı',
            prefixIcon: Icon(Icons.pets_rounded, size: 20, color: AppColors.textSecondary),
          ),
          validator: (v) => (v == null || v.isEmpty) ? 'İsim gerekli' : null,
        ),
      ],
    );
  }

  Widget _buildSpeciesPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tür *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: AppStrings.species.map((species) {
            final isSelected = _selectedSpecies == species;
            return GestureDetector(
              onTap: () => setState(() => _selectedSpecies = species),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  species,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBreedField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Irk', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _breedController,
          decoration: const InputDecoration(
            hintText: 'Örn: British Shorthair, Golden Retriever',
          ),
        ),
      ],
    );
  }

  Widget _buildBirthDatePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Doğum Tarihi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickBirthDate,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.cake_outlined, color: AppColors.textSecondary, size: 20),
                const SizedBox(width: 12),
                Text(
                  _birthDate == null
                      ? 'Doğum tarihi seç'
                      : '${_birthDate!.day}.${_birthDate!.month}.${_birthDate!.year}',
                  style: TextStyle(
                    fontSize: 15,
                    color: _birthDate == null ? AppColors.textHint : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBioField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Biyografi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _bioController,
          maxLines: 3,
          maxLength: 150,
          decoration: const InputDecoration(
            hintText: 'Hayvanın hakkında birkaç şey yaz...',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}
