import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'pet_details_screen.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final user = FirebaseAuth.instance.currentUser;
  final NotificationService _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
  }

  Future<void> _initializeNotifications() async {
    await _notificationService.initialize();
    await _notificationService.subscribeToAnnouncements();
  }

  Future<void> _markAnnouncementAsRead(String announcementId) async {
    if (user == null) return;

    final docRef = FirebaseFirestore.instance
        .collection('announcements')
        .doc(announcementId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final docSnapshot = await transaction.get(docRef);
      if (!docSnapshot.exists) return;

      final data = docSnapshot.data() as Map<String, dynamic>;
      final List<dynamic> readBy = List.from(data['readBy'] ?? []);

      if (!readBy.contains(user!.uid)) {
        readBy.add(user!.uid);
        transaction.update(docRef, {'readBy': readBy});
      }
    });
  }

  Future<void> _markPetRequestAsRead(String requestId) async {
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('petRequests')
        .doc(requestId)
        .update({'isNotificationRead': true});
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please sign in to view notifications'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 1, 50, 20),
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('announcements')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, announcementSnapshot) {
                if (announcementSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (announcementSnapshot.hasError) {
                  return Center(
                    child: Text('Error: ${announcementSnapshot.error}'),
                  );
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('petRequests')
                      .where('userId', isEqualTo: user!.uid)
                      .where('status', whereIn: ['accepted', 'rejected'])
                      .orderBy('updatedAt', descending: true)
                      .snapshots(),
                  builder: (context, petRequestSnapshot) {
                    if (petRequestSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final List<Widget> notificationWidgets = [];

                    // Add announcements
                    if (announcementSnapshot.hasData) {
                      for (var doc in announcementSnapshot.data!.docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final List<dynamic> readBy =
                            List.from(data['readBy'] ?? []);
                        final bool isRead = readBy.contains(user!.uid);

                        notificationWidgets.add(
                          GestureDetector(
                            onTap: () async {
                              await _markAnnouncementAsRead(doc.id);
                              // Show announcement details in a dialog
                              if (mounted) {
                                showDialog(
                                  context: context,
                                  builder: (BuildContext context) {
                                    return Dialog(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(20),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: const Color.fromARGB(
                                                            255, 1, 50, 20)
                                                        .withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: const Icon(
                                                    Icons.announcement,
                                                    color: Color.fromARGB(
                                                        255, 1, 50, 20),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                const Expanded(
                                                  child: Text(
                                                    'Announcement Details',
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Color.fromARGB(
                                                          255, 1, 50, 20),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 16),
                                            Text(
                                              data['title'] ?? '',
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: Color.fromARGB(
                                                    255, 1, 50, 20),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              data['message'] ?? '',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  'Posted by: ${data['createdByName'] ?? 'Anonymous'}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                                Text(
                                                  _formatTimestamp(
                                                      data['timestamp']
                                                          as Timestamp),
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 20),
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(context),
                                                child: const Text(
                                                  'Close',
                                                  style: TextStyle(
                                                    color: Color.fromARGB(
                                                        255, 1, 50, 20),
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                              }
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isRead
                                    ? Colors.grey[100]
                                    : const Color.fromARGB(255, 1, 50, 20)
                                        .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isRead
                                      ? Colors.grey[300]!
                                      : const Color.fromARGB(255, 1, 50, 20),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.announcement,
                                          color:
                                              Color.fromARGB(255, 1, 50, 20)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          data['title'] ?? 'Announcement',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: isRead
                                                ? Colors.grey[600]
                                                : const Color.fromARGB(
                                                    255, 1, 50, 20),
                                          ),
                                        ),
                                      ),
                                      if (!isRead)
                                        Container(
                                          margin:
                                              const EdgeInsets.only(left: 8),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color.fromARGB(
                                                255, 1, 50, 20),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            'New',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    data['message'] ?? '',
                                    style: TextStyle(
                                      color: isRead
                                          ? Colors.grey[600]
                                          : Colors.black87,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Posted by: ${data['createdByName'] ?? 'Anonymous'}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      Text(
                                        _formatTimestamp(
                                            data['timestamp'] as Timestamp),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                    }

                    // Add pet request notifications
                    if (petRequestSnapshot.hasData) {
                      for (var doc in petRequestSnapshot.data!.docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final bool isRead = data['isNotificationRead'] == true;

                        notificationWidgets.add(
                          GestureDetector(
                            onTap: () async {
                              await _markPetRequestAsRead(doc.id);

                              // Navigate to pet details screen
                              if (mounted) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PetDetailsScreen(
                                      petData: data,
                                      petId: doc.id,
                                    ),
                                  ),
                                );
                              }
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isRead
                                    ? Colors.grey[100]
                                    : const Color.fromARGB(255, 1, 50, 20)
                                        .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isRead
                                      ? Colors.grey[300]!
                                      : const Color.fromARGB(255, 1, 50, 20),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        data['status'] == 'accepted'
                                            ? Icons.check_circle
                                            : Icons.cancel,
                                        color: data['status'] == 'accepted'
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Pet Registration ${data['status'] == 'accepted' ? 'Accepted' : 'Rejected'}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isRead
                                              ? Colors.grey[600]
                                              : const Color.fromARGB(
                                                  255, 1, 50, 20),
                                        ),
                                      ),
                                      if (!isRead)
                                        Container(
                                          margin:
                                              const EdgeInsets.only(left: 8),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color.fromARGB(
                                                255, 1, 50, 20),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            'New',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Pet Name: ${data['petName']}',
                                    style: TextStyle(
                                      color: isRead
                                          ? Colors.grey[600]
                                          : Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatTimestamp(
                                        data['updatedAt'] as Timestamp),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                    }

                    if (notificationWidgets.isEmpty) {
                      return const Center(
                        child: Text('No notifications'),
                      );
                    }

                    return ListView(
                      children: notificationWidgets,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    final now = DateTime.now();
    final date = timestamp.toDate();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }
}
