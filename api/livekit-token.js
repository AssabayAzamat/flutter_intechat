// Gives a signed-in user a LiveKit token for one lounge (Vercel).
// Set LIVEKIT_URL (wss://...), LIVEKIT_API_KEY and LIVEKIT_API_SECRET in the
// project's environment variables.
import { AccessToken } from 'livekit-server-sdk';

// Public web API key of the Firebase project, used to verify ID tokens.
const FIREBASE_API_KEY = 'AIzaSyDHfxs_b9lO0EEuLGhZ0l_DqhtyDGgZTvs';

async function userId(token) {
  const response = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${FIREBASE_API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken: token }),
    },
  );
  if (!response.ok) return null;
  return (await response.json()).users?.[0]?.localId ?? null;
}

// Lounge ids are Firestore ids; anything else is refused.
export function validRoom(room) {
  return typeof room === 'string' && /^[A-Za-z0-9_-]{1,64}$/.test(room);
}

export default async function handler(req, res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  if (req.method === 'OPTIONS') return res.status(204).end();

  const { LIVEKIT_URL, LIVEKIT_API_KEY, LIVEKIT_API_SECRET } = process.env;
  const configured = !!(LIVEKIT_URL && LIVEKIT_API_KEY && LIVEKIT_API_SECRET);
  if (req.method === 'GET') return res.status(200).json({ configured });
  if (req.method !== 'POST') return res.status(405).end();
  if (!configured) return res.status(503).json({ error: 'not configured' });

  const idToken = (req.headers.authorization ?? '').replace(/^Bearer /, '');
  const uid = idToken ? await userId(idToken) : null;
  if (!uid) return res.status(401).json({ error: 'sign in required' });

  const room = req.body?.room;
  if (!validRoom(room)) return res.status(400).json({ error: 'bad room' });

  const token = new AccessToken(LIVEKIT_API_KEY, LIVEKIT_API_SECRET, {
    identity: uid,
    ttl: '2h',
  });
  token.addGrant({
    room,
    roomJoin: true,
    canPublish: true,
    canSubscribe: true,
    canPublishData: false,
  });
  return res.status(200).json({ token: await token.toJwt(), url: LIVEKIT_URL });
}
