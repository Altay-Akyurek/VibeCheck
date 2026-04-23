import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart';
import 'dart:ui';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return const Scaffold(body: Center(child: Text('Please Login')));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'notifications_title'.tr(),
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('posts')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState(colorScheme);
          }

          // Bildirimleri (Bekleyen İstekleri) Çıkartalım
          List<_NotificationItem> notifications = [];
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final requests = data['eventRequests'] as Map<String, dynamic>? ?? {};
            final content = data['content'] ?? '';
            
            requests.forEach((requesterId, status) {
              if (status == 'pending') {
                notifications.add(_NotificationItem(
                  postId: doc.id,
                  requesterId: requesterId,
                  eventTitle: content,
                  timestamp: data['createdAt'] as Timestamp?,
                ));
              }
            });
          }

          if (notifications.isEmpty) {
            return _buildEmptyState(colorScheme);
          }

          // Zaman göre sıralayalım (en yeni üstte)
          notifications.sort((a, b) => (b.timestamp?.seconds ?? 0).compareTo(a.timestamp?.seconds ?? 0));

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            physics: const BouncingScrollPhysics(),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              return _NotificationCard(item: notifications[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined, size: 80, color: colorScheme.primary.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(
            'no_notifications'.tr(),
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _NotificationItem {
  final String postId;
  final String requesterId;
  final String eventTitle;
  final Timestamp? timestamp;

  _NotificationItem({
    required this.postId,
    required this.requesterId,
    required this.eventTitle,
    this.timestamp,
  });
}

class _NotificationCard extends StatelessWidget {
  final _NotificationItem item;

  const _NotificationCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(item.requesterId).get(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final name = userData?['name'] ?? '...';
        
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: theme.brightness == Brightness.dark 
                    ? Colors.black.withOpacity(0.4) 
                    : colorScheme.primary.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(color: colorScheme.primary.withOpacity(0.05)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: colorScheme.primary.withOpacity(0.2), width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: colorScheme.primary.withOpacity(0.1),
                        child: Text(
                          name.substring(0, 1), 
                          style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w900, fontSize: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: GoogleFonts.inter(color: colorScheme.onSurface, fontSize: 15, height: 1.4),
                              children: [
                                TextSpan(text: name, style: const TextStyle(fontWeight: FontWeight.w900)),
                                const TextSpan(text: ' '),
                                TextSpan(
                                  text: 'request_for_event'.tr(args: [item.eventTitle.length > 25 ? '${item.eventTitle.substring(0, 25)}...' : item.eventTitle]),
                                  style: TextStyle(color: colorScheme.onSurface.withOpacity(0.7)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'request_pending'.tr(),
                              style: TextStyle(color: Colors.amber[900], fontSize: 11, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _updateStatus(context, 'accepted'),
                        icon: const Icon(Icons.check_circle_rounded, size: 18),
                        label: Text('approve'.tr(), style: const TextStyle(fontWeight: FontWeight.w900)),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _updateStatus(context, 'rejected'),
                        icon: const Icon(Icons.cancel_rounded, size: 18),
                        label: Text('reject'.tr(), style: const TextStyle(fontWeight: FontWeight.w900)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }
    );
  }

  Future<void> _updateStatus(BuildContext context, String newStatus) async {
    try {
      await FirebaseFirestore.instance.collection('posts').doc(item.postId).update({
        'eventRequests.${item.requesterId}': newStatus,
      });
    } catch (e) {
      debugPrint('Error updating status: $e');
    }
  }
}
