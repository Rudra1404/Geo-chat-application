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

  /// Join a server with a username
  Future<MemberModel> joinServer(String serverId, String username) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final memberData = MemberModel(
      odavod: user.uid,
      username: username,
      joinedAt: DateTime.now(),
      isOnline: true,
      isTyping: false,
    );

    // Add member to server
    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.members)
        .doc(user.uid)
        .set(memberData.toFirestore());

    // Increment member count
    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .update({
          FirebaseFields.memberCount: FieldValue.increment(1),
        });

    return memberData;
  }

  /// Leave a server
  Future<void> leaveServer(String serverId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Remove member from server
    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.members)
        .doc(user.uid)
        .delete();

    // Decrement member count
    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .update({
          FirebaseFields.memberCount: FieldValue.increment(-1),
        });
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

    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.members)
        .doc(user.uid)
        .update({FirebaseFields.isOnline: isOnline});
  }

  /// Update typing status
  Future<void> updateTypingStatus(String serverId, bool isTyping) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.members)
        .doc(user.uid)
        .update({
          FirebaseFields.isTyping: isTyping,
          if (isTyping) FirebaseFields.lastTypingAt: FieldValue.serverTimestamp(),
        });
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
