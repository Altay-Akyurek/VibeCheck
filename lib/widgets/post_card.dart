import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl/intl.dart';
import '../screens/create_post_screen.dart';
import '../screens/profile_screen.dart';

class PostCard extends StatefulWidget {
  final String postId;
  final String ownerId;
  final String userName;
  final String timeAgo;
  final String content;
  final int initialLikes;
  final int initialComments;
  final List<String>? base64Images;
  
  // Etkinlik Özellikleri
  final bool isEvent;
  final String? eventLocation;
  final Timestamp? eventDateTime;
  final List<String>? eventTags;
  final Map<String, dynamic>? eventRequests;

  const PostCard({
    super.key,
    required this.postId,
    required this.ownerId,
    required this.userName,
    required this.timeAgo,
    required this.content,
    required this.initialLikes,
    required this.initialComments,
    this.base64Images,
    this.isEvent = false,
    this.eventLocation,
    this.eventDateTime,
    this.eventTags,
    this.eventRequests,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late int likes;
  bool isLiked = false;

  @override
  void initState() {
    super.initState();
    likes = widget.initialLikes;
  }

  void _toggleLike() {
    setState(() {
      isLiked = !isLiked;
      isLiked ? likes++ : likes--;
    });
  }

  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('post_delete_title'.tr()),
        content: Text('post_delete_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text('delete'.tr()),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance.collection('posts').doc(widget.postId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('post_deleted_success'.tr())),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Hata: $e')),
          );
        }
      }
    }
  }

  void _editPost() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostScreen(
          postId: widget.postId,
          initialContent: widget.content,
          initialImages: widget.base64Images,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _joinEvent() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('posts').doc(widget.postId).update({
        'eventRequests.${user.uid}': 'pending',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('event_request_sent'.tr().isNotEmpty ? 'event_request_sent'.tr() : 'Katılım isteği gönderildi!')),
        );
      }
    } catch (e) {
      debugPrint('Error joining event: $e');
    }
  }

  void _manageRequests() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _ManageRequestsSheet(
        postId: widget.postId,
        requests: widget.eventRequests ?? {},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bool isExpired = widget.isEvent && 
        widget.eventDateTime != null && 
        widget.eventDateTime!.toDate().isBefore(DateTime.now());

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark 
                ? Colors.black.withOpacity(0.5) 
                : theme.colorScheme.primary.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Opacity(
        opacity: isExpired ? 0.7 : 1.0, // Geçmiş etkinlikleri biraz solduralım
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kullanıcı Bilgisi ve Zaman
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ProfileScreen(userId: widget.ownerId),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          FutureBuilder<DocumentSnapshot>(
                            future: FirebaseFirestore.instance.collection('users').doc(widget.ownerId).get(),
                            builder: (context, snapshot) {
                              final userData = snapshot.data?.data() as Map<String, dynamic>?;
                              final imageUrl = userData?['profileImageUrl'] as String?;
                              final nickname = userData?['nickname'] as String?;
                              final displayName = nickname ?? widget.userName;
                              
                              return CircleAvatar(
                                radius: 24,
                                backgroundColor: colorScheme.primary.withOpacity(0.15),
                                backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
                                    ? (imageUrl.startsWith('base64:')
                                        ? MemoryImage(base64Decode(imageUrl.replaceFirst('base64:', '')))
                                        : NetworkImage(imageUrl) as ImageProvider)
                                    : null,
                                child: (imageUrl == null || imageUrl.isEmpty)
                                    ? Text(
                                        displayName.isNotEmpty ? displayName.substring(0, 1).toUpperCase() : '?',
                                        style: TextStyle(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                        ),
                                      )
                                    : null,
                              );
                            },
                          ),
                          const SizedBox(width: 16),
                          FutureBuilder<DocumentSnapshot>(
                            future: FirebaseFirestore.instance.collection('users').doc(widget.ownerId).get(),
                            builder: (context, snapshot) {
                              final userData = snapshot.data?.data() as Map<String, dynamic>?;
                              final nickname = userData?['nickname'] as String?;
                              final displayName = nickname ?? widget.userName;
                  
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    displayName,
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  Text(
                                    widget.timeAgo,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: colorScheme.onSurface.withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              );
                            }
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (FirebaseAuth.instance.currentUser?.uid == widget.ownerId)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          _editPost();
                        } else if (value == 'delete') {
                          _deletePost();
                        }
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      offset: const Offset(0, 40),
                      elevation: 8,
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded, size: 20, color: colorScheme.primary),
                              const SizedBox(width: 12),
                              Text('edit'.tr(), style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
                              const SizedBox(width: 12),
                              Text(
                                'delete'.tr(),
                                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                      icon: Icon(Icons.more_horiz_rounded, color: colorScheme.onSurface.withOpacity(0.6)),
                    ),
                ],
              ),
            ),

            // Etkinlik Detayları (Modern Pill Tasarımı)
            if (widget.isEvent)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Bilgi Pill'leri
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        // Durum Etiketi
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isExpired 
                                ? Colors.grey.withOpacity(0.1)
                                : colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isExpired 
                                  ? Colors.grey.withOpacity(0.2)
                                  : colorScheme.primary.withOpacity(0.2)
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isExpired ? Icons.event_busy_rounded : Icons.event_available_rounded, 
                                size: 14, 
                                color: isExpired ? Colors.grey : colorScheme.primary
                              ),
                              const SizedBox(width: 6),
                              Text(
                                (isExpired ? 'event_ended'.tr() : 'event'.tr()).toUpperCase(),
                                style: TextStyle(
                                  color: isExpired ? Colors.grey : colorScheme.primary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Tarih Pill'i
                        if (widget.eventDateTime != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: colorScheme.onSurface.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.access_time_rounded, size: 14, color: colorScheme.onSurface.withOpacity(0.5)),
                                const SizedBox(width: 6),
                                Text(
                                  DateFormat('dd/MM HH:mm').format(widget.eventDateTime!.toDate()),
                                  style: GoogleFonts.inter(
                                    fontSize: 12, 
                                    fontWeight: FontWeight.w600, 
                                    color: colorScheme.onSurface.withOpacity(0.7)
                                  ),
                                ),
                              ],
                            ),
                          ),
                        // Konum Pill'i
                        if (widget.eventLocation != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: colorScheme.onSurface.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.location_on_rounded, size: 14, color: colorScheme.onSurface.withOpacity(0.5)),
                                const SizedBox(width: 6),
                                Text(
                                  widget.eventLocation!,
                                  style: GoogleFonts.inter(
                                    fontSize: 12, 
                                    fontWeight: FontWeight.w600, 
                                    color: colorScheme.onSurface.withOpacity(0.7)
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Etiketler (Daha küçük ve sade)
                    if (widget.eventTags != null && widget.eventTags!.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: widget.eventTags!.map((tag) => Text(
                          '#${tag.tr()}',
                          style: TextStyle(
                            fontSize: 11,
                            color: colorScheme.primary.withOpacity(0.7),
                            fontWeight: FontWeight.w500,
                          ),
                        )).toList(),
                      ),
                  ],
                ),
              ),

            // İçerik Metni (Artık kısıtlanmadan genişleyebilir)
            if (widget.content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12),
                child: Text(
                  widget.content,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: colorScheme.onSurface.withOpacity(0.9),
                    height: 1.5,
                  ),
                ),
              ),

            // Alt Kısımda Katılım Alanı (Sadece etkinlikse)
            if (widget.isEvent)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: _buildEventActionArea(colorScheme),
              ),
            
          if (widget.base64Images != null && widget.base64Images!.isNotEmpty)
            const SizedBox(height: 16),

          // Fotoğraflar - Edge to edge görünüm ama kavisli
          if (widget.base64Images != null && widget.base64Images!.isNotEmpty)
            SizedBox(
              height: 280, // Daha büyük ve gösterişli resimler
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                itemCount: widget.base64Images!.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: Container(
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          )
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.memory(
                          base64Decode(widget.base64Images![index]),
                          height: 280,
                          width: widget.base64Images!.length == 1 
                              ? MediaQuery.of(context).size.width - 72 
                              : 220,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            
          // Alt kısımdaki etkileşim çubuğu
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Row(
              children: [
                // Beğen Butonu - Animasyonlu
                GestureDetector(
                  onTap: _toggleLike,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    decoration: BoxDecoration(
                      color: isLiked ? Colors.red.withOpacity(0.1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        AnimatedScale(
                          scale: isLiked ? 1.2 : 1.0,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.elasticOut,
                          child: Icon(
                            isLiked ? Icons.favorite : Icons.favorite_border,
                            color: isLiked ? Colors.redAccent : colorScheme.onSurface.withOpacity(0.6),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$likes',
                          style: TextStyle(
                            color: isLiked ? Colors.redAccent : colorScheme.onSurface.withOpacity(0.6),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Yorum Butonu - Padded
                InkWell(
                  onTap: () {},
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.chat_bubble_rounded,
                          color: colorScheme.onSurface.withOpacity(0.6),
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${widget.initialComments}',
                          style: TextStyle(
                            color: colorScheme.onSurface.withOpacity(0.6),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),

                // Paylaş Butonu
                IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.share_rounded,
                    color: colorScheme.onSurface.withOpacity(0.6),
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventActionArea(ColorScheme colorScheme) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isOwner = currentUserId == widget.ownerId;
    final status = widget.eventRequests?[currentUserId];

    // Etkinlik Süresi Geçmişse
    final bool isExpired = widget.eventDateTime != null && 
        widget.eventDateTime!.toDate().isBefore(DateTime.now());

    if (isExpired) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: colorScheme.onSurface.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.onSurface.withOpacity(0.1)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.timer_off_outlined, color: colorScheme.onSurface.withOpacity(0.5), size: 20),
            const SizedBox(width: 12),
            Text(
              'event_expired_join'.tr().isNotEmpty ? 'event_expired_join'.tr() : 'Etkinlik Süresi Doldu', 
              style: TextStyle(color: colorScheme.onSurface.withOpacity(0.5), fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    if (isOwner) {
      final pendingCount = widget.eventRequests?.values.where((v) => v == 'pending').length ?? 0;
      
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withOpacity(0.2),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: _manageRequests,
          icon: Badge(
            label: Text(pendingCount.toString()),
            isLabelVisible: pendingCount > 0,
            backgroundColor: Colors.redAccent,
            offset: const Offset(8, -8),
            child: const Icon(Icons.people_alt_rounded, size: 20),
          ),
          label: Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: Text(
              'manage_requests'.tr(),
              style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      );
    }

    // İstek Durumuna Göre Görünüm
    if (status == 'accepted') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green.withOpacity(0.1), Colors.green.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.green.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.green, size: 20),
                const SizedBox(width: 10),
                Text(
                  'event_accepted'.tr(), 
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10.0),
              child: Divider(height: 1),
            ),
            Row(
              children: [
                const Icon(Icons.map_rounded, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.eventLocation ?? '', 
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (status == 'pending') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.amber.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.amber)),
            ),
            const SizedBox(width: 12),
            Text(
              'request_pending'.tr(), 
              style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    if (status == 'rejected') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            'request_rejected'.tr(), 
            style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    // Hiç işlem yapılmamışsa: Premium Katıl Butonu
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: OutlinedButton.icon(
        onPressed: _joinEvent,
        icon: const Icon(Icons.celebration_rounded, size: 20),
        label: Text(
          'join_event'.tr(),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          side: BorderSide(color: colorScheme.primary, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}

// YÖNETİM BOTTOM SHEET (Premium Glassmorphism Design)
class _ManageRequestsSheet extends StatelessWidget {
  final String postId;
  final Map<String, dynamic> requests;

  const _ManageRequestsSheet({required this.postId, required this.requests});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    // Sadece 'pending' ve 'accepted' durumundakileri gösterelim
    final pendingEntries = requests.entries.where((e) => e.value == 'pending').toList();
    final acceptedEntries = requests.entries.where((e) => e.value == 'accepted').toList();

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: theme.cardTheme.color?.withOpacity(0.85),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: colorScheme.primary.withOpacity(0.1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurface.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'manage_requests'.tr(), 
                style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w900, color: colorScheme.onSurface),
              ),
              const SizedBox(height: 20),
              
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    if (pendingEntries.isEmpty && acceptedEntries.isEmpty)
                      Center(child: Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Text(
                          'no_requests'.tr(),
                          style: TextStyle(color: colorScheme.onSurface.withOpacity(0.5)),
                        ),
                      )),
                    
                    ...pendingEntries.map((e) => _RequestTile(postId: postId, userId: e.key, status: e.value)),
                    
                    if (acceptedEntries.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20.0),
                        child: Row(
                          children: [
                            Text(
                              'accepted_attendees'.tr(), 
                              style: TextStyle(
                                fontWeight: FontWeight.w900, 
                                fontSize: 13, 
                                color: colorScheme.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Divider(color: colorScheme.primary.withOpacity(0.2))),
                          ],
                        ),
                      ),
                      ...acceptedEntries.map((e) => _RequestTile(postId: postId, userId: e.key, status: e.value)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final String postId;
  final String userId;
  final String status;

  const _RequestTile({required this.postId, required this.userId, required this.status});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final name = userData?['name'] ?? 'Loading...';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar with status
              Stack(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colorScheme.primary.withOpacity(0.1),
                    backgroundImage: (userData?['profileImageUrl'] != null && (userData?['profileImageUrl'] as String).isNotEmpty)
                        ? ((userData?['profileImageUrl'] as String).startsWith('base64:')
                            ? MemoryImage(base64Decode((userData?['profileImageUrl'] as String).replaceFirst('base64:', '')))
                            : NetworkImage(userData?['profileImageUrl']) as ImageProvider)
                        : null,
                    child: (userData?['profileImageUrl'] == null || (userData?['profileImageUrl'] as String).isEmpty)
                        ? Text(
                            name.substring(0, 1).toUpperCase(),
                            style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 20),
                          )
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: status == 'pending' ? Colors.amber : Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: colorScheme.surface, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              // Name and status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 15, color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'request_$status'.tr(),
                      style: TextStyle(
                        fontSize: 12, 
                        color: status == 'pending' ? Colors.amber[700] : Colors.green[700],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              // Actions
              if (status == 'pending')
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Accept Button
                    IconButton.filledTonal(
                      onPressed: () => _updateStatus('accepted'),
                      icon: const Icon(Icons.check_rounded, size: 20),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.green.withOpacity(0.1),
                        foregroundColor: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Reject Button
                    IconButton.filledTonal(
                      onPressed: () => _updateStatus('rejected'),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.red.withOpacity(0.1),
                        foregroundColor: Colors.redAccent,
                      ),
                    ),
                  ],
                )
              else if (status == 'accepted')
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified_rounded, color: Colors.green, size: 20),
                ),
            ],
          ),
        );
      }
    );
  }

  void _updateStatus(String newStatus) {
    FirebaseFirestore.instance.collection('posts').doc(postId).update({
      'eventRequests.$userId': newStatus,
    });
  }
}
