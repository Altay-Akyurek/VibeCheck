import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart';
import '../widgets/post_card.dart';
import 'create_post_screen.dart';
import 'notifications_screen.dart';
import '../utils/date_formatter.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.chat_bubble, color: colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              'VibeCheck',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('posts')
                .where('userId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                .snapshots(),
            builder: (context, snapshot) {
              int totalPending = 0;
              if (snapshot.hasData) {
                for (var doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final requests = data['eventRequests'] as Map<String, dynamic>? ?? {};
                  totalPending += requests.values.where((v) => v == 'pending').length;
                }
              }

              return IconButton(
                icon: Badge(
                  label: Text(totalPending.toString()),
                  isLabelVisible: totalPending > 0,
                  backgroundColor: Colors.redAccent,
                  child: const Icon(Icons.notifications_none_outlined),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                  );
                },
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('posts')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.post_add,
                    size: 64,
                    color: colorScheme.primary.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'no_posts'.tr(),
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'no_posts_subtitle'.tr(),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            );
          }

          final posts = snapshot.data!.docs;

          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index].data() as Map<String, dynamic>;
              final List<String> images = List<String>.from(post['images'] ?? []);

              return PostCard(
                postId: posts[index].id,
                ownerId: post['userId'] ?? '',
                userName: post['userName'] ?? 'user'.tr(),
                timeAgo: DateFormatter.formatPostTime(post['createdAt']),
                content: post['content'] ?? '',
                initialLikes: post['likes'] ?? 0,
                initialComments: post['comments'] ?? 0,
                base64Images: images,
                isEvent: post['isEvent'] ?? false,
                eventLocation: post['eventLocation'],
                eventDateTime: post['eventDateTime'],
                eventTags: List<String>.from(post['eventTags'] ?? []),
                eventRequests: post['eventRequests'] ?? {},
              );
            },
          );
        },
      ),
    );
  }
}
