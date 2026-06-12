use std::collections::VecDeque;
use std::sync::mpsc;

use anyhow::{anyhow, Context, Result};
use wgpu::util::DeviceExt;

use crate::palette::Palette;
use crate::styles::Scene;

const PRELUDE: &str = include_str!("common.wgsl");
const FORMAT: wgpu::TextureFormat = wgpu::TextureFormat::Rgba8Unorm;
/// Frames whose readback is in flight while the next ones render.
type Readback = mpsc::Receiver<Result<(), wgpu::BufferAsyncError>>;
const IN_FLIGHT: usize = 4;

pub struct Renderer {
    device: wgpu::Device,
    queue: wgpu::Queue,
    adapter_name: String,
    pipeline: wgpu::RenderPipeline,
    bind_group: wgpu::BindGroup,
    frame_buffer: wgpu::Buffer,
    target: wgpu::Texture,
    staging: Vec<wgpu::Buffer>,
    size: (u32, u32),
    padded_row: u32,
}

impl Renderer {
    pub fn new(scene: &Scene, palette: &Palette, (width, height): (u32, u32)) -> Result<Self> {
        let instance = wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle());
        let adapter = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
            power_preference: wgpu::PowerPreference::HighPerformance,
            ..Default::default()
        }))
        .context("no GPU adapter found")?;
        let (device, queue) =
            pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor::default()))?;

        let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(format!("{PRELUDE}\n{}", scene.shader).into()),
        });

        let frame_buffer = device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: 16,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let storage = |contents: &[u8]| {
            device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents,
                usage: wgpu::BufferUsages::STORAGE,
            })
        };
        let palette_buffer = storage(bytemuck::cast_slice(&palette.table));
        let params_buffer = storage(&scene.params);

        let aux = device.create_texture_with_data(
            &queue,
            &wgpu::TextureDescriptor {
                label: None,
                size: if scene.aux.is_some() {
                    wgpu::Extent3d {
                        width,
                        height,
                        depth_or_array_layers: 1,
                    }
                } else {
                    wgpu::Extent3d::default()
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: wgpu::TextureDimension::D2,
                format: wgpu::TextureFormat::R32Uint,
                usage: wgpu::TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
                texture_binding_view_dimension: None,
            },
            wgpu::util::TextureDataOrder::default(),
            bytemuck::cast_slice(scene.aux.as_deref().unwrap_or(&[0])),
        );

        let entry = |binding, ty| wgpu::BindGroupLayoutEntry {
            binding,
            visibility: wgpu::ShaderStages::FRAGMENT,
            ty,
            count: None,
        };
        let storage_ty = wgpu::BindingType::Buffer {
            ty: wgpu::BufferBindingType::Storage { read_only: true },
            has_dynamic_offset: false,
            min_binding_size: None,
        };
        let layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: None,
            entries: &[
                entry(
                    0,
                    wgpu::BindingType::Buffer {
                        ty: wgpu::BufferBindingType::Uniform,
                        has_dynamic_offset: false,
                        min_binding_size: None,
                    },
                ),
                entry(1, storage_ty),
                entry(2, storage_ty),
                entry(
                    3,
                    wgpu::BindingType::Texture {
                        sample_type: wgpu::TextureSampleType::Uint,
                        view_dimension: wgpu::TextureViewDimension::D2,
                        multisampled: false,
                    },
                ),
            ],
        });
        let aux_view = aux.create_view(&Default::default());
        let bind_group = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &layout,
            entries: &[
                wgpu::BindGroupEntry {
                    binding: 0,
                    resource: frame_buffer.as_entire_binding(),
                },
                wgpu::BindGroupEntry {
                    binding: 1,
                    resource: palette_buffer.as_entire_binding(),
                },
                wgpu::BindGroupEntry {
                    binding: 2,
                    resource: params_buffer.as_entire_binding(),
                },
                wgpu::BindGroupEntry {
                    binding: 3,
                    resource: wgpu::BindingResource::TextureView(&aux_view),
                },
            ],
        });

        let pipeline_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: None,
            bind_group_layouts: &[Some(&layout)],
            immediate_size: 0,
        });
        let pipeline = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: None,
            layout: Some(&pipeline_layout),
            vertex: wgpu::VertexState {
                module: &module,
                entry_point: Some("vs"),
                compilation_options: Default::default(),
                buffers: &[],
            },
            fragment: Some(wgpu::FragmentState {
                module: &module,
                entry_point: Some("fs"),
                compilation_options: Default::default(),
                targets: &[Some(FORMAT.into())],
            }),
            primitive: Default::default(),
            depth_stencil: None,
            multisample: Default::default(),
            multiview_mask: None,
            cache: None,
        });

        let target = device.create_texture(&wgpu::TextureDescriptor {
            label: None,
            size: wgpu::Extent3d {
                width,
                height,
                depth_or_array_layers: 1,
            },
            mip_level_count: 1,
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format: FORMAT,
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::COPY_SRC,
            view_formats: &[],
            texture_binding_view_dimension: None,
        });
        // Buffer rows must be 256-byte aligned.
        let padded_row = (width * 4).next_multiple_of(wgpu::COPY_BYTES_PER_ROW_ALIGNMENT);
        let staging = (0..IN_FLIGHT)
            .map(|_| {
                device.create_buffer(&wgpu::BufferDescriptor {
                    label: None,
                    size: padded_row as u64 * height as u64,
                    usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
                    mapped_at_creation: false,
                })
            })
            .collect();

        Ok(Self {
            adapter_name: adapter.get_info().name,
            device,
            queue,
            pipeline,
            bind_group,
            frame_buffer,
            target,
            staging,
            size: (width, height),
            padded_row,
        })
    }

    pub fn adapter_name(&self) -> &str {
        &self.adapter_name
    }

    /// Render `frames` frames covering exactly one loop, handing each (tightly packed RGBA) to `sink`.
    pub fn render(&mut self, frames: u32, mut sink: impl FnMut(&[u8]) -> Result<()>) -> Result<()> {
        let (width, height) = self.size;
        let view = self.target.create_view(&Default::default());
        let mut pending: VecDeque<(usize, Readback)> = VecDeque::new();
        let mut packed = Vec::with_capacity((width * height * 4) as usize);

        let mut drain = |this: &Self, pending: &mut VecDeque<(usize, Readback)>| -> Result<()> {
            let (slot, done) = pending.pop_front().unwrap();
            this.device.poll(wgpu::PollType::wait_indefinitely())?;
            done.recv()?.map_err(|e| anyhow!("readback failed: {e}"))?;
            let buffer = &this.staging[slot];
            {
                let data = buffer.slice(..).get_mapped_range()?;
                packed.clear();
                for row in data.chunks(this.padded_row as usize) {
                    packed.extend_from_slice(&row[..(width * 4) as usize]);
                }
            }
            buffer.unmap();
            sink(&packed)
        };

        for index in 0..frames {
            // Frame `frames` would equal frame 0, so the video loops seamlessly.
            let time = index as f32 / frames as f32;
            let aspect = width as f32 / height as f32;
            self.queue.write_buffer(
                &self.frame_buffer,
                0,
                bytemuck::cast_slice(&[time, width as f32, height as f32, aspect]),
            );

            let slot = index as usize % IN_FLIGHT;
            let mut encoder = self.device.create_command_encoder(&Default::default());
            {
                let mut pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                    label: None,
                    color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                        view: &view,
                        depth_slice: None,
                        resolve_target: None,
                        ops: wgpu::Operations {
                            load: wgpu::LoadOp::Clear(wgpu::Color::BLACK),
                            store: wgpu::StoreOp::Store,
                        },
                    })],
                    ..Default::default()
                });
                pass.set_pipeline(&self.pipeline);
                pass.set_bind_group(0, &self.bind_group, &[]);
                pass.draw(0..3, 0..1);
            }
            encoder.copy_texture_to_buffer(
                self.target.as_image_copy(),
                wgpu::TexelCopyBufferInfo {
                    buffer: &self.staging[slot],
                    layout: wgpu::TexelCopyBufferLayout {
                        offset: 0,
                        bytes_per_row: Some(self.padded_row),
                        rows_per_image: Some(height),
                    },
                },
                wgpu::Extent3d {
                    width,
                    height,
                    depth_or_array_layers: 1,
                },
            );
            self.queue.submit([encoder.finish()]);

            let (tx, rx) = mpsc::channel();
            self.staging[slot]
                .slice(..)
                .map_async(wgpu::MapMode::Read, move |result| {
                    let _ = tx.send(result);
                });
            pending.push_back((slot, rx));
            if pending.len() == IN_FLIGHT {
                drain(self, &mut pending)?;
            }
        }
        while !pending.is_empty() {
            drain(self, &mut pending)?;
        }
        Ok(())
    }
}
