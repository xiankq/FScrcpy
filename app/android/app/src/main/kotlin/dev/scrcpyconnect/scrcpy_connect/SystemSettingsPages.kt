package dev.scrcpyconnect.scrcpy_connect

import android.app.Activity
import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.util.Log

/** 读取后台保持相关的系统设置事实，并直接打开对应的系统设置页。 */
internal object SystemSettingsPages {
    // 小米/HyperOS 安全中心公开的自启动管理入口；只在系统能解析到导出的 Activity 时提供。
    private const val XIAOMI_AUTOSTART = "miui.intent.action.OP_AUTO_START"

    /** 电池优化或「限制后台」任一生效时，系统可能在后台结束连接。API 23 以下没有这两项限制。 */
    fun batteryRestricted(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < 23) return false
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        if (!power.isIgnoringBatteryOptimizations(context.packageName)) return true
        return Build.VERSION.SDK_INT >= 28 &&
            (context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).isBackgroundRestricted
    }

    fun autostartAvailable(context: Context): Boolean = autostartIntent(context) != null

    /** 返回系统是否接受了打开请求；页面回到前台后重新读取状态。 */
    fun open(activity: Activity, page: String): Boolean {
        val intent = when (page) {
            "batteryOptimization" -> batteryIntent(activity)
            "autostart" -> autostartIntent(activity)
            "appDetails" -> appDetailsIntent(activity)
            else -> throw IllegalArgumentException("Unknown settings page: $page")
        } ?: return false
        return try {
            activity.startActivity(intent)
            true
        } catch (error: ActivityNotFoundException) {
            Log.w("Interconnect", "settings.open($page): ${error.javaClass.simpleName}")
            false
        } catch (error: SecurityException) {
            Log.w("Interconnect", "settings.open($page): ${error.javaClass.simpleName}")
            false
        }
    }

    private fun batteryIntent(context: Context): Intent? {
        if (Build.VERSION.SDK_INT < 23) return appDetailsIntent(context)
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        // 已豁免电池优化但仍被「限制后台」时，系统的豁免弹窗会直接关闭，只能进应用详情改电池用量。
        if (power.isIgnoringBatteryOptimizations(context.packageName)) return appDetailsIntent(context)
        @Suppress("BatteryLife")
        val request = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:${context.packageName}"))
        return resolvable(context, request) ?: appDetailsIntent(context)
    }

    private fun autostartIntent(context: Context): Intent? =
        resolvable(context, Intent(XIAOMI_AUTOSTART).addCategory(Intent.CATEGORY_DEFAULT))

    private fun appDetailsIntent(context: Context): Intent? =
        resolvable(context, Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${context.packageName}")))

    private fun resolvable(context: Context, intent: Intent): Intent? {
        val info = context.packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)?.activityInfo
            ?: return null
        if (!info.exported) return null
        return intent
    }
}
