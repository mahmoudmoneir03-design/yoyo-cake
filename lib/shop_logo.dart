import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// لوجو الفاتورة: صورة من المعرض، ولو مفيش بنستخدم أيقونة التطبيق.
final ValueNotifier<File?> shopLogo = ValueNotifier<File?>(null);

Future<void> loadShopLogo() async {
  try {
    final p = await SharedPreferences.getInstance();
    final name = p.getString('receipt_logo') ?? '';
    if (name.isEmpty) return;
    final d = await getApplicationDocumentsDirectory();
    final f = File('${d.path}/$name');
    if (f.existsSync()) shopLogo.value = f;
  } catch (_) {}
}

/// بيرجّع false لو حصل خطأ. لو المستخدم لغى الاختيار مفيش حاجة بتتغير.
Future<bool> pickShopLogo() async {
  try {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1200);
    if (x == null) return true;
    final d = await getApplicationDocumentsDirectory();
    final name = 'logo_${DateTime.now().millisecondsSinceEpoch}';
    final f = await File(x.path).copy('${d.path}/$name');
    final p = await SharedPreferences.getInstance();
    await p.setString('receipt_logo', name);
    _delete(shopLogo.value);
    shopLogo.value = f;
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> resetShopLogo() async {
  final p = await SharedPreferences.getInstance();
  await p.remove('receipt_logo');
  _delete(shopLogo.value);
  shopLogo.value = null;
}

void _delete(File? f) {
  try {
    if (f != null && f.existsSync()) f.deleteSync();
  } catch (_) {}
}
