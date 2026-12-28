# 设计素材

本目录列出仓库里每个素材的来源和许可。新增素材时在这里补一行来源。

## 原创素材

- [应用图标](app-icon.svg)：FScrcpy 的原创矢量稿。形状、颜色、各平台遮罩和使用场景见[应用图标规范](../design.md#应用图标)。
- README 封面使用 Flutter 布局测试中的工作台截图（示例设备 Pixel 8 Pro，常用应用为网格，正在运行为列表），右侧用官网的品牌壁纸和图标绘制同一台手机的远控示意。[中文版](../../docs/assets/readme/workbench-zh.jpg) · [英文版](../../docs/assets/readme/workbench-en.jpg)
- README 内的连接、远控和文件传输插画使用 FScrcpy 的 [Ardot 原创画板](https://ardot.tencent.com/file/749360133997361?node_id=45%3A34)。中英文版沿用同一组中文界面示例，各自使用对应语言的标题和说明。导出方式见[画布约定](../design.md#ardot-画布约定)。
- [官网](../../docs/index.html)的「工作台截图与操作示意」直接展示 `docs/assets/readme/` 的封面和三张 Ardot 插画。`docs/site/img/wallpaper.svg` 是官网手机示意的原创壁纸，由品牌色柔光和应用图标的屏幕、手机两块形状组成。同目录的示例照片是本目录 `sample-*.jpg` 的缩小副本，只作为相册和传输内容出现；`app-*.png` 是下方 Android 应用图标的副本。`docs/site/` 中使用的应用图标来自 macOS 128 点导出。官网的界面图形来自 Lucide（与应用相同），Linux 标记取自 [Simple Icons 13.21.0](https://github.com/simple-icons/simple-icons/blob/13.21.0/icons/linux.svg)（CC0），其余平台标记为项目自绘。
- `app/assets/device/`：从 Ardot 导出的原创图层。
  - `intro-*.png`：「首次添加」插画里的卡片、手机和各自的阴影。[Ardot 首次添加插画](https://ardot.tencent.com/file/749360133997361?node_id=37%3A1942)
  - `connection-*.png`：「连接等待」用的本机标记（明暗两套）和共用的手机轮廓。[Ardot 连接等待组件](https://ardot.tencent.com/file/749360133997361?node_id=37%3A2487)

## 示例照片

用在设计稿的相册、背景和预览示例里。

| 文件 | 作者 | 原图来源 |
| --- | --- | --- |
| `sample-lake.jpg` | [Spencer DeMera](https://unsplash.com/@spencer_demera) | [Unsplash 图片](https://images.unsplash.com/photo-1658601877304-21af2b1a7068) |
| `sample-architecture.jpg` | [anthony mcgee](https://unsplash.com/@tmg) | [Unsplash 图片](https://images.unsplash.com/photo-1502473379243-ba6449c3b6c4) |
| `sample-forest.jpg` | [Chrissy](https://unsplash.com/@cthecreator) | [Unsplash 图片](https://images.unsplash.com/photo-1663998606502-5d8a320325ca) |

对外分发前，核对 [Unsplash 许可](https://unsplash.com/license)以及实际用途涉及的其他权利（如照片中的人物、建筑）。

## Android 应用图标

下列图标都在 Android API 36 上通过 PackageManager 读取，尺寸 96×96，用作"真实应用任务"的示例内容。

| 素材 | 应用包名 | 示例名称 |
| --- | --- | --- |
| `android-settings-api36.png` | `com.android.settings` | 设置 |
| `com.android.chrome-api36.png` | `com.android.chrome` | Chrome |
| `com.google.android.calendar-api36.png` | `com.google.android.calendar` | 日历 |
| `com.google.android.contacts-api36.png` | `com.google.android.contacts` | 联系人 |
| `com.google.android.dialer-api36.png` | `com.google.android.dialer` | 电话 |
| `com.google.android.apps.messaging-api36.png` | `com.google.android.apps.messaging` | 信息 |
| `com.google.android.apps.photos-api36.png` | `com.google.android.apps.photos` | 相册 |
| `com.android.camera2-api36.png` | `com.android.camera2` | 相机 |

这些图标保持原色，只代表对应的手机应用，不能当作 FScrcpy 的品牌图标或功能图标。

## 设计稿字体

MiSans 只用于设计稿。来源、字重、文件摘要和许可见[字体说明](fonts/misans/README.md)；应用运行时用的字体见[视觉规范 · 文字](../design.md#文字)。
