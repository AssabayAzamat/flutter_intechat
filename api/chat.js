// Serverless proxy for the AI advisor (Vercel). Set ANTHROPIC_API_KEY or
// GEMINI_API_KEY in the project's environment variables. An Anthropic key is
// recognised under either name. ANTHROPIC_MODEL / GEMINI_MODEL are optional.
import Anthropic from '@anthropic-ai/sdk';

// Public web API key of the Firebase project, used to verify ID tokens.
const FIREBASE_API_KEY = 'AIzaSyDHfxs_b9lO0EEuLGhZ0l_DqhtyDGgZTvs';
const SYSTEM =
  'You are a concise career and technology advisor for IT specialists. ' +
  'Answer in the language of the question. Answer in plain text without ' +
  'Markdown, because the app shows it as is.';
const NO_ANSWER = 'No answer. Try rephrasing.';
const PER_MINUTE = 10;
const recent = new Map(); // Per server instance: a brake, not a quota.

function provider() {
  const { ANTHROPIC_API_KEY, GEMINI_API_KEY } = process.env;
  const anthropic =
    ANTHROPIC_API_KEY ||
    (GEMINI_API_KEY?.trim().startsWith('sk-ant-') ? GEMINI_API_KEY : null);
  if (anthropic) return { name: 'claude', key: anthropic.trim() };
  if (GEMINI_API_KEY) return { name: 'gemini', key: GEMINI_API_KEY.trim() };
  return null;
}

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

// The last turns as `{role, content}`, starting and ending with the user.
export function toTurns(messages) {
  if (!Array.isArray(messages)) return null;
  const turns = messages
    .slice(-20)
    .filter((m) => typeof m?.text === 'string' && m.text.trim())
    .map((m) => ({
      role: m.sender === 'ai' ? 'assistant' : 'user',
      content: m.text.slice(0, 4000),
    }));
  while (turns[0]?.role === 'assistant') turns.shift();
  return turns.at(-1)?.role === 'user' ? turns : null;
}

async function askClaude(key, turns) {
  const client = new Anthropic({ apiKey: key, timeout: 50_000, maxRetries: 1 });
  const model = process.env.ANTHROPIC_MODEL || 'claude-opus-5-5';
  const request = { model, max_tokens: 8000, system: SYSTEM, messages: turns };
  if (model === 'claude-opus-5-5') {
    // Chat answers should be quick; a declined request is retried on the
    // fallback model Anthropic picks for that kind of refusal.
    Object.assign(request, {
      output_config: { effort: 'low' },
      betas: ['server-side-fallback-2026-07-01'],
      fallbacks: 'default',
    });
  }
  const response = await client.beta.messages.create(request);
  if (response.stop_reason === 'refusal') return NO_ANSWER;
  return response.content
    .filter((block) => block.type === 'text')
    .map((block) => block.text)
    .join('');
}

async function askGemini(key, turns) {
  const model = process.env.GEMINI_MODEL || 'gemini-flash-latest';
  const response = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'x-goog-api-key': key },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: SYSTEM }] },
        contents: turns.map((turn) => ({
          role: turn.role === 'assistant' ? 'model' : 'user',
          parts: [{ text: turn.content }],
        })),
      }),
    },
  );
  if (!response.ok) {
    const reason = (await response.json().catch(() => null))?.error?.status;
    throw Object.assign(new Error(reason), {
      status: response.status,
      type: reason,
    });
  }
  const data = await response.json();
  return data.candidates?.[0]?.content?.parts
    ?.map((p) => p.text ?? '')
    .join('');
}

export default async function handler(req, res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  if (req.method === 'OPTIONS') return res.status(204).end();

  const ai = provider();
  if (req.method === 'GET') return res.status(200).json({ configured: !!ai });
  if (req.method !== 'POST') return res.status(405).end();
  if (!ai) return res.status(503).json({ error: 'not configured' });

  const token = (req.headers.authorization ?? '').replace(/^Bearer /, '');
  const uid = token && (await userId(token));
  if (!uid) return res.status(401).json({ error: 'sign in required' });

  const now = Date.now();
  const calls = (recent.get(uid) ?? []).filter((t) => now - t < 60_000);
  if (calls.length >= PER_MINUTE) {
    return res.status(429).json({ error: 'slow down' });
  }
  recent.set(uid, [...calls, now]);

  const turns = toTurns(req.body?.messages);
  if (!turns) return res.status(400).json({ error: 'no message' });

  try {
    const ask = ai.name === 'claude' ? askClaude : askGemini;
    const reply = await ask(ai.key, turns);
    return res.status(200).json({ reply: reply || NO_ANSWER });
  } catch (error) {
    // Status and error type say what is wrong without echoing the request.
    console.error(ai.name, error.status, error.type);
    return res.status(502).json({
      error: 'model error',
      provider: ai.name,
      upstream: error.status ?? null,
      reason: error.type ?? error.name,
    });
  }
}
