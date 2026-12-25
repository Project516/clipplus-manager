use clipplus_manager_core::fixer::Ffmpeg;
use std::process::Command;

/// The ffmpeg tools on PATH, if ffmpeg can also write mp3.
pub fn tools() -> Option<Ffmpeg> {
    let find = |name: &str| {
        let path = std::env::var_os("PATH")?;
        std::env::split_paths(&path)
            .map(|dir| dir.join(name))
            .find(|p| p.is_file())
    };
    let tools = Ffmpeg {
        ffmpeg: find("ffmpeg")?,
        ffprobe: find("ffprobe")?,
    };
    // The fixtures are mp3 and flac, so a build without LAME cannot make them.
    let encoders = Command::new(&tools.ffmpeg)
        .args(["-hide_banner", "-encoders"])
        .output()
        .ok()?;
    String::from_utf8_lossy(&encoders.stdout)
        .contains("libmp3lame")
        .then_some(tools)
}

/// Unwraps what needs ffmpeg, or returns from the test without it.
macro_rules! need {
    ($value:expr) => {
        match $value {
            Some(value) => value,
            None => {
                // CI fetches ffmpeg, so a skip there means the fetch broke.
                assert!(
                    std::env::var_os("CI").is_none(),
                    "ffmpeg with libmp3lame not found"
                );
                eprintln!("skipped: ffmpeg with libmp3lame not found");
                return;
            }
        }
    };
}
