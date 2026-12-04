# Chartapp — Phase 1 build prompt

You are building **Chartapp**: a PWA that replaces ad-heavy chord websites during rehearsals of my school music ensembles. Students import a chord chart once, then read it big, clean, and offline. This prompt covers **Phase 1 (MVP) only**. Before writing code, save this whole prompt to `SPEC.md` in the repo so later sessions can read it.

## Context and constraints

- I'm a music teacher. Users are me (instructor) and my students, on Android and iPhone.
- Stack: **vanilla HTML/CSS/JS, no frameworks, no build step.** One main `index.html` (inline CSS + JS), plus `manifest.json`, `sw.js`, and `icons/`. Hosted on **GitHub Pages**.
- Later this becomes a section inside my existing PWA "Appsoluti". So:
  - Put all JS under one namespace object `CA` (no other globals).
  - Prefix all CSS classes with `ca-` and keep theming in CSS variables on a `.ca-root` element.
  - Storage in IndexedDB database named `chartapp`.
- Bilingual UI: **Hebrew and English**, with a language toggle. Songs come in both languages. Hebrew songs render RTL, English songs LTR. Detect direction per song automatically (Hebrew characters in the lyrics mean RTL), and let the user override it.
- Mobile first. Large touch targets. Must work fully offline after the first load.
- When you change existing code later, show diffs or patches for local changes, not full rewrites.

## Build order (stop after each milestone so I can test on my phone)

### M1. Skeleton, storage, and library
- PWA: manifest, service worker (cache-first for the app shell), installable on Android, plus "Add to Home Screen" instructions for iPhone.
- **First-run profile:** name, instrument (guitar / bass / piano-keys / vocals / drums / other), and role (student / instructor). The role is stored but has no special powers in Phase 1. Editable later in settings.
- **Library:**
  - The home screen lists **ensembles** (create, rename, delete). Each ensemble holds an ordered list of songs, and a song can belong to more than one ensemble.
  - Favorites star, plus a favorites list at the top.
  - Search the library by title or artist (Hebrew and English).
  - Inside a song: "previous / next" buttons to move through the ensemble's song list.
- **Backup:** export the whole library to one JSON file, and import it back with a merge. This is also how I'll send an ensemble's songs to students in Phase 1.

### M2. Import, parser, and renderer
- **Import by paste:** a big textarea plus an "Import" button. Show a parsed preview, then let the user save the song into an ensemble.
- **Parser** (module `CA.importer`). It must handle:
  1. Chords-over-lyrics: a chord line above a lyric line, aligned by column. This is the format you get when copying from Tab4U, Nagnu, Ultimate Guitar, Chordie and E-Chords.
  2. Inline chords: `[Am]lyrics [F]more lyrics`.
  3. ChordPro: `{title:}`, `{artist:}`, `{key:}`, `{start_of_chorus}` and similar.
  4. Section headers in Hebrew and English, with or without brackets or colons: בית, פזמון, גשר, פתיחה, מעבר, C part, סולו, סיום, Verse, Chorus, Bridge, Intro, Interlude, Pre-Chorus, Solo, Outro. Numbering ("בית 2", "Verse 2") is kept.
  5. Chord-only lines (an intro progression) become a line with chords and no lyrics.
  6. Noise from copying a website (menus, "Print", ratings, URLs) must not break parsing. Keep unknown lines as lyrics, and the user can delete them in edit mode.
  - A line counts as a chord line when most of its tokens parse as chords.
- **Chord model** (module `CA.chord`): parse each chord into `{root, accidental, quality, extensions, bass}`. Support `m min maj M dim ° aug + sus2 sus4 ø m7b5 6 7 9 11 13 add9 b5 #5 b9 #9 #11 b13` and slash bass (`C/G`). Unknown tokens stay as raw text and are never transposed.
- **Song data model** (store exactly this shape):
```json
{
  "id": "s_8f2a", "title": "", "artist": "", "dir": "rtl",
  "source": { "site": "tab4u", "url": "" },
  "key": "Am",
  "sections": [
    { "id": "v1", "type": "verse", "label": "בית 1", "time": null,
      "lines": [ { "id": "l1", "lyrics": "...",
                   "chords": [ { "at": 0, "chord": "Am7" }, { "at": 14, "chord": "F" } ] } ] }
  ],
  "notes": [ { "id": "n1", "lineId": "l1", "dx": 120, "dy": -8, "role": "vocals", "text": "את שרה קול שני" } ],
  "view": { "transpose": 0, "capo": 0, "accidentals": "sharp", "simplify": false,
            "fontSize": 22, "maxWidth": 900, "columns": 1, "chordPos": "above" },
  "media": { "youtubeId": null, "audioKey": null },
  "ensembles": []
}
```
`at` is a character index into `lyrics`.
- **Renderer** (module `CA.render`):
  - Draw each line as a row of inline-block segments, each segment = `[chord on top / lyric chunk below]`. **Do not use monospace column alignment.** Segments flow in the line's direction, so RTL Hebrew and LTR English both align correctly, and long lines wrap with each chord staying above its own word.
  - Every section gets a header and a color by type (verse, chorus, bridge, other). Use the section colors in both light and dark mode.
  - Transposition, capo, accidentals and simplify are applied **only at render time**. The stored song never changes, so resetting to 0 always gives back the original.
- **Page settings panel** ("הגדרות עמוד"), saved per song with the user's defaults as fallback:
  - font size: slider plus quick +/- buttons
  - max line width
  - 1 or 2 columns
  - chord position toggle: above the lyrics, or inline `[Am]`
  - dark mode toggle (global)
  - **projector mode**: fullscreen, huge font, high contrast, no UI chrome, tap to exit
  - Use the Screen Wake Lock API to keep the screen on while a song is open (fail silently where unsupported).

### M3. Musical tools (module `CA.chord`)
- **Transpose:** − / + buttons in semitones. Show the current key next to the original key, for example `Am → Cm (+3)`. Slash basses transpose too.
- **Sharps / flats** toggle.
- **Capo** (guitar users only). Choose fret 0–11. The guitarist sees the shapes to play: the sounding chord transposed down by the capo fret. When capo is above 0, show a **bold sticky banner** at the top, for example "קאפו 3 · מנגנים צורות של G", so nobody confuses sounding chords with played shapes. Users with other instruments always see the sounding chords.
- **Simplify** (level 1, one toggle):

| original | simplified |
|---|---|
| C7, Cmaj7, C6, C9, Cadd9, C11, C13 | C |
| Am7, Am9, Am6, Am(maj7), Am11 | Am |
| Csus2, Csus4, Cdim, Caug | unchanged |
| Cm7b5 / Cø | unchanged, displayed as **Cø** |
| C/G, Cmaj7/E | C/G, C/E (bass kept) |

Write unit tests for `CA.chord` (parse, transpose, simplify, capo, accidentals) in a small `tests.html` that runs in the browser and prints pass/fail.

### M4. Edit mode
- An "Edit" button enters edit mode. It must be **impossible to miss**: the background tint changes, the border pulses gently, and a sticky top bar says "מצב עריכה" with a "סיום" button.
- In edit mode:
  - tap a chord → picker (root, quality, bass) to change it or delete it
  - tap above a word with no chord → add a chord there
  - drag a chord to another word
  - edit lyrics text inline
  - add, rename, reorder and delete sections and lines
- "New song" creates an empty song that opens directly in edit mode (for our original songs).
- No version history. "Delete song" asks for confirmation.

### M5. Notes
- An "Add note" button creates a sticky-note chip the user can **drag freely** over the chart.
- On drop, anchor the note to the nearest line (`lineId`) plus an offset (`dx`, `dy`), so it moves with its line when font size or width change.
- Each note has a role tag (vocals, guitar, bass, keys, drums, everyone) with a color per role.
- A "Show only my notes" filter uses the instrument from the profile.
- Notes are private to the device in Phase 1.

### M6. Finding songs and polish
- **Search screen:** first choose one of 5 site cards: **Tab4U, Nagnu (נגנו), Ultimate Guitar, Chordie, E-Chords**. Then type a song or artist. Open that site's own search results page in a new tab, so the site gets a real visit. Look up each site's search URL pattern yourself, and keep the patterns in one config object so I can fix them.
- **Getting the text back in:**
  1. Paste (works everywhere, the main path on iPhone).
  2. **Web Share Target** in the manifest, so on Android "Share" from the browser sends the page URL or selected text to Chartapp's import screen. If only a URL arrives, store it as `source.url` and ask the user to paste the chart.
  3. A **bookmarklet** for desktop that sends the page's selected text (or all the text) to Chartapp's import screen via the URL hash. Show it on an "Install bookmarklet" help page.
- Save the source site and URL with the song, and show a small "Source: Tab4U ↗" link on the song page.
- Final offline check: with airplane mode on, the app opens, the library loads, and saved songs render with all their settings.

## Out of scope for Phase 1 (do not build yet, but don't block it)

Chord diagrams (guitar / bass / piano / staff), jazz chart (bars) mode, lyrics-only mode, auto-scroll, PDF export, YouTube play-along and section sync, mp3 with pitch shift, instructor shared notes and any backend, and automatic fetching of charts from sites.

## Test material

Don't put real copyrighted lyrics in the repo. Make short made-up fixtures for each import format: Hebrew RTL chords-over-lyrics, English chords-over-lyrics, inline `[Am]`, ChordPro, and a "messy copy" with website noise. I'll test by hand by pasting these real songs from the sites:
- The Beatles: Don't Let Me Down
- Incognito: Still a Friend of Mine
- אפרים שמיר: ערב של יום בהיר
- Michael Bublé: Feeling Good

Start with M1. Before coding, give me a short plan of the files and of the `CA` module layout.
