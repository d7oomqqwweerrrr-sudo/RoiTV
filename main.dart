import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const sbUrl = String.fromEnvironment('SB_URL');
const sbKey = String.fromEnvironment('SB_KEY');
const purple = Color(0xFF8E52C4);

void main() => runApp(MaterialApp(
    title: 'Roi',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: purple, brightness: Brightness.dark), scaffoldBackgroundColor: Colors.black, focusColor: purple),
    builder: (c, w) => Directionality(textDirection: TextDirection.rtl, child: w!),
    home: const Gate()));

Future<dynamic> rpc(String name, Map<String, String> body) async {
  final r = await http.post(Uri.parse('$sbUrl/rest/v1/rpc/$name'),
      headers: {'apikey': sbKey, 'Authorization': 'Bearer $sbKey', 'Content-Type': 'application/json'},
      body: jsonEncode(body)).timeout(const Duration(seconds: 20));
  if (r.statusCode != 200) throw Exception(r.statusCode);
  return jsonDecode(r.body);
}

class Item {
  final String name, group, url;
  Item(this.name, this.group, this.url);
  String get type => url.contains('/movie/') ? 'movie' : url.contains('/series/') ? 'series' : 'live';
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
    setState(() { busy = true; msg = ''; });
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
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Home(items, expires.toString().substring(0, 10))));
        return;
      }
    } catch (e) {
      msg = 'تعذر الاتصال، حاول مرة ثانية';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Center(child: SingleChildScrollView(child: SizedBox(width: 360, child: Column(children: [
        const Text('Roi', style: TextStyle(fontSize: 64, color: purple, fontWeight: FontWeight.bold)),
        const Text('أدخل كود التفعيل', style: TextStyle(fontSize: 22)),
        const SizedBox(height: 16),
        TextField(controller: input, maxLength: 6, autofocus: true, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 30, letterSpacing: 8), onSubmitted: (_) => login()),
        FilledButton(onPressed: busy ? null : login, child: Text(busy ? 'لحظة...' : 'تفعيل')),
        Padding(padding: const EdgeInsets.all(12), child: Text(msg)),
      ])))));
}
