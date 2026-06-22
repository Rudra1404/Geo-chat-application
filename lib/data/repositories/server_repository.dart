import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dart_geohash/dart_geohash.dart';

import '../models/server_model.dart';
import '../models/member_model.dart';
import '../services/location_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firebase_constants.dart';

class ServerRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final LocationService locationService;

  ServerRepository({required this.locationService});

  /// Create a new server
  Future<ServerModel> createServer({
    required String name,
    required double latitude,
    required double longitude,
    ServerTheme theme = const ServerTheme(),
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final geoHash = GeoHasher().encode(longitude, latitude, precision: kGeoHashPrecision);
    final now = DateTime.now();
    final expiresAt = now.add(const Duration(hours: kServerExpirationHours));

    final serverData = ServerModel(
      id: '',
      name: name,
      creatorId: user.uid,
      location: GeoPoint(latitude, longitude),
      geoHash: geoHash,
      createdAt: now,
      expiresAt: expiresAt,
      theme: theme,
      memberCount: 1,
      isActive: true,
    );

    final docRef = await _firestore
        .collection(FirebaseCollections.servers)
        .add(serverData.toFirestore());

    return serverData.copyWith(id: docRef.id);
  }

  /// Discover nearby servers within 5km radius
  Future<List<ServerModel>> discoverNearbyServers() async {
    final position = await locationService.getCurrentLocation();
    final geoHasher = GeoHasher();
    
    // Get the geohash for current position
    final centerHash = geoHasher.encode(
      position.longitude,
      position.latitude,
      precision: kGeoHashPrecision,
    );

    // Get neighboring geohashes for broader coverage
    final neighbors = geoHasher.neighbors(centerHash);
    final queryHashes = [centerHash, ...neighbors.values];

    // Query active servers within geohash range
    final querySnapshot = await _firestore
        .collection(FirebaseCollections.servers)
        .where(FirebaseFields.isActive, isEqualTo: true)
        .where(FirebaseFields.geoHash, whereIn: queryHashes)
        .get();

    // Filter by exact 5km distance
    final servers = querySnapshot.docs
        .map((doc) => ServerModel.fromFirestore(doc))
        .where((server) {
          final distance = locationService.calculateDistance(
            position.latitude,
            position.longitude,
            server.location.latitude,
            server.location.longitude,
          );
          return distance <= kMaxServerRadiusMeters;
        })
        .where((server) => !server.isExpired)
        .toList();

    // Sort by distance
    servers.sort((a, b) {
      final distA = locationService.calculateDistance(
        position.latitude,
        position.longitude,
        a.location.latitude,
        a.location.longitude,
      );
      final distB = locationService.calculateDistance(
        position.latitude,
        position.longitude,
        b.location.latitude,
        b.location.longitude,
      );
      return distA.compareTo(distB);
    });

    return servers;
  }

  /// Join a server with a username.
  /// Returns a record with the member model and the previous username (null if first join).
  /// Throws if username is already taken by another user.
  Future<({MemberModel member, String? previousUsername})> joinServer(
    String serverId,
    String username,
  ) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final membersRef = _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.members);

    // ── 1. Check username uniqueness (must not be taken by a DIFFERENT user) ──
    final usernameQuery = await membersRef
        .where('username', isEqualTo: username)
        .get();
    final isTakenByOther =
        usernameQuery.docs.any((doc) => doc.id != user.uid);
    if (isTakenByOther) {
      throw Exception(
          'The username "$username" is already taken in this server.\nPlease choose a different name.');
    }

    // ── 2. Check if this user already has a member doc (rejoin) ──
    final existingDoc = await membersRef.doc(user.uid).get();
    final isNewMember = !existingDoc.exists;
    String? previousUsername;

    if (!isNewMember) {
      final data = existingDoc.data() as Map<String, dynamic>;
      final oldUsername = data['username'] as String? ?? '';
      // Only track previous username if it's different from the new one
      if (oldUsername != username) previousUsername = oldUsername;
    }

    // ── 3. Write member document ──
    final joinedAt = isNewMember
        ? DateTime.now()
        : ((existingDoc.data() as Map<String, dynamic>)['joinedAt']
                    as Timestamp?)
                ?.toDate() ??
            DateTime.now();

    final memberData = MemberModel(
      odavod: user.uid,
      username: username,
      joinedAt: joinedAt,
      isOnline: true,
      isTyping: false,
    );

    await membersRef.doc(user.uid).set({
      'username': username,
      'isOnline': true,
      'isTyping': false,
      if (isNewMember) 'joinedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // ── 4. Only increment count for brand-new members ──
    if (isNewMember) {
      await _firestore
          .collection(FirebaseCollections.servers)
          .doc(serverId)
          .update({FirebaseFields.memberCount: FieldValue.increment(1)});
    }

    // ── 5. Send the join notification system message ──
    // Only send if: brand new member OR username changed.
    // If same user rejoins with same username (session resume), stay silent.
    final isNameChange = previousUsername != null;
    if (isNewMember || isNameChange) {
      await _sendJoinMessage(
        serverId: serverId,
        userId: user.uid,
        username: username,
        previousUsername: previousUsername,
      );
    }

    return (member: memberData, previousUsername: previousUsername);
  }

  /// Send a join system message directly to the server's messages collection.
  Future<void> _sendJoinMessage({
    required String serverId,
    required String userId,
    required String username,
    required String? previousUsername,
  }) async {
    await _sendSystemMessage(
      serverId: serverId,
      userId: userId,
      content: '$username joined',
    );
  }

  /// Send a leave system message.
  Future<void> _sendLeaveMessage({
    required String serverId,
    required String userId,
    required String username,
  }) async {
    await _sendSystemMessage(
      serverId: serverId,
      userId: userId,
      content: '$username left',
    );
  }

  /// Base helper to write any system message into the messages subcollection.
  Future<void> _sendSystemMessage({
    required String serverId,
    required String userId,
    required String content,
  }) async {
    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.messages)
        .add({
      'userId': userId,
      'username': 'system',
      'content': content,
      'type': 'system',
      'createdAt': FieldValue.serverTimestamp(),
      'reactions': [],
    });
  }

  /// Leave a server — sends a leave message, deletes member doc, decrements count.
  Future<void> leaveServer(String serverId, String username) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final membersRef = _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.members);

    final existingDoc = await membersRef.doc(user.uid).get();
    if (!existingDoc.exists) return; // Already left

    // Send "X left" system message before removing
    await _sendLeaveMessage(
      serverId: serverId,
      userId: user.uid,
      username: username,
    );

    await membersRef.doc(user.uid).delete();

    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .update({FirebaseFields.memberCount: FieldValue.increment(-1)});
  }

  /// Stream of server members
  Stream<List<MemberModel>> getMembersStream(String serverId) {
    return _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.members)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => MemberModel.fromFirestore(doc)).toList());
  }

  /// Update member online status
  Future<void> updateOnlineStatus(String serverId, bool isOnline) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection(FirebaseCollections.servers)
          .doc(serverId)
          .collection(FirebaseCollections.members)
          .doc(user.uid)
          .set({FirebaseFields.isOnline: isOnline}, SetOptions(merge: true));
    } catch (_) {
      // Member doc may not exist (e.g. user navigated here without joining)
    }
  }

  /// Update typing status
  Future<void> updateTypingStatus(String serverId, bool isTyping) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection(FirebaseCollections.servers)
          .doc(serverId)
          .collection(FirebaseCollections.members)
          .doc(user.uid)
          .set({
        FirebaseFields.isTyping: isTyping,
        if (isTyping) FirebaseFields.lastTypingAt: FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Silently ignore if member doc doesn't exist
    }
  }

  /// Get server by ID
  Future<ServerModel?> getServer(String serverId) async {
    final doc = await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .get();

    if (doc.exists) {
      return ServerModel.fromFirestore(doc);
    }
    return null;
  }

  /// Stream of a specific server
  Stream<ServerModel?> getServerStream(String serverId) {
    return _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .snapshots()
        .map((doc) => doc.exists ? ServerModel.fromFirestore(doc) : null);
  }
}
