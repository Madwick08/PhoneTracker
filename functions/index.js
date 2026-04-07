const functions = require("firebase-functions");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();

// ─── EMAIL TRANSPORT ──────────────────────────────────────────
// Configure with your email provider credentials in Firebase Functions config
// Run: firebase functions:config:set email.user="your@email.com" email.pass="yourpassword"
const getTransport = () => {
  const config = functions.config();
  return nodemailer.createTransport({
    service: "gmail",
    auth: {
      user: config.email?.user || process.env.EMAIL_USER,
      pass: config.email?.pass || process.env.EMAIL_PASS,
    },
  });
};

// ─── SEND OTP EMAIL ──────────────────────────────────────────
/**
 * Callable function to send OTP verification email to a trusted contact.
 * Called from Flutter when adding a new contact.
 */
exports.sendOtpEmail = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Must be logged in");
  }

  const { contactEmail, contactName, ownerName, otp } = data;

  if (!contactEmail || !otp) {
    throw new functions.https.HttpsError("invalid-argument", "Missing fields");
  }

  const transport = getTransport();
  const mailOptions = {
    from: `PhoneTracker <noreply@phonetracker.app>`,
    to: contactEmail,
    subject: `PhoneTracker: Verification Code for ${ownerName}`,
    html: `
      <div style="font-family: 'Inter', sans-serif; max-width: 480px; margin: 0 auto; padding: 32px 24px; background: #FAF5FF; border-radius: 16px;">
        <div style="text-align: center; margin-bottom: 24px;">
          <div style="background: linear-gradient(135deg, #6A0DAD, #9B59B6); width: 64px; height: 64px; border-radius: 16px; display: inline-flex; align-items: center; justify-content: center;">
            <span style="font-size: 32px;">📍</span>
          </div>
          <h1 style="color: #6A0DAD; font-size: 24px; margin: 16px 0 4px;">PhoneTracker</h1>
          <p style="color: #6B6B8D; font-size: 14px;">Trusted Contact Verification</p>
        </div>

        <p style="color: #1A1A2E; font-size: 16px;">Hi <strong>${contactName}</strong>,</p>
        <p style="color: #6B6B8D; font-size: 14px; line-height: 1.6;">
          <strong>${ownerName}</strong> has added you as a trusted contact on PhoneTracker.
          If their phone is ever lost, you'll be able to view its location.
        </p>
        <p style="color: #6B6B8D; font-size: 14px;">Use the verification code below to confirm your access:</p>

        <div style="background: white; border: 2px solid #CE93D8; border-radius: 12px; padding: 24px; text-align: center; margin: 24px 0;">
          <div style="font-size: 40px; font-weight: 800; letter-spacing: 8px; color: #6A0DAD;">${otp}</div>
          <p style="color: #ABABBF; font-size: 12px; margin: 8px 0 0;">Expires in 10 minutes</p>
        </div>

        <p style="color: #ABABBF; font-size: 12px; text-align: center;">
          If you didn't expect this email, you can safely ignore it.
        </p>
      </div>
    `,
  };

  await transport.sendMail(mailOptions);
  functions.logger.info(`OTP email sent to ${contactEmail}`);
  return { success: true };
});

// ─── LOCATION UPDATE NOTIFICATION ──────────────────────────────────────────
/**
 * Triggered when a new location document is written.
 * Sends FCM notification to all approved trusted contacts.
 */
exports.onLocationUpdate = functions.firestore
  .document("locations/{userId}/history/{locationId}")
  .onCreate(async (snap, context) => {
    const { userId } = context.params;
    const locationData = snap.data();

    // Get the user's info
    const userDoc = await db.collection("users").doc(userId).get();
    if (!userDoc.exists) return;
    const userData = userDoc.data();

    // Get trusted contacts
    const contactsSnap = await db
      .collection("trusted_contacts")
      .where("userId", "==", userId)
      .where("permissionStatus", "==", "approved")
      .get();

    if (contactsSnap.empty) return;

    const isLostMode = locationData.isLostMode || false;
    const lat = locationData.latitude;
    const lng = locationData.longitude;
    const battery = locationData.batteryLevel;

    const title = isLostMode
      ? `🚨 Lost Mode - ${userData.name}`
      : `📍 Location Update - ${userData.name}`;

    const body = `Battery: ${battery}% • Lat: ${lat.toFixed(4)}, Lng: ${lng.toFixed(4)}`;

    // Send notification to each trusted contact who has a matching Firebase user
    const notifPromises = contactsSnap.docs.map(async (contactDoc) => {
      const contact = contactDoc.data();

      // Find the contact's FCM token by email
      const usersByEmail = await admin.auth().getUserByEmail(contact.contactEmail).catch(() => null);
      if (!usersByEmail) return;

      const contactUserDoc = await db.collection("users").doc(usersByEmail.uid).get();
      const fcmToken = contactUserDoc.data()?.fcmToken;
      if (!fcmToken) return;

      // Send FCM message
      await messaging.send({
        token: fcmToken,
        notification: { title, body },
        data: {
          type: isLostMode ? "lost_mode" : "location_update",
          userId,
          latitude: lat.toString(),
          longitude: lng.toString(),
          batteryLevel: battery.toString(),
        },
        android: {
          priority: "high",
          notification: { channelId: "phone_tracker_channel" },
        },
      });

      // Also add notification to Firestore for the contact
      await db.collection("notifications").add({
        userId: usersByEmail.uid,
        title,
        message: `${userData.name}'s phone location updated. Battery: ${battery}%. 📍 ${lat.toFixed(6)}, ${lng.toFixed(6)}`,
        type: isLostMode ? "lost_mode" : "location_update",
        latitude: lat,
        longitude: lng,
        batteryLevel: battery,
        isRead: false,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
      });
    });

    await Promise.allSettled(notifPromises);
    functions.logger.info(`Location notifications sent for user ${userId}`);
  });

// ─── BATTERY ALERT ──────────────────────────────────────────
/**
 * Triggered when user's batteryLevel field updates to ≤ 15%.
 * Sends emergency alert to all trusted contacts.
 */
exports.onBatteryAlert = functions.firestore
  .document("users/{userId}")
  .onUpdate(async (change, context) => {
    const { userId } = context.params;
    const before = change.before.data();
    const after = change.after.data();

    const previousBattery = before.batteryLevel || 100;
    const currentBattery = after.batteryLevel || 100;

    // Only trigger if battery just crossed the 15% threshold going down
    if (previousBattery > 15 && currentBattery <= 15) {
      const lastLocation = after.lastKnownLocation;

      const contactsSnap = await db
        .collection("trusted_contacts")
        .where("userId", "==", userId)
        .where("permissionStatus", "==", "approved")
        .get();

      if (contactsSnap.empty) return;

      const notifPromises = contactsSnap.docs.map(async (contactDoc) => {
        const contact = contactDoc.data();
        const contactUser = await admin.auth()
          .getUserByEmail(contact.contactEmail)
          .catch(() => null);
        if (!contactUser) return;

        const contactUserDoc = await db.collection("users").doc(contactUser.uid).get();
        const fcmToken = contactUserDoc.data()?.fcmToken;

        if (fcmToken) {
          await messaging.send({
            token: fcmToken,
            notification: {
              title: `🔋 Battery Low Alert - ${after.name}`,
              body: `Battery is low (${currentBattery}%). Last known location has been captured.`,
            },
            data: {
              type: "battery_alert",
              userId,
              battery: currentBattery.toString(),
              latitude: lastLocation?.latitude?.toString() || "",
              longitude: lastLocation?.longitude?.toString() || "",
            },
            android: {
              priority: "high",
              notification: { channelId: "phone_tracker_channel" },
            },
          });
        }

        // Add notification to Firestore
        await db.collection("notifications").add({
          userId: contactUser.uid,
          title: `🔋 Battery Low Alert - ${after.name}`,
          message: `Battery is low (${currentBattery}%). Last known location received.`,
          type: "battery_alert",
          latitude: lastLocation?.latitude || null,
          longitude: lastLocation?.longitude || null,
          batteryLevel: currentBattery,
          isRead: false,
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
        });
      });

      await Promise.allSettled(notifPromises);
      functions.logger.info(`Battery alert sent for user ${userId} at ${currentBattery}%`);
    }
  });

// ─── LOST MODE ACTIVATION ──────────────────────────────────────────
/**
 * Triggered when isLostMode field changes to true.
 * Immediately notifies all approved trusted contacts.
 */
exports.onLostModeActivated = functions.firestore
  .document("users/{userId}")
  .onUpdate(async (change, context) => {
    const { userId } = context.params;
    const before = change.before.data();
    const after = change.after.data();

    // Only trigger if Lost Mode just turned ON
    if (!before.isLostMode && after.isLostMode) {
      const lastLocation = after.lastKnownLocation;

      const contactsSnap = await db
        .collection("trusted_contacts")
        .where("userId", "==", userId)
        .where("permissionStatus", "==", "approved")
        .get();

      if (contactsSnap.empty) return;

      const notifPromises = contactsSnap.docs.map(async (contactDoc) => {
        const contact = contactDoc.data();
        const contactUser = await admin.auth()
          .getUserByEmail(contact.contactEmail)
          .catch(() => null);
        if (!contactUser) return;

        const contactUserDoc = await db.collection("users").doc(contactUser.uid).get();
        const fcmToken = contactUserDoc.data()?.fcmToken;

        if (fcmToken) {
          await messaging.send({
            token: fcmToken,
            notification: {
              title: `🚨 ${after.name} activated Lost Mode!`,
              body: "Their phone has been marked as lost. Tap to view live location.",
            },
            data: {
              type: "lost_mode",
              userId,
              latitude: lastLocation?.latitude?.toString() || "",
              longitude: lastLocation?.longitude?.toString() || "",
            },
            android: {
              priority: "high",
              notification: { channelId: "phone_tracker_channel" },
            },
          });
        }

        await db.collection("notifications").add({
          userId: contactUser.uid,
          title: `🚨 ${after.name} activated Lost Mode!`,
          message: "Their phone has been marked as lost. Live location tracking is now active.",
          type: "lost_mode",
          latitude: lastLocation?.latitude || null,
          longitude: lastLocation?.longitude || null,
          batteryLevel: after.batteryLevel || null,
          isRead: false,
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
        });
      });

      await Promise.allSettled(notifPromises);
      functions.logger.info(`Lost mode notification sent for user ${userId}`);
    }
  });

// ─── SEND LOST MODE ALERT (Callable) ──────────────────────────────────────────
/**
 * Callable function invoked from the Flutter app when the user taps
 * the "Lost Mode Alert" button on the Contacts screen.
 * Sends a real push notification to every approved trusted contact's phone
 * with the message: "Phone Lost, Please surrender it to the nearest
 * Police Station. Thank You!"
 */
exports.sendLostModeAlert = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Must be logged in");
  }

  const userId = data.userId || context.auth.uid;

  // Get the owner's user record
  const userDoc = await db.collection("users").doc(userId).get();
  if (!userDoc.exists) {
    throw new functions.https.HttpsError("not-found", "User not found");
  }
  const userData = userDoc.data();
  const ownerName = userData.name || "A PhoneTracker user";

  // Get all approved trusted contacts
  const contactsSnap = await db
    .collection("trusted_contacts")
    .where("userId", "==", userId)
    .where("permissionStatus", "==", "approved")
    .get();

  if (contactsSnap.empty) {
    return { success: false, message: "No approved trusted contacts found" };
  }

  const alertTitle = `🚨 Phone Lost - ${ownerName}`;
  const alertBody =
    "Phone Lost, Please surrender it to the nearest Police Station. Thank You!";

  let sentCount = 0;

  const notifPromises = contactsSnap.docs.map(async (contactDoc) => {
    const contact = contactDoc.data();

    // Find the contact's Firebase Auth user by email
    const contactUser = await admin
      .auth()
      .getUserByEmail(contact.contactEmail)
      .catch(() => null);
    if (!contactUser) return;

    // Get the contact's FCM token from Firestore
    const contactUserDoc = await db
      .collection("users")
      .doc(contactUser.uid)
      .get();
    if (!contactUserDoc.exists) return;
    const fcmToken = contactUserDoc.data()?.fcmToken;

    if (fcmToken) {
      // Send FCM push notification (appears in the phone notification tray)
      await messaging.send({
        token: fcmToken,
        notification: {
          title: alertTitle,
          body: alertBody,
        },
        data: {
          type: "lost_mode_alert",
          userId,
          ownerName,
        },
        android: {
          priority: "high",
          notification: {
            channelId: "phone_tracker_channel",
            priority: "max",
            defaultSound: true,
            defaultVibrateTimings: true,
          },
        },
        apns: {
          payload: {
            aps: {
              alert: { title: alertTitle, body: alertBody },
              sound: "default",
              badge: 1,
            },
          },
        },
      });
      sentCount++;
    }

    // Also store notification in Firestore for in-app history
    await db.collection("notifications").add({
      userId: contactUser.uid,
      title: alertTitle,
      message: alertBody,
      type: "lost_mode_alert",
      latitude: userData.lastKnownLocation?.latitude || null,
      longitude: userData.lastKnownLocation?.longitude || null,
      batteryLevel: userData.batteryLevel || null,
      isRead: false,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  await Promise.allSettled(notifPromises);
  functions.logger.info(
    `Lost mode alert sent to ${sentCount} contacts for user ${userId}`
  );
  return { success: true, sentCount };
});
