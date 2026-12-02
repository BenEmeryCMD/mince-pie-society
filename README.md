# The Mince Pie Society 🥧

A festive, responsive tasting club. Select or add a taster, select or add a brand, give seven 1–5-star ratings, then compare the leaderboard overall or by category. Add notes and edit existing verdicts.

No build required. Run `python3 -m http.server 8000` and open http://localhost:8000.

Live site: https://benemerycmd.github.io/mince-pie-society/

Supabase is configured. Open a private invite link to join the same room across devices, or use Society settings to connect a new room. Room codes never belong in this repository.

Open **SETUP.html** for shared Supabase room setup, GitHub Pages publishing, and scoring details. Local mode is fully usable but saves only in the current browser. Shared mode needs a configured Supabase project; it never silently falls back to local storage after a failed shared write.

Only put the public project URL and publishable key in config.js. Never commit a private room code, service-role key, or secret key. Supabase tables are in a private schema with RLS; the exposed function uses a room code as a bearer secret. Anyone with that code can edit all verdicts in that room. This is a small private club, not an authenticated public voting platform.

## Deploy

The included GitHub Actions workflow publishes only index.html, styles.css, app.js, core.js, and config.js. Set Settings → Pages → Source to GitHub Actions. No npm or build step required.

## Structure

- `core.js`: categories, validation, local changes, ranking calculations
- `app.js`: accessible star controls, navigation, local/shared storage, export
- `supabase.sql`: transaction-safe shared-room RPC with server-side validation
- `config.js`: public backend configuration; blank means local mode

Exports are JSON snapshots. Import and deletion are not part of this first version. No example ratings are mixed into real data. Shared results refresh when you press Refresh; they do not stream live.

## Verification

Tested in the browser: add taster and brand, required scores, submit, edit, category filtering, persistence, shared invite link, and reading the same verdict from two independent browser origins. Verified portrait layouts at 390px and 320px with 44px star targets and no page overflow. Database integration checks cover invalid scores, edit replacement, duplicate names, simultaneous writes, and isolated rooms.
