import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/post_card.dart';

class PostDetailScreen extends StatelessWidget {
  final String postId;
  final String ownerId;
  final String userName;
  final String timeAgo;
  final String content;
  final int likes;
  final int comments;
  final List<String> base64Images;
  
  // Etkinlik Detayları
  final bool isEvent;
  final String? eventLocation;
  final Timestamp? eventDateTime;
  final List<String>? eventTags;
  final Map<String, dynamic>? eventRequests;

  const PostDetailScreen({
    super.key,
    required this.postId,
    required this.ownerId,
    required this.userName,
    required this.timeAgo,
    required this.content,
    required this.likes,
    required this.comments,
    required this.base64Images,
    this.isEvent = false,
    this.eventLocation,
    this.eventDateTime,
    this.eventTags,
    this.eventRequests,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'post'.tr(),
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: PostCard(
          postId: postId,
          ownerId: ownerId,
          userName: userName,
          timeAgo: timeAgo,
          content: content,
          initialLikes: likes,
          initialComments: comments,
          base64Images: base64Images,
          isEvent: isEvent,
          eventLocation: eventLocation,
          eventDateTime: eventDateTime,
          eventTags: eventTags,
          eventRequests: eventRequests,
        ),
      ),
    );
  }
}
