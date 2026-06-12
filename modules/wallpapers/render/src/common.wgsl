// Shared prelude, prepended to every style's shader.
//
// A style provides:
//   @group(0) @binding(2) var<storage, read> params: <its own struct>;
//   fn shade(px: vec2<u32>, t: f32) -> vec3<f32>;   // sRGB, 0..1
// and may read `aux` (an R32Uint texture it filled in on the CPU) and `ramp()`.

const TAU: f32 = 6.283185307179586;

struct Frame {
    time: f32, // position in the loop, 0..1
    width: f32,
    height: f32,
    aspect: f32,
}

@group(0) @binding(0) var<uniform> frame: Frame;
@group(0) @binding(1) var<storage, read> palette: array<vec4<f32>>;
@group(0) @binding(3) var aux: texture_2d<u32>;

// Pixel centre mapped to -aspect..aspect horizontally and -1..1 vertically,
// with y = -1 at the top row.
fn coords(px: vec2<u32>) -> vec2<f32> {
    let u = vec2<f32>(px) / vec2<f32>(frame.width - 1.0, frame.height - 1.0);
    return vec2<f32>((u.x * 2.0 - 1.0) * frame.aspect, u.y * 2.0 - 1.0);
}

fn ramp(v: f32) -> vec3<f32> {
    let n = f32(arrayLength(&palette) - 1u);
    let f = clamp(v, 0.0, 1.0) * n;
    let i = u32(f);
    let j = min(i + 1u, u32(n));
    return mix(palette[i].rgb, palette[j].rgb, f - f32(i));
}

// Sum of sines along x. Each term is (k, cycles, phase, amplitude); cycles is an
// integer so the field repeats exactly when t wraps. Unused terms have zero amplitude.
const TERMS: u32 = 8u;

fn field(terms: array<vec4<f32>, 8>, x: f32, t: f32) -> f32 {
    var total = 0.0;
    for (var i = 0u; i < TERMS; i++) {
        let term = terms[i];
        total += term.w * sin(term.x * x + TAU * term.y * t + term.z);
    }
    return total;
}

fn unit(z: f32) -> f32 {
    return 1.0 / (1.0 + exp(-1.6 * z));
}

struct VertexOut {
    @builtin(position) position: vec4<f32>,
}

@vertex
fn vs(@builtin(vertex_index) i: u32) -> VertexOut {
    // One oversized triangle covering the viewport.
    let p = vec2<f32>(f32((i << 1u) & 2u), f32(i & 2u));
    return VertexOut(vec4<f32>(p * 2.0 - 1.0, 0.0, 1.0));
}

@fragment
fn fs(in: VertexOut) -> @location(0) vec4<f32> {
    let px = vec2<u32>(in.position.xy);
    return vec4<f32>(clamp(shade(px, frame.time), vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}
