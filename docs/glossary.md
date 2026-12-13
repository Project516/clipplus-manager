# Glossary

- **Sansa**: the SanDisk Sansa Clip+ player. Its firmware has strict rules for ID3 tags, cover art and FLAC formats.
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
- **Fixture build**: `vite build --mode fixture`, the site with `web/test-browser/nicotine-mock.js` in place of the Soulseek package.
