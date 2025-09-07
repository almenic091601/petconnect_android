import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _petAlerts = true;
  bool _locationUpdates = true;
  bool _healthReminders = true;
  bool _appointmentReminders = true;
  bool _newsUpdates = false;
  bool _marketingEmails = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('settings')
          .doc('notifications')
          .get();

      if (doc.exists) {
        setState(() {
          _petAlerts = doc.data()?['petAlerts'] ?? true;
          _locationUpdates = doc.data()?['locationUpdates'] ?? true;
          _healthReminders = doc.data()?['healthReminders'] ?? true;
          _appointmentReminders = doc.data()?['appointmentReminders'] ?? true;
          _newsUpdates = doc.data()?['newsUpdates'] ?? false;
          _marketingEmails = doc.data()?['marketingEmails'] ?? false;
        });
      }
    }
  }

  Future<void> _saveSettings() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('settings')
          .doc('notifications')
          .set({
        'petAlerts': _petAlerts,
        'locationUpdates': _locationUpdates,
        'healthReminders': _healthReminders,
        'appointmentReminders': _appointmentReminders,
        'newsUpdates': _newsUpdates,
        'marketingEmails': _marketingEmails,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 1, 50, 20),
        title: const Text(
          'Notification Settings',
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionTitle('Pet Notifications'),
          _buildSwitchTile(
            'Pet Alerts',
            'Get notified about your pet\'s activities',
            _petAlerts,
            (value) {
              setState(() => _petAlerts = value);
              _saveSettings();
            },
            Icons.pets,
          ),
          _buildSwitchTile(
            'Location Updates',
            'Receive updates about your pet\'s location',
            _locationUpdates,
            (value) {
              setState(() => _locationUpdates = value);
              _saveSettings();
            },
            Icons.location_on,
          ),
          const SizedBox(height: 16),
          _buildSectionTitle('Health & Appointments'),
          _buildSwitchTile(
            'Health Reminders',
            'Get reminders for vaccinations and check-ups',
            _healthReminders,
            (value) {
              setState(() => _healthReminders = value);
              _saveSettings();
            },
            Icons.medical_services,
          ),
          _buildSwitchTile(
            'Appointment Reminders',
            'Receive notifications for upcoming appointments',
            _appointmentReminders,
            (value) {
              setState(() => _appointmentReminders = value);
              _saveSettings();
            },
            Icons.calendar_today,
          ),
          const SizedBox(height: 16),
          _buildSectionTitle('Other Notifications'),
          _buildSwitchTile(
            'News Updates',
            'Stay informed about pet care news and tips',
            _newsUpdates,
            (value) {
              setState(() => _newsUpdates = value);
              _saveSettings();
            },
            Icons.newspaper,
          ),
          _buildSwitchTile(
            'Marketing Emails',
            'Receive promotional offers and updates',
            _marketingEmails,
            (value) {
              setState(() => _marketingEmails = value);
              _saveSettings();
            },
            Icons.mark_email_read,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color.fromARGB(255, 1, 50, 20),
        ),
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
    IconData icon,
  ) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: SwitchListTile(
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
        value: value,
        onChanged: onChanged,
        activeColor: const Color.fromARGB(255, 1, 50, 20),
        secondary: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color.fromARGB(255, 1, 50, 20).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: const Color.fromARGB(255, 1, 50, 20),
          ),
        ),
      ),
    );
  }
}
