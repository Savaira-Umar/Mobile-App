# Free External Backend Setup Guide (Cloudflare Workers — \$0 / No Credit Card)

> **Important:** Your real Gmail account is **NOT** connected until you complete these steps yourself and approve the OAuth consent screen.

## 1. Google Cloud Console (Gmail API + OAuth)
1. Open [Google Cloud Console](https://console.cloud.google.com/) and select your Firebase project (or create a free one).
2. Go to **APIs & Services → Library** → enable **Gmail API**.
3. Go to **OAuth consent screen**:
   - Choose **External** → add your Gmail as a **Test User**.
   - Note: In *Testing* mode, refresh tokens expire after **7 days** (you can reconnect with 1 tap).
4. Go to **Credentials → Create Credentials → OAuth client ID**:
   - Application type: **Web application**
   - Authorized redirect URI: `https://<YOUR-WORKER-URL>/oauth/callback`
   - Copy **Client ID** and **Client Secret**.

## 2. Gemini API Key (Free Tier)
1. Open [Google AI Studio](https://aistudio.google.com/app/apikey).
2. Click **Create API Key** (free tier, no credit card needed).

## 3. Deploy Cloudflare Worker (Free Tier)
```bash
cd cloudflare-worker
npm install
npx wrangler login
npx wrangler kv namespace create EMAIL_TOKENS
```
1. Copy the returned KV namespace `id` into `wrangler.toml`.
2. Put your Firebase Project ID into `wrangler.toml`.
3. Add secrets securely (never committed to Git):
```bash
npx wrangler secret put GOOGLE_CLIENT_ID
npx wrangler secret put GOOGLE_CLIENT_SECRET
npx wrangler secret put GEMINI_API_KEY
```
4. Deploy:
```bash
npm run deploy
```

## 4. Connect in Ourday App
1. Open **Ourday → Email → Settings (⚙️)**.
2. Paste your deployed Worker URL (`https://ourday-email-worker.<name>.workers.dev`).
3. Tap **Save AI Preferences**.
4. Open `https://<YOUR-WORKER-URL>/oauth/start?uid=<YOUR_FIREBASE_UID>` in your browser to authorize Gmail (`gmail.modify` scope).

## Safety Guarantees
- **No password stored:** Only Google OAuth refresh token in Cloudflare KV.
- **No hard delete:** Bulk commands only call `/trash` (Gmail Trash, recoverable for 30 days) after explicit confirmation in the app.
- **No auto-replies:** Worker never sends emails.
- **Private Firestore rules:** `email_items` and `email_settings` are owner-only (partner cannot read).
