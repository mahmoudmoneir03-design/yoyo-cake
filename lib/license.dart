import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'security.dart';

/// المفتاح العام بس. المفتاح السري موجود في أداة توليد المفاتيح عند البائع.
const String _publicKey = 'YG6aN8aUGkqNkYAIV6UDkA+rEKrHX92guAt0zVSG/kg=';

enum LicenseStatus { none, active, expired, clockWrong }

final License license = License();

class License extends ChangeNotifier {
  SharedPreferences? _p;
  LicenseStatus status = LicenseStatus.none;

  /// تاريخ انتهاء الاشتراك، و null يعني تفعيل دائم.
  DateTime? expires;
  String _key = '';

  bool get active => status == LicenseStatus.active;

  Future<void> load() async {
    try {
      _p = await SharedPreferences.getInstance();
      _key = _p!.getString('lic_key') ?? '';
    } catch (_) {}
    await check();
  }

  /// بيتأكد من المفتاح المحفوظ (عند الفتح والرجوع للتطبيق).
  Future<void> check() async {
    final next = await _evaluate(_key);
    if (next == LicenseStatus.active) _remember(DateTime.now());
    if (next != status) {
      status = next;
      notifyListeners();
    }
  }

  /// بيرجّع رسالة الخطأ، أو null لو التفعيل نجح.
  Future<String?> activate(String input) async {
    final key = input.replaceAll(RegExp(r'\s'), '');
    final previousSeen = _p?.getInt('lic_seen');
    await _p?.remove('lic_seen');
    final next = await _evaluate(key);
    if (next != LicenseStatus.active) {
      if (previousSeen != null) await _p?.setInt('lic_seen', previousSeen);
      return next == LicenseStatus.expired
          ? 'المفتاح ده مدته خلصت'
          : 'المفتاح غلط أو معمول لجهاز تاني';
    }
    _key = key;
    await _p?.setString('lic_key', key);
    _remember(DateTime.now());
    status = next;
    notifyListeners();
    return null;
  }

  void _remember(DateTime now) {
    final seen = _p?.getInt('lic_seen') ?? 0;
    if (now.millisecondsSinceEpoch > seen) {
      _p?.setInt('lic_seen', now.millisecondsSinceEpoch);
    }
  }

  Future<LicenseStatus> _evaluate(String key) async {
    final parts = key.split('.');
    if (parts.length != 2) return LicenseStatus.none;
    try {
      final date = parts[0];
      final ok = await Ed25519().verify(
        utf8.encode('YOYO1|${security.device}|$date'),
        signature: Signature(
          base64Url.decode(base64Url.normalize(parts[1])),
          publicKey: SimplePublicKey(
            base64.decode(_publicKey),
            type: KeyPairType.ed25519,
          ),
        ),
      );
      if (!ok) return LicenseStatus.none;
      if (date == '0') {
        expires = null;
        return LicenseStatus.active;
      }
      // آخر يوم في الاشتراك محسوب بالكامل.
      expires = DateTime(int.parse(date.substring(0, 4)),
          int.parse(date.substring(4, 6)), int.parse(date.substring(6, 8)));
      final now = DateTime.now();
      final end = DateTime(expires!.year, expires!.month, expires!.day + 1);
      if (!now.isBefore(end)) return LicenseStatus.expired;
      final seen = _p?.getInt('lic_seen') ?? 0;
      if (now.millisecondsSinceEpoch <
          seen - const Duration(days: 2).inMilliseconds) {
        return LicenseStatus.clockWrong;
      }
      return LicenseStatus.active;
    } catch (_) {
      return LicenseStatus.none;
    }
  }
}
