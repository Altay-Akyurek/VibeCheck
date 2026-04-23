import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import '../widgets/rating_bottom_sheet.dart';
import '../widgets/language_switcher.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';
import '../utils/date_formatter.dart';
import '../widgets/post_card.dart';
import 'post_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;
  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final User? currentUser = FirebaseAuth.instance.currentUser;
  late String targetUserId;

  @override
  void initState() {
    super.initState();
    targetUserId = widget.userId ?? currentUser?.uid ?? '';
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showRatingSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      backgroundColor: Colors.transparent,
      builder: (context) {
        return RatingBottomSheet(
          userName: 'developer_user'.tr(),
          onSubmit: (rating, comment) async {
            if (currentUser == null) return;
            try {
              final reviewRef = FirebaseFirestore.instance
                  .collection('users')
                  .doc(targetUserId)
                  .collection('reviews')
                  .doc();
                  
              await reviewRef.set({
                'userName': 'you_test'.tr(),
                'rating': rating,
                'comment': comment.isEmpty ? 'no_comment'.tr() : comment,
                'createdAt': FieldValue.serverTimestamp(),
              });
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('rating_added_success'.tr())),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Hata: $e')),
                );
              }
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'profile'.tr(),
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(targetUserId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final userData = snapshot.data?.data() as Map<String, dynamic>?;
          final String name = userData?['name'] ?? 'user'.tr();
          final String nickname = userData?['nickname'] ?? name;
          final String bio = userData?['bio'] ?? 'no_bio_yet'.tr();
          final String imageUrl = userData?['profileImageUrl'] ?? '';
          final List<dynamic> followers = userData?['followers'] ?? [];
          final List<dynamic> following = userData?['following'] ?? [];
          final double rating = (userData?['rating'] ?? 0.0).toDouble();
          final int reviewCount = userData?['reviewCount'] ?? 0;
          final String? title = userData?['title'];
          final List<String> interests = List<String>.from(userData?['interests'] ?? []);

          final bool isMe = targetUserId == currentUser?.uid;

          return NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SizedBox(height: 24),
                      // Profil Fotoğrafı
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: colorScheme.surfaceVariant,
                            backgroundImage: imageUrl.isNotEmpty
                                ? (imageUrl.startsWith('base64:')
                                    ? MemoryImage(base64Decode(imageUrl.replaceFirst('base64:', '')))
                                    : NetworkImage(imageUrl) as ImageProvider)
                                : null,
                            child: imageUrl.isEmpty
                                ? Icon(Icons.person, size: 50, color: colorScheme.primary)
                                : null,
                          ),
                          if (isMe)
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditProfileScreen(
                                      currentName: name,
                                      currentNickname: nickname,
                                      currentBio: bio,
                                      currentImageUrl: imageUrl,
                                      currentInterests: interests,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: theme.scaffoldBackgroundColor, width: 2),
                                ),
                                child: Icon(Icons.edit, size: 16, color: colorScheme.onPrimary),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        nickname,
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onBackground,
                        ),
                      ),
                      if (isMe)
                        Text(
                          '@$name',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: colorScheme.onBackground.withOpacity(0.5),
                          ),
                        ),
                      const SizedBox(height: 4),

                      // Ortalama Puan
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            rating.toStringAsFixed(1),
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onBackground,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '($reviewCount ${'reviews'.tr()})',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onBackground.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),
                      Text(
                        bio,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onBackground.withOpacity(0.8),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // İstatistikler
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('posts').where('userId', isEqualTo: targetUserId).snapshots(),
                        builder: (context, postSnapshot) {
                          final postCount = postSnapshot.data?.docs.length ?? 0;
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildStatColumn('post'.tr(), postCount.toString(), colorScheme),
                              _buildDivider(colorScheme),
                              _buildStatColumn('follower'.tr(), followers.length.toString(), colorScheme),
                              _buildDivider(colorScheme),
                              _buildStatColumn('following'.tr(), following.length.toString(), colorScheme),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      // Kontrol Butonları
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          children: [
                            if (isMe)
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EditProfileScreen(
                                          currentName: name,
                                          currentNickname: nickname,
                                          currentBio: bio,
                                          currentImageUrl: imageUrl,
                                          currentInterests: interests,
                                        ),
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colorScheme.primary,
                                    foregroundColor: colorScheme.onPrimary,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text('edit_profile'.tr(), style: const TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ),
                            if (!isMe)
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _showRatingSheet,
                                  icon: const Icon(Icons.star_outline_rounded, size: 20),
                                  label: Text('rate'.tr()),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    side: BorderSide(color: colorScheme.primary),
                                    foregroundColor: colorScheme.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverAppBarDelegate(
                    TabBar(
                      controller: _tabController,
                      labelColor: colorScheme.primary,
                      unselectedLabelColor: colorScheme.onBackground.withOpacity(0.5),
                      indicatorColor: colorScheme.primary,
                      indicatorWeight: 3,
                      labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold),
                      tabs: [
                        Tab(text: 'posts_tab'.tr()),
                        Tab(text: 'events_tab'.tr()),
                        Tab(text: 'reviews_tab'.tr()),
                      ],
                    ),
                    colorScheme.background,
                  ),
                ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                // GÖNDERİLER SEKMESİ
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('posts')
                      .where('userId', isEqualTo: targetUserId)
                      .snapshots(),
                  builder: (context, postSnapshot) {
                    if (postSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final allUserPosts = postSnapshot.data?.docs ?? [];
                    final posts = allUserPosts.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return data['isEvent'] != true;
                    }).toList();

                    if (posts.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.photo_library_outlined, size: 48, color: colorScheme.onSurface.withOpacity(0.3)),
                            const SizedBox(height: 16),
                            Text('no_posts_profile'.tr(), style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6))),
                          ],
                        ),
                      );
                    }

                    posts.sort((a, b) {
                      final aTime = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                      final bTime = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                      if (aTime == null || bTime == null) return 0;
                      return bTime.compareTo(aTime);
                    });

                    return GridView.builder(
                      padding: const EdgeInsets.only(top: 8, bottom: 80),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 2,
                        mainAxisSpacing: 2,
                      ),
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post = posts[index].data() as Map<String, dynamic>;
                        final List<String> images = List<String>.from(post['images'] ?? []);
                        final String content = post['content'] ?? '';
                        final bool isEvent = post['isEvent'] ?? false;
                        
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PostDetailScreen(
                                  postId: posts[index].id,
                                  ownerId: post['userId'] ?? '',
                                  userName: post['userName'] ?? 'user'.tr(),
                                  timeAgo: DateFormatter.formatPostTime(post['createdAt']),
                                  content: content,
                                  likes: post['likes'] ?? 0,
                                  comments: post['comments'] ?? 0,
                                  base64Images: images,
                                  isEvent: isEvent,
                                  eventLocation: post['eventLocation'],
                                  eventDateTime: post['eventDateTime'],
                                  eventTags: List<String>.from(post['eventTags'] ?? []),
                                  eventRequests: post['eventRequests'] ?? {},
                                ),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceVariant.withOpacity(0.3),
                            ),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: images.isNotEmpty
                                      ? Image.memory(base64Decode(images[0]), fit: BoxFit.cover)
                                      : Container(
                                          color: colorScheme.surfaceVariant.withOpacity(0.5),
                                          child: Center(
                                            child: Icon(Icons.text_fields_rounded, size: 28, color: colorScheme.primary.withOpacity(0.5)),
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),

                // ETKİNLİKLER SEKMESİ
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('posts').where('isEvent', isEqualTo: true).snapshots(),
                  builder: (context, eventSnapshot) {
                    if (eventSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final allEvents = eventSnapshot.data?.docs ?? [];
                    final userEvents = allEvents.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final String ownerId = data['userId'] ?? '';
                      final Map<String, dynamic> requests = data['eventRequests'] ?? {};
                      final String? myStatus = requests[currentUser?.uid];
                      return ownerId == targetUserId || myStatus == 'accepted';
                    }).toList();

                    if (userEvents.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.event_note_outlined, size: 48, color: colorScheme.onSurface.withOpacity(0.3)),
                            const SizedBox(height: 16),
                            Text('no_events'.tr().isNotEmpty ? 'no_events'.tr() : 'Henüz bir etkinliğiniz yok', style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6))),
                          ],
                        ),
                      );
                    }

                    userEvents.sort((a, b) {
                      final aTime = (a.data() as Map<String, dynamic>)['eventDateTime'] as Timestamp?;
                      final bTime = (b.data() as Map<String, dynamic>)['eventDateTime'] as Timestamp?;
                      if (aTime == null || bTime == null) return 0;
                      return bTime.compareTo(aTime);
                    });

                    return GridView.builder(
                      padding: const EdgeInsets.only(top: 8, bottom: 80),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 2,
                        mainAxisSpacing: 2,
                      ),
                      itemCount: userEvents.length,
                      itemBuilder: (context, index) {
                        final event = userEvents[index].data() as Map<String, dynamic>;
                        final List<String> images = List<String>.from(event['images'] ?? []);
                        final String tag = (event['eventTags'] as List?)?.isNotEmpty == true ? (event['eventTags'] as List)[0].toString() : '';

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PostDetailScreen(
                                  postId: userEvents[index].id,
                                  ownerId: event['userId'] ?? '',
                                  userName: event['userName'] ?? 'user'.tr(),
                                  timeAgo: DateFormatter.formatPostTime(event['createdAt']),
                                  content: event['content'] ?? '',
                                  likes: event['likes'] ?? 0,
                                  comments: event['comments'] ?? 0,
                                  base64Images: images,
                                  isEvent: true,
                                  eventLocation: event['eventLocation'],
                                  eventDateTime: event['eventDateTime'],
                                  eventTags: List<String>.from(event['eventTags'] ?? []),
                                  eventRequests: event['eventRequests'] ?? {},
                                ),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [colorScheme.primary.withOpacity(0.8), colorScheme.primary],
                              ),
                            ),
                            child: Stack(
                              children: [
                                if (images.isNotEmpty)
                                  Positioned.fill(child: Image.memory(base64Decode(images[0]), fit: BoxFit.cover)),
                                Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (images.isEmpty) const Icon(Icons.event_available_rounded, size: 32, color: Colors.white),
                                      if (tag.isNotEmpty) Text(tag.tr(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),

                // DEĞERLENDİRMELER SEKMESİ
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').doc(targetUserId).collection('reviews').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, reviewSnapshot) {
                    if (reviewSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = reviewSnapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.star_border_rounded, size: 48, color: colorScheme.onSurface.withOpacity(0.3)),
                            const SizedBox(height: 16),
                            Text('no_reviews_yet'.tr(), style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6))),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) => const Divider(height: 32),
                      itemBuilder: (context, index) {
                        final review = docs[index].data() as Map<String, dynamic>;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(review['userName'] ?? 'user'.tr(), style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
                                Text(DateFormatter.formatPostTime(review['createdAt']), style: TextStyle(fontSize: 12, color: colorScheme.onBackground.withOpacity(0.5))),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: List.generate(5, (starIndex) {
                                return Icon(
                                  starIndex < (review['rating'] ?? 0) ? Icons.star_rounded : Icons.star_outline_rounded,
                                  color: Colors.amber,
                                  size: 16,
                                );
                              }),
                            ),
                            const SizedBox(height: 8),
                            Text(review['comment'] ?? '', style: TextStyle(color: colorScheme.onBackground.withOpacity(0.8))),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatColumn(String label, String count, ColorScheme colorScheme) {
    return Column(
      children: [
        Text(count, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: colorScheme.onBackground)),
        Text(label, style: TextStyle(fontSize: 12, color: colorScheme.onBackground.withOpacity(0.6))),
      ],
    );
  }

  Widget _buildDivider(ColorScheme colorScheme) {
    return Container(height: 24, width: 1, color: colorScheme.onBackground.withOpacity(0.1));
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar, this.backgroundColor);
  final TabBar _tabBar;
  final Color backgroundColor;
  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: backgroundColor, child: _tabBar);
  }
  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}
