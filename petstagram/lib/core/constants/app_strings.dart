class AppStrings {
  static const String appName = 'Petstagram';
  static const String tagline = 'Where pets are the stars ✨';

  // Auth
  static const String login = 'Giriş Yap';
  static const String register = 'Kayıt Ol';
  static const String logout = 'Çıkış Yap';
  static const String email = 'E-posta';
  static const String password = 'Şifre';
  static const String username = 'Kullanıcı Adı';
  static const String fullName = 'Ad Soyad';
  static const String forgotPassword = 'Şifremi Unuttum';
  static const String noAccount = 'Hesabın yok mu?';
  static const String hasAccount = 'Zaten hesabın var mı?';

  // Pet
  static const String addPet = 'Evcil Hayvan Ekle';
  static const String petName = 'Hayvan Adı';
  static const String petSpecies = 'Tür';
  static const String petBreed = 'Irk';
  static const String petBio = 'Biyografi';
  static const String petBirthDate = 'Doğum Tarihi';

  // Species
  static const List<String> species = [
    'Kedi 🐱',
    'Köpek 🐶',
    'Kuş 🐦',
    'Tavşan 🐰',
    'Hamster 🐹',
    'Balık 🐠',
    'Sürüngen 🦎',
    'Diğer 🐾',
  ];

  // Navigation
  static const String home = 'Ana Sayfa';
  static const String discover = 'Keşfet';
  static const String newPost = 'Paylaş';
  static const String lostFound = 'Kayıp/Sahiplen';
  static const String profile = 'Profil';

  // Post
  static const String sharePost = 'Paylaş';
  static const String caption = 'Açıklama yaz...';
  static const String location = 'Konum ekle';
  static const String tagPet = 'Hayvanını etiketle';
  static const String likes = 'beğeni';
  static const String comments = 'yorum';

  // Lost & Found
  static const String reportLost = 'Kayıp İlan Ver';
  static const String reportFound = 'Bulunan Hayvan';
  static const String resolved = 'Çözüldü';

  // Errors
  static const String genericError = 'Bir hata oluştu. Tekrar deneyin.';
  static const String networkError = 'İnternet bağlantınızı kontrol edin.';
  static const String authError = 'E-posta veya şifre hatalı.';
}
