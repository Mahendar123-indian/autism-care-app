import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Alarm Settings Helper ─────────────────────────────────────────────────
// Detects phone brand and opens the correct battery/notification settings
// page for every Android manufacturer so alarms ring reliably on all phones.
class AlarmSettingsHelper {
  AlarmSettingsHelper._();
  static final AlarmSettingsHelper instance = AlarmSettingsHelper._();

  static const String _settingsDoneKey = 'alarm_settings_configured';

  // ── Detect phone brand ──────────────────────────────────────────────────
  Future<PhoneBrand> detectBrand() async {
    if (!Platform.isAndroid) return PhoneBrand.stock;
    try {
      final info       = await DeviceInfoPlugin().androidInfo;
      final brand      = info.brand.toLowerCase();
      final manufacturer = info.manufacturer.toLowerCase();

      if (brand.contains('xiaomi') ||
          brand.contains('redmi') ||
          manufacturer.contains('xiaomi')) {
        return PhoneBrand.xiaomi;
      }
      if (brand.contains('samsung') ||
          manufacturer.contains('samsung')) {
        return PhoneBrand.samsung;
      }
      if (brand.contains('oneplus') ||
          manufacturer.contains('oneplus')) {
        return PhoneBrand.oneplus;
      }
      if (brand.contains('oppo') ||
          brand.contains('realme') ||
          manufacturer.contains('oppo')) {
        return PhoneBrand.oppo;
      }
      if (brand.contains('vivo') ||
          manufacturer.contains('vivo')) {
        return PhoneBrand.vivo;
      }
      if (brand.contains('huawei') ||
          brand.contains('honor') ||
          manufacturer.contains('huawei')) {
        return PhoneBrand.huawei;
      }
      return PhoneBrand.stock;
    } catch (e) {
      debugPrint('[AlarmSettings] Brand detection error: $e');
      return PhoneBrand.stock;
    }
  }

  // ── Check if settings already configured ─────────────────────────────────
  Future<bool> isConfigured() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_settingsDoneKey) ?? false;
  }

  // ── Mark as configured ────────────────────────────────────────────────────
  Future<void> markConfigured() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_settingsDoneKey, true);
  }

  // ── Open battery optimization settings for this specific app ─────────────
  // This works on ALL Android phones — opens the exact page for the app
  Future<void> openBatterySettings(BuildContext context) async {
    if (!Platform.isAndroid) return;
    try {
      // Try to open specific app battery settings first
      const channel = MethodChannel('com.example.autism_care_app/settings');
      await channel.invokeMethod('openBatterySettings');
    } catch (e) {
      // Fallback — open general battery settings
      try {
        const channel = MethodChannel('com.example.autism_care_app/settings');
        await channel.invokeMethod('openAppSettings');
      } catch (e2) {
        debugPrint('[AlarmSettings] Battery settings error: $e2');
      }
    }
  }

  // ── Open notification settings for this app ───────────────────────────────
  Future<void> openNotificationSettings(BuildContext context) async {
    if (!Platform.isAndroid) return;
    try {
      const channel = MethodChannel('com.example.autism_care_app/settings');
      await channel.invokeMethod('openNotificationSettings');
    } catch (e) {
      debugPrint('[AlarmSettings] Notification settings error: $e');
    }
  }

  // ── Open brand-specific autostart settings ────────────────────────────────
  Future<bool> openAutoStartSettings(PhoneBrand brand) async {
    if (!Platform.isAndroid) return false;
    final intents = _getAutoStartIntents(brand);
    for (final intent in intents) {
      try {
        const channel = MethodChannel('com.example.autism_care_app/settings');
        final result  = await channel.invokeMethod(
            'openIntent', {'action': intent});
        if (result == true) return true;
      } catch (_) {
        continue;
      }
    }
    return false;
  }

  List<String> _getAutoStartIntents(PhoneBrand brand) {
    switch (brand) {
      case PhoneBrand.xiaomi:
        return [
          'miui.intent.action.OP_AUTO_START',
          'com.miui.securitycenter.autostart',
        ];
      case PhoneBrand.samsung:
        return [
          'android.settings.DEVICE_INFO_SETTINGS',
          'com.samsung.android.sm.battery.ui.BatteryActivity',
        ];
      case PhoneBrand.oneplus:
        return [
          'com.oneplus.security.chainlaunch.view.ChainLaunchAppListActivity',
        ];
      case PhoneBrand.oppo:
        return [
          'com.coloros.oppoguardelf.powermanager.PowerUsageModelActivity',
          'com.oppo.safe',
        ];
      case PhoneBrand.vivo:
        return [
          'com.vivo.permissionmanager.activity.BgStartUpManagerActivity',
          'com.iqoo.secure',
        ];
      case PhoneBrand.huawei:
        return [
          'com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity',
          'com.huawei.systemmanager.optimize.bootstart.BootStartActivity',
        ];
      case PhoneBrand.stock:
        return [];
    }
  }

  // ── Get brand-specific instructions ──────────────────────────────────────
  BrandInstructions getInstructions(PhoneBrand brand) {
    switch (brand) {
      case PhoneBrand.xiaomi:
        return BrandInstructions(
          brandName:    'Xiaomi / Redmi',
          brandIcon:    '📱',
          steps: [
            'Security app → Autostart → enable AutismCare',
            'Settings → Battery → No restrictions for AutismCare',
            'Settings → Apps → AutismCare → Notifications → enable Floating notifications',
          ],
        );
      case PhoneBrand.samsung:
        return BrandInstructions(
          brandName:    'Samsung',
          brandIcon:    '📱',
          steps: [
            'Settings → Apps → AutismCare → Battery → Unrestricted',
            'Settings → Battery → Background usage limits → disable Sleeping apps for AutismCare',
            'Settings → Apps → AutismCare → Notifications → enable all',
          ],
        );
      case PhoneBrand.oneplus:
        return BrandInstructions(
          brandName:    'OnePlus',
          brandIcon:    '📱',
          steps: [
            'Settings → Battery → Battery Optimization → AutismCare → Don\'t optimize',
            'Settings → Apps → AutismCare → Notifications → enable all',
          ],
        );
      case PhoneBrand.oppo:
        return BrandInstructions(
          brandName:    'Oppo / Realme',
          brandIcon:    '📱',
          steps: [
            'Phone Manager → Privacy Permissions → Startup manager → enable AutismCare',
            'Settings → Battery → Power Saving → AutismCare → No restrictions',
            'Settings → Apps → AutismCare → Notifications → enable all',
          ],
        );
      case PhoneBrand.vivo:
        return BrandInstructions(
          brandName:    'Vivo',
          brandIcon:    '📱',
          steps: [
            'i Manager → App Manager → Autostart → enable AutismCare',
            'Settings → Battery → High background power consumption → AutismCare → Allow',
            'Settings → Apps → AutismCare → Notifications → enable all',
          ],
        );
      case PhoneBrand.huawei:
        return BrandInstructions(
          brandName:    'Huawei / Honor',
          brandIcon:    '📱',
          steps: [
            'Phone Manager → App launch → AutismCare → manage manually → enable Auto-launch',
            'Settings → Battery → App battery → AutismCare → No restrictions',
            'Settings → Apps → AutismCare → Notifications → enable all',
          ],
        );
      case PhoneBrand.stock:
        return BrandInstructions(
          brandName:    'Android',
          brandIcon:    '📱',
          steps: [
            'Settings → Apps → AutismCare → Battery → Unrestricted',
            'Settings → Apps → AutismCare → Notifications → enable all',
          ],
        );
    }
  }
}

// ── Phone Brand Enum ──────────────────────────────────────────────────────
enum PhoneBrand { xiaomi, samsung, oneplus, oppo, vivo, huawei, stock }

// ── Brand Instructions Model ──────────────────────────────────────────────
class BrandInstructions {
  final String       brandName;
  final String       brandIcon;
  final List<String> steps;

  const BrandInstructions({
    required this.brandName,
    required this.brandIcon,
    required this.steps,
  });
}