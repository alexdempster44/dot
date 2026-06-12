mod aurora;

use rand::Rng;

use crate::palette::Palette;

/// Everything the GPU needs to draw one wallpaper.
pub struct Scene {
    /// The style's WGSL; the shared prelude is prepended by the renderer.
    pub shader: &'static str,
    /// Bytes for the style's `params` storage buffer.
    pub params: Vec<u8>,
    /// Optional per-pixel R32Uint data (row-major, width * height) readable as `aux`.
    pub aux: Option<Vec<u32>>,
}

type Build = fn(&mut dyn rand::RngCore, &Palette, (u32, u32)) -> Scene;

/// Add a style by writing `styles/<name>.rs` + `<name>.wgsl` and listing it here.
const STYLES: &[(&str, Build)] = &[("aurora", aurora::build)];

pub fn names() -> impl Iterator<Item = &'static str> {
    STYLES.iter().map(|(name, _)| *name)
}

pub fn build(name: &str, rng: &mut impl Rng, palette: &Palette, size: (u32, u32)) -> Option<Scene> {
    let (_, build) = STYLES.iter().find(|(n, _)| *n == name)?;
    Some(build(rng, palette, size))
}

/// A field is a sum of up to 8 sines along x: (k, cycles, phase, amplitude).
pub type Field = [[f32; 4]; 8];

pub fn field(rng: &mut dyn rand::RngCore, terms: usize, scale: f32) -> Field {
    use rand::Rng;
    let mut out = [[0.0; 4]; 8];
    let amplitude = (2.0 / terms as f32).sqrt();
    for term in out.iter_mut().take(terms) {
        let k = scale * rng.random_range(0.6..1.6);
        let cycles = if rng.random_bool(0.5) { 1.0 } else { -1.0 };
        *term = [
            k,
            cycles,
            rng.random_range(0.0..std::f32::consts::TAU),
            amplitude,
        ];
    }
    out
}
