const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

/**
 * Scheduled function that runs every 10 minutes to clean up expired servers.
 * Servers expire after 2 hours from creation.
 */
exports.cleanupExpiredServers = functions.pubsub
  .schedule("every 10 minutes")
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();
    
    console.log("Running expired server cleanup at:", now.toDate());
    
    try {
      // Query for expired servers
      const expiredServersSnapshot = await db
        .collection("servers")
        .where("expiresAt", "<=", now)
        .where("isActive", "==", true)
        .get();
      
      if (expiredServersSnapshot.empty) {
        console.log("No expired servers found.");
        return null;
      }
      
      console.log(`Found ${expiredServersSnapshot.size} expired server(s).`);
      
      const batch = db.batch();
      const deletePromises = [];
      
      for (const serverDoc of expiredServersSnapshot.docs) {
        const serverId = serverDoc.id;
        console.log(`Processing expired server: ${serverId}`);
        
        // Mark server as inactive
        batch.update(serverDoc.ref, { isActive: false });
        
        // Delete all messages in the server
        deletePromises.push(
          deleteCollection(db, `servers/${serverId}/messages`, 500)
        );
        
        // Delete all members in the server
        deletePromises.push(
          deleteCollection(db, `servers/${serverId}/members`, 500)
        );
        
        // Delete all games in the server
        deletePromises.push(
          deleteCollection(db, `servers/${serverId}/games`, 500)
        );
      }
      
      // Commit batch update
      await batch.commit();
      
      // Wait for all subcollection deletions
      await Promise.all(deletePromises);
      
      console.log("Expired server cleanup completed successfully.");
      return null;
    } catch (error) {
      console.error("Error during cleanup:", error);
      throw error;
    }
  });

/**
 * When a server document is updated to inactive, delete it completely
 * after a grace period.
 */
exports.deleteInactiveServer = functions.firestore
  .document("servers/{serverId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    
    // Only trigger when server becomes inactive
    if (before.isActive === true && after.isActive === false) {
      const serverId = context.params.serverId;
      console.log(`Server ${serverId} marked as inactive, scheduling deletion.`);
      
      // Delete after a short delay (immediate in this case)
      try {
        await change.after.ref.delete();
        console.log(`Server ${serverId} deleted successfully.`);
      } catch (error) {
        console.error(`Error deleting server ${serverId}:`, error);
      }
    }
    
    return null;
  });

/**
 * Cloud function to update member online status.
 * Called when a user disconnects.
 */
exports.onUserDisconnect = functions.database
  .ref("/status/{odavod}")
  .onUpdate(async (change, context) => {
    const eventStatus = change.after.val();
    const odavod = context.params.odavod;
    
    // Only process if user went offline
    if (eventStatus.state === "offline") {
      console.log(`User ${odavod} went offline.`);
      
      try {
        // Find all servers where user is a member
        const memberSnapshots = await db
          .collectionGroup("members")
          .where("odavod", "==", odavod)
          .get();
        
        const batch = db.batch();
        
        for (const memberDoc of memberSnapshots.docs) {
          batch.update(memberDoc.ref, {
            isOnline: false,
            isTyping: false,
          });
        }
        
        await batch.commit();
        console.log(`Updated offline status for user ${odavod}`);
      } catch (error) {
        console.error("Error updating offline status:", error);
      }
    }
    
    return null;
  });

/**
 * Helper function to delete a Firestore collection in batches.
 */
async function deleteCollection(db, collectionPath, batchSize) {
  const collectionRef = db.collection(collectionPath);
  const query = collectionRef.limit(batchSize);
  
  return new Promise((resolve, reject) => {
    deleteQueryBatch(db, query, resolve).catch(reject);
  });
}

async function deleteQueryBatch(db, query, resolve) {
  const snapshot = await query.get();
  
  if (snapshot.size === 0) {
    resolve();
    return;
  }
  
  const batch = db.batch();
  snapshot.docs.forEach((doc) => {
    batch.delete(doc.ref);
  });
  await batch.commit();
  
  // Recurse on the next set of documents
  process.nextTick(() => {
    deleteQueryBatch(db, query, resolve);
  });
}

/**
 * HTTP function to manually trigger server cleanup (for testing).
 */
exports.manualCleanup = functions.https.onRequest(async (req, res) => {
  if (req.method !== "POST") {
    res.status(405).send("Method not allowed");
    return;
  }
  
  const now = admin.firestore.Timestamp.now();
  
  try {
    const expiredServersSnapshot = await db
      .collection("servers")
      .where("expiresAt", "<=", now)
      .where("isActive", "==", true)
      .get();
    
    const count = expiredServersSnapshot.size;
    
    // Trigger cleanup logic (simplified for manual trigger)
    const batch = db.batch();
    expiredServersSnapshot.forEach((doc) => {
      batch.update(doc.ref, { isActive: false });
    });
    await batch.commit();
    
    res.json({
      success: true,
      message: `Marked ${count} servers as inactive`,
    });
  } catch (error) {
    console.error("Manual cleanup error:", error);
    res.status(500).json({ error: error.message });
  }
});
