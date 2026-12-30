//! 拥有帧引用、像素转换上下文与导出图像；不接触捕获或输出生命周期。

use super::ff;
use std::{
    ffi::{c_int, c_void},
    ptr,
};

/// 截图和各平台软件纹理使用同一组 YUV 系数。未标注的投屏视频沿用 BT.709。
#[no_mangle]
pub extern "C" fn mc_sws_colorspace(space: c_int) -> c_int {
    let matrix = match space as ff::AVColorSpace {
        ff::AVCOL_SPC_SMPTE170M | ff::AVCOL_SPC_BT470BG => ff::SWS_CS_ITU601,
        ff::AVCOL_SPC_SMPTE240M => ff::SWS_CS_SMPTE240M,
        ff::AVCOL_SPC_FCC => ff::SWS_CS_FCC,
        ff::AVCOL_SPC_BT2020_NCL | ff::AVCOL_SPC_BT2020_CL => ff::SWS_CS_BT2020,
        _ => ff::SWS_CS_ITU709,
    };
    matrix as c_int
}

pub(super) struct Frame(pub(super) *mut ff::AVFrame);
impl Drop for Frame {
    fn drop(&mut self) {
        unsafe {
            ff::av_frame_free(&mut self.0);
        }
    }
}

#[derive(Default)]
pub(super) struct Conversion {
    scaler: *mut ff::SwsContext,
}
impl Drop for Conversion {
    fn drop(&mut self) {
        unsafe {
            ff::sws_freeContext(self.scaler);
        }
    }
}
impl Conversion {
    pub(super) unsafe fn copy(
        &mut self,
        input: *mut ff::AVFrame,
        max_width: u32,
        max_height: u32,
        format: ff::AVPixelFormat,
        out: *mut ff::mc_image,
    ) -> c_int {
        if out.is_null() {
            return -1;
        }
        // 借用调用方的帧引用；本模块仅拥有可选的硬件下载帧。
        let frame = std::mem::ManuallyDrop::new(Frame(input));
        if frame.0.is_null() {
            return 1;
        }
        let mut software = Frame(ptr::null_mut());
        let description = ff::av_pix_fmt_desc_get((*frame.0).format);
        if !description.is_null()
            && ((*description).flags & ff::AV_PIX_FMT_FLAG_HWACCEL as u64) != 0
        {
            software.0 = ff::av_frame_alloc();
            if software.0.is_null() {
                return ff::MC_ENOMEM;
            }
            let result = ff::av_hwframe_transfer_data(software.0, frame.0, 0);
            if result < 0 {
                return result;
            }
            let result = ff::av_frame_copy_props(software.0, frame.0);
            if result < 0 {
                return result;
            }
        }
        (*out).readback = (!software.0.is_null()) as c_int;
        let source = if software.0.is_null() {
            &*frame.0
        } else {
            &*software.0
        };
        if source.width <= 0
            || source.height <= 0
            || source.width > crate::MAX_VIDEO_DIMENSION as i32
            || source.height > crate::MAX_VIDEO_DIMENSION as i32
        {
            return -1;
        }
        let mut scale = 1.0_f64;
        if max_width != 0 && source.width as u32 > max_width {
            scale = scale.min(max_width as f64 / source.width as f64);
        }
        if max_height != 0 && source.height as u32 > max_height {
            scale = scale.min(max_height as f64 / source.height as f64);
        }
        (*out).width = ((source.width as f64 * scale) as u32).max(1);
        (*out).height = ((source.height as f64 * scale) as u32).max(1);
        (*out).stride = (*out).width as usize * 4;
        let size = (*out).stride * (*out).height as usize;
        if (*out).size != size {
            ff::av_free((*out).rgba as *mut c_void);
            (*out).rgba = ff::av_malloc(size) as *mut u8;
            (*out).size = size;
        }
        if (*out).rgba.is_null() {
            *out = std::mem::zeroed();
            return ff::MC_ENOMEM;
        }
        self.scaler = ff::sws_getCachedContext(
            self.scaler,
            source.width,
            source.height,
            source.format,
            (*out).width as c_int,
            (*out).height as c_int,
            format,
            ff::SWS_FAST_BILINEAR as c_int,
            ptr::null_mut(),
            ptr::null_mut(),
            ptr::null(),
        );
        let result = if self.scaler.is_null() {
            -1
        } else {
            let coefficients =
                ff::sws_getCoefficients(mc_sws_colorspace(source.colorspace as c_int));
            let setup = ff::sws_setColorspaceDetails(
                self.scaler,
                coefficients,
                (source.color_range == ff::AVCOL_RANGE_JPEG) as c_int,
                coefficients,
                1,
                0,
                1 << 16,
                1 << 16,
            );
            if setup < 0 {
                free(out);
                return setup;
            }
            let planes = [
                (*out).rgba,
                ptr::null_mut(),
                ptr::null_mut(),
                ptr::null_mut(),
            ];
            let strides = [(*out).stride as c_int, 0, 0, 0];
            ff::sws_scale(
                self.scaler,
                source.data.as_ptr() as *const *const u8,
                source.linesize.as_ptr(),
                0,
                source.height,
                planes.as_ptr(),
                strides.as_ptr(),
            )
        };
        if result != (*out).height as c_int {
            free(out);
            result.min(-1)
        } else {
            0
        }
    }
}

pub(super) unsafe fn free(image: *mut ff::mc_image) {
    if !image.is_null() {
        ff::av_free((*image).rgba as *mut c_void);
        *image = std::mem::zeroed();
    }
}

pub(super) struct Pixels(pub(super) ff::mc_image);

impl Default for Pixels {
    fn default() -> Self {
        Self(unsafe { std::mem::zeroed() })
    }
}

impl Drop for Pixels {
    fn drop(&mut self) {
        unsafe { free(&mut self.0) }
    }
}

pub(super) fn snapshot_png(
    frame: Frame,
    width: u32,
    height: u32,
) -> Result<Option<Vec<u8>>, String> {
    if frame.0.is_null() {
        return Ok(None);
    }
    // Android 硬解已将缓冲交给 Surface，只有 PixelCopy 能读到呈现的画面。
    #[cfg(target_os = "android")]
    if unsafe { (*frame.0).format == ff::AV_PIX_FMT_MEDIACODEC } {
        return Ok(None);
    }
    let mut pixels = Pixels::default();
    let result = unsafe {
        Conversion::default().copy(frame.0, width, height, ff::AV_PIX_FMT_RGBA, &mut pixels.0)
    };
    drop(frame);
    if result != 0 {
        return Err(format!("Frame readback failed ({result})"));
    }
    let image = &pixels.0;
    // Conversion::copy 输出紧密排列的 RGBA，编码完成前由 Pixels 独占。
    let rgba = unsafe { std::slice::from_raw_parts(image.rgba, image.size) };
    encode_png(image.width, image.height, rgba)
        .map(Some)
        .map_err(|e| e.to_string())
}

fn encode_png(width: u32, height: u32, rgba: &[u8]) -> Result<Vec<u8>, png::EncodingError> {
    let mut bytes = Vec::new();
    let mut encoder = png::Encoder::new(&mut bytes, width, height);
    encoder.set_color(png::ColorType::Rgba);
    encoder.set_depth(png::BitDepth::Eight);
    // 截图与暂停、释放共享操作队列，优先缩短编码时间。
    encoder.set_compression(png::Compression::Fast);
    let mut writer = encoder.write_header()?;
    writer.write_image_data(rgba)?;
    writer.finish()?;
    Ok(bytes)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn snapshot_preserves_channels_and_scales_to_fit() {
        let frame = Frame(unsafe { ff::av_frame_alloc() });
        assert!(!frame.0.is_null());
        let color = [19, 85, 211, 255];
        unsafe {
            (*frame.0).format = ff::AV_PIX_FMT_RGBA;
            (*frame.0).width = 16;
            (*frame.0).height = 8;
            assert_eq!(ff::av_frame_get_buffer(frame.0, 32), 0);
            for y in 0..8 {
                let row = (*frame.0).data[0].add(y * (*frame.0).linesize[0] as usize);
                for x in 0..16 {
                    row.add(x * 4).copy_from_nonoverlapping(color.as_ptr(), 4);
                }
            }
        }
        let bytes = snapshot_png(frame, 8, 8).unwrap().unwrap();
        let mut reader = png::Decoder::new(std::io::Cursor::new(bytes))
            .read_info()
            .unwrap();
        let mut rgba = vec![0; reader.output_buffer_size().unwrap()];
        let info = reader.next_frame(&mut rgba).unwrap();
        assert_eq!((info.width, info.height), (8, 4));
        assert_eq!(rgba, color.repeat(8 * 4));
    }
}
