# Event reminders

A device registers its push token under `users/{uid}/fcmTokens/{token}` (the
"Event reminders" switch in Me). `api/remind.js` runs every minute, finds
events starting within 15 minutes that nobody was told about, sends a push to
everyone who starred the event and marks it `reminderSent`.

## One-time setup

1. **Service account.** Firebase console, Project settings, Service accounts,
   Generate new private key. Put the whole JSON in the Vercel variable
   `FIREBASE_SERVICE_ACCOUNT` (project `intechat-web`). Never commit it.
2. **Cron secret.** Add a long random value as `CRON_SECRET` in Vercel.
3. **Scheduler.** Vercel's free plan runs crons once a day, so use a free
   external one (for example cron-job.org): every minute, `GET
   https://intechat-web.vercel.app/api/remind`, header
   `Authorization: Bearer <CRON_SECRET>`.
4. **Browser push key.** Firebase console, Project settings, Cloud Messaging,
   Web Push certificates, Generate key pair. Build the web app with
   `--dart-define=VAPID_KEY=<the public key>`. Without it the switch is hidden
   on the web (Android needs no key).

`GET /api/remind?check` answers `{"configured": true}` once 1 and 2 are set.
