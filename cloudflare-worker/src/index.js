/**
 * Ourday AI Email Assistant — Free Cloudflare Worker Backend
 *
 * Endpoints:
 *   GET  /health           -> service status
 *   GET  /oauth/start      -> starts Google OAuth (gmail.modify, offline access)
 *   GET  /oauth/callback   -> exchanges code for refresh token and stores in KV
 *   POST /sync             -> manually triggers Gmail + Spam sync & AI classification
 *   POST /trash            -> moves confirmed messageIds to Gmail Trash (30-day recoverable)
 *   POST /unsubscribe      -> RFC 8058 one-click unsubscribe when supported
 *
 * Scheduled:
 *   Runs every 10 minutes via wrangler.toml cron trigger.
 *
 * Safety:
 *   - Never permanently hard-deletes emails
 *   - Never sends replies automatically
 *   - Never stores Gmail passwords
 */

const GMAIL_SCOPE = 'https://www.googleapis.com/auth/gmail.modify';

const CATEGORIES = [
  'jobsInternships',
  'interviews',
  'university',
  'assignmentsExams',
  'scholarships',
  'coursesCertifications',
  'officialWork',
  'personal',
  'linkedIn',
  'socialMedia',
  'promotions',
  'spam',
  'other',
];

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === '/health') {
      return json({ ok: true, service: 'ourday-email-worker' });
    }

    if (url.pathname === '/oauth/start' && request.method === 'GET') {
      const uid = url.searchParams.get('uid');
      if (!uid) return json({ error: 'Missing uid' }, 400);
      const redirectUri = `${url.origin}/oauth/callback`;
      const authUrl = new URL('https://accounts.google.com/o/oauth2/v2/auth');
      authUrl.searchParams.set('client_id', env.GOOGLE_CLIENT_ID);
      authUrl.searchParams.set('redirect_uri', redirectUri);
      authUrl.searchParams.set('response_type', 'code');
      authUrl.searchParams.set('scope', GMAIL_SCOPE);
      authUrl.searchParams.set('access_type', 'offline');
      authUrl.searchParams.set('prompt', 'consent');
      authUrl.searchParams.set('state', uid);
      return Response.redirect(authUrl.toString(), 302);
    }

    if (url.pathname === '/oauth/callback' && request.method === 'GET') {
      const code = url.searchParams.get('code');
      const uid = url.searchParams.get('state');
      if (!code || !uid) return json({ error: 'Missing code/state' }, 400);

      const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          code,
          client_id: env.GOOGLE_CLIENT_ID,
          client_secret: env.GOOGLE_CLIENT_SECRET,
          redirect_uri: `${url.origin}/oauth/callback`,
          grant_type: 'authorization_code',
        }),
      });
      const tokenData = await tokenRes.json();
      if (!tokenRes.ok || !tokenData.refresh_token) {
        return json({ error: 'OAuth exchange failed', details: tokenData }, 400);
      }

      await env.EMAIL_TOKENS.put(
        `token:${uid}`,
        JSON.stringify({
          refreshToken: tokenData.refresh_token,
          connectedAt: new Date().toISOString(),
        }),
      );

      return new Response(
        '<html><body style="font-family:sans-serif;text-align:center;padding:40px"><h2>Gmail Connected!</h2><p>You can close this tab and return to Ourday.</p></body></html>',
        { headers: { 'Content-Type': 'text/html' } },
      );
    }

    if (url.pathname === '/sync' && request.method === 'POST') {
      const { ownerUserId } = await request.json();
      if (!ownerUserId) return json({ error: 'Missing ownerUserId' }, 400);
      const count = await syncUserEmails(ownerUserId, env);
      return json({ ok: true, synced: count });
    }

    if (url.pathname === '/trash' && request.method === 'POST') {
      const { ownerUserId, messageIds } = await request.json();
      if (!ownerUserId || !Array.isArray(messageIds)) {
        return json({ error: 'Missing ownerUserId or messageIds' }, 400);
      }
      const accessToken = await getAccessToken(ownerUserId, env);
      let trashed = 0;
      for (const id of messageIds) {
        const res = await fetch(
          `https://gmail.googleapis.com/gmail/v1/users/me/messages/${encodeURIComponent(id)}/trash`,
          { method: 'POST', headers: { Authorization: `Bearer ${accessToken}` } },
        );
        if (res.ok) trashed++;
      }
      return json({ ok: true, trashed });
    }

    if (url.pathname === '/unsubscribe' && request.method === 'POST') {
      const { unsubscribeUrl, oneClick } = await request.json();
      if (!unsubscribeUrl) return json({ error: 'Missing unsubscribeUrl' }, 400);
      if (oneClick) {
        const res = await fetch(unsubscribeUrl, {
          method: 'POST',
          headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
          body: 'List-Unsubscribe=One-Click',
        });
        return json({ ok: res.ok, status: res.status });
      }
      return json({ ok: false, openUrl: unsubscribeUrl });
    }

    return json({ error: 'Not found' }, 404);
  },

  async scheduled(_event, env, ctx) {
    const listed = await env.EMAIL_TOKENS.list({ prefix: 'token:' });
    for (const key of listed.keys) {
      const uid = key.name.replace('token:', '');
      ctx.waitUntil(syncUserEmails(uid, env));
    }
  },
};

async function getAccessToken(uid, env) {
  const raw = await env.EMAIL_TOKENS.get(`token:${uid}`);
  if (!raw) throw new Error(`No Gmail token for ${uid}`);
  const { refreshToken } = JSON.parse(raw);

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      refresh_token: refreshToken,
      client_id: env.GOOGLE_CLIENT_ID,
      client_secret: env.GOOGLE_CLIENT_SECRET,
      grant_type: 'refresh_token',
    }),
  });
  const data = await res.json();
  if (!res.ok || !data.access_token) {
    throw new Error(`Failed to refresh token: ${JSON.stringify(data)}`);
  }
  return data.access_token;
}

async function syncUserEmails(uid, env) {
  const accessToken = await getAccessToken(uid, env);

  // Fetch both Inbox and Spam messages (latest 15 each per cycle to stay in free quotas)
  const queries = ['in:inbox', 'in:spam'];
  let synced = 0;

  for (const q of queries) {
    const listUrl = new URL(
      'https://gmail.googleapis.com/gmail/v1/users/me/messages',
    );
    listUrl.searchParams.set('q', q);
    listUrl.searchParams.set('maxResults', '15');

    const listRes = await fetch(listUrl.toString(), {
      headers: { Authorization: `Bearer ${accessToken}` },
    });
    if (!listRes.ok) continue;
    const listData = await listRes.json();
    const messages = listData.messages || [];

    for (const m of messages) {
      const seenKey = `seen:${uid}:${m.id}`;
      if (await env.EMAIL_TOKENS.get(seenKey)) continue;

      const msgRes = await fetch(
        `https://gmail.googleapis.com/gmail/v1/users/me/messages/${m.id}?format=full`,
        { headers: { Authorization: `Bearer ${accessToken}` } },
      );
      if (!msgRes.ok) continue;
      const msg = await msgRes.json();
      const parsed = parseGmailMessage(msg, q === 'in:spam');

      const ai = await classifyWithGemini(parsed, env);
      const emailDoc = {
        id: m.id,
        ownerUserId: uid,
        gmailMessageId: m.id,
        threadId: msg.threadId || null,
        senderName: parsed.senderName,
        senderEmail: parsed.senderEmail,
        subject: parsed.subject,
        bodyPreview: parsed.bodyPreview,
        bodyText: parsed.bodyText,
        receivedAt: parsed.receivedAt,
        isRead: !parsed.isUnread,
        isImportant: ai.priority === 'urgent' || ai.priority === 'high',
        isSaved: false,
        category: parsed.isGmailSpam ? 'spam' : ai.category,
        priority: parsed.isGmailSpam ? 'low' : ai.priority,
        summary: ai.summary,
        isManuallyCategorized: false,
        unsubscribeUrl: parsed.unsubscribeUrl,
        supportsOneClickUnsubscribe: parsed.supportsOneClickUnsubscribe,
        isPotentialSpam: parsed.isGmailSpam || ai.isPotentialSpam,
        spamReason: parsed.isGmailSpam
          ? 'Flagged by Gmail Spam filter'
          : ai.spamReason,
        isTrashed: false,
      };

      await saveEmailToFirestore(emailDoc, env);
      await env.EMAIL_TOKENS.put(seenKey, '1', { expirationTtl: 60 * 60 * 24 * 60 });
      synced++;
    }
  }

  return synced;
}

function parseGmailMessage(msg, isGmailSpam) {
  const headers = (msg.payload?.headers || []).reduce((acc, h) => {
    acc[h.name.toLowerCase()] = h.value;
    return acc;
  }, {});

  const fromRaw = headers['from'] || 'Unknown';
  const emailMatch = fromRaw.match(/<([^>]+)>/);
  const senderEmail = emailMatch ? emailMatch[1] : fromRaw;
  const senderName = fromRaw.replace(/<[^>]+>/, '').replace(/"/g, '').trim() || senderEmail;

  const listUnsub = headers['list-unsubscribe'] || '';
  const urlMatch = listUnsub.match(/<(https?:\/\/[^>]+)>/i);
  const unsubscribeUrl = urlMatch ? urlMatch[1] : null;
  const supportsOneClickUnsubscribe = Boolean(
    unsubscribeUrl &&
      (headers['list-unsubscribe-post'] || '').toLowerCase().includes('one-click'),
  );

  return {
    senderName,
    senderEmail,
    subject: headers['subject'] || '(No Subject)',
    bodyPreview: (msg.snippet || '').slice(0, 220),
    bodyText: (msg.snippet || ''),
    receivedAt: msg.internalDate
      ? new Date(Number(msg.internalDate)).toISOString()
      : new Date().toISOString(),
    isUnread: (msg.labelIds || []).includes('UNREAD'),
    isGmailSpam,
    unsubscribeUrl,
    supportsOneClickUnsubscribe,
  };
}

async function classifyWithGemini(email, env) {
  const fallback = {
    category: email.isGmailSpam ? 'spam' : 'other',
    priority: 'medium',
    isPotentialSpam: email.isGmailSpam,
    spamReason: null,
    summary: {
      about: email.subject,
      sender: email.senderName,
      whyImportant: 'Check email content for details.',
      requiredAction: 'Review when free.',
      deadline: null,
    },
  };

  if (!env.GEMINI_API_KEY) return fallback;

  const prompt = `Analyze this email and return STRICT JSON only (no markdown).
Categories allowed: ${CATEGORIES.join(', ')}
Priorities allowed: urgent, high, medium, low
Do NOT invent deadlines; use null if no deadline is explicitly mentioned.

From: ${email.senderName} <${email.senderEmail}>
Subject: ${email.subject}
Snippet: ${email.bodyPreview}

Return JSON:
{
  "category": "...",
  "priority": "...",
  "isPotentialSpam": false,
  "spamReason": null,
  "summary": {
    "about": "...",
    "sender": "...",
    "whyImportant": "...",
    "requiredAction": "...",
    "deadline": null
  }
}`;

  try {
    const model = env.GEMINI_MODEL || 'gemini-2.0-flash';
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${env.GEMINI_API_KEY}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { responseMimeType: 'application/json' },
        }),
      },
    );
    const data = await res.json();
    const raw = data?.candidates?.[0]?.content?.parts?.[0]?.text;
    if (!raw) return fallback;
    const parsed = JSON.parse(raw);
    return {
      category: CATEGORIES.includes(parsed.category) ? parsed.category : 'other',
      priority: ['urgent', 'high', 'medium', 'low'].includes(parsed.priority)
        ? parsed.priority
        : 'medium',
      isPotentialSpam: Boolean(parsed.isPotentialSpam),
      spamReason: parsed.spamReason || null,
      summary: parsed.summary || fallback.summary,
    };
  } catch {
    return fallback;
  }
}

async function saveEmailToFirestore(emailDoc, env) {
  if (!env.FIREBASE_PROJECT_ID || !env.FIREBASE_SERVICE_ACCESS_TOKEN) return;
  const endpoint = `https://firestore.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents/email_items/${encodeURIComponent(emailDoc.id)}`;
  const fields = toFirestoreFields(emailDoc);
  await fetch(endpoint, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${env.FIREBASE_SERVICE_ACCESS_TOKEN}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields }),
  });
}

function toFirestoreValue(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') return { integerValue: String(v) };
  if (typeof v === 'string') return { stringValue: v };
  if (typeof v === 'object') return { mapValue: { fields: toFirestoreFields(v) } };
  return { stringValue: String(v) };
}

function toFirestoreFields(obj) {
  const out = {};
  for (const [k, v] of Object.entries(obj)) {
    out[k] = toFirestoreValue(v);
  }
  return out;
}
