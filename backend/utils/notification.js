const admin = require('firebase-admin');

/**
 * Send a push notification via Firebase Cloud Messaging.
 * @param {object} options
 * @param {string} options.token   - User's FCM token
 * @param {string} options.title   - Notification title
 * @param {string} options.body    - Notification body
 */
const sendNotification = async ({ token, title, body }) => {
  if (!token) {
    console.warn('[NOTIFICATION] No FCM token provided — skipping');
    return;
  }

  try {
    const message = {
      token,
      notification: { title, body },
      android: {
        priority: 'high',
        notification: { sound: 'default' },
      },
      apns: {
        payload: { aps: { sound: 'default' } },
      },
    };

    const response = await admin.messaging().send(message);
    console.log('[NOTIFICATION] ✅ Sent:', response);
    return response;
  } catch (err) {
    console.error('[NOTIFICATION] ❌ Failed:', err.message);
    // Non-fatal — don't throw, payment already succeeded
  }
};

module.exports = { sendNotification };