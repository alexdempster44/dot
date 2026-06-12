struct Layer {
    base: f32,
    depth: f32,
    gain: f32,
    tone: f32,
    sway: array<vec4<f32>, 8>,
    rays: array<vec4<f32>, 8>,
}

struct Aurora {
    layers: u32,
    _a: u32,
    _b: u32,
    _c: u32,
    ridge: array<vec4<f32>, 8>,
    layer: array<Layer, 4>,
    // (glow, cycles, phase, unused); the aux texture holds index + 1 per star pixel.
    star: array<vec4<f32>, 512>,
}

@group(0) @binding(2) var<storage, read> params: Aurora;

fn smooth_step(low: f32, high: f32, v: f32) -> f32 {
    let s = clamp((v - low) / (high - low), 0.0, 1.0);
    return s * s * (3.0 - 2.0 * s);
}

fn shade(px: vec2<u32>, t: f32) -> vec3<f32> {
    let p = coords(px);
    var image = ramp(0.02 + 0.12 * smooth_step(-1.0, 0.9, p.y));

    for (var i = 0u; i < params.layers; i++) {
        let layer = params.layer[i];
        let centre = layer.base + 0.1 * field(layer.sway, p.x, t);
        let offset = p.y - centre;
        var profile = exp(-pow(offset / 0.05, 2.0));
        if offset < 0.0 {
            profile = exp(offset / layer.depth);
        }
        let streak = 0.5 + 0.5 * unit(field(layer.rays, p.x, t));
        image += ramp(layer.tone + 0.1 * offset) * (layer.gain * profile * streak * 0.55);
    }

    let star = textureLoad(aux, vec2<i32>(px), 0).r;
    if star != 0u {
        let s = params.star[star - 1u];
        image += vec3<f32>(s.x * (0.6 + 0.4 * sin(TAU * s.y * t + s.z)));
    }

    image = 1.0 - exp(-image * 1.3);

    let ridge = 0.72 + 0.06 * field(params.ridge, p.x, 0.0);
    let ground = smooth_step(-0.015, 0.015, p.y - ridge);
    return mix(image, ramp(0.0), ground);
}
