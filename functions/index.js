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

/**
 * HTTP Callable function to send OTP to email.
 * Generates a 6-digit code, stores it in Firestore, and sends it via email.
 */
exports.sendEmailOTP = functions.https.onCall(async (data, context) => {
  const { email } = data;

  if (!email || !email.includes('@')) {
    throw new functions.https.HttpsError('invalid-argument', 'Valid email is required');
  }

  try {
    // Generate 6-digit OTP
    const otp = Math.floor(100000 + Math.random() * 900000).toString();

    // Store OTP in Firestore with 5-minute expiration
    const otpRef = db.collection('email_otps').doc(email);
    await otpRef.set({
      otp: otp,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() + 5 * 60 * 1000),
      attempts: 0,
    });

    console.log(`OTP generated for ${email}: ${otp}`);

    // For development: Return OTP in console (remove in production)
    // In production, you would send this via email using SendGrid, Mailgun, etc.
    console.log(`\n========================================`);
    console.log(`EMAIL OTP FOR ${email}`);
    console.log(`CODE: ${otp}`);
    console.log(`========================================\n`);

    return {
      success: true,
      message: 'OTP sent successfully',
      // DEVELOPMENT ONLY: Remove this in production
      devOtp: otp,
    };
  } catch (error) {
    console.error('Error sending OTP:', error);
    throw new functions.https.HttpsError('internal', 'Failed to send OTP');
  }
});

/**
 * HTTP Callable function to verify email OTP.
 */
exports.verifyEmailOTP = functions.https.onCall(async (data, context) => {
  const { email, otp } = data;

  if (!email || !otp) {
    throw new functions.https.HttpsError('invalid-argument', 'Email and OTP are required');
  }

  try {
    const otpRef = db.collection('email_otps').doc(email);
    const otpDoc = await otpRef.get();

    if (!otpDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'OTP not found or expired');
    }

    const otpData = otpDoc.data();
    const now = admin.firestore.Timestamp.now();

    // Check if OTP is expired
    if (otpData.expiresAt < now) {
      await otpRef.delete();
      throw new functions.https.HttpsError('deadline-exceeded', 'OTP has expired');
    }

    // Check attempts (max 5)
    if (otpData.attempts >= 5) {
      await otpRef.delete();
      throw new functions.https.HttpsError('resource-exhausted', 'Too many attempts');
    }

    // Verify OTP
    if (otpData.otp !== otp) {
      // Increment attempts
      await otpRef.update({
        attempts: admin.firestore.FieldValue.increment(1),
      });
      throw new functions.https.HttpsError('permission-denied', 'Invalid OTP');
    }

    // OTP is valid - create/get custom token for authentication
    // First, check if user exists
    let uid;
    try {
      const userRecord = await admin.auth().getUserByEmail(email);
      uid = userRecord.uid;
    } catch (error) {
      // User doesn't exist, create new user
      const newUser = await admin.auth().createUser({
        email: email,
        emailVerified: true,
      });
      uid = newUser.uid;
    }

    // Generate custom token
    const customToken = await admin.auth().createCustomToken(uid);

    // Delete OTP after successful verification
    await otpRef.delete();

    console.log(`OTP verified successfully for ${email}`);

    return {
      success: true,
      customToken: customToken,
      uid: uid,
    };
  } catch (error) {
    if (error instanceof functions.https.HttpsError) {
      throw error;
    }
    console.error('Error verifying OTP:', error);
    throw new functions.https.HttpsError('internal', 'Failed to verify OTP');
  }
});
