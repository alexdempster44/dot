use std::io::Write;
use std::path::Path;
use std::process::{Child, ChildStdin, Command, Stdio};

use anyhow::{bail, Context, Result};

/// Pipes raw RGBA frames into ffmpeg.
pub struct Encoder {
    child: Child,
    stdin: Option<ChildStdin>,
}

impl Encoder {
    pub fn spawn(
        path: &Path,
        (width, height): (u32, u32),
        fps: u32,
        crf: u32,
        preset: &str,
    ) -> Result<Self> {
        let mut child = Command::new("ffmpeg")
            .args(["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba"])
            .args([
                "-s",
                &format!("{width}x{height}"),
                "-r",
                &fps.to_string(),
                "-i",
                "-",
            ])
            // Dither so the dark gradients don't band after 8-bit quantisation.
            .args(["-vf", "noise=alls=2:allf=u,format=yuv420p"])
            .args([
                "-c:v",
                "libx264",
                "-preset",
                preset,
                "-crf",
                &crf.to_string(),
            ])
            .args(["-movflags", "+faststart"])
            .arg(path)
            .stdin(Stdio::piped())
            .spawn()
            .context("failed to start ffmpeg")?;
        let stdin = child.stdin.take();
        Ok(Self { child, stdin })
    }

    pub fn write(&mut self, frame: &[u8]) -> Result<()> {
        self.stdin
            .as_mut()
            .unwrap()
            .write_all(frame)
            .context("ffmpeg closed its input")
    }

    pub fn finish(mut self) -> Result<()> {
        drop(self.stdin.take());
        if !self.child.wait()?.success() {
            bail!("ffmpeg failed");
        }
        Ok(())
    }
}
