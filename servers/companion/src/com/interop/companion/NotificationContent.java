package com.interop.companion;

import android.app.Notification;
import android.os.Bundle;

/** 原通知提供的纯文本，包含展开样式。 */
final class NotificationContent {
    private NotificationContent() {}

    private static String bounded(CharSequence value, int limit) {
        if (value == null) return "";
        String text = value.toString();
        return text.length() > limit ? text.substring(0, limit) : text;
    }

    static String title(Bundle extras) {
        if (extras == null) return "";
        String title = bounded(extras.getCharSequence(Notification.EXTRA_TITLE), 4096);
        return title.isEmpty()
            ? bounded(extras.getCharSequence(Notification.EXTRA_TITLE_BIG), 4096) : title;
    }

    static String body(Notification notification) {
        Bundle extras = notification.extras;
        if (extras == null) return bounded(notification.tickerText, 16384);
        String text = bounded(extras.getCharSequence(Notification.EXTRA_TEXT), 16384);
        if (!text.isEmpty()) return text;
        String expanded = bounded(extras.getCharSequence(Notification.EXTRA_BIG_TEXT), 16384);
        if (!expanded.isEmpty()) return expanded;
        CharSequence[] lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES);
        if (lines != null && lines.length > 0) {
            StringBuilder preview = new StringBuilder();
            for (CharSequence line : lines) {
                if (line == null || line.length() == 0) continue;
                if (preview.length() > 0) preview.append('\n');
                preview.append(bounded(line, 16384 - preview.length()));
                if (preview.length() >= 16384) break;
            }
            if (preview.length() > 0) return preview.toString();
        }
        String subtext = bounded(extras.getCharSequence(Notification.EXTRA_SUB_TEXT), 16384);
        return subtext.isEmpty() ? bounded(notification.tickerText, 16384) : subtext;
    }
}
