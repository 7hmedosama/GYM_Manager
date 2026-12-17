const functions = require("firebase-functions");
const admin = require("firebase-admin");
const { DateTime } = require("luxon");

admin.initializeApp();
const db = admin.firestore();

/**
 * Scheduled Cloud Function running daily at 08:00 AM (Africa/Cairo timezone).
 * Scans active subscriptions across all gyms and sends FCM push notifications for:
 *   1. Expiring tomorrow  → type: expiryWarning
 *   2. Expired today      → type: expired
 *
 * Idempotency: each notification document ID is `${subscriptionId}_${type}`,
 * so the function is safe to re-run — it won't send duplicate notifications.
 */
exports.checkSubscriptionExpiryDaily = functions
  .region("europe-west1")
  .pubsub.schedule("0 8 * * *")
  .timeZone("Africa/Cairo")
  .onRun(async (context) => {
    const timeZone = "Africa/Cairo";
    const nowCairo = DateTime.now().setZone(timeZone);

    const tomorrow = nowCairo.plus({ days: 1 });
    const tomorrowStart = tomorrow.startOf("day").toJSDate();
    const tomorrowEnd = tomorrow.endOf("day").toJSDate();

    const todayStart = nowCairo.startOf("day").toJSDate();
    const todayEnd = nowCairo.endOf("day").toJSDate();

    console.log(`[Expiry Check] Running for ${nowCairo.toISODate()}`);

    try {
      // ── 1. Subscriptions expiring tomorrow (1-day warning) ───────────────
      const warningSnap = await db
        .collection("subscriptions")
        .where("status", "==", "active")
        .where("endDate", ">=", tomorrowStart)
        .where("endDate", "<=", tomorrowEnd)
        .get();

      for (const doc of warningSnap.docs) {
        const sub = doc.data();
        await sendNotification({
          subscriptionId: doc.id,
          gymId: sub.gymId,
          memberId: sub.memberId,
          type: "expiryWarning",
          endDate: sub.endDate,
        });
      }

      // ── 2. Subscriptions expiring today ──────────────────────────────────
      const expiredSnap = await db
        .collection("subscriptions")
        .where("status", "==", "active")
        .where("endDate", ">=", todayStart)
        .where("endDate", "<=", todayEnd)
        .get();

      for (const doc of expiredSnap.docs) {
        const sub = doc.data();
        await sendNotification({
          subscriptionId: doc.id,
          gymId: sub.gymId,
          memberId: sub.memberId,
          type: "expired",
          endDate: sub.endDate,
        });
      }

      console.log(
        `[Expiry Check] Done — ${warningSnap.size} warnings, ${expiredSnap.size} expired.`
      );
      return null;
    } catch (error) {
      console.error("[Expiry Check Error]:", error);
      throw error;
    }
  });

/**
 * Builds the notification text, writes an idempotent Firestore document,
 * then sends an FCM message to topic `gym_${gymId}_staff`.
 */
async function sendNotification({ subscriptionId, gymId, memberId, type, endDate }) {
  // Idempotency: skip if already sent
  const notificationId = `${subscriptionId}_${type}`;
  const notifRef = db.collection("notifications").doc(notificationId);
  const existing = await notifRef.get();
  if (existing.exists) {
    console.log(`[Skip] Already sent: ${notificationId}`);
    return;
  }

  // Fetch member name
  let memberName = "عضو";
  try {
    const memberDoc = await db.collection("members").doc(memberId).get();
    if (memberDoc.exists) {
      memberName = memberDoc.data().name || memberName;
    }
  } catch (e) {
    console.warn(`Could not fetch member ${memberId}:`, e);
  }

  // Format end date in Arabic-friendly format
  let endDateStr = "";
  try {
    const dt = endDate && endDate.toDate ? endDate.toDate() : new Date(endDate);
    endDateStr = DateTime.fromJSDate(dt)
      .setZone("Africa/Cairo")
      .toFormat("dd/MM/yyyy");
  } catch (_) {}

  // Build title & body
  const isWarning = type === "expiryWarning";
  const title = isWarning
    ? `تنبيه: اشتراك ${memberName} ينتهي غداً`
    : `تنبيه: اشتراك ${memberName} انتهى اليوم`;
  const body = isWarning
    ? `اشتراك العضو ${memberName} سينتهي غداً بتاريخ ${endDateStr}. يرجى التواصل للتجديد.`
    : `اشتراك العضو ${memberName} انتهى اليوم ${endDateStr}.`;

  // Write notification document
  await notifRef.set({
    gymId,
    memberId,
    subscriptionId,
    type,
    scheduledDate: endDate,
    sent: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    memberName,
    title,
    body,
    isRead: false,
  });

  // Send FCM to topic
  const topic = `gym_${gymId}_staff`;
  const message = {
    notification: { title, body },
    android: {
      priority: "high",
      notification: {
        channelId: "gym_expiry_alerts",
        sound: "default",
      },
    },
    data: {
      gymId,
      memberId,
      subscriptionId,
      type,
      click_action: "FLUTTER_NOTIFICATION_CLICK",
    },
    topic,
  };

  try {
    await admin.messaging().send(message);
    console.log(`[FCM] Sent to topic: ${topic} — ${title}`);
  } catch (err) {
    console.warn(`[FCM] Send failed for ${topic}:`, err);
  }
}
