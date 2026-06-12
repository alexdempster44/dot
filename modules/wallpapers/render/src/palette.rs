use rand::Rng;

const LIGHTNESS: [f32; 5] = [0.10, 0.26, 0.48, 0.72, 0.93];
const CHROMA: [f32; 5] = [0.03, 0.10, 0.17, 0.15, 0.06];
pub const TABLE_SIZE: usize = 16384;

/// A random five-stop OKLab colour ramp, baked into an sRGB lookup table for the GPU.
pub struct Palette {
    /// RGBA, one entry per ramp position from 0 to 1.
    pub table: Vec<[f32; 4]>,
}

impl Palette {
    pub fn new(rng: &mut impl Rng) -> Self {
        let base: f32 = rng.random_range(0.0..360.0);
        let spread = [25.0, 40.0, 70.0, 120.0, 160.0, 180.0][rng.random_range(0..6)];
        let direction = if rng.random_bool(0.5) { 1.0 } else { -1.0 };
        let hues =
            [0.0, 0.2, 0.6, 1.0, 1.2].map(|k: f32| (base + direction * spread * k).to_radians());
        let scale: f32 = rng.random_range(0.7..1.25);

        let stops: Vec<[f32; 3]> = (0..5)
            .map(|i| {
                let chroma = CHROMA[i] * scale;
                [LIGHTNESS[i], chroma * hues[i].cos(), chroma * hues[i].sin()]
            })
            .collect();

        let table = (0..TABLE_SIZE)
            .map(|i| {
                let v = i as f32 / (TABLE_SIZE - 1) as f32 * 4.0;
                let low = (v.floor() as usize).min(3);
                let f = v - low as f32;
                let lab: [f32; 3] = std::array::from_fn(|c| {
                    stops[low][c] + (stops[low + 1][c] - stops[low][c]) * f
                });
                let [r, g, b] = oklab_to_srgb(lab);
                [r, g, b, 1.0]
            })
            .collect();
        Self { table }
    }
}

fn oklab_to_srgb([lightness, a, b]: [f32; 3]) -> [f32; 3] {
    let l = (lightness + 0.3963377774 * a + 0.2158037573 * b).powi(3);
    let m = (lightness - 0.1055613458 * a - 0.0638541728 * b).powi(3);
    let s = (lightness - 0.0894841775 * a - 1.2914855480 * b).powi(3);
    let linear = [
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    ];
    linear.map(|c| {
        let c = c.clamp(0.0, 1.0);
        if c <= 0.0031308 {
            12.92 * c
        } else {
            1.055 * c.powf(1.0 / 2.4) - 0.055
        }
    })
}
