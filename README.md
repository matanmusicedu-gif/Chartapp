# Chartapp

A PWA for reading chord charts in ensemble rehearsals: import once, then read big, clean and offline.
The full Phase 1 spec is in [SPEC.md](SPEC.md).

## Files

| File | What it is |
|---|---|
| `index.html` | The whole app: inline CSS and JS, everything under the `CA` namespace |
| `manifest.json` | PWA manifest (name, icons, standalone) |
| `sw.js` | Service worker: cache-first app shell, works offline after the first load |
| `icons/` | App icons, including the iPhone home-screen icon |
| `tests.html` | Unit tests for `CA.chord` (parse, transpose, simplify, capo, accidentals) and for edit mode (chords following a lyric edit). Open it in the browser; it loads the real `index.html` in a hidden frame and prints pass/fail |
| `fixtures/` | Short made-up charts for each import format (Hebrew and English chords-over-lyrics, inline `[Am]`, ChordPro, a messy website copy). No real lyrics |
| `tools/serve.js` | Local dev server only (`node tools/serve.js . 8080`). Not part of the app |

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

**Backup / sharing:** Settings → Export makes one JSON file (`format: "chartapp-backup"`). An ensemble's ⋯ menu exports just that ensemble and its songs, without favorites. This is how songs go to students.
Import merges and never deletes:
- New songs and ensembles are added.
- An existing song is replaced only if the incoming copy is newer.
- An existing ensemble gets the union of both song lists.

**Notes are private** (Phase 1): they live only on the device.
- An ensemble export sends songs without notes. The full library backup keeps them, so you can restore your own notes.
- When an import replaces a song, the notes already on the device stay. Notes from the file are only added.
- Adding or moving a note doesn't mark the song as changed, so it never makes your copy "newer" than the teacher's.
- A note is anchored to a line (`lineId`) plus an offset (`dx`, `dy`) in pixels at chart font size 22, so it follows its line when the font size or width changes.
