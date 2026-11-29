import 'package:material_ui/material_ui.dart';

/// 界面只有简体中文：固定中文区域，日期、时间与系统控件文案按中文格式，汉字取简体字形。
const appLocale = Locale('zh', 'CN');
const appSupportedLocales = [appLocale];
const appLocalizationsDelegates = GlobalMaterialLocalizations.delegates;
