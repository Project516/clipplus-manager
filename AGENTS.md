# ClipPlus Manager

A small, fast, native KDE desktop app. The user pastes links, the app downloads audio as mp3, fixes each file so a SanDisk Sansa Clip+ plays it, and copies the songs to the player's SD card when it is plugged in.

A browser version in `web/` covers the download, find and fix steps. The user saves each file and copies it to the card.

## Direction

Tradeoffs, in order:

1. The Sansa firmware rules are the source of truth. A song that does not show up or play on the player is a bug. The rules live in `core/src/rules.rs`.
2. Fast and light. Startup to first frame under about 300 ms, near-zero idle CPU, low memory. Everything is event driven: no polling loops, no timers that wake the app.
3. Native KDE. QML with Kirigami and QtQuick Controls, linked against the host Qt 6. No bundled Qt, no hard-coded colors or fonts.
4. Managed tools stay current on their own (ffmpeg, yt-dlp, deno), and so does the app. Never block the UI or a running download for an update, and never swap a binary while a process uses it.
5. Keep it simple. Small blocking crates on worker threads, no async runtime.

The CI container is `registry.fedoraproject.org/fedora:45`, pinned by digest. The AppImage links the host Qt, so the CI Fedora must never be newer than the Fedora the users run. Renovate must not move it to a new major release.

## Layout

- `core/`: Qt-free library (`clipplus-manager-core`). Rules, fixer, transfer, yt-dlp, tools, engine, UDisks2, player detection, Rockbox builds, notifications, single instance, self update.
- `core/vendor/`: vendored C (UCL compressor, GPL-2.0-or-later) for the bootloader patch.
- `src/`: the Qt app. `bridge.rs` is the cxx-qt QObject (list model and app state), `main.rs` starts Qt.
- `qml/`: the Kirigami UI, embedded in the binary as plain resources. Module QML files would go through qmlcachegen, which links Qt's private API and breaks on the next host Qt update. `build.sh` rejects a binary that needs it.
- `packaging/appimage/`: AppImage build and tool fetch scripts.
- `web/`: the browser version, plain JavaScript built with Vite and deployed to GitHub Pages. It runs yt-dlp, ffmpeg and Soulseek in WebAssembly. `web/src/fixer.js` and `web/src/musicbrainz.js` port `core/src/rules.rs` and `core/src/musicbrainz.rs`: change both sides together.

The Qt build script links Qt into every target of its package, which is why the Qt-free code is a separate crate: its tests link without Qt.

## Commands

```
cargo fmt --all
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
packaging/appimage/build.sh
```

Browser version, from `web/`:

```
pnpm install
pnpm test
pnpm run test:browser
```

`test:browser` needs Google Chrome. It builds the site twice: once as shipped, and once in fixture mode, where a mock replaces the Soulseek client.

## Rules

- Never touch a real SANSA card in tests. Use a vfat image labeled `SANSA` attached as a loop device.
- Public text (code, docs, commits, PRs) never names machines, IPs, home paths, real song names or accounts.
- Feature work goes through a PR with squash merge. Commits follow Conventional Commits, one sentence.
- Code comments say why, in a few words.
- Browser tests make no network requests. Mock the relay WebSocket, MusicBrainz and the Pyodide files. Never put a relay URL, relay token or Soulseek login in source or tests.

## Glossary

- **Sansa**: the SanDisk Sansa Clip+ player. Its firmware is picky about ID3 tags, cover art and FLAC formats.
- **Card**: the player's SD card, a vfat volume labeled `SANSA`. Songs go flat into `Tracks/`.
- **Outbox**: the folder of finished songs that wait for the card. It is the persistent queue for the copy step.
- **Fixer**: `plan()` picks the ffmpeg arguments that make a file playable, `verify()` rechecks the result.
- **Managed tools**: ffmpeg, ffprobe, yt-dlp and deno, kept in the data folder and updated from their upstream releases. The AppImage bundles the versions current at build time.
- **Internal drive**: the player's 2 GB vfat drive that holds `.rockbox`. Its label changes, so it is found by drive model or files, never by label alone.
- **Dev build**: Rockbox built from master. It is the default channel.
- **Self update**: the AppImage replaces itself from this repo's latest release, then asks for a restart.
- **OF**: the stock SanDisk firmware file, `clppa.bin`.
- **Bootloader**: the Rockbox bootloader patched into the OF. The player flashes it after unplug.
- **Relay**: the user's own WebSocket server that carries the browser's Soulseek connections. Its URL and token are saved in the browser with the other Soulseek settings.
- **Fixture build**: `vite build --mode fixture`, the site with `test-browser/nicotine-mock.js` in place of the Soulseek package.
