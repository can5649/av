class PetModel {
  final String id;
  final String ownerId;
  final String name;
  final String species;
  final String? breed;
  final DateTime? birthDate;
  final String? bio;
  final String? avatarUrl;
  final bool isPrimary;
  final DateTime createdAt;

  const PetModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.species,
    this.breed,
    this.birthDate,
    this.bio,
    this.avatarUrl,
    this.isPrimary = false,
    required this.createdAt,
  });

  factory PetModel.fromJson(Map<String, dynamic> json) {
    return PetModel(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      species: json['species'] as String,
      breed: json['breed'] as String?,
      birthDate: json['birth_date'] != null ? DateTime.parse(json['birth_date']) : null,
      bio: json['bio'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      isPrimary: json['is_primary'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'owner_id': ownerId,
        'name': name,
        'species': species,
        'breed': breed,
        'birth_date': birthDate?.toIso8601String().split('T').first,
        'bio': bio,
        'avatar_url': avatarUrl,
        'is_primary': isPrimary,
      };

  String get speciesEmoji {
    switch (species.toLowerCase()) {
      case 'kedi 🐱':
      case 'cat':
        return '🐱';
      case 'köpek 🐶':
      case 'dog':
        return '🐶';
      case 'kuş 🐦':
      case 'bird':
        return '🐦';
      case 'tavşan 🐰':
      case 'rabbit':
        return '🐰';
      case 'hamster 🐹':
        return '🐹';
      case 'balık 🐠':
        return '🐠';
      default:
        return '🐾';
    }
  }

  int? get ageInYears {
    if (birthDate == null) return null;
    final now = DateTime.now();
    return now.difference(birthDate!).inDays ~/ 365;
  }
}
