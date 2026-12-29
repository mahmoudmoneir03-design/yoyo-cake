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
  int months = 0;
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

  String _expiry() {
    if (months == 0) return '0';
    final t = DateTime.now();
    final last = DateTime(t.year, t.month + months + 1, 0).day;
    final x =
        DateTime(t.year, t.month + months, t.day < last ? t.day : last);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${x.year}${two(x.month)}${two(x.day)}';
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
    final algorithm = Ed25519();
    final pair = await algorithm.newKeyPairFromSeed(base64.decode(_seed));
    final sig = await algorithm.sign(utf8.encode('YOYO1|$dev|$date'),
        keyPair: pair);
    final made =
        '$date.${base64Url.encode(sig.bytes).replaceAll('=', '')}';
    final line = '${name.text.isEmpty ? 'بدون اسم' : name.text} — $dev — '
        '${date == '0' ? 'دائم' : 'لحد $date'}';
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
            ],
            onChanged: (v) => months = v ?? 0,
          ),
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
