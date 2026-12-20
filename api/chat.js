// Serverless proxy for the AI advisor (Vercel). Set GEMINI_API_KEY in the
// project's environment variables; GEMINI_MODEL is optional.

// Public web API key of the Firebase project, used to verify ID tokens.
const FIREBASE_API_KEY = 'AIzaSyDHfxs_b9lO0EEuLGhZ0l_DqhtyDGgZTvs';
const SYSTEM =
  'You are a concise career and technology advisor for IT specialists. ' +
  'Answer in the language of the question.';
const PER_MINUTE = 10;
const recent = new Map(); // Per server instance: a brake, not a quota.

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

export function toContents(messages) {
  if (!Array.isArray(messages)) return null;
  const contents = messages
    .slice(-20)
    .filter((m) => typeof m?.text === 'string' && m.text.trim())
    .map((m) => ({
      role: m.sender === 'ai' ? 'model' : 'user',
      parts: [{ text: m.text.slice(0, 4000) }],
    }));
  return contents.at(-1)?.role === 'user' ? contents : null;
}

export default async function handler(req, res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  if (req.method === 'OPTIONS') return res.status(204).end();

  const key = process.env.GEMINI_API_KEY;
  if (req.method === 'GET') return res.status(200).json({ configured: !!key });
  if (req.method !== 'POST') return res.status(405).end();
  if (!key) return res.status(503).json({ error: 'not configured' });

  const token = (req.headers.authorization ?? '').replace(/^Bearer /, '');
  const uid = token && (await userId(token));
  if (!uid) return res.status(401).json({ error: 'sign in required' });

  const now = Date.now();
  const calls = (recent.get(uid) ?? []).filter((t) => now - t < 60_000);
  if (calls.length >= PER_MINUTE) {
    return res.status(429).json({ error: 'slow down' });
  }
  recent.set(uid, [...calls, now]);

  const contents = toContents(req.body?.messages);
  if (!contents) return res.status(400).json({ error: 'no message' });

  const model = process.env.GEMINI_MODEL || 'gemini-flash-latest';
  const response = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'x-goog-api-key': key },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: SYSTEM }] },
        contents,
      }),
    },
  );
  if (!response.ok) {
    // Google's status name says what is wrong without echoing the request.
    const reason = (await response.json().catch(() => null))?.error?.status;
    console.error('Gemini', model, response.status, reason);
    return res
      .status(502)
      .json({ error: 'model error', upstream: response.status, reason });
  }
  const data = await response.json();
  const reply = data.candidates?.[0]?.content?.parts
    ?.map((p) => p.text ?? '')
    .join('');
  return res.status(200).json({ reply: reply || 'No answer. Try rephrasing.' });
}
