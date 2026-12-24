//! 按到达顺序交付待显示的帧。屏幕刷新率接近视频帧率时，两帧常落进同一次刷新；
//! 只保留最新一帧会丢掉前一帧，排队两帧则由下一次刷新补上。

use std::collections::VecDeque;

/// 排队越长越能吸收到达抖动，画面也越晚。两帧最多晚一次刷新。
const CAPACITY: usize = 2;

pub(super) struct Presentation<T> {
    enabled: bool,
    frames: VecDeque<(u64, T)>,
}
impl<T> Default for Presentation<T> {
    fn default() -> Self {
        Self {
            enabled: false,
            frames: VecDeque::new(),
        }
    }
}
impl<T> Presentation<T> {
    /// 平台首次按顺序取帧后才开始排队，其余平台不多占硬件解码画面。
    pub(super) fn enabled(&self) -> bool {
        self.enabled
    }
    pub(super) fn push(&mut self, sequence: u64, frame: T) {
        if self.frames.len() == CAPACITY {
            self.frames.pop_front();
        }
        self.frames.push_back((sequence, frame));
    }
    pub(super) fn take(&mut self) -> Option<(u64, T)> {
        self.enabled = true;
        self.frames.pop_front()
    }
    pub(super) fn pending(&self) -> bool {
        !self.frames.is_empty()
    }
    pub(super) fn clear(&mut self) {
        self.frames.clear();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn delivers_both_frames_that_arrive_between_two_refreshes() {
        let mut queue = Presentation::default();
        assert_eq!(queue.take(), None);
        queue.push(1, 'a');
        queue.push(2, 'b');
        assert_eq!(queue.take(), Some((1, 'a')));
        assert!(queue.pending());
        assert_eq!(queue.take(), Some((2, 'b')));
        assert!(!queue.pending());
    }

    #[test]
    fn drops_the_oldest_frame_when_the_display_falls_behind() {
        let mut queue = Presentation::default();
        for sequence in 1..=5 {
            queue.push(sequence, ());
        }
        assert_eq!(queue.take(), Some((4, ())));
        assert_eq!(queue.take(), Some((5, ())));
        assert_eq!(queue.take(), None);
    }
}
