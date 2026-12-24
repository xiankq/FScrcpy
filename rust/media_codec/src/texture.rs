//! 桌面纹理的 CPU 回退。光栅回调只提交最新解码帧和交换成品，
//! 硬件回读、色彩转换和缩放上下文都归同一路后台线程所有。

use super::{decoder, ff, image, mc_report_present, Conversion, Decoder, Frame};
use std::{ffi::c_int, mem, sync::atomic::Ordering, thread};

#[derive(Default)]
pub(super) struct Texture {
    requested: u64,
    pending: Option<(u64, Frame)>,
    ready: u64,
    pixels: Pixels,
}

struct Pixels(ff::mc_image);

impl Default for Pixels {
    fn default() -> Self {
        Self(unsafe { mem::zeroed() })
    }
}

impl Drop for Pixels {
    fn drop(&mut self) {
        unsafe { image::free(&mut self.0) }
    }
}

unsafe fn convert(decoder: &Decoder, format: ff::AVPixelFormat) {
    let mut converter = Conversion::default();
    let mut pixels = Pixels::default();
    loop {
        let (sequence, frame) = {
            let mut shared = decoder.shared.lock().unwrap();
            while !shared.stopping && shared.texture.pending.is_none() {
                shared = decoder.texture_wake.wait(shared).unwrap();
            }
            if shared.stopping {
                return;
            }
            shared.texture.pending.take().unwrap()
        };
        let result = converter.copy(frame.0, 0, 0, format, &mut pixels.0);
        drop(frame);
        if result != 0 {
            mc_report_present(
                decoder as *const Decoder as *mut ff::mc_decoder,
                sequence,
                c"cpu".as_ptr(),
                c"Frame conversion failed".as_ptr(),
            );
            continue;
        }
        {
            let mut shared = decoder.shared.lock().unwrap();
            mem::swap(&mut shared.texture.pixels, &mut pixels);
            shared.texture.ready = sequence;
        }
        if !decoder.paused.load(Ordering::Acquire) {
            if let Some(ready) = decoder.config.frame_ready {
                ready(decoder.config.user);
            }
        }
    }
}

/// # Safety
/// 解码器存活期间由同一纹理串行调用。frame 和 sequence 来自同一次帧快照，调用后快照归本函数所有。
/// out 为零初始化或上次交换的图像，调用方负责最后释放。
#[no_mangle]
pub unsafe extern "C" fn mc_poll_texture(
    value: *mut ff::mc_decoder,
    frame: *mut ff::AVFrame,
    sequence: *mut u64,
    rendered: u64,
    bgra: c_int,
    out: *mut ff::mc_image,
) -> c_int {
    let frame = Frame(frame);
    let decoder = decoder(value);
    let mut worker = decoder.texture_worker.lock().unwrap();
    if worker.is_none() {
        let address = value as usize;
        let format = if bgra != 0 {
            ff::AV_PIX_FMT_BGRA
        } else {
            ff::AV_PIX_FMT_RGBA
        };
        let Ok(handle) = thread::Builder::new()
            .name("media-texture".into())
            .spawn(move || convert(&*(address as *const Decoder), format))
        else {
            return ff::MC_ENOMEM;
        };
        *worker = Some(handle);
    }
    let mut shared = decoder.shared.lock().unwrap();
    let texture = &mut shared.texture;
    if *sequence > texture.requested {
        texture.requested = *sequence;
        texture.pending = Some((*sequence, frame));
        decoder.texture_wake.notify_one();
    }
    if texture.ready <= rendered {
        return 1;
    }
    *sequence = mem::take(&mut texture.ready);
    std::ptr::swap(out, &mut texture.pixels.0);
    0
}
