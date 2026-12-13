# ClipPlus Manager

A small, fast, native KDE desktop app. The user pastes links, the app downloads audio as mp3, fixes each file so a SanDisk Sansa Clip+ plays it, and copies the songs to the player's SD card when it is plugged in.

A browser version in `web/` covers the download, find and fix steps. The user saves each file and copies it to the card.

## What we never compromise on

Tradeoffs, in order:

1. The Sansa firmware rules are the source of truth. A song that does not show up or play on the player is a bug. The rules live in `core/src/rules.rs`.
2. Fast and light. Startup to first frame under about 300 ms, near-zero idle CPU, low memory. Everything is event driven: no polling loops, no timers that wake the app.
3. Native KDE. QML with Kirigami and QtQuick Controls, linked against the host Qt 6. No bundled Qt, no hard-coded colors or fonts.
4. Managed tools stay current on their own (ffmpeg, yt-dlp, deno), and so does the app. Never block the UI or a running download for an update, and never swap a binary while a process uses it.
5. Keep it simple. Small blocking crates on worker threads, no async runtime.

## Terminology

Domain terms (Sansa, card, outbox, fixer, internal drive, relay and others): [docs/glossary.md](docs/glossary.md).

## The ways to hurt yourself

1. **Writing to a real player.** Never touch a real `SANSA` card in tests. Use a vfat image labeled `SANSA` attached as a loop device.
2. **Moving CI to a newer Fedora.** The AppImage links the host Qt, so the CI container (`registry.fedoraproject.org/fedora:45` in `.github/workflows/build.yml`) must never be newer than the Fedora the users run. Renovate is set not to bump its major version. Do not bump it by hand either.
3. **Changing one side of the web port.** `web/src/fixer.js` and `web/src/musicbrainz.js` port `core/src/rules.rs` and `core/src/musicbrainz.rs`. Change both sides together.
4. **Leaking private details.** Public text (code, docs, commits, PRs) never names machines, real song names or accounts. Never put a relay token or a Soulseek login in source or tests. `scripts/lint.sh` catches home paths, private IPs and relay hosts, not the rest.

## Verifying

```
cargo fmt --all
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
scripts/lint.sh
packaging/appimage/build.sh
```

Browser version, from `web/`:

```
pnpm install
pnpm test
pnpm run test:browser
```

`test:browser` needs Google Chrome. It builds the site twice: once as shipped, and once as the fixture build. Browser tests abort every request that leaves the preview server. Answer new ones with a fixture in the test's route handler.

## Pull requests

- Feature work goes through a PR with squash merge.
- Titles follow Conventional Commits, one sentence.
- The body follows [.github/pull_request_template.md](.github/pull_request_template.md).

## Documentation

Most code changes need no doc change. Agents can read the code.

- Docs hold decisions and their reasons, constraints that span components, and traps that are hard to find from the source. If reading the code answers the question, leave it out.
- Do not list fields, constants or timeouts, narrate control flow, or keep file catalogs. They drift.
- A reason the code cannot show goes in a short comment next to it. Comments say why, in a few words.
- When a decision changes, rewrite or remove the old text. Do not append a second account.
- `README.md` is for people who install, run or build the app.

## Plans and work artifacts

- Do not commit plans, research notes or scratch files.
- Track open work in GitHub issues. A merged PR is the record of what changed.

## Where code lives

- `core/`: Qt-free library (`clipplus-manager-core`). Everything except the UI. It is a separate crate because the Qt build script links Qt into every target of its package, and the core tests must link without Qt.
- `core/vendor/`: vendored C (UCL compressor, GPL-2.0-or-later) for the bootloader patch.
- `src/`: the Qt app. `bridge.rs` is the cxx-qt QObject (list model and app state), `main.rs` starts Qt.
- `qml/`: the Kirigami UI, embedded as plain Qt resources listed in `build.rs`. QML module files would go through qmlcachegen, which links Qt's private API and breaks on the next host Qt update. `packaging/appimage/build.sh` rejects a binary that links it.
- `packaging/appimage/`: AppImage build and tool fetch scripts.
- `web/`: the browser version, plain JavaScript built with Vite and deployed to GitHub Pages. It runs yt-dlp, ffmpeg and Soulseek in WebAssembly.
