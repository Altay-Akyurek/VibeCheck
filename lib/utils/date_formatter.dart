import 'package:easy_localization/easy_localization.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DateFormatter {
  static String formatPostTime(dynamic createdAt) {
    if (createdAt == null) return 'just_now'.tr();
    
    DateTime postDate;
    if (createdAt is Timestamp) {
      postDate = createdAt.toDate();
    } else if (createdAt is DateTime) {
      postDate = createdAt;
    } else {
      return 'just_now'.tr();
    }

    final now = DateTime.now();
    final difference = now.difference(postDate);

    // 5 dakikadan az ise
    if (difference.inMinutes < 5) {
      return 'just_now'.tr();
    } else {
      // Değilse saat:dakika formatında göster
      return DateFormat('HH:mm').format(postDate);
    }
  }
}
