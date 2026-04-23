import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:image/image.dart' as img;
import 'edit_profile_screen.dart'; // kAllInterests için

class CreatePostScreen extends StatefulWidget {
  final String? postId;
  final String? initialContent;
  final List<String>? initialImages;

  const CreatePostScreen({
    super.key,
    this.postId,
    this.initialContent,
    this.initialImages,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _textController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _isPosting = false;
  List<String> _base64Images = []; // Seçilen resimlerin Base64 listesi

  // Etkinlik Özellikleri
  bool _isEvent = false;
  final TextEditingController _locationController = TextEditingController();
  final List<String> _selectedTags = [];
  DateTime? _selectedDateTime;
  String _tagSearchQuery = "";

  @override
  void initState() {
    super.initState();
    if (widget.initialContent != null) {
      _textController.text = widget.initialContent!;
    }
    if (widget.initialImages != null) {
      _base64Images = List<String>.from(widget.initialImages!);
    }
    _textController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _textController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    // Sadece ekranın yeniden çizilmesini tetikler, butonun durumu için.
    setState(() {});
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 70, // %70 kalite
        maxWidth: 800,    // 800px genişlik
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        
        // Otomatik Boyutlandırma
        img.Image? decodedImage = img.decodeImage(bytes);
        String finalBase64;
        
        if (decodedImage != null) {
          img.Image resized = img.copyResize(decodedImage, width: 800);
          final compressedBytes = img.encodeJpg(resized, quality: 70);
          finalBase64 = base64Encode(compressedBytes);
        } else {
          finalBase64 = base64Encode(bytes);
        }
        
        setState(() {
          _base64Images.add(finalBase64);
        });
      }
    } catch (e) {
      debugPrint('Resim seçme hatası: $e');
    }
  }

  Future<void> _selectDateTime() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null && mounted) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDateTime ?? DateTime.now()),
      );

      if (pickedTime != null) {
        setState(() {
          _selectedDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _base64Images.removeAt(index);
    });
  }

  Future<void> _handlePost() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Etkinlik Tarihi Geçmiş mi Kontrolü
    if (_isEvent) {
      if (_selectedDateTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('select_date_time_error'.tr().isNotEmpty ? 'select_date_time_error'.tr() : 'Lütfen bir tarih ve saat seçin!')),
        );
        return;
      }
      if (_selectedDateTime!.isBefore(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('past_date_error'.tr().isNotEmpty ? 'past_date_error'.tr() : 'Geçmiş bir tarihe etkinlik oluşturamazsınız!')),
        );
        return;
      }
      if (_locationController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('location_error'.tr().isNotEmpty ? 'location_error'.tr() : 'Lütfen etkinlik konumu girin!')),
        );
        return;
      }
    }

    setState(() {
      _isPosting = true;
    });

    try {
      if (widget.postId != null) {
        // Güncelleme Modu
        await FirebaseFirestore.instance.collection('posts').doc(widget.postId).update({
          'content': _textController.text.trim(),
          'images': _base64Images,
          // 'updatedAt': FieldValue.serverTimestamp(), // İsteğe bağlı
        });
      } else {
        // Kullanıcı nickname'ini al
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        final nickname = userDoc.data()?['nickname'] ?? user.displayName ?? 'user'.tr();

        // Yeni Gönderi Modu
        await FirebaseFirestore.instance.collection('posts').add({
          'userId': user.uid,
          'userName': user.displayName ?? 'anonymous_user'.tr(),
          'nickname': nickname,
          'content': _textController.text.trim(),
          'images': _base64Images,
          'likes': 0,
          'comments': 0,
          'createdAt': FieldValue.serverTimestamp(),
          // Etkinlik Verileri
          'isEvent': _isEvent,
          'eventLocation': _isEvent ? _locationController.text.trim() : null,
          'eventDateTime': _isEvent ? (_selectedDateTime != null ? Timestamp.fromDate(_selectedDateTime!) : null) : null,
          'eventTags': _isEvent ? _selectedTags : [],
          'eventRequests': {}, // userId: status ('pending', 'accepted', 'rejected')
        });
      }

      if (!mounted) return;

      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.postId != null 
              ? 'post_updated_success'.tr()
              : 'post_shared_success'.tr()
          )
        ),
      );
    } catch (e) {
      setState(() {
        _isPosting = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    // Paylaş butonunun aktiflik durumu
    final bool canPost = _textController.text.trim().isNotEmpty || _base64Images.isNotEmpty;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _isPosting ? null : () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.postId != null 
            ? 'edit_post'.tr() 
            : 'new_post'.tr(),
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: ElevatedButton(
              onPressed: (canPost && !_isPosting) ? _handlePost : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                disabledBackgroundColor: colorScheme.primary.withOpacity(0.3),
                disabledForegroundColor: colorScheme.onPrimary.withOpacity(0.7),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: _isPosting 
                ? const SizedBox(
                    width: 16, 
                    height: 16, 
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                  )
                : Text(
                    widget.postId != null 
                      ? 'update'.tr()
                      : 'share'.tr(), 
                    style: const TextStyle(fontWeight: FontWeight.bold)
                  ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kullanıcı Bigileri Alanı
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: colorScheme.primary.withOpacity(0.2),
                      child: Icon(Icons.person, color: colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      FirebaseAuth.instance.currentUser?.displayName ?? 'user'.tr(),
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Metin Giriş Alanı
                TextField(
                  controller: _textController,
                  maxLines: null, // Sınırsız satır genişleyebilir
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: 'share_thoughts'.tr(),
                    hintStyle: TextStyle(
                      color: colorScheme.onSurface.withOpacity(0.5),
                      fontSize: 18,
                    ),
                    border: InputBorder.none,
                  ),
                  style: GoogleFonts.inter(fontSize: 18),
                ),
                const SizedBox(height: 24),

                // Çoklu Resim Önizleme Alanı
                if (_base64Images.isNotEmpty)
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _base64Images.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 12.0),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  base64Decode(_base64Images[index]),
                                  width: 120,
                                  height: 120,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: () => _removeImage(index),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.6),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, color: Colors.white, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                
                const SizedBox(height: 16),
                const Divider(),
                
                // Etkinlik Aç/Kapat
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'create_event'.tr().isNotEmpty ? 'create_event'.tr() : 'Etkinlik Oluştur',
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'event_subtitle'.tr().isNotEmpty ? 'event_subtitle'.tr() : 'Diğer kullanıcıları davet edin!',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _isEvent,
                  onChanged: (val) => setState(() => _isEvent = val),
                  activeColor: colorScheme.primary,
                ),

                if (_isEvent) ...[
                  const SizedBox(height: 8),
                  // Konum
                  TextField(
                    controller: _locationController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      hintText: 'event_location_hint'.tr().isNotEmpty ? 'event_location_hint'.tr() : 'Etkinlik Konumu',
                      filled: true,
                      fillColor: colorScheme.surfaceVariant.withOpacity(0.3),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Tarih/Saat Seçici
                  InkWell(
                    onTap: _selectDateTime,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceVariant.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_month_outlined),
                          const SizedBox(width: 12),
                          Text(
                            _selectedDateTime == null 
                                ? ('select_date_time'.tr().isNotEmpty ? 'select_date_time'.tr() : 'Tarih ve Saat Seçin')
                                : DateFormat('dd/MM/yyyy HH:mm').format(_selectedDateTime!),
                            style: TextStyle(
                              color: _selectedDateTime == null 
                                  ? colorScheme.onSurface.withOpacity(0.5) 
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Etiket Arama ve Seçimi
                  const SizedBox(height: 16),
                  Text(
                    'event_tags_hint'.tr(),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colorScheme.primary),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    onChanged: (value) {
                      setState(() {
                        _tagSearchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'search_interests'.tr(),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 150),
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: kAllInterests
                            .where((tag) => tag.toLowerCase().contains(_tagSearchQuery.toLowerCase()))
                            .map((tag) {
                          final isSelected = _selectedTags.contains(tag);
                          return FilterChip(
                            label: Text(tag, style: const TextStyle(fontSize: 12)),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  if (_selectedTags.length < 5) {
                                    _selectedTags.add(tag);
                                  }
                                } else {
                                  _selectedTags.remove(tag);
                                }
                              });
                            },
                            selectedColor: colorScheme.primary.withOpacity(0.2),
                            checkmarkColor: colorScheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 80), // Alt araç çubuğu için boşluk
                ],
              ],
            ),
          ),
          
          // Alt Ek Araç Çubuğu (Klavye üzerinde duracak)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: colorScheme.onSurface.withOpacity(0.1),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.image_outlined, color: colorScheme.primary),
                      onPressed: () => _pickImage(ImageSource.gallery),
                    ),
                    IconButton(
                      icon: Icon(Icons.camera_alt_outlined, color: colorScheme.primary),
                      onPressed: () => _pickImage(ImageSource.camera),
                    ),
                    IconButton(
                      icon: Icon(Icons.bar_chart_outlined, color: colorScheme.primary),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('poll_coming_soon'.tr())),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
