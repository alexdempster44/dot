use bytemuck::{Pod, Zeroable};
use rand::{Rng, RngCore};

use super::{field, Field, Scene};
use crate::palette::Palette;

const MAX_LAYERS: usize = 4;
const STARS: usize = 260;
const MAX_STARS: usize = 512;

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct Layer {
    base: f32,
    depth: f32,
    gain: f32,
    tone: f32,
    sway: Field,
    rays: Field,
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct Params {
    layers: u32,
    pad: [u32; 3],
    ridge: Field,
    layer: [Layer; MAX_LAYERS],
    star: [[f32; 4]; MAX_STARS],
}

pub fn build(rng: &mut dyn RngCore, _palette: &Palette, (width, height): (u32, u32)) -> Scene {
    let layers = rng.random_range(3..=MAX_LAYERS);
    let offset: f32 = rng.random_range(-0.1..0.1);

    let mut params = Params::zeroed();
    params.layers = layers as u32;
    for i in 0..layers {
        let f = i as f32 / (layers - 1) as f32;
        let scale = rng.random_range(0.6..1.4);
        let sway = field(rng, 5, scale);
        let scale = rng.random_range(5.0..12.0);
        let rays = field(rng, 6, scale);
        params.layer[i] = Layer {
            base: -0.45 + 0.65 * f + offset,
            depth: rng.random_range(0.18..0.3),
            gain: rng.random_range(0.7..1.2),
            tone: 0.45 + 0.45 * f,
            sway,
            rays,
        };
    }
    params.ridge = field(rng, 6, 2.5);

    let mut stars = vec![0u32; (width * height) as usize];
    let rows = (height as f32 * 0.75) as u32;
    for i in 0..STARS {
        let x = rng.random_range(0..width);
        let y = rng.random_range(0..rows);
        stars[(y * width + x) as usize] = i as u32 + 1;
        params.star[i] = [
            rng.random_range(0.2..0.9),
            rng.random_range(1..=3) as f32,
            rng.random_range(0.0..std::f32::consts::TAU),
            0.0,
        ];
    }

    Scene {
        shader: include_str!("aurora.wgsl"),
        params: bytemuck::bytes_of(&params).to_vec(),
        aux: Some(stars),
    }
}
