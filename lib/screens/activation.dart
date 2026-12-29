import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../license.dart';
import '../security.dart';

const String _supportPhone = '01000644786';

class ActivationPage extends StatefulWidget {
  const ActivationPage({super.key});

  @override
  State<ActivationPage> createState() => _ActivationPageState();
}

class _ActivationPageState extends State<ActivationPage> {
  final key = TextEditingController();
  String message = '';
  bool busy = false;

  @override
  void dispose() {
    key.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: security.device));
    if (mounted) setState(() => message = 'اتنسخ كود الجهاز');
  }

  Future<void> _whatsapp() async {
    final text = Uri.encodeComponent(
        'عاوز أفعّل برنامج Yoyo Cake\nكود الجهاز: ${security.device}');
    final ok = await launchUrl(
      Uri.parse('https://wa.me/2$_supportPhone?text=$text'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      setState(() => message = 'ابعت كود الجهاز على $_supportPhone');
    }
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (mounted && d?.text != null) key.text = d!.text!.trim();
  }

  Future<void> _activate() async {
    setState(() => busy = true);
    final error = await license.activate(key.text);
    if (mounted) {
      setState(() {
        busy = false;
        message = error ?? '';
      });
    }
  }

  String get _title {
    switch (license.status) {
      case LicenseStatus.expired:
        return 'الاشتراك خلص. جدّده عشان تكمّل، وبياناتك محفوظة.';
      case LicenseStatus.clockWrong:
        return 'تاريخ الموبايل غلط. اظبطه وافتح البرنامج تاني.';
      default:
        return 'فعّل البرنامج';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                      child:
                          Image.asset('assets/icon/icon.png', height: 110)),
                  const SizedBox(height: 12),
                  Text(_title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  Text('كود الجهاز',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.onSurfaceVariant)),
                  Text(security.device,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4)),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _copy,
                          icon: const Icon(Icons.copy),
                          label: const Text('انسخ الكود'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _whatsapp,
                          icon: const Icon(Icons.send),
                          label: const Text('ابعته واتساب'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: key,
                    minLines: 2,
                    maxLines: 4,
                    textDirection: TextDirection.ltr,
                    decoration:
                        const InputDecoration(labelText: 'مفتاح التفعيل'),
                  ),
                  TextButton.icon(
                    onPressed: _paste,
                    icon: const Icon(Icons.paste),
                    label: const Text('لصق المفتاح'),
                  ),
                  if (message.isNotEmpty)
                    Text(message,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cs.primary)),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: busy ? null : _activate,
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                    child: const Text('تفعيل'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
