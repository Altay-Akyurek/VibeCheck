import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:easy_localization/easy_localization.dart';
import 'package:image/image.dart' as img;

// Hazır İlgi Alanları Listesi (Geniş Havuz)
const List<String> kAllInterests = [
  // --- EĞLENCE & GECE HAYATI ---
  'Pub', 'Gece Kulübü (Club)', 'Parti', 'Canlı Müzik', 'Karaoke', 'Festival', 'Konser', 'Stand-up', 'Bar hopping', 'Dans', 'Elektronik Müzik', 'Rock Müzik', 'Pop Müzik', 'DJ Performans', 'Techno', 'House Müzik', 'EDM', 'R&B', 'Jazz', 'Blues', 'Rave', 'After Party', 'Rooftop Parti', 'Beach Club', 'Kokteyl Tadımı', 'Bira Tadımı', 'Şarap Tadımı', 'Nargile', 'VIP Etkinlikler', 'Maskeli Balo',

  // --- SÜRÜŞ & MACERA ---
  'Araba Sürüşü', 'Gece Sürüşü', 'Motosiklet', 'Off-Road', 'Karting', 'Drift', 'Drag Yarışı', 'Modifiye', 'Karavan Turu', 'Uzun Yol', 'Hız Tutkusu', 'ATV Safari', 'Jet Ski', 'Hız Teknesi', '4x4 Macera', 'SUV Tutkusu', 'Klasik Arabalar', 'Spor Arabalar', 'F1 İzleyicisi', 'Ralli', 'Yol Gezisi (Road Trip)', 'Van Life', 'Motosiklet Grupları', 'Scooter', 'Bisiklet Turu', 'Dağ Bisikleti',

  // --- YEME & İÇME ---
  'Fine Dining', 'Street Food', 'Gurme', 'Vegan', 'Vejetaryen', 'BBQ / Mangal', 'Piknik', 'Sushi', 'Dünya Mutfağı', 'Gastronomi', 'Pizza', 'Burger', 'İtalyan Mutfağı', 'Meksika Mutfağı', 'Uzak Doğu Mutfağı', 'Deniz Ürünleri', 'Tatlı Tutkusu', 'Pasta & Tatlı', 'Kahve', 'Üçüncü Nesil Kahve', 'Çay Tadımı', 'Bubble Tea', 'Smoothie', 'Yemek Pişirme', 'Pastacılık', 'Miksoloji',

  // --- SPOR & AKSİYON ---
  'Spor', 'Futbol', 'Basketbol', 'Voleybol', 'Tenis', 'Padel', 'Masa Tenisi', 'Badminton', 'Golf', 'Bilardo', 'Bowling', 'Dart', 'Paintball', 'Lazer Tag', 'Go-Kart', 'Yamaç Paraşütü', 'Bungee Jumping', 'Rafting', 'Kano', 'Kürek', 'Yüzme', 'Sörf', 'Dalış', 'Yelken', 'Kayak', 'Snowboard', 'Buz Pateni', 'Paten', 'Kaykay', 'Koşu', 'Maraton', 'Triatlon', 'Fitness', 'Vücut Geliştirme', 'Crossfit', 'Yoga', 'Pilates', 'Zumba', 'HIIT', 'Boks', 'Kickboks', 'MMA', 'Jiu-Jitsu', 'Karate', 'Okçuluk', 'Atıcılık', 'Eskrim',

  // --- OYUN & DİJİTAL ---
  'E-Spor', 'PS5 / Xbox Gecesi', 'Bilgisayar Oyunları', 'Mobil Oyunlar', 'Retro Oyunlar', 'VR Oyunları', 'Twitch Yayını', 'Cosplay', 'Oyun Turnuvaları', 'Simülasyon Oyunları', 'Strateji Oyunları', 'Kutu Oyunları', 'Masa Oyunları', 'Zeka Oyunları', 'Satranç', 'Poker Gecesi', 'Okey / Tavla',

  // --- DOĞA & YAŞAM ---
  'Kampçılık', 'Doğa Yürüyüşü (Hiking)', 'Dağcılık', 'Kaya Tırmanışı', 'Avcılık', 'Balık Tutma', 'Tekne Turu', 'Yat Gezisi', 'Safari', 'Astronomi', 'Yıldız Gözlemi', 'Doğa Fotoğrafçılığı', 'Bahçecilik', 'Evcil Hayvanlar', 'Akvaryum', 'Kuş Gözlemi', 'Ekolojik Yaşam',

  // --- SANAT & KÜLTÜR ---
  'Sinema', 'Sinema Gecesi', 'Film Eleştirisi', 'Tiyatro', 'Opera', 'Bale', 'Resim', 'Heykel', 'Mimari', 'Grafik Tasarım', 'Dijital Sanat', 'Graffiti', 'Sokak Sanatı', 'Fotoğrafçılık', 'Moda', 'Alışveriş', 'Thrift Shopping', 'Koleksiyonculuk', 'Dövme Sanatı', 'Piercing', 'Kaligrafi', 'Edebiyat', 'Şiir', 'Müze Gezisi', 'Sanat Galerileri',

  // --- SOSYAL & KARİYER ---
  'Networking', 'Girişimcilik', 'Yatırım', 'Pazarlama', 'Kişisel Gelişim', 'Psikoloji', 'Felsefe', 'Sosyoloji', 'Tarih', 'Mitoloji', 'Arkeoloji', 'Sosyal Sorumluluk', 'Gönüllülük', 'Seyahat', 'Gezginlik', 'Backpacking', 'Lüks Tatil', 'Dil Öğrenme', 'Astronomi', 'Uzay Bilimi', 'Bilim', 'Teknoloji Haberleri', 'Podcast Dinleme', 'Sesli Kitap', 'Kişisel Finans', 'Gayrimenkul',

  // --- DİĞER YAŞAM TARZLARI ---
  'Minimalizm', 'Spiritüellik', 'Meditasyon', 'Astroloji', 'Tarot', 'Modifiye Araçlar', 'Drift Kültürü', 'Sneaker Tutkusu', 'Vintage Yaşam', 'Makyaj & Güzellik', 'Cilt Bakımı', 'Parfüm Koleksiyonu', 'Wellness'
];

class EditProfileScreen extends StatefulWidget {
   final String currentName;
  final String currentNickname;
  final String currentBio;
  final String currentImageUrl;
  final List<String> currentInterests;

  const EditProfileScreen({
    super.key,
    required this.currentName,
    required this.currentNickname,
    required this.currentBio,
    required this.currentImageUrl,
    required this.currentInterests,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
   late TextEditingController _nameController;
  late TextEditingController _nicknameController;
  late TextEditingController _bioController;
  File? _selectedImage;
  bool _isLoading = false;
  List<String> _selectedInterests = [];

   @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _nicknameController = TextEditingController(text: widget.currentNickname);
    _bioController = TextEditingController(text: widget.currentBio);
    _selectedInterests = List.from(widget.currentInterests);
  }

   @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    // imageQuality: 50 eklenerek resim seçilirken %50 oranında sıkıştırılması sağlandı.
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70, // %70 kalite
      maxWidth: 800,    // 800px genişlik
      maxHeight: 800,
    );

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  void _showInterestsModal() {
    String searchQuery = '';
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Arama sorgusuna göre filtrele
            final filteredInterests = kAllInterests
                .where((interest) => interest.toLowerCase().contains(searchQuery.toLowerCase()))
                .toList();
                
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.6,
                child: Column(
                  children: [
                    Text(
                      'select_interests'.tr(),
                      style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'search_interests'.tr(),
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onChanged: (value) {
                        setModalState(() {
                          searchQuery = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: filteredInterests.map((interest) {
                            final isSelected = _selectedInterests.contains(interest);
                            return FilterChip(
                              label: Text(interest),
                              selected: isSelected,
                              onSelected: (selected) {
                                setModalState(() {
                                  if (selected) {
                                    _selectedInterests.add(interest);
                                  } else {
                                    _selectedInterests.remove(interest);
                                  }
                                });
                                // Ana state'i de guncelle
                                setState(() {});
                              },
                              selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                              checkmarkColor: Theme.of(context).colorScheme.primary,
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('ok'.tr()),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('name_cannot_be_empty'.tr())),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Kullanıcı bulunamadı');

      String imageUrl = widget.currentImageUrl;

      // Eğer yeni bir fotoğraf seçildiyse Storage'a yükle
      // Eğer yeni bir fotoğraf seçildiyse:
      if (_selectedImage != null) {
        final bytes = await _selectedImage!.readAsBytes();
        
        // Otomatik Boyutlandırma (img paketi ile)
        img.Image? image = img.decodeImage(bytes);
        if (image != null) {
          // Görüntüyü 800px genişliğe küçültüyoruz (oranı koruyarak)
          img.Image resized = img.copyResize(image, width: 800);
          // JPG olarak sıkıştırıyoruz (kalite %70)
          final compressedBytes = img.encodeJpg(resized, quality: 70);
          imageUrl = 'base64:${base64Encode(compressedBytes)}';
        } else {
          imageUrl = 'base64:${base64Encode(bytes)}'; // Decode başarısız olursa orijinali dene
        }
      }

      // Firestore güncellenmesi (set({..., merge: true}) ile olası belge yokluğu hatası engelleniyor)
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': _nameController.text.trim(),
        'nickname': _nicknameController.text.trim(),
        'bio': _bioController.text.trim(),
        'profileImageUrl': imageUrl,
        'interests': _selectedInterests, // Etiketler ekleniyor
      }, SetOptions(merge: true));

      // Firebase Auth Profil Güncellemesi (Nickname display name olarak ayarlanıyor)
      await user.updateDisplayName(_nicknameController.text.trim());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('profile_updated_success'.tr())),
        );
        Navigator.pop(context); // Geri dön
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('error'.tr(args: [e.toString()]))),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('edit_profile'.tr(), style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profil Resmi Seçici
                  Center(
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        GestureDetector(
                          onTap: _pickImage,
                          child: CircleAvatar(
                            radius: 60,
                            backgroundColor: colorScheme.surfaceVariant,
                            backgroundImage: _selectedImage != null
                                ? FileImage(_selectedImage!) as ImageProvider
                                : (widget.currentImageUrl.isNotEmpty
                                    ? (widget.currentImageUrl.startsWith('base64:')
                                        ? MemoryImage(base64Decode(widget.currentImageUrl.replaceFirst('base64:', '')))
                                        : NetworkImage(widget.currentImageUrl) as ImageProvider)
                                    : null),
                            child: (_selectedImage == null && widget.currentImageUrl.isEmpty)
                                ? Icon(Icons.person, size: 60, color: colorScheme.primary)
                                : null,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: theme.scaffoldBackgroundColor, width: 2),
                          ),
                          child: Icon(Icons.camera_alt, size: 20, color: colorScheme.onPrimary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Form
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'full_name'.tr(),
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nicknameController,
                    decoration: InputDecoration(
                      labelText: 'nickname'.tr(),
                      hintText: 'nickname_hint'.tr(),
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _bioController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'bio'.tr(),
                      alignLabelWithHint: true,
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(bottom: 48.0),
                        child: Icon(Icons.info_outline),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // İlgi Alanları (Etiketler) Bölümü
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${'interests'.tr()} (${_selectedInterests.length})',
                        style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: _showInterestsModal,
                        icon: const Icon(Icons.add),
                        label: Text('add_remove'.tr()),
                      )
                    ],
                  ),
                  if (_selectedInterests.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _selectedInterests.map((interest) {
                        return Chip(
                          label: Text(interest, style: const TextStyle(fontSize: 12)),
                          backgroundColor: colorScheme.primary.withOpacity(0.1),
                          side: BorderSide.none,
                          onDeleted: () {
                            setState(() {
                              _selectedInterests.remove(interest);
                            });
                          },
                        );
                      }).toList(),
                    ),
                    
                  if (_selectedInterests.isEmpty)
                    Text(
                      'no_interests_selected'.tr(),
                      style: TextStyle(color: colorScheme.onSurface.withOpacity(0.5), fontSize: 13),
                    ),

                  const SizedBox(height: 32),

                  // Kaydet Butonu
                  ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('save_changes'.tr(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
    );
  }
}
