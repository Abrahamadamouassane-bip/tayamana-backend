const db = require('../config/db');

// Send FCM push notification to a user via their stored fcm_token
async function pushToUser(userId, { title, body, data = {} }) {
  if (!process.env.FCM_SERVER_KEY) return;

  const [[user]] = await db.query('SELECT fcm_token FROM users WHERE id = ?', [userId]);
  if (!user?.fcm_token) return;

  await fetch('https://fcm.googleapis.com/fcm/send', {
    method:  'POST',
    headers: {
      'Content-Type':  'application/json',
      'Authorization': `key=${process.env.FCM_SERVER_KEY}`,
    },
    body: JSON.stringify({
      to:           user.fcm_token,
      notification: { title, body },
      data,
    }),
  }).catch(() => {}); // fire-and-forget, never crash the request
}

// Push to multiple userIds
async function pushToUsers(userIds, payload) {
  await Promise.all(userIds.map((id) => pushToUser(id, payload)));
}

module.exports = { pushToUser, pushToUsers };
