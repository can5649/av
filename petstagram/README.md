# 🐾 Petstagram

Evcil hayvanlara özel sosyal medya platformu. Flutter + Supabase ile geliştirilmiştir.

## Özellikler

- 🔐 E-posta ile kayıt/giriş (Supabase Auth)
- 🐱 Evcil hayvan profili oluşturma (tür, ırk, yaş, biyografi)
- 📸 Çoklu fotoğraf paylaşımı
- ❤️ Beğeni & yorum sistemi
- 📍 Konum etiketleme
- 🔍 Keşfet sayfası (tür filtresi + arama)
- 👥 Takip sistemi
- 🆘 Kayıp & sahiplenme ilanları
- 📖 Pet profil sayfası

## Kurulum

### 1. Supabase Projesi Oluştur

1. [supabase.com](https://supabase.com) adresine git
2. Yeni proje oluştur
3. `supabase/schema.sql` dosyasını SQL Editor'da çalıştır
4. Project URL ve anon key'i kopyala

### 2. Konfigürasyon

`lib/core/supabase/supabase_config.dart` dosyasındaki değerleri güncelle:

```dart
static const String supabaseUrl = 'YOUR_SUPABASE_URL';
static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

### 3. Çalıştır

```bash
flutter pub get
flutter run
```

## Mimari

```
lib/
├── app/
│   └── router.dart          # GoRouter navigasyon
├── core/
│   ├── constants/           # Renkler, string'ler
│   ├── supabase/            # Supabase client
│   └── theme/               # Material theme
├── features/
│   ├── auth/                # Login, Register
│   ├── feed/                # Ana feed
│   ├── discover/            # Keşfet + arama
│   ├── posts/               # Gönderi oluştur, detay
│   ├── pets/                # Pet profil, ekleme
│   └── profile/             # Kullanıcı profil, kayıp/bulundu
└── shared/
    └── widgets/             # MainScaffold, bottom nav
```

## Veritabanı Şeması

- `profiles` — Kullanıcı profilleri
- `pets` — Evcil hayvan profilleri
- `posts` — Gönderiler
- `post_media` — Gönderi medyaları (çoklu)
- `likes` — Beğeniler
- `comments` — Yorumlar
- `follows` — Takip ilişkileri
- `lost_found` — Kayıp/bulundu ilanları

## Tech Stack

| Katman | Teknoloji |
|--------|-----------|
| UI | Flutter 3.x |
| Backend | Supabase (PostgreSQL + Auth + Storage) |
| Navigation | GoRouter |
| Image Cache | CachedNetworkImage |
| Animations | flutter_animate |
| Time | timeago |
