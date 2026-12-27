import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const sbUrl = String.fromEnvironment('SB_URL');
const sbKey = String.fromEnvironment('SB_KEY');

// Roi Obsidian & Violet Palette (aligned with NuvioTV Violet theme)
const bgDark = Color(0xFF0A0A0D);
const bgElevated = Color(0xFF111116);
const purple = Color(0xFF8E52C4);
const purpleDark = Color(0xFF6E399F);
const focusBg = Color(0xFF241733);
const textMuted = Color(0xFF9CA3AF);
const textSoft = Color(0xFFD1D5DB);
const borderSubtle = Color(0xFF262632);
const brandLavender = Color(0xFFEDE6F9);
const brandViolet = Color(0xFF724BA6);

void main() => runApp(MaterialApp(
      title: 'Roi TV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgDark,
        colorScheme: const ColorScheme.dark(
          primary: purple,
          onPrimary: Colors.white,
          secondary: Color(0xFFA975DB),
          onSecondary: Colors.white,
          surface: Color(0xFF16161D),
          onSurface: Colors.white,
          outline: borderSubtle,
        ),
        focusColor: focusBg,
        hoverColor: focusBg,
        highlightColor: Colors.transparent,
        splashColor: purple.withValues(alpha: 0.16),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(0xFF16161D),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: borderSubtle, width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF0E0E14),
          hintStyle: const TextStyle(color: Color(0xFF6B7280), fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: borderSubtle, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: borderSubtle, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFA975DB), width: 1.8),
          ),
        ),
      ),
      builder: (c, w) => Directionality(textDirection: TextDirection.rtl, child: w!),
      home: const Gate(),
    ));

Future<dynamic> rpc(String name, Map<String, String> body) async {
  final r = await http
      .post(
        Uri.parse('$sbUrl/rest/v1/rpc/$name'),
        headers: {
          'apikey': sbKey,
          'Authorization': 'Bearer $sbKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      )
      .timeout(const Duration(seconds: 20));
  if (r.statusCode != 200) throw Exception(r.statusCode);
  return jsonDecode(r.body);
}

class Item {
  final String name, group, url;
  Item(this.name, this.group, this.url);
  String get type => url.contains('/movie/')
      ? 'movie'
      : url.contains('/series/')
          ? 'series'
          : 'live';
}

List<Item> parseM3u(String text) {
  final out = <Item>[];
  var name = '', group = '';
  for (var line in const LineSplitter().convert(text)) {
    line = line.trim();
    if (line.startsWith('#EXTINF')) {
      name = line.substring(line.lastIndexOf(',') + 1);
      group = RegExp(r'group-title="([^"]*)"').firstMatch(line)?.group(1) ?? '';
    } else if (line.startsWith('http')) {
      out.add(Item(name, group, line));
    }
  }
  return out;
}

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  final input = TextEditingController();
  String msg = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final c = p.getString('code');
      if (c != null) {
        input.text = c;
        login();
      }
    });
  }

  Future<void> login() async {
    setState(() {
      busy = true;
      msg = '';
    });
    try {
      final p = await SharedPreferences.getInstance();
      var device = p.getString('device');
      if (device == null) {
        final r = Random.secure();
        device = List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
        await p.setString('device', device);
      }
      final body = {'p_code': input.text.trim().toUpperCase(), 'p_device': device};
      final expires = await rpc('activate', body);
      if (expires == null) {
        msg = 'الكود غير صحيح أو منتهي';
      } else {
        await p.setString('code', body['p_code']!);
        final source = await rpc('get_source', body);
        var items = <Item>[];
        if (source != null) {
          final r = await http.get(Uri.parse(source)).timeout(const Duration(seconds: 90));
          items = parseM3u(utf8.decode(r.bodyBytes, allowMalformed: true));
        }
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => Home(items, expires.toString().substring(0, 10)),
          ),
        );
        return;
      }
    } catch (e) {
      msg = 'تعذر الاتصال، حاول مرة ثانية';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bgDark,
        body: Center(
          child: SingleChildScrollView(
            child: Container(
              width: 400,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: const Color(0xFF16161D),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderSubtle, width: 1),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: brandLavender,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'Roi',
                      style: TextStyle(
                        fontSize: 26,
                        color: brandViolet,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'أدخل كود التفعيل',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: input,
                    maxLength: 6,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontSize: 28, letterSpacing: 10, fontWeight: FontWeight.bold),
                    onSubmitted: (_) => login(),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: purple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: busy ? null : login,
                      child: Text(
                        busy ? 'لحظة...' : 'تفعيل',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (msg.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(msg, style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 14)),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}