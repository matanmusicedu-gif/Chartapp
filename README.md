# Chartapp

A PWA for reading chord charts in ensemble rehearsals: import once, then read big, clean and offline.
The full Phase 1 spec is in [SPEC.md](SPEC.md).

## Files

| File | What it is |
|---|---|
| `index.html` | The whole app: inline CSS and JS, everything under the `CA` namespace |
| `manifest.json` | PWA manifest (name, icons, standalone, and the Android Share target) |
| `sw.js` | Service worker: cache-first app shell, works offline after the first load |
| `icons/` | App icons, including the iPhone home-screen icon |
| `fonts/` | Bundled fonts, all under the SIL Open Font License (from Google Fonts): Figtree (English UI), Noto Sans Hebrew (Hebrew UI), Nunito and Fredoka (the “soft” and “round” chord fonts). Cached by `sw.js`, so they work offline |
| `tests.html` | Unit tests for `CA.chord` (parse, transpose, simplify, capo, accidentals) and for edit mode (chords following a lyric edit). Open it in the browser; it loads the real `index.html` in a hidden frame and prints pass/fail |
| `fixtures/` | Short made-up charts for each import format (Hebrew and English chords-over-lyrics, inline `[Am]`, ChordPro, a messy website copy). No real lyrics |
| `tools/serve.js` | Local dev server only (`node tools/serve.js . 8080`). Not part of the app |
| `tools/make-icons.ps1` | Redraws the app icons in `icons/` (Windows PowerShell: `powershell -File tools/make-icons.ps1 -out icons`). `icons/icon.svg` is the same logo by hand |

No frameworks, no build step.

## Run locally

```
node tools/serve.js . 8080
```

Then open http://localhost:8080. Service workers only run on `localhost` or HTTPS.

## Publish on GitHub Pages

1. Push this folder to a GitHub repository.
2. In the repository: **Settings → Pages → Build and deployment → Deploy from a branch**, branch `main`, folder `/ (root)`.
3. The app is at `https://<user>.github.io/<repo>/`. All paths are relative, so a sub-folder works.

## Releasing an update

The service worker serves the app from its cache, so phones only notice a new version when `sw.js` changes.
On every release, bump **both**:

- `CA.version` in `index.html`
- `VERSION` in `sw.js`

Open copies of the app then show a “new version ready · Reload” message.

## Getting songs in

1. **Search** (+ → “חיפוש באתרי אקורדים”): choose one of the five sites, type a song or artist, and the site’s own results page opens in a new tab.
2. **Paste**: copy the song on the site (chord lines included) and paste it on the import screen. Works everywhere; the main path on iPhone.
3. **Share (Android)**: once the app is installed, browser ⋮ → Share → Chartapp. Selected text is imported straight away. A link alone is kept as the song’s source, and the app asks you to paste the text.
4. **Bookmarklet (computer)**: Settings → “סימנייה חכמה למחשב”. Drag the button to the bookmarks bar; on a chord site it sends the selection (or the whole page) to `#/import?src=…&text=…`.

**Tabs:** guitar/bass tab blocks (`e|--3--5--|` staff lines, with an optional chord line above) are kept as tab lines: `{lyrics: '', chords: [{at: column, chord}], tab: ['e|…', 'B|…', …]}`. They are shown to guitar and bass players by default (the “טאבים” chip switches them for anyone); others see just the chord row. Transpose and capo change the chords above a tab, not its fret numbers. In edit mode a tab is a plain-text box, and “+ טאב” adds an empty staff.

**Editing shortcuts:** undo and redo with the arrows in the edit bar or Ctrl+Z / Ctrl+Shift+Z (Ctrl+Y, and Cmd on a Mac); the history lasts until you leave edit mode, and typing in one field counts as one step. Each line has a ⠿ handle to drag it up or down (into another section too). On a computer, holding Alt (Option on a Mac) while dragging a chord or a line copies it instead of moving it. The chord picker shows your 8 most recent chords (`prefs.recentChords`); one tap adds one.

**Auto-scroll** (the round ▶ button on a song page): a 3-second count-in from the top, then a steady scroll; − / + change the speed (`view.scrollSpeed`, 1–40, scaled by font size). ⏱ sets the song length (`view.scrollDur`, seconds) and the speed is worked out so the chart ends on time. A finger on the screen holds it; it stops at the end and when the app is in the background. Keys, also Bluetooth page-turner pedals: Space plays and pauses, PageDown / ↓ / → turn a page forward, PageUp / ↑ / ← back, + and − change the speed. `CA.scroll`. The panel sits on the left for Hebrew songs and on the right for English ones, away from where the lines start, and fades while it plays; touch it (or hover with a mouse) to bring it back.

**Chord diagrams**: tap a chord on a song page to see how to play it. Guitar shows the usual open shape first, then other shapes up the neck (‹ › to step through them), with finger numbers, barres and the note on each string; with a capo it is the shape you play. Piano shows the chord on a keyboard, bass note first. The choice is remembered (`prefs.diagram`). Shapes are worked out from the chord's notes in standard tuning, so any chord the app can read gets one. `CA.diagram`.

**Your own diagrams** (edit mode): tap a chord, then **Edit diagram**. Guitar: *Notes* (tap a fret; ○/× on top for open or muted; + / − move the whole shape), *Fingers* (tap a note: 1–4, T, none; finger 1 on several strings at one fret draws a barre), *Names* (tap a string to rename its note). Piano: tap keys on or off, or rename them. It's saved with the song (`song.diagrams`, by chord as written) and shared with the ensemble; on the song page it comes first. It applies when the chord is shown as written, so not after transposing or with a capo. Undo covers it; **Back to automatic** removes it.

**Print / PDF** (song ⋮ or ensemble ⋯ → “הדפסה / PDF”): text size, 1 or 2 columns, color or black and white, then the browser’s print window (“Save as PDF” makes a file). Each song starts on a new page and prints with the reader’s own view (transpose, capo, what to show); sticky notes are not printed. `CA.print` builds a copy in `#ca-print`, the only thing the print CSS shows.

**What to show** (Aa sheet → “מה להציג”): everything, lyrics only, or chords only. Saved per song in `view.show`, and copied by “save as my default”.

The site and URL are saved with the song (`source`) and shown as “מקור: Tab4U ↗” on the song page.

**Fixing a site’s search link:** every search URL lives in `CA.config.searchSites` in `index.html` (`{q}` is replaced by the search text). `domain` is how a pasted or shared URL is recognised. Nagnu takes no query in its URL, so the app copies the query and opens its search page (`copyQuery: true`).

## Installing

- **Android (Chrome):** the app offers an “Install” button (home banner, or Settings → Install).
- **iPhone (Safari):** Share button → “Add to Home Screen” → Add. The app shows these steps under “How?”.

## Data

Everything is stored on the device, in the IndexedDB database `chartapp`:

| Store | Contents |
|---|---|
| `songs` | Songs, in exactly the shape given in SPEC.md |
| `ensembles` | `{id, name, songIds[], createdAt, updatedAt}`. The order of `songIds` is the play order |
| `meta` | Per song: `{id, favorite, updatedAt}` |
| `settings` | `profile`, `prefs` (language, dark mode, view defaults) |

`ensemble.songIds` is the source of truth for membership. `song.ensembles` mirrors it.

**Backup / sharing:** Settings → Export makes one JSON file (`format: "chartapp-backup"`). An ensemble's ⋯ menu exports just that ensemble and its songs, without favorites. Sharing an ensemble this way also marks it as the instructor's (see below).
Import merges and never deletes:
- New songs and ensembles are added.
- An existing song is replaced only if the incoming copy is newer.
- An existing ensemble gets the union of both song lists.

## Sharing an ensemble with students

The instructor owns an ensemble's **shared** content: song title, artist, key, sections, chords, lyrics, source, and the ensemble's name and song order.
Every phone keeps its own **private** layer: transpose, capo, layout, favorites and notes. An update from the instructor replaces the shared part only.

Students see a shared ensemble read-only. To change a song for themselves they use ⋮ → “עותק פרטי לעריכה” (a private copy, outside the ensemble).

Two ways to share (ensemble → ⋯ → “שיתוף עם חברי ההרכב”):

1. **File** (works with no setup): “שליחה כקובץ” makes a JSON file to send on WhatsApp. Students open it with Settings → Import. Send a new file after changes.
2. **Join code** (Firebase, below): the instructor signs in once and gets a 6-character code and a link (`…#/join/CODE`). Students tap the link or type the code under “הצטרפות” on the home screen. No student account, name or email: each phone gets an anonymous Firebase account.
   Changes sync when the app opens, when it comes back to the foreground or online, and 4 seconds after the instructor edits.
   On a new phone, the instructor signs in and taps Settings → “שחזור ההרכבים שלי”.

### Firebase setup (once, for the join code)

1. In the [Firebase console](https://console.firebase.google.com) create a project (Analytics not needed).
2. **Project settings → General → Your apps → Web (`</>`)**: register an app (no Hosting). Copy `apiKey` and `projectId` into `CA.config.firebase` in `index.html`. These are public identifiers, not secrets; access is controlled by the rules.
3. **Build → Authentication → Get started → Sign-in method**: enable **Anonymous** and **Email/Password**.
4. **Authentication → Settings → Authorized domains**: add `<user>.github.io`.
5. **Build → Firestore Database → Create database** (production mode, a nearby region).
6. **Firestore → Rules**: paste the contents of [`firestore.rules`](firestore.rules) and **Publish**.
7. Optional: in Google Cloud console → APIs & Services → Credentials, restrict the API key to HTTP referrers `https://<user>.github.io/*` and `http://localhost:8080/*`.

The app talks to Firebase over its REST API (no SDK). Data layout: `codes/{code}` → `{ensId, ownerUid}`; `ensembles/{id}` → `{ownerUid, joinCode, name, data, updatedAt}`, with `members/{uid}` and `songs/{id}` (`data` = the song's shared fields as JSON) under it.

**Notes are private** (Phase 1): they live only on the device.
- An ensemble export sends songs without notes. The full library backup keeps them, so you can restore your own notes.
- When an import replaces a song, the notes already on the device stay. Notes from the file are only added.
- Adding or moving a note doesn't mark the song as changed, so it never makes your copy "newer" than the teacher's.
- A note is anchored to a line (`lineId`) plus an offset (`dx`, `dy`) in pixels at chart font size 22, so it follows its line when the font size or width changes.
