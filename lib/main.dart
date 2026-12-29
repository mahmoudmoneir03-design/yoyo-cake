import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// المفتاح السري. متشاركش الكود ده ولا التطبيق مع أي حد.
const String _seed = 'IgFt7SK+MgZOwVJgHacM9BgsX4Bv2r9pM5BTbQPfDQw=';

void main() => runApp(MaterialApp(
      title: 'Yoyo Keys',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFFB4235A),
          inputDecorationTheme:
              const InputDecorationTheme(border: OutlineInputBorder())),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const KeysPage(),
    ));

class KeysPage extends StatefulWidget {
  const KeysPage({super.key});

  @override
  State<KeysPage> createState() => _KeysPageState();
}

class _KeysPageState extends State<KeysPage> {
  final device = TextEditingController();
  final name = TextEditingController();
  int months = 0; // -1 عدد أيام، -2 تاريخ
  final days = TextEditingController();
  DateTime? lockDay;
  String key = '';
  String error = '';
  List<String> history = [];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => history = p.getStringList('log') ?? []);
    });
  }

  String _format(DateTime x) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${x.year}${two(x.month)}${two(x.day)}';
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day + 1);
    final d = await showDatePicker(
      context: context,
      initialDate: lockDay != null && !lockDay!.isBefore(first) ? lockDay! : first,
      firstDate: first,
      lastDate: DateTime(now.year + 10, now.month, now.day),
    );
    if (d != null && mounted) setState(() => lockDay = d);
  }

  /// آخر يوم شغال، أو null لو البيانات ناقصة.
  String? _expiry() {
    if (months == 0) return '0';
    final t = DateTime.now();
    if (months == -1) {
      final n = int.tryParse(days.text.trim());
      if (n == null || n < 1 || n > 3650) return null;
      return _format(DateTime(t.year, t.month, t.day + n - 1));
    }
    if (months == -2) {
      final d = lockDay;
      if (d == null || !d.isAfter(DateTime(t.year, t.month, t.day))) return null;
      return _format(DateTime(d.year, d.month, d.day - 1));
    }
    final last = DateTime(t.year, t.month + months + 1, 0).day;
    final x =
        DateTime(t.year, t.month + months, t.day < last ? t.day : last);
    return _format(x);
  }

  Future<void> _make() async {
    final dev = device.text.replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (!RegExp(r'^[A-HJ-NP-Z2-9]{8}$').hasMatch(dev)) {
      setState(() {
        key = '';
        error = 'كود الجهاز لازم يكون 8 حروف وأرقام';
      });
      return;
    }
    final date = _expiry();
    if (date == null) {
      setState(() {
        key = '';
        error = 'اكتب عدد الأيام أو اختار يوم القفل';
      });
      return;
    }
    final algorithm = Ed25519();
    final pair = await algorithm.newKeyPairFromSeed(base64.decode(_seed));
    final sig = await algorithm.sign(utf8.encode('YOYO1|$dev|$date'),
        keyPair: pair);
    final made =
        '$date.${base64Url.encode(sig.bytes).replaceAll('=', '')}';
    final line = '${name.text.isEmpty ? 'بدون اسم' : name.text} — $dev — '
        '${date == '0' ? 'دائم' : 'آخر يوم شغال $date'}';
    final p = await SharedPreferences.getInstance();
    history = [line, ...history];
    await p.setStringList('log', history);
    if (mounted) {
      setState(() {
        key = made;
        error = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مفاتيح Yoyo Cake')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: device,
            textDirection: TextDirection.ltr,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'كود الجهاز'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'اسم العميل'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            value: months,
            decoration: const InputDecoration(labelText: 'المدة'),
            items: const [
              DropdownMenuItem(value: 0, child: Text('دائم')),
              DropdownMenuItem(value: 1, child: Text('شهر')),
              DropdownMenuItem(value: 6, child: Text('6 شهور')),
              DropdownMenuItem(value: 12, child: Text('سنة')),
              DropdownMenuItem(value: -1, child: Text('عدد أيام')),
              DropdownMenuItem(value: -2, child: Text('تاريخ أحدده')),
            ],
            onChanged: (v) => setState(() => months = v ?? 0),
          ),
          if (months == -1) ...[
            const SizedBox(height: 10),
            TextField(
              controller: days,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'كام يوم؟'),
            ),
          ],
          if (months == -2) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _pickDay,
              icon: const Icon(Icons.calendar_month),
              label: Text(lockDay == null
                  ? 'اختار يوم القفل'
                  : 'هيقفل يوم ${lockDay!.day}/${lockDay!.month}/${lockDay!.year}'),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(onPressed: _make, child: const Text('اعمل المفتاح')),
          if (error.isNotEmpty)
            Text(error,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (key.isNotEmpty) ...[
            const SizedBox(height: 10),
            SelectableText(key, textDirection: TextDirection.ltr),
            OutlinedButton.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: key)),
              icon: const Icon(Icons.copy),
              label: const Text('انسخ المفتاح'),
            ),
          ],
          const Divider(height: 30),
          for (final h in history)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(h),
            ),
        ],
      ),
    );
  }
}
