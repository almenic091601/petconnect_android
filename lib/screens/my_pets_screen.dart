import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'register_screen.dart';
import 'pending_requests_screen.dart';
import 'rejected_requests_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'pet_details_screen.dart';

class MyPetsScreen extends StatefulWidget {
  const MyPetsScreen({super.key});

  @override
  State<MyPetsScreen> createState() => _MyPetsScreenState();
}

class _MyPetsScreenState extends State<MyPetsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 1, 50, 20),
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                image: const DecorationImage(
                  image: AssetImage('assets/images/logo.png'),
                  fit: BoxFit.cover,
                ),
                border: Border.all(
                  color: Colors.white,
                  width: 2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'PetConnect',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: Colors.black),
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value.toLowerCase();
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Search pets...',
                          hintStyle: const TextStyle(color: Colors.grey),
                          prefixIcon: const Icon(Icons.search,
                              color: Color.fromARGB(255, 1, 50, 20)),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color.fromARGB(255, 1, 50, 20),
                              width: 2,
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                        IconButton(
                          icon: Stack(
                            children: [
                              const Icon(Icons.notifications,
                                  color: Color.fromARGB(255, 1, 50, 20)),
                              StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('announcements')
                                    .where('timestamp',
                                        isGreaterThan: Timestamp.fromDate(
                                            DateTime.now().subtract(
                                                const Duration(days: 30))))
                                    .snapshots(),
                                builder: (context, announcementSnapshot) {
                                  if (!announcementSnapshot.hasData) {
                                    return const SizedBox();
                                  }

                                  final user =
                                      FirebaseAuth.instance.currentUser;
                                  if (user == null) {
                                    return const SizedBox();
                                  }

                                  return StreamBuilder<QuerySnapshot>(
                                    stream: FirebaseFirestore.instance
                                        .collection('announcements')
                                        .where('readBy',
                                            arrayContains: user.uid)
                                        .snapshots(),
                                    builder: (context, readStatusSnapshot) {
                                      if (!readStatusSnapshot.hasData) {
                                        return const SizedBox();
                                      }

                                      return StreamBuilder<QuerySnapshot>(
                                        stream: FirebaseFirestore.instance
                                            .collection('petRequests')
                                            .where('userId',
                                                isEqualTo: user.uid)
                                            .where('isNotificationRead',
                                                isEqualTo: false)
                                            .where('status', whereIn: [
                                          'accepted',
                                          'rejected'
                                        ]).snapshots(),
                                        builder: (context, petStatusSnapshot) {
                                          if (!petStatusSnapshot.hasData) {
                                            return const SizedBox();
                                          }

                                          final announcements =
                                              announcementSnapshot.data!.docs;
                                          final unreadAnnouncementsCount =
                                              announcements.where((doc) {
                                            final data = doc.data()
                                                as Map<String, dynamic>;
                                            final List<dynamic>? readBy =
                                                data['readBy']
                                                    as List<dynamic>?;
                                            return readBy?.contains(user.uid) !=
                                                true;
                                          }).length;

                                          final unreadPetStatusCount =
                                              petStatusSnapshot.data!.docs
                                                  .where((doc) {
                                            final data = doc.data()
                                                as Map<String, dynamic>;
                                            return data['isNotificationRead'] !=
                                                true;
                                          }).length;

                                          final totalUnreadCount =
                                              unreadAnnouncementsCount +
                                                  unreadPetStatusCount;

                                          if (totalUnreadCount == 0) {
                                            return const SizedBox();
                                          }

                                          return Positioned(
                                            right: 0,
                                            top: 0,
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: const BoxDecoration(
                                                color: Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                              constraints: const BoxConstraints(
                                                minWidth: 16,
                                                minHeight: 16,
                                              ),
                                              child: Text(
                                                totalUnreadCount.toString(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const NotificationsScreen(),
                              ),
                            );
                          },
                        ),
                        StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(user?.uid)
                              .snapshots(),
                          builder: (context, snapshot) {
                            String? imageUrl;
                            if (snapshot.hasData &&
                                snapshot.data?.data() != null) {
                              final userData =
                                  snapshot.data!.data() as Map<String, dynamic>;
                              imageUrl = userData['profileImage'] ??
                                  userData['profileImageUrl'] ??
                                  userData['imageUrl'] ??
                                  userData['image'];
                            }

                            return Container(
                              width: 50,
                              height: 50,
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color.fromARGB(255, 1, 50, 20),
                                  width: 2,
                                ),
                              ),
                              child: InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const ProfileScreen(),
                                    ),
                                  );
                                },
                                child: ClipOval(
                                  child: imageUrl != null && imageUrl.isNotEmpty
                                      ? Image.network(
                                          imageUrl,
                                          fit: BoxFit.cover,
                                          width: 50,
                                          height: 50,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            if (kDebugMode) {
                                              print(
                                                  'Error loading image: $error');
                                            }
                                            return const Icon(
                                              Icons.person,
                                              size: 30,
                                              color: Color.fromARGB(
                                                  255, 1, 50, 20),
                                            );
                                          },
                                          loadingBuilder: (context, child,
                                              loadingProgress) {
                                            if (loadingProgress == null) {
                                              return child;
                                            }
                                            return Center(
                                              child: SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  value: loadingProgress
                                                              .expectedTotalBytes !=
                                                          null
                                                      ? loadingProgress
                                                              .cumulativeBytesLoaded /
                                                          loadingProgress
                                                              .expectedTotalBytes!
                                                      : null,
                                                  strokeWidth: 2,
                                                  color: const Color.fromARGB(
                                                      255, 1, 50, 20),
                                                ),
                                              ),
                                            );
                                          },
                                        )
                                      : const Icon(
                                          Icons.person,
                                          size: 30,
                                          color: Color.fromARGB(255, 1, 50, 20),
                                        ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(user?.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    String userName = '';
                    if (snapshot.hasData && snapshot.data?.data() != null) {
                      final userData =
                          snapshot.data!.data() as Map<String, dynamic>;
                      userName = userData['fullName'] ?? 'User';
                    }

                    String greeting = 'Good Day';
                    final now = DateTime.now()
                        .toUtc()
                        .add(const Duration(hours: 8)); // Convert to PH time
                    final hour = now.hour;
                    if (kDebugMode) {
                      print('Current PH hour: $hour');
                    } // Debug print

                    if (hour >= 0 && hour < 12) {
                      greeting = 'Good Morning';
                    } else if (hour >= 12 && hour < 18) {
                      greeting = 'Good Afternoon';
                    } else {
                      greeting = 'Good Evening';
                    }
                    if (kDebugMode) {
                      print('Selected greeting: $greeting');
                    } // Debug print

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$greeting,',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                        Text(
                          userName,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color.fromARGB(255, 1, 50, 20),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: user == null
                ? const Center(
                    child: Text('Please sign in to view your pets'),
                  )
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('petRequests')
                        .where('userId', isEqualTo: user.uid)
                        .where('status', isEqualTo: 'accepted')
                        .orderBy('updatedAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text('Error: ${snapshot.error}'),
                        );
                      }

                      final pets = snapshot.data?.docs ?? [];

                      if (pets.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.pets,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No pets yet',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Register your pets to see them here',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final filteredPets = pets.where((doc) {
                        final pet = doc.data() as Map<String, dynamic>;
                        final petName = pet['petName'].toString().toLowerCase();
                        final petType = pet['petType'].toString().toLowerCase();
                        final breed = pet['breed'].toString().toLowerCase();
                        return petName.contains(_searchQuery) ||
                            petType.contains(_searchQuery) ||
                            breed.contains(_searchQuery);
                      }).toList();

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredPets.length,
                        itemBuilder: (context, index) {
                          final pet = filteredPets[index].data()
                              as Map<String, dynamic>;
                          final petName = pet['petName'] as String;
                          final breed = pet['breed'] as String;
                          final imageUrl = pet['imageUrl'] as String?;

                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PetDetailsScreen(
                                    petData: pet,
                                    petId: filteredPets[index].id,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 24),
                              height: 300,
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(
                                    255, 1, 50, 20), // orange background
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Stack(
                                children: [
                                  // Decorative circles
                                  Positioned(
                                    top: 12,
                                    left: 12,
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color:
                                            const Color.fromARGB(255, 1, 50, 20)
                                                .withOpacity(0.2),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 16,
                                    right: 60,
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color:
                                            const Color.fromARGB(255, 1, 50, 20)
                                                .withOpacity(0.15),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 40, vertical: 24),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                petName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 32,
                                                  color: Colors.white,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              )
                                                  .animate(
                                                    onPlay: (controller) =>
                                                        controller.repeat(),
                                                  )
                                                  .fadeIn(duration: 1200.ms)
                                                  .slideX(
                                                      begin: -0.2,
                                                      end: 0,
                                                      duration: 1200.ms)
                                                  .then()
                                                  .shimmer(duration: 2000.ms)
                                                  .then()
                                                  .fadeOut(duration: 1200.ms)
                                                  .slideX(
                                                      begin: 0,
                                                      end: -0.2,
                                                      duration: 1200.ms),
                                              const SizedBox(height: 8),
                                              Text(
                                                breed,
                                                style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 20,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              )
                                                  .animate(
                                                    onPlay: (controller) =>
                                                        controller.repeat(),
                                                  )
                                                  .fadeIn(
                                                      delay: 400.ms,
                                                      duration: 1200.ms)
                                                  .slideX(
                                                      begin: -0.2,
                                                      end: 0,
                                                      duration: 1200.ms)
                                                  .then()
                                                  .fadeOut(duration: 1200.ms)
                                                  .slideX(
                                                      begin: 0,
                                                      end: -0.2,
                                                      duration: 1200.ms),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 180),
                                    ],
                                  ),
                                  Positioned(
                                    right: 20,
                                    top: 70, // Adjust position from top
                                    child: Container(
                                      width: 180,
                                      height: 180,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                Colors.black.withOpacity(0.3),
                                            blurRadius: 10,
                                            spreadRadius: 2,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: GestureDetector(
                                          onTap: () {
                                            if (imageUrl != null) {
                                              showDialog(
                                                context: context,
                                                builder:
                                                    (BuildContext context) {
                                                  return Dialog(
                                                    backgroundColor:
                                                        Colors.transparent,
                                                    insetPadding:
                                                        EdgeInsets.zero,
                                                    child: Stack(
                                                      alignment:
                                                          Alignment.center,
                                                      children: [
                                                        GestureDetector(
                                                          onTap: () =>
                                                              Navigator.pop(
                                                                  context),
                                                          child: Container(
                                                            color:
                                                                Colors.black87,
                                                            width:
                                                                double.infinity,
                                                            height:
                                                                double.infinity,
                                                          ),
                                                        ),
                                                        Column(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .center,
                                                          children: [
                                                            Padding(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          20),
                                                              child: ClipRRect(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            20),
                                                                child: Image
                                                                    .network(
                                                                  imageUrl,
                                                                  fit: BoxFit
                                                                      .contain,
                                                                  width: double
                                                                      .infinity,
                                                                  height: MediaQuery.of(
                                                                              context)
                                                                          .size
                                                                          .height *
                                                                      0.7,
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                height: 20),
                                                            TextButton(
                                                              onPressed: () =>
                                                                  Navigator.pop(
                                                                      context),
                                                              child: Container(
                                                                padding: const EdgeInsets
                                                                    .symmetric(
                                                                    horizontal:
                                                                        20,
                                                                    vertical:
                                                                        10),
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: Colors
                                                                      .white,
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              30),
                                                                ),
                                                                child:
                                                                    const Text(
                                                                  'Close',
                                                                  style:
                                                                      TextStyle(
                                                                    color: Color
                                                                        .fromARGB(
                                                                            255,
                                                                            1,
                                                                            50,
                                                                            20),
                                                                    fontSize:
                                                                        16,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              );
                                            }
                                          },
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                                90), // Half of width/height
                                            child: SizedBox(
                                              width: 180,
                                              height: 180,
                                              child: imageUrl != null
                                                  ? Image.network(
                                                      imageUrl,
                                                      fit: BoxFit.cover,
                                                    )
                                                  : Container(
                                                      color: Colors.white24,
                                                      child: const Icon(
                                                        Icons.pets,
                                                        size: 80,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                            ),
                                          ),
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
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (context) => Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF028174), // Observatory
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.pets, color: Colors.white),
                      ),
                      title: const Text(
                        'Register Pet',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      subtitle: const Text(
                        'Add a new pet to your profile',
                        style: TextStyle(color: Colors.white70),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RegisterScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0ABFBC), // Mosque
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.pending_actions,
                            color: Colors.white),
                      ),
                      title: const Text(
                        'Pending Requests',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      subtitle: const Text(
                        'View your pending pet requests',
                        style: TextStyle(color: Colors.white70),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PendingRequestsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFB5EAD7), // Magic Mint
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child:
                            const Icon(Icons.cancel, color: Color(0xFF028174)),
                      ),
                      title: const Text(
                        'Rejected Requests',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF028174),
                        ),
                      ),
                      subtitle: const Text(
                        'View your rejected pet requests',
                        style: TextStyle(color: Color(0xFF028174)),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const RejectedRequestsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        backgroundColor: const Color.fromARGB(255, 1, 50, 20),
        child: const Icon(Icons.menu, size: 28, color: Colors.white),
      ),
    );
  }
}
