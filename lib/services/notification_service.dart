import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Initialize notification services
  Future<void> initialize() async {
    // Request permission for notifications
    await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get FCM token and save it to Firestore
    String? token = await _firebaseMessaging.getToken();
    if (token != null) {
      await _saveFcmToken(token);
    }

    // Handle incoming messages when app is in foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Got a message whilst in the foreground!');
      print('Message data: ${message.data}');

      if (message.notification != null) {
        print('Message also contained a notification: ${message.notification}');
      }
    });
  }

  // Save FCM token to Firestore
  Future<void> _saveFcmToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'fcmToken': token});
    }
  }

  // Send email notification
  Future<void> sendEmailNotification(
      String email, String subject, String message) async {
    final smtpServer = SmtpServer(
      'smtp.gmail.com',
      port: 587,
      username: 'your-email@gmail.com', // Replace with your email
      password: 'your-app-password', // Replace with your app password
      ssl: false,
      allowInsecure: true,
    );

    final emailMessage = mailer.Message()
      ..from = const mailer.Address('your-email@gmail.com', 'PetConnect')
      ..recipients.add(email)
      ..subject = subject
      ..text = message;

    try {
      await mailer.send(emailMessage, smtpServer);
    } catch (e) {
      print('Error sending email: $e');
    }
  }

  // Subscribe to announcements topic
  Future<void> subscribeToAnnouncements() async {
    await _firebaseMessaging.subscribeToTopic('announcements');
  }
}
