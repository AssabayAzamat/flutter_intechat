// Sends "starts soon" push notifications. An external scheduler calls it every
// minute: GET /api/remind with the header `Authorization: Bearer <CRON_SECRET>`.
// Needs FIREBASE_SERVICE_ACCOUNT (the service account JSON) and CRON_SECRET.
import admin from 'firebase-admin';

export const LEAD_MINUTES = 15;

// Events that start within the lead time and were not reminded yet.
export function dueEvents(events, now) {
  const limit = now + (LEAD_MINUTES + 1) * 60_000;
  return events.filter(
    (e) => !e.reminderSent && e.startMs > now && e.startMs <= limit,
  );
}

function database() {
  if (!admin.apps.length) {
    admin.initializeApp({
      credential: admin.credential.cert(
        JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT),
      ),
    });
  }
  return admin.firestore();
}

export default async function handler(req, res) {
  const { FIREBASE_SERVICE_ACCOUNT, CRON_SECRET } = process.env;
  if (req.method === 'GET' && req.query?.check !== undefined) {
    return res.status(200).json({
      configured: !!(FIREBASE_SERVICE_ACCOUNT && CRON_SECRET),
    });
  }
  if (!FIREBASE_SERVICE_ACCOUNT || !CRON_SECRET) {
    return res.status(503).json({ error: 'not configured' });
  }
  if ((req.headers.authorization ?? '') !== `Bearer ${CRON_SECRET}`) {
    return res.status(401).json({ error: 'forbidden' });
  }

  const db = database();
  const now = Date.now();
  const snapshot = await db
    .collection('community_conferences')
    .where('startTime', '>', admin.firestore.Timestamp.fromMillis(now))
    .where(
      'startTime',
      '<=',
      admin.firestore.Timestamp.fromMillis(now + (LEAD_MINUTES + 1) * 60_000),
    )
    .get();
  const events = snapshot.docs.map((d) => ({
    id: d.id,
    ...d.data(),
    startMs: d.data().startTime.toMillis(),
  }));

  let sent = 0;
  for (const event of dueEvents(events, now)) {
    // Marked first, so a slow run is not repeated by the next minute's call.
    await db
      .collection('community_conferences')
      .doc(event.id)
      .update({ reminderSent: true });
    const users = [...new Set(event.interestedUserIds ?? [])];
    const tokens = [];
    for (const uid of users) {
      const docs = await db.collection('users').doc(uid).collection('fcmTokens').get();
      docs.forEach((d) => tokens.push({ uid, token: d.id }));
    }
    if (!tokens.length) continue;
    const minutes = Math.max(1, Math.round((event.startMs - now) / 60_000));
    const result = await admin.messaging().sendEach(
      tokens.map(({ token }) => ({
        token,
        notification: {
          title: event.title,
          body: `Starts in ${minutes} min`,
        },
        webpush: { fcmOptions: { link: '/' } },
      })),
    );
    // Tokens of uninstalled apps and cleared browsers are dropped.
    await Promise.all(
      result.responses.map((r, i) =>
        !r.success &&
        r.error?.code === 'messaging/registration-token-not-registered'
          ? db
              .collection('users')
              .doc(tokens[i].uid)
              .collection('fcmTokens')
              .doc(tokens[i].token)
              .delete()
          : null,
      ),
    );
    sent += result.successCount;
  }
  return res.status(200).json({ checked: events.length, sent });
}
