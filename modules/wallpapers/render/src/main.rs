mod gpu;
mod palette;
mod styles;
mod video;

use anyhow::{bail, Result};
use clap::Parser;
use rand::SeedableRng;
use rand_chacha::ChaCha8Rng;

/// Render a seamlessly looping wallpaper video on the GPU.
#[derive(Parser)]
struct Args {
    /// Print the available styles and exit.
    #[arg(long, exclusive = true)]
    list: bool,
    /// Style name (see the list in `styles/mod.rs`).
    #[arg(required_unless_present = "list")]
    style: Option<String>,
    #[arg(required_unless_present = "list")]
    seed: Option<u64>,
    #[arg(required_unless_present = "list")]
    output: Option<std::path::PathBuf>,
    #[arg(long, default_value_t = 30)]
    seconds: u32,
    #[arg(long, default_value_t = 30)]
    fps: u32,
    #[arg(long, default_value_t = 2560)]
    width: u32,
    #[arg(long, default_value_t = 1440)]
    height: u32,
    /// x264 constant rate factor (lower is larger and cleaner).
    #[arg(long, default_value_t = 16)]
    crf: u32,
    /// x264 preset.
    #[arg(long, default_value = "medium")]
    preset: String,
}

fn main() -> Result<()> {
    let args = Args::parse();
    if args.list {
        styles::names().for_each(|name| println!("{name}"));
        return Ok(());
    }
    let (Some(style), Some(seed), Some(output)) = (args.style, args.seed, args.output) else {
        unreachable!()
    };
    let size = (args.width, args.height);

    let mut rng = ChaCha8Rng::seed_from_u64(seed);
    let palette = palette::Palette::new(&mut rng);
    let Some(scene) = styles::build(&style, &mut rng, &palette, size) else {
        bail!(
            "unknown style {style:?}; available: {}",
            styles::names().collect::<Vec<_>>().join(", ")
        );
    };

    let frames = args.seconds * args.fps;
    let mut renderer = gpu::Renderer::new(&scene, &palette, size)?;
    eprintln!("rendering on {}", renderer.adapter_name());
    let mut encoder = video::Encoder::spawn(&output, size, args.fps, args.crf, &args.preset)?;

    renderer.render(frames, |rows| encoder.write(rows))?;
    encoder.finish()
}
