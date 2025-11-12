import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:myapp/screens/notifications_screen.dart' show buildNotificationsScreen;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';



class NotificationIcon extends StatelessWidget {
  const NotificationIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    // 1. If no user, show an empty box
    if (user == null) {
      return const SizedBox();
    }

    // 2. This StreamBuilder's only job is to check for unread notifications
    return StreamBuilder<QuerySnapshot>(
      // Query only by userId to avoid requiring a composite index; we'll check isRead in code
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: user.uid)
          .snapshots(),
      
      builder: (context, snapshot) {
        // 5. We don't care about loading/error, just the data
        bool hasUnread = false;
        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            if (data['isRead'] == false) {
              hasUnread = true;
              break;
            }
          }
        }

        // 6. The Badge widget
        return Badge(
          // 7. Show a small red dot if 'hasUnread' is true
          isLabelVisible: hasUnread,
          // 8. The icon button itself
          child: IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notifications',
            onPressed: () {
              // 9. Navigate to the new NotificationsScreen
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => buildNotificationsScreen(),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

