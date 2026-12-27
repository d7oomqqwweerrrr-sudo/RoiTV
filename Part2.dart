const cine = 'https://v3-cinemeta.strem.io';
const tmdbKey = String.fromEnvironment('TMDB');
const mdblistKey = String.fromEnvironment('MDBLIST');
const panel = Color(0xFF16161D);
const panelSoft = Color(0xFF1D1D28);
const light = Color(0xFFA975DB);

final Map<String, String> customPosters = {};
final Map<String, String> customBackdrops = {};

Future<void> loadCustomArt() async {
  final p = await SharedPreferences.getInstance();
  final rawP = p.getString('custom_posters');
  final rawB = p.getString('custom_backdrops');
  if (rawP != null) {
    (jsonDecode(rawP) as Map).forEach((k, v) => customPosters[k.toString()] = v.toString());
  }
  if (rawB != null) {
    (jsonDecode(rawB) as Map).forEach((k, v) => customBackdrops[k.toString()] = v.toString());
  }
}

Future<void> saveCustomArt() async {
  final p = await SharedPreferences.getInstance();
  await p.setString('custom_posters', jsonEncode(customPosters));
  await p.setString('custom_backdrops', jsonEncode(customBackdrops));
}

Future<dynamic> getJson(String u) async => jsonDecode(
      utf8.decode(
        (await http.get(Uri.parse(u)).timeout(const Duration(seconds: 30))).bodyBytes,
      ),
    );

Future<dynamic> tmdb(String path) => getJson(
      'https://api.themoviedb.org/3/$path${path.contains('?') ? '&' : '?'}language=ar&api_key=$tmdbKey',
    );

Future<dynamic> tmdbRaw(String path) => getJson(
      'https://api.themoviedb.org/3/$path${path.contains('?') ? '&' : '?'}api_key=$tmdbKey',
    );

void go(BuildContext c, Widget w) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => w));

bool isArabicText(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

TextDirection detectDir(String s) =>
    isArabicText(s) ? TextDirection.rtl : TextDirection.ltr;

String formatArabicDate(String iso) {
  if (iso.length < 10) return iso;
  const months = [
    '',
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  final parts = iso.split('-');
  if (parts.length != 3) return iso;
  final y = parts[0];
  final m = int.tryParse(parts[1]) ?? 0;
  final d = int.tryParse(parts[2]) ?? 0;
  if (m < 1 || m > 12 || d <= 0) return iso;
  return '$d ${months[m]} $y';
}

String formatRuntime(dynamic mins) {
  if (mins == null) return '';
  final s = mins.toString().trim();
  if (s.contains('h')) return s;
  final n = int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), ''));
  if (n == null || n <= 0) return s;
  final h = n ~/ 60;
  final m = n % 60;
  if (h > 0 && m > 0) return '${h}h ${m}m';
  if (h > 0) return '${h}h';
  return '${m}m';
}

String buildXtreamM3u(String host, String user, String pass) {
  var h = host.trim();
  if (h.isEmpty) return '';
  if (!h.startsWith('http://') && !h.startsWith('https://')) {
    h = 'http://$h';
  }
  while (h.endsWith('/')) {
    h = h.substring(0, h.length - 1);
  }
  return '$h/get.php?username=${Uri.encodeComponent(user.trim())}&password=${Uri.encodeComponent(pass.trim())}&type=m3u_plus&output=ts';
}

class Tile extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double radius;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final Color? focusedColor;
  final bool selected;
  final bool scaleOnFocus;
  final bool autofocus;

  const Tile({
    required this.child,
    required this.onTap,
    this.radius = 12,
    this.margin = const EdgeInsets.all(5),
    this.color,
    this.focusedColor,
    this.selected = false,
    this.scaleOnFocus = true,
    this.autofocus = false,
    super.key,
  });

  @override
  State<Tile> createState() => _TileState();
}

class _TileState extends State<Tile> {
  bool on = false;

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.color ?? panel;
    final activeBg = on
        ? (widget.focusedColor ?? focusBg)
        : (widget.selected ? focusBg.withValues(alpha: 0.7) : baseColor);

    return AnimatedScale(
      scale: (widget.scaleOnFocus && on) ? 1.04 : 1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          autofocus: widget.autofocus,
          borderRadius: BorderRadius.circular(widget.radius),
          onTap: widget.onTap,
          onFocusChange: (v) {
            if (mounted) setState(() => on = v);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            margin: widget.margin,
            decoration: BoxDecoration(
              color: activeBg,
              borderRadius: BorderRadius.circular(widget.radius),
              border: Border.all(
                width: on ? 2.0 : 1.0,
                color: on
                    ? light
                    : (widget.selected
                        ? purple.withValues(alpha: 0.7)
                        : borderSubtle),
              ),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: purple.withValues(alpha: 0.28),
                        blurRadius: 14,
                      ),
                    ]
                  : const [],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular((widget.radius - 1).clamp(0, 40)),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class RoiButton extends StatefulWidget {
  final String text;
  final IconData? icon;
  final VoidCallback onTap;
  final bool primary;
  final bool whiteStyle;
  final bool autofocus;

  const RoiButton({
    required this.text,
    required this.onTap,
    this.icon,
    this.primary = true,
    this.whiteStyle = false,
    this.autofocus = false,
    super.key,
  });

  @override
  State<RoiButton> createState() => _RoiButtonState();
}

class _RoiButtonState extends State<RoiButton> {
  bool on = false;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Color border;
    if (widget.whiteStyle) {
      bg = on ? const Color(0xFFE9D8FD) : Colors.white;
      fg = const Color(0xFF0A0A0D);
      border = on ? light : Colors.transparent;
    } else if (widget.primary) {
      bg = on ? light : purple;
      fg = on ? const Color(0xFF0A0A0D) : Colors.white;
      border = on ? Colors.white.withValues(alpha: 0.7) : Colors.transparent;
    } else {
      bg = on ? focusBg : const Color(0xCC1A1A24);
      fg = Colors.white;
      border = on ? light : Colors.white.withValues(alpha: 0.16);
    }

    return AnimatedScale(
      scale: on ? 1.05 : 1.0,
      duration: const Duration(milliseconds: 130),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          autofocus: widget.autofocus,
          borderRadius: BorderRadius.circular(28),
          onTap: widget.onTap,
          onFocusChange: (v) {
            if (mounted) setState(() => on = v);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 130),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: border, width: on ? 2.0 : 1.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 20, color: fg),
                  const SizedBox(width: 7),
                ],
                Text(
                  widget.text,
                  style: TextStyle(
                    color: fg,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CircleIconBtn extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const CircleIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
    super.key,
  });

  @override
  State<CircleIconBtn> createState() => _CircleIconBtnState();
}

class _CircleIconBtnState extends State<CircleIconBtn> {
  bool on = false;

  @override
  Widget build(BuildContext context) {
    final bg = on
        ? light
        : (widget.active ? purple : const Color(0xCC22222D));
    final fg = on ? const Color(0xFF0A0A0D) : Colors.white;
    return Tooltip(
      message: widget.tooltip,
      child: AnimatedScale(
        scale: on ? 1.08 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: widget.onTap,
            onFocusChange: (v) {
              if (mounted) setState(() => on = v);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: on ? Colors.white : Colors.white.withValues(alpha: 0.14),
                  width: on ? 1.8 : 1.0,
                ),
              ),
              child: Icon(widget.icon, size: 21, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

Widget label(String t) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
      child: Text(
        t,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
      ),
    );

Widget picture(String? u, String alt) => Image.network(
      u ?? '',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (a, b, c) => Container(
        color: const Color(0xFF1A1A24),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(10),
        child: Text(
          alt,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: textMuted, fontSize: 12),
        ),
      ),
    );

Widget poster(BuildContext c, dynamic m) {
  final rating = m['imdbRating']?.toString() ?? '';
  final title = (m['name'] ?? '').toString();
  final hasRating = rating.isNotEmpty && rating != 'null';

  return SizedBox(
    width: 148,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(
          child: Tile(
            margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
            radius: 12,
            onTap: () => go(c, Details(m)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                picture(customPosters[m['id']?.toString()] ?? m['poster'], title),
                if (hasRating)
                  Positioned(
                    top: 7,
                    left: 7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0A0A0D),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        textDirection: TextDirection.ltr,
                        children: [
                          const Icon(Icons.star_rounded, size: 12, color: Color(0xFFFBBF24)),
                          const SizedBox(width: 2),
                          Text(
                            rating,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          child: Text(
            title,
            textDirection: detectDir(title),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: textSoft,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget shelf(BuildContext c, String title, List list) {
  if (list.isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: purple,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 248,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            itemBuilder: (ctx, i) => poster(c, list[i]),
          ),
        ),
      ],
    ),
  );
}

// Local Wi-Fi QR Code Server for adding Addons (manifest.json) or IPTV (Xtream / M3U) from phone
class QrAddDialog extends StatefulWidget {
  final String mode; // 'addon' or 'iptv'
  final Future<void> Function(Map<String, String> payload) onSubmit;

  const QrAddDialog({
    required this.mode,
    required this.onSubmit,
    super.key,
  });

  @override
  State<QrAddDialog> createState() => _QrAddDialogState();
}

class _QrAddDialogState extends State<QrAddDialog> {
  HttpServer? server;
  String? url;
  String status = 'جاري تجهيز الباركود...';
  bool done = false;

  @override
  void initState() {
    super.initState();
    startServer();
  }

  @override
  void dispose() {
    server?.close(force: true);
    super.dispose();
  }

  Future<String?> getLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && !addr.address.startsWith('169.254.')) {
            return addr.address;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  String buildHtml() {
    final isIptv = widget.mode == 'iptv';
    final title = isIptv ? 'إضافة اشتراك البث المباشر' : 'إضافة مصدر مشغل (manifest.json)';
    final body = isIptv
        ? '''
<div class="tabs">
  <button class="tab active" onclick="showTab('xtream',this)">Xtream Codes</button>
  <button class="tab" onclick="showTab('m3u',this)">رابط M3U</button>
</div>
<form id="f-xtream" onsubmit="return sendForm(event)">
  <input type="hidden" name="kind" value="xtream">
  <label>اسم الاشتراك (اختياري)</label>
  <input name="name" placeholder="مثال: Strong 8K">
  <label>Host (الرابط)</label>
  <input name="host" required placeholder="http://example.com:8080">
  <label>Username (اسم المستخدم)</label>
  <input name="username" required placeholder="username">
  <label>Password (كلمة المرور)</label>
  <input name="password" required placeholder="password">
  <button type="submit" class="btn">إرسال للتلفزيون</button>
</form>
<form id="f-m3u" style="display:none" onsubmit="return sendForm(event)">
  <input type="hidden" name="kind" value="m3u">
  <label>اسم القائمة (اختياري)</label>
  <input name="name" placeholder="مثال: مباريات">
  <label>رابط M3U</label>
  <input name="url" required placeholder="https://example.com/playlist.m3u">
  <button type="submit" class="btn">إرسال للتلفزيون</button>
</form>
<script>
function showTab(t,el){
  document.getElementById('f-xtream').style.display=t==='xtream'?'block':'none';
  document.getElementById('f-m3u').style.display=t==='m3u'?'block':'none';
  document.querySelectorAll('.tab').forEach(b=>b.classList.remove('active'));
  el.classList.add('active');
}
</script>
'''
        : '''
<form onsubmit="return sendForm(event)">
  <input type="hidden" name="kind" value="addon">
  <label>رابط الإضافة (manifest.json)</label>
  <input name="url" required placeholder="https://example.com/manifest.json">
  <button type="submit" class="btn">إضافة للتلفزيون</button>
</form>
''';

    return '''<!doctype html>
<html lang="ar" dir="rtl"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Roi TV</title>
<style>
*{box-sizing:border-box;font-family:-apple-system,system-ui,sans-serif}
body{margin:0;background:#0a0a0d;color:#fff;padding:24px;display:flex;justify-content:center}
.card{width:100%;max-width:420px;background:#16161d;border:1px solid #262632;border-radius:18px;padding:24px}
.brand{display:flex;align-items:center;gap:10px;margin-bottom:18px}
.badge{width:40px;height:40px;border-radius:11px;background:#ede6f9;color:#724ba6;display:flex;align-items:center;justify-content:center;font-weight:800;font-style:italic;font-size:17px}
h1{font-size:18px;margin:0 0 16px}
.tabs{display:flex;gap:8px;margin-bottom:16px}
.tab{flex:1;padding:10px;border-radius:10px;border:1px solid #262632;background:#0e0e14;color:#9ca3af;font-weight:600;cursor:pointer}
.tab.active{background:#241733;border-color:#a975db;color:#fff}
label{display:block;font-size:13px;color:#d1d5db;margin:10px 0 6px}
input{width:100%;padding:12px 14px;border-radius:10px;border:1px solid #262632;background:#0e0e14;color:#fff;font-size:14px;direction:ltr;text-align:left}
input:focus{outline:none;border-color:#a975db}
.btn{width:100%;margin-top:18px;padding:13px;border:none;border-radius:12px;background:#8e52c4;color:#fff;font-size:15px;font-weight:700;cursor:pointer}
#msg{margin-top:14px;font-size:14px;color:#a975db;text-align:center}
</style></head><body>
<div class="card">
  <div class="brand"><div class="badge">Roi</div><div><strong>Roi TV</strong><div style="font-size:12px;color:#9ca3af">ربط سريع مع التلفزيون</div></div></div>
  <h1>$title</h1>
  $body
  <div id="msg"></div>
</div>
<script>
async function sendForm(e){
  e.preventDefault();
  const data = Object.fromEntries(new FormData(e.target).entries());
  const msg = document.getElementById('msg');
  msg.textContent = 'جاري الإرسال...';
  const r = await fetch('/submit',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(data)});
  msg.textContent = r.ok ? 'تم الإرسال للتلفزيون بنجاح' : 'تأكد من البيانات وحاول مرة ثانية';
  return false;
}
</script></body></html>''';
  }

  Future<void> startServer() async {
    try {
      final ip = await getLocalIp();
      if (ip == null) {
        if (mounted) {
          setState(() => status = 'تأكد أن التلفزيون متصل بشبكة Wi-Fi');
        }
        return;
      }
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
      final port = server!.port;
      if (mounted) {
        setState(() {
          url = 'http://$ip:$port/';
          status = 'امسح الباركود بكاميرا الجوال على نفس شبكة Wi-Fi';
        });
      }
      server!.listen((req) async {
        if (req.method == 'GET') {
          req.response
            ..headers.contentType = ContentType.html
            ..write(buildHtml());
          await req.response.close();
        } else if (req.method == 'POST' && req.uri.path == '/submit') {
          try {
            final raw = await utf8.decoder.bind(req).join();
            final data = (jsonDecode(raw) as Map)
                .map((k, v) => MapEntry(k.toString(), v.toString()));
            await widget.onSubmit(data);
            req.response
              ..statusCode = 200
              ..write('ok');
            await req.response.close();
            if (mounted) {
              setState(() {
                done = true;
                status = 'تم الاستلام والحفظ بنجاح';
              });
              Future.delayed(const Duration(seconds: 1), () {
                if (mounted) Navigator.pop(context);
              });
            }
          } catch (_) {
            req.response
              ..statusCode = 400
              ..write('err');
            await req.response.close();
          }
        } else {
          req.response.statusCode = 404;
          await req.response.close();
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => status = 'تعذر تشغيل خادم الباركود المحلي');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIptv = widget.mode == 'iptv';
    return Dialog(
      backgroundColor: panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: borderSubtle),
      ),
      child: SizedBox(
        width: 440,
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isIptv ? 'إضافة IPTV عبر الجوال' : 'إضافة مصدر مشغل عبر الجوال',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                isIptv ? 'يدعم Xtream Codes (Host / User / Pass) أو M3U' : 'ارسل رابط manifest.json مباشرة من الجوال',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: textMuted),
              ),
              const SizedBox(height: 18),
              if (url != null && !done)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: QrImageView(
                    data: url!,
                    version: QrVersions.auto,
                    size: 190,
                    backgroundColor: Colors.white,
                  ),
                )
              else if (done)
                const Padding(
                  padding: EdgeInsets.all(26),
                  child: Icon(Icons.check_circle_rounded, color: Color(0xFF34D399), size: 68),
                )
              else
                const Padding(
                  padding: EdgeInsets.all(26),
                  child: CircularProgressIndicator(color: purple),
                ),
              const SizedBox(height: 14),
              Text(
                status,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: done ? const Color(0xFF34D399) : textSoft,
                ),
              ),
              if (url != null && !done) ...[
                const SizedBox(height: 8),
                Text(
                  url!,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 13, color: light, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 18),
              RoiButton(
                text: 'إغلاق',
                primary: false,
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Home extends StatefulWidget {
  final List<Item> items;
  final String expires;
  const Home(this.items, this.expires, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const tabs = [
    'الرئيسية',
    'البحث',
    'البث المباشر',
    'مكتبتي',
    'الإضافات',
    'الإعدادات',
  ];
  static const tabIcons = [
    Icons.home_rounded,
    Icons.search_rounded,
    Icons.live_tv_rounded,
    Icons.bookmark_rounded,
    Icons.extension_rounded,
    Icons.settings_rounded,
  ];

  int tab = 0;
  List movies = [], series = [], found = [], library = [];
  List<String> addons = [];
  List<Map<String, String>> playlists = [];
  List<Item> live = [];
  String selectedGroup = 'الكل';
  String note = '';
  bool isErrorNote = false;

  final iptvName = TextEditingController();
  final iptv = TextEditingController();
  final xtreamHost = TextEditingController();
  final xtreamUser = TextEditingController();
  final xtreamPass = TextEditingController();
  final addon = TextEditingController();
  final searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.items.isNotEmpty) {
      live = widget.items;
    }
    boot();
  }

  @override
  void dispose() {
    iptvName.dispose();
    iptv.dispose();
    xtreamHost.dispose();
    xtreamUser.dispose();
    xtreamPass.dispose();
    addon.dispose();
    searchCtrl.dispose();
    super.dispose();
  }

  Future<void> boot() async {
    await loadCustomArt();
    final p = await SharedPreferences.getInstance();
    iptv.text = p.getString('m3u') ?? '';
    addons = p.getStringList('addons') ?? [];
    final rawPlaylists = p.getStringList('playlists') ?? [];
    playlists = rawPlaylists
        .map((s) {
          try {
            return (jsonDecode(s) as Map)
                .map((k, v) => MapEntry(k.toString(), v.toString()));
          } catch (_) {
            return <String, String>{};
          }
        })
        .where((m) => (m['url'] ?? '').isNotEmpty)
        .toList();

    try {
      final results = await Future.wait([
        getJson('$cine/catalog/movie/top.json'),
        getJson('$cine/catalog/series/top.json'),
      ]);
      movies = (results[0]['metas'] as List?) ?? [];
      series = (results[1]['metas'] as List?) ?? [];
      note = '';
      isErrorNote = false;
    } catch (e) {
      note = 'تعذر تحميل القوائم';
      isErrorNote = true;
    }
    if (mounted) setState(() {});
    if (iptv.text.isNotEmpty && live.isEmpty) loadLive(iptv.text);
  }

  Future<void> loadLive(String url, {String? name}) async {
    final clean = url.trim();
    if (clean.isEmpty) return;
    setState(() {
      note = 'جاري تحميل القنوات...';
      isErrorNote = false;
    });
    try {
      final r = await http.get(Uri.parse(clean)).timeout(const Duration(seconds: 90));
      live = parseM3u(utf8.decode(r.bodyBytes, allowMalformed: true));
      selectedGroup = 'الكل';
      final p = await SharedPreferences.getInstance();
      await p.setString('m3u', clean);
      final labelName = (name ?? '').trim().isNotEmpty ? name!.trim() : 'قائمة IPTV';
      playlists.removeWhere((e) => e['url'] == clean);
      playlists.insert(0, {'name': labelName, 'url': clean});
      await p.setStringList('playlists', playlists.map(jsonEncode).toList());
      iptv.text = clean;
      note = 'تم حفظ وتحديث القنوات (${live.length})';
      isErrorNote = false;
    } catch (e) {
      note = 'تعذر قراءة رابط IPTV أو بيانات Xtream';
      isErrorNote = true;
    }
    if (mounted) setState(() {});
  }

  Future<void> removePlaylist(String url) async {
    final p = await SharedPreferences.getInstance();
    playlists.removeWhere((e) => e['url'] == url);
    await p.setStringList('playlists', playlists.map(jsonEncode).toList());
    if (iptv.text == url) {
      iptv.clear();
      await p.remove('m3u');
    }
    if (mounted) setState(() => note = 'تم حذف القائمة');
  }

  Future<void> addAddonUrl(String rawUrl) async {
    final u = rawUrl.trim();
    if (!u.endsWith('/manifest.json')) {
      return setState(() {
        note = 'الرابط لازم ينتهي بـ manifest.json';
        isErrorNote = true;
      });
    }
    final p = await SharedPreferences.getInstance();
    addons = {...addons, u}.toList();
    await p.setStringList('addons', addons);
    addon.clear();
    setState(() {
      note = 'تمت إضافة المصدر بنجاح';
      isErrorNote = false;
    });
  }

  Future<void> removeAddon(String u) async {
    final p = await SharedPreferences.getInstance();
    addons.remove(u);
    await p.setStringList('addons', addons);
    setState(() {
      note = 'تم حذف الإضافة';
      isErrorNote = false;
    });
  }

  void openQrAddon() {
    showDialog(
      context: context,
      builder: (_) => QrAddDialog(
        mode: 'addon',
        onSubmit: (data) async {
          await addAddonUrl(data['url'] ?? '');
        },
      ),
    );
  }

  void openQrIptv() {
    showDialog(
      context: context,
      builder: (_) => QrAddDialog(
        mode: 'iptv',
        onSubmit: (data) async {
          if (data['kind'] == 'xtream') {
            final built = buildXtreamM3u(
              data['host'] ?? '',
              data['username'] ?? '',
              data['password'] ?? '',
            );
            await loadLive(built, name: data['name'] ?? 'Xtream');
          } else {
            await loadLive(data['url'] ?? '', name: data['name'] ?? 'M3U');
          }
        },
      ),
    );
  }

  Future<void> search(String q) async {
    final trimmed = q.trim();
    if (trimmed.isEmpty) return;
    try {
      final e = Uri.encodeComponent(trimmed);
      final results = await Future.wait([
        getJson('$cine/catalog/movie/top/search=$e.json'),
        getJson('$cine/catalog/series/top/search=$e.json'),
      ]);
      found = [
        ...?results[0]['metas'],
        ...?results[1]['metas'],
      ];
    } catch (err) {
      found = [];
    }
    if (mounted) setState(() {});
  }

  Future<void> openLibrary() async {
    final p = await SharedPreferences.getInstance();
    library = [for (final s in p.getStringList('library') ?? []) jsonDecode(s)];
    if (mounted) setState(() {});
  }

  Widget heroBanner(dynamic m) {
    final title = (m['name'] ?? '').toString();
    final desc = (m['description'] ?? '').toString();
    final rating = (m['imdbRating'] ?? '').toString();
    final year = (m['releaseInfo'] ?? '').toString();
    final bg = (customBackdrops[m['id']?.toString()] ?? m['background'] ?? customPosters[m['id']?.toString()] ?? m['poster'] ?? '').toString();

    return Container(
      height: 295,
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderSubtle, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bg.isNotEmpty)
              Image.network(
                bg,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    Color(0xF50A0A0D),
                    Color(0xC80A0A0D),
                    Color(0x280A0A0D),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xD90A0A0D), Color(0x000A0A0D)],
                  stops: [0.0, 0.55],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 26),
              child: Align(
                alignment: Alignment.centerRight,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: purple.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: purple.withValues(alpha: 0.55)),
                        ),
                        child: const Text(
                          'مختارات اليوم',
                          style: TextStyle(fontSize: 12, color: light, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        textDirection: detectDir(title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        textDirection: TextDirection.ltr,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (rating.isNotEmpty && rating != 'null') ...[
                            const Icon(Icons.star_rounded, size: 16, color: Color(0xFFFBBF24)),
                            const SizedBox(width: 4),
                            Text(
                              'IMDb $rating',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 14),
                          ],
                          if (year.isNotEmpty)
                            Text(year, style: const TextStyle(fontSize: 13, color: textMuted)),
                        ],
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          desc,
                          textDirection: detectDir(desc),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, color: textSoft, height: 1.45),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RoiButton(
                            text: 'تشغيل',
                            icon: Icons.play_arrow_rounded,
                            whiteStyle: true,
                            onTap: () => go(context, Details(m)),
                          ),
                          const SizedBox(width: 10),
                          RoiButton(
                            text: 'التفاصيل',
                            icon: Icons.info_outline_rounded,
                            primary: false,
                            onTap: () => go(context, Details(m)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget grid(List list) => GridView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 20),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 165,
          childAspectRatio: 0.62,
          mainAxisSpacing: 8,
          crossAxisSpacing: 6,
        ),
        itemCount: list.length,
        itemBuilder: (c, i) => poster(context, list[i]),
      );

  Widget emptyState(IconData icon, String title, String subtitle) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: panel,
                shape: BoxShape.circle,
                border: Border.all(color: borderSubtle),
              ),
              child: Icon(icon, size: 32, color: light),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
            ),
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(fontSize: 14, color: textMuted)),
          ],
        ),
      );

  Widget statusBanner(String text, bool isError) {
    if (text.isEmpty) return const SizedBox.shrink();
    final bg = isError ? const Color(0xFF2B1418) : const Color(0xFF1D1529);
    final border = isError ? const Color(0xFF7F1D1D) : purple.withValues(alpha: 0.55);
    final fg = isError ? const Color(0xFFFCA5A5) : light;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: TextStyle(fontSize: 13.5, color: fg, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget addonsPage() => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الإضافات والمشغلات',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'أضف روابط manifest.json أو اشتراكات المباريات بالباركود من الجوال',
                        style: TextStyle(fontSize: 13.5, color: textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Section 1: Stream / Player Addons (manifest.json)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.extension_rounded, color: light, size: 22),
                            SizedBox(width: 10),
                            Text(
                              'إضافات المشغلات والترجمة (manifest.json)',
                              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ],
                        ),
                        RoiButton(
                          text: 'إضافة بالباركود',
                          icon: Icons.qr_code_rounded,
                          onTap: openQrAddon,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: addon,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 14, color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'https://example.com/manifest.json',
                            ),
                            onSubmitted: addAddonUrl,
                          ),
                        ),
                        const SizedBox(width: 10),
                        RoiButton(
                          text: 'إضافة',
                          primary: false,
                          onTap: () => addAddonUrl(addon.text),
                        ),
                      ],
                    ),
                    if (addons.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      for (final a in addons)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E0E14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderSubtle),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, size: 17, color: Color(0xFF34D399)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  a,
                                  textDirection: TextDirection.ltr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, color: textSoft),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 19, color: Color(0xFFFCA5A5)),
                                onPressed: () => removeAddon(a),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // Section 2: IPTV / Live Matches (Xtream Codes + M3U)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.live_tv_rounded, color: light, size: 22),
                            SizedBox(width: 10),
                            Text(
                              'المباريات والبث المباشر (Xtream / M3U)',
                              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ],
                        ),
                        RoiButton(
                          text: 'إضافة بالباركود',
                          icon: Icons.qr_code_rounded,
                          onTap: openQrIptv,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: xtreamHost,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 13.5, color: Colors.white),
                            decoration: const InputDecoration(hintText: 'Host: http://server:8080'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: xtreamUser,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 13.5, color: Colors.white),
                            decoration: const InputDecoration(hintText: 'Username'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: xtreamPass,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 13.5, color: Colors.white),
                            decoration: const InputDecoration(hintText: 'Password'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: iptvName,
                            style: const TextStyle(fontSize: 13.5, color: Colors.white),
                            decoration: const InputDecoration(hintText: 'اسم القائمة (اختياري)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        RoiButton(
                          text: 'تفعيل Xtream',
                          primary: false,
                          onTap: () {
                            final u = buildXtreamM3u(
                              xtreamHost.text,
                              xtreamUser.text,
                              xtreamPass.text,
                            );
                            if (u.isEmpty) {
                              setState(() {
                                note = 'أدخل Host واسم المستخدم وكلمة المرور';
                                isErrorNote = true;
                              });
                              return;
                            }
                            loadLive(u, name: iptvName.text);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: iptv,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 13.5, color: Colors.white),
                            decoration: const InputDecoration(hintText: 'أو رابط M3U مباشر: https://.../playlist.m3u'),
                            onSubmitted: (v) => loadLive(v, name: iptvName.text),
                          ),
                        ),
                        const SizedBox(width: 10),
                        RoiButton(
                          text: 'حفظ M3U',
                          primary: false,
                          onTap: () => loadLive(iptv.text, name: iptvName.text),
                        ),
                      ],
                    ),
                    if (playlists.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      for (final pl in playlists)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E0E14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: pl['url'] == iptv.text ? light : borderSubtle,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.tv_rounded, size: 18, color: light),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  pl['name'] ?? 'قائمة IPTV',
                                  style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w600),
                                ),
                              ),
                              Tile(
                                margin: const EdgeInsets.only(left: 6),
                                radius: 8,
                                scaleOnFocus: false,
                                onTap: () => loadLive(pl['url'] ?? '', name: pl['name']),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: Text('تحديث', style: TextStyle(fontSize: 12.5, color: light)),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 19, color: Color(0xFFFCA5A5)),
                                onPressed: () => removePlaylist(pl['url'] ?? ''),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              statusBanner(note, isErrorNote),
            ],
          ),
        ),
      );

  Widget page() {
    if (tab == 0) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        children: [
          if (movies.isNotEmpty) heroBanner(movies.first),
          shelf(context, 'أفلام رائجة', movies),
          shelf(context, 'مسلسلات رائجة', series),
          statusBanner(note, isErrorNote),
        ],
      );
    }

    if (tab == 1) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: searchCtrl,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 16, color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search movies or series... (مثال: Goodfellas)',
                  prefixIcon: const Icon(Icons.search_rounded, color: light),
                  suffixIcon: searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, color: textMuted, size: 19),
                          onPressed: () {
                            searchCtrl.clear();
                            setState(() => found = []);
                          },
                        )
                      : null,
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: search,
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: found.isEmpty
                  ? emptyState(
                      Icons.search_rounded,
                      'ابحث عن فيلم أو مسلسل',
                      'اكتب اسم العمل بالإنجليزي واضغط بحث',
                    )
                  : grid(found),
            ),
          ],
        ),
      );
    }

    if (tab == 2) {
      if (live.isEmpty) {
        return emptyState(
          Icons.live_tv_rounded,
          'لا توجد قنوات حالياً',
          'أضف اشتراك Xtream أو رابط M3U من صفحة الإضافات',
        );
      }
      final groups = <String>[
        'الكل',
        ...{
          for (final ch in live)
            if (ch.group.trim().isNotEmpty) ch.group.trim(),
        },
      ];
      final filtered = selectedGroup == 'الكل'
          ? live
          : live.where((c) => c.group.trim() == selectedGroup).toList();

      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: groups.length,
                itemBuilder: (ctx, i) {
                  final g = groups[i];
                  final active = g == selectedGroup;
                  return Tile(
                    margin: const EdgeInsets.only(left: 8, top: 2, bottom: 2),
                    radius: 20,
                    scaleOnFocus: false,
                    selected: active,
                    color: active ? purple : panel,
                    onTap: () => setState(() => selectedGroup = g),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      child: Text(
                        g,
                        textDirection: detectDir(g),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: filtered.length,
                itemBuilder: (c, n) {
                  final ch = filtered[n];
                  return Tile(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    radius: 12,
                    scaleOnFocus: false,
                    onTap: () => go(c, Player(ch)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: light, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ch.name,
                                  textDirection: detectDir(ch.name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                if (ch.group.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    ch.group,
                                    textDirection: detectDir(ch.group),
                                    style: const TextStyle(fontSize: 12, color: textMuted),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const Icon(Icons.play_circle_outline_rounded, color: textMuted, size: 22),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    if (tab == 3) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
        child: library.isEmpty
            ? emptyState(
                Icons.bookmark_border_rounded,
                'مكتبتك فاضية',
                'افتح أي فيلم أو مسلسل واضغط "+" عشان يطلع لك هنا',
              )
            : grid(library),
      );
    }

    if (tab == 4) return addonsPage();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          children: [
            const Text(
              'الإعدادات',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderSubtle),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.verified_user_outlined, color: Color(0xFF34D399), size: 22),
                      SizedBox(width: 12),
                      Text('حالة اشتراك التطبيق', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  Text(
                    'ينتهي: ${widget.expires}',
                    style: const TextStyle(fontSize: 14, color: light, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Tile(
              margin: EdgeInsets.zero,
              radius: 16,
              scaleOnFocus: false,
              onTap: () => setState(() => tab = 4),
              child: const Padding(
                padding: EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.qr_code_rounded, color: light, size: 22),
                        SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('إدارة الإضافات والباركود', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                            SizedBox(height: 3),
                            Text('مشغلات manifest.json وXtream Codes وM3U', style: TextStyle(fontSize: 12.5, color: textMuted)),
                          ],
                        ),
                      ],
                    ),
                    Icon(Icons.chevron_left_rounded, color: textMuted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderSubtle),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('إصدار الواجهة', style: TextStyle(fontSize: 15, color: textSoft)),
                  const Text('Roi TV • 2.0', style: TextStyle(fontSize: 14, color: textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bgDark,
        body: SafeArea(
          child: Row(
            children: [
              Container(
                width: 196,
                decoration: const BoxDecoration(
                  color: bgElevated,
                  border: Border(left: BorderSide(color: borderSubtle, width: 1)),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: brandLavender,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'Roi',
                              style: TextStyle(
                                fontSize: 17,
                                color: brandViolet,
                                fontWeight: FontWeight.w800,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Roi TV',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                              ),
                              Text('بث مباشر ومكتبة', style: TextStyle(fontSize: 11, color: textMuted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        children: [
                          for (var i = 0; i < tabs.length; i++)
                            Tile(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              radius: 11,
                              scaleOnFocus: false,
                              selected: tab == i,
                              color: tab == i ? focusBg : Colors.transparent,
                              onTap: () {
                                setState(() {
                                  tab = i;
                                  note = '';
                                });
                                if (i == 3) openLibrary();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                child: Row(
                                  children: [
                                    if (tab == i)
                                      Container(
                                        width: 3,
                                        height: 18,
                                        margin: const EdgeInsets.only(left: 8),
                                        decoration: BoxDecoration(
                                          color: light,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      ),
                                    Icon(tabIcons[i], size: 20, color: tab == i ? light : textMuted),
                                    const SizedBox(width: 10),
                                    Text(
                                      tabs[i],
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: tab == i ? FontWeight.w700 : FontWeight.w500,
                                        color: tab == i ? Colors.white : textSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: page()),
            ],
          ),
        ),
      );
}

class Details extends StatefulWidget {
  final dynamic item;
  const Details(this.item, {super.key});
  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  dynamic meta;
  String note = '';
  bool isErrorNote = false;
  bool watched = false;
  String? name, story, logoUrl, director, releaseDate, country, origLang, certification, runtimeText;
  String? badgeTag; // 'مترجم' / 'معرّب' / null
  List<String> genres = [];
  List<String> backdropOptions = [];
  List<String> posterOptions = [];
  Map<String, String> ratings = {};
  int? tvId;
  int season = 1;
  Map arabic = {};

  @override
  void initState() {
    super.initState();
    meta = widget.item;
    load();
  }

  Future<void> load() async {
    try {
      meta = (await getJson('$cine/meta/${meta['type']}/${meta['id']}.json'))['meta'];
      if (meta['logo'] != null) logoUrl = meta['logo'].toString();
      if (meta['imdbRating'] != null) ratings['imdb'] = meta['imdbRating'].toString();
      if (mounted) setState(() {});

      final p = await SharedPreferences.getInstance();
      watched = (p.getStringList('watched') ?? []).contains(meta['id'].toString());

      final f = await tmdb('find/${meta['id']}?external_source=imdb_id');
      final isMovie = meta['type'] == 'movie';
      final list = f[isMovie ? 'movie_results' : 'tv_results'] as List;
      if (list.isNotEmpty) {
        final found = list[0];
        final id = found['id'] as int;
        name = found['title'] ?? found['name'];
        story = found['overview'];
        if (!isMovie) tvId = id;
        if (found['vote_average'] != null && found['vote_average'] > 0) {
          ratings['tmdb'] = ((found['vote_average'] as num) * 10).round().toString();
        }
        if (found['original_language'] != null) {
          origLang = found['original_language'].toString().toUpperCase();
        }

        // Load rich details (director, runtime, release date, country, certification) + localized logos
        final detailPath = isMovie
            ? 'movie/$id?append_to_response=credits,release_dates'
            : 'tv/$id?append_to_response=credits,content_ratings';
        final futures = await Future.wait([
          tmdb(detailPath),
          tmdbRaw('${isMovie ? 'movie' : 'tv'}/$id/images?include_image_language=ar,en,null'),
        ]);

        final d = futures[0];
        final imgs = futures[1];

        // 0. Collect Backdrop & Poster options from TMDB images
        backdropOptions = ((imgs['backdrops'] as List?) ?? [])
            .map((e) => e['file_path']?.toString() ?? '')
            .where((fp) => fp.isNotEmpty)
            .take(16)
            .map((fp) => 'https://image.tmdb.org/t/p/w780$fp')
            .toList();
        posterOptions = ((imgs['posters'] as List?) ?? [])
            .map((e) => e['file_path']?.toString() ?? '')
            .where((fp) => fp.isNotEmpty)
            .take(18)
            .map((fp) => 'https://image.tmdb.org/t/p/w500$fp')
            .toList();

        // 1. Official Title Logo (prefer Arabic localized logo, else English)
        final logos = (imgs['logos'] as List?) ?? [];
        dynamic arLogo, enLogo;
        for (final l in logos) {
          if (l['iso_639_1'] == 'ar' && arLogo == null) arLogo = l;
          if (l['iso_639_1'] == 'en' && enLogo == null) enLogo = l;
        }
        final chosenLogo = arLogo ?? enLogo ?? (logos.isNotEmpty ? logos.first : null);
        if (chosenLogo != null && chosenLogo['file_path'] != null) {
          logoUrl = 'https://image.tmdb.org/t/p/w500${chosenLogo['file_path']}';
        }
        if (arLogo != null) {
          badgeTag = 'معرّب';
        } else if ((story ?? '').isNotEmpty) {
          badgeTag = 'مترجم';
        } else {
          badgeTag = null;
        }

        // 2. Director / Creator
        final crew = (d['credits']?['crew'] as List?) ?? [];
        final dir = crew.where((c) => c['job'] == 'Director').toList();
        if (dir.isNotEmpty) {
          director = dir.first['name']?.toString();
        } else if ((d['created_by'] as List?)?.isNotEmpty == true) {
          director = d['created_by'][0]['name']?.toString();
        }

        // 3. Genres, Release Date, Runtime, Country
        genres = ((d['genres'] as List?) ?? [])
            .map((g) => (g['name'] ?? '').toString())
            .where((s) => s.isNotEmpty)
            .take(3)
            .toList();
        releaseDate = (d['release_date'] ?? d['first_air_date'] ?? '').toString();
        if (d['runtime'] != null) {
          runtimeText = formatRuntime(d['runtime']);
        } else if ((d['episode_run_time'] as List?)?.isNotEmpty == true) {
          runtimeText = formatRuntime(d['episode_run_time'][0]);
        }
        final countries = (d['production_countries'] as List?) ?? [];
        if (countries.isNotEmpty) {
          final iso = (countries[0]['iso_3166_1'] ?? '').toString();
          country = iso == 'US'
              ? 'الولايات المتحدة'
              : iso == 'GB'
                  ? 'بريطانيا'
                  : (countries[0]['name'] ?? iso).toString();
        }

        // 4. Certification (US)
        if (isMovie) {
          final rds = (d['release_dates']?['results'] as List?) ?? [];
          for (final r in rds) {
            if (r['iso_3166_1'] == 'US') {
              for (final item in (r['release_dates'] as List?) ?? []) {
                final c = (item['certification'] ?? '').toString().trim();
                if (c.isNotEmpty) {
                  certification = c;
                  break;
                }
              }
            }
          }
        } else {
          final crs = (d['content_ratings']?['results'] as List?) ?? [];
          for (final r in crs) {
            if (r['iso_3166_1'] == 'US' && (r['rating'] ?? '').toString().isNotEmpty) {
              certification = r['rating'].toString();
              break;
            }
          }
        }
      }

      // 5. Optional MDBList multi-source ratings (Trakt, RT, Popcorn, Metacritic, Letterboxd, IMDb, TMDB)
      if (mdblistKey.isNotEmpty && meta['id'] != null) {
        try {
          final mb = await getJson(
            'https://api.mdblist.com/imdb/${meta['type'] == 'movie' ? 'movie' : 'show'}/${meta['id']}?apikey=$mdblistKey',
          );
          final listR = (mb['ratings'] as List?) ?? [];
          for (final r in listR) {
            final src = (r['source'] ?? '').toString();
            final val = r['value'];
            if (val != null && val != 0) {
              ratings[src] = val.toString();
            }
          }
        } catch (_) {}
      }

      if (mounted) setState(() {});
      if (tvId != null) pick(season);
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> pick(int s) async {
    setState(() => season = s);
    if (tvId == null) return;
    try {
      final j = await tmdb('tv/$tvId/season/$s');
      if (mounted) {
        setState(() {
          arabic = {
            for (final e in j['episodes']) '$s:${e['episode_number']}': e['name'],
          };
        });
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<List<Map<String, String>>> fetchSubtitles(String id) async {
    final p = await SharedPreferences.getInstance();
    final subs = <Map<String, String>>[];
    for (final a in p.getStringList('addons') ?? <String>[]) {
      try {
        final j = await getJson(
          '${a.replaceAll('/manifest.json', '')}/subtitles/${meta['type']}/$id.json',
        );
        for (final s in (j['subtitles'] as List?) ?? []) {
          if (s['url'] != null) {
            subs.add({
              'lang': (s['lang'] ?? 'unknown').toString(),
              'url': s['url'].toString(),
            });
          }
        }
      } catch (_) {}
    }
    subs.sort((a, b) {
      final aAr = a['lang']!.toLowerCase().contains('ar') ? 0 : 1;
      final bAr = b['lang']!.toLowerCase().contains('ar') ? 0 : 1;
      return aAr.compareTo(bAr);
    });
    return subs;
  }

  Future<void> find(String id) async {
    setState(() {
      note = 'جاري البحث عن مصادر وترجمات...';
      isErrorNote = false;
    });
    final p = await SharedPreferences.getInstance();
    final out = [];
    for (final a in p.getStringList('addons') ?? <String>[]) {
      try {
        final j = await getJson(
          '${a.replaceAll('/manifest.json', '')}/stream/${meta['type']}/$id.json',
        );
        out.addAll((j['streams'] as List).where((s) => s['url'] != null));
      } catch (e) {
        debugPrint('$e');
      }
    }
    final subs = await fetchSubtitles(id);
    if (!mounted) return;
    setState(() {
      note = out.isEmpty ? 'ما فيه مصدر متاح، أضف إضافة من قسم الإضافات' : '';
      isErrorNote = out.isEmpty;
    });
    if (out.isEmpty) return;
    showDialog(
      context: context,
      builder: (c) => Dialog(
        backgroundColor: panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderSubtle),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540, maxHeight: 480),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'اختر مصدر التشغيل',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    if (subs.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: focusBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${subs.length} ترجمة متاحة',
                          style: const TextStyle(fontSize: 12, color: light, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final s in out)
                        Tile(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          scaleOnFocus: false,
                          onTap: () {
                            Navigator.pop(c);
                            go(
                              context,
                              Player(
                                Item(meta['name'] ?? '', '', s['url']),
                                subtitles: subs,
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (s['name'] ?? 'مصدر').toString(),
                                  textDirection: detectDir((s['name'] ?? '').toString()),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: light,
                                  ),
                                ),
                                if ((s['title'] ?? '').toString().isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    s['title'].toString(),
                                    textDirection: detectDir(s['title'].toString()),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5, color: textSoft),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    final m = jsonEncode({
      'id': meta['id'],
      'type': meta['type'],
      'name': meta['name'],
      'poster': meta['poster'],
      'imdbRating': meta['imdbRating'],
    });
    await p.setStringList('library', {...?p.getStringList('library'), m}.toList());
    if (mounted) {
      setState(() {
        note = 'تم الحفظ في مكتبتي';
        isErrorNote = false;
      });
    }
  }

  void openArtworkPicker() {
    final id = meta['id']?.toString() ?? '';
    if (id.isEmpty) return;
    int pickerTab = 0; // 0 = backdrops, 1 = posters
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final isBg = pickerTab == 0;
          final list = isBg ? backdropOptions : posterOptions;
          final current = isBg ? customBackdrops[id] : customPosters[id];
          return Dialog(
            backgroundColor: panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: borderSubtle),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740, maxHeight: 540),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'تغيير البوستر أو الخلفية',
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Tile(
                              margin: const EdgeInsets.only(left: 8),
                              radius: 20,
                              scaleOnFocus: false,
                              selected: isBg,
                              color: isBg ? purple : const Color(0xFF0E0E14),
                              onTap: () => setDlg(() => pickerTab = 0),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                child: Text('الخلفية', style: TextStyle(fontSize: 13.5, color: Colors.white)),
                              ),
                            ),
                            Tile(
                              margin: const EdgeInsets.only(left: 8),
                              radius: 20,
                              scaleOnFocus: false,
                              selected: !isBg,
                              color: !isBg ? purple : const Color(0xFF0E0E14),
                              onTap: () => setDlg(() => pickerTab = 1),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                child: Text('البوستر الخارجي', style: TextStyle(fontSize: 13.5, color: Colors.white)),
                              ),
                            ),
                            Tile(
                              margin: EdgeInsets.zero,
                              radius: 20,
                              scaleOnFocus: false,
                              color: const Color(0xFF2B1418),
                              onTap: () async {
                                if (isBg) {
                                  customBackdrops.remove(id);
                                } else {
                                  customPosters.remove(id);
                                }
                                await saveCustomArt();
                                if (mounted) {
                                  setState(() => note = 'تمت استعادة الصورة الافتراضية');
                                }
                                if (ctx.mounted) Navigator.pop(c);
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                child: Text('افتراضي', style: TextStyle(fontSize: 12.5, color: Color(0xFFFCA5A5))),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(36),
                        child: Center(
                          child: Text(
                            'لا توجد صور إضافية متاحة حالياً من TMDB',
                            style: TextStyle(fontSize: 14, color: textMuted),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: GridView.builder(
                          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: isBg ? 230 : 140,
                            childAspectRatio: isBg ? 1.78 : 0.67,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                          ),
                          itemCount: list.length,
                          itemBuilder: (gctx, i) {
                            final imgUrl = list[i];
                            final selected = current == imgUrl;
                            return Tile(
                              margin: EdgeInsets.zero,
                              radius: 10,
                              selected: selected,
                              onTap: () async {
                                if (isBg) {
                                  customBackdrops[id] = imgUrl;
                                } else {
                                  customPosters[id] = imgUrl;
                                }
                                await saveCustomArt();
                                if (mounted) {
                                  setState(() {
                                    note = isBg ? 'تم تغيير الخلفية بنجاح' : 'تم تغيير البوستر الخارجي بنجاح';
                                    isErrorNote = false;
                                  });
                                }
                                if (ctx.mounted) Navigator.pop(c);
                              },
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  picture(imgUrl, ''),
                                  if (selected)
                                    const Positioned(
                                      top: 6,
                                      right: 6,
                                      child: Icon(Icons.check_circle_rounded, color: light, size: 22),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> toggleWatched() async {
    final p = await SharedPreferences.getInstance();
    final list = (p.getStringList('watched') ?? []).toSet();
    final id = meta['id'].toString();
    if (watched) {
      list.remove(id);
    } else {
      list.add(id);
    }
    await p.setStringList('watched', list.toList());
    if (mounted) setState(() => watched = !watched);
  }

  Widget ratingBadge(String labelText, String value, Color bg, Color fg, {bool pill = true}) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(pill ? 5 : 20),
            ),
            child: Text(
              labelText,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: fg),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            value,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      );

  Widget ratingsRow() {
    final items = <Widget>[];
    if (ratings.containsKey('trakt')) {
      items.add(ratingBadge('T', ratings['trakt']!, const Color(0xFFED1C24), Colors.white, pill: false));
    }
    if (ratings.containsKey('imdb')) {
      items.add(ratingBadge('IMDb', ratings['imdb']!, const Color(0xFFF5C518), Colors.black));
    }
    if (ratings.containsKey('tmdb')) {
      items.add(ratingBadge('TMDB', ratings['tmdb']!, const Color(0xFF01B4E4), Colors.black));
    }
    if (ratings.containsKey('letterboxd')) {
      items.add(ratingBadge('LB', ratings['letterboxd']!, const Color(0xFF202830), const Color(0xFF00E054)));
    }
    if (ratings.containsKey('tomatoes')) {
      items.add(ratingBadge('RT', ratings['tomatoes']!, const Color(0xFFFA320A), Colors.white));
    }
    if (ratings.containsKey('tomatoesaudience')) {
      items.add(ratingBadge('AUD', ratings['tomatoesaudience']!, const Color(0xFFF59E0B), Colors.black));
    }
    if (ratings.containsKey('metacritic')) {
      items.add(ratingBadge('m', ratings['metacritic']!, const Color(0xFFFFCC34), Colors.black, pill: false));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: items,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List videos = meta['videos'] ?? [];
    final seasons = {
      for (final v in videos)
        if ((v['season'] ?? 0) > 0) v['season'] as int,
    }.toList()
      ..sort();
    final displayTitle = (name ?? meta['name'] ?? '').toString();
    final displayStory = ((story ?? '').isNotEmpty ? story! : (meta['description'] ?? '')).toString();
    final displayRuntime = runtimeText ?? formatRuntime(meta['runtime']);
    final displayDate = (releaseDate ?? '').isNotEmpty
        ? formatArabicDate(releaseDate!)
        : (meta['releaseInfo'] ?? '').toString();

    final seasonEpisodes = videos.where((v) => v['season'] == season).toList();

    return Scaffold(
      backgroundColor: bgDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if ((customBackdrops[meta['id']?.toString()] ?? meta['background']) != null)
            Image.network(
              customBackdrops[meta['id']?.toString()] ?? meta['background'],
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          // Strong horizontal RTL gradient scrim matching NuvioTV reference
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
                colors: [
                  Color(0xFA0A0A0D),
                  Color(0xE00A0A0D),
                  Color(0x680A0A0D),
                  Color(0x180A0A0D),
                ],
                stops: [0.0, 0.42, 0.72, 1.0],
              ),
            ),
          ),
          // Smooth bottom vertical fade into obsidian background
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Color(0xFF0A0A0D),
                  Color(0xDF0A0A0D),
                  Color(0x000A0A0D),
                ],
                stops: [0.0, 0.25, 0.65],
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(44, 22, 44, 38),
              children: [
                // Top Back chip
                Align(
                  alignment: Alignment.centerRight,
                  child: Tile(
                    margin: EdgeInsets.zero,
                    radius: 20,
                    scaleOnFocus: false,
                    color: const Color(0x9916161D),
                    onTap: () => Navigator.pop(context),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                          SizedBox(width: 6),
                          Text('رجوع', style: TextStyle(fontSize: 13.5, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                // Nuvio-style right-aligned Hero block
                Align(
                  alignment: Alignment.centerRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Official Localized Title Logo (AR -> EN -> Text fallback)
                        if (logoUrl != null && logoUrl!.isNotEmpty)
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 108, maxWidth: 420),
                            child: Image.network(
                              logoUrl!,
                              fit: BoxFit.contain,
                              alignment: Alignment.centerRight,
                              errorBuilder: (_, __, ___) => Text(
                                displayTitle,
                                textDirection: detectDir(displayTitle),
                                style: const TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          )
                        else
                          Text(
                            displayTitle,
                            textDirection: detectDir(displayTitle),
                            style: const TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.15,
                            ),
                          ),
                        const SizedBox(height: 18),
                        // Action Row: White "تشغيل" pill + circular icons (+ / watched / trailer)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (meta['type'] == 'movie') ...[
                              RoiButton(
                                text: 'تشغيل',
                                icon: Icons.play_arrow_rounded,
                                whiteStyle: true,
                                autofocus: true,
                                onTap: () => find(meta['id']),
                              ),
                              const SizedBox(width: 10),
                            ],
                            CircleIconBtn(
                              icon: Icons.add_rounded,
                              tooltip: 'حفظ في مكتبتي',
                              onTap: save,
                            ),
                            const SizedBox(width: 10),
                            CircleIconBtn(
                              icon: watched
                                  ? Icons.visibility_rounded
                                  : Icons.visibility_off_outlined,
                              tooltip: watched ? 'تمت المشاهدة' : 'تحديد كمشاهد',
                              active: watched,
                              onTap: toggleWatched,
                            ),
                            const SizedBox(width: 10),
                            CircleIconBtn(
                              icon: Icons.image_outlined,
                              tooltip: 'تغيير البوستر أو الخلفية',
                              onTap: openArtworkPicker,
                            ),
                            if (badgeTag != null) ...[
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: focusBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: purple.withValues(alpha: 0.6)),
                                ),
                                child: Text(
                                  badgeTag!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: light,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        // Standalone Director line
                        if ((director ?? '').isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'المخرج: $director',
                            style: const TextStyle(fontSize: 14.5, color: textSoft, fontWeight: FontWeight.w500),
                          ),
                        ],
                        // Multi-source Ratings Row
                        const SizedBox(height: 12),
                        ratingsRow(),
                        // Arabic Synopsis
                        if (displayStory.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            displayStory,
                            textDirection: detectDir(displayStory),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, height: 1.65, color: textSoft),
                          ),
                        ],
                        // Bottom Metadata Lines (exact NuvioTV reference rhythm)
                        if (genres.isNotEmpty || displayDate.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            [...genres, if (displayDate.isNotEmpty) displayDate].join('  •  '),
                            style: const TextStyle(fontSize: 13.5, color: textMuted),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if ((certification ?? '').isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                                ),
                                child: Text(
                                  'صادر  |  $certification',
                                  style: const TextStyle(fontSize: 12.5, color: Colors.white, fontWeight: FontWeight.w600),
                                ),
                              ),
                            if (displayRuntime.isNotEmpty)
                              Text(
                                displayRuntime,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(fontSize: 13.5, color: textMuted),
                              ),
                            if ((country ?? '').isNotEmpty)
                              Text('•  $country', style: const TextStyle(fontSize: 13.5, color: textMuted)),
                            if ((origLang ?? '').isNotEmpty)
                              Text(
                                '•  $origLang',
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(fontSize: 13.5, color: textMuted),
                              ),
                          ],
                        ),
                        if (note.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                              decoration: BoxDecoration(
                                color: isErrorNote ? const Color(0xFF2B1418) : const Color(0xFF1D1529),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: isErrorNote ? const Color(0xFF7F1D1D) : purple.withValues(alpha: 0.55),
                                ),
                              ),
                              child: Text(
                                note,
                                style: TextStyle(fontSize: 13.5, color: isErrorNote ? const Color(0xFFFCA5A5) : light),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                // Seasons & Episodes Grid
                if (seasons.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  SizedBox(
                    height: 44,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: seasons.length,
                      itemBuilder: (ctx, i) {
                        final s = seasons[i];
                        final active = s == season;
                        return Tile(
                          margin: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
                          radius: 20,
                          scaleOnFocus: false,
                          selected: active,
                          color: active ? purple : const Color(0xCC16161D),
                          onTap: () => pick(s),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                            child: Text(
                              'الموسم $s',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 280,
                      childAspectRatio: 1.24,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                    ),
                    itemCount: seasonEpisodes.length,
                    itemBuilder: (ctx, i) {
                      final v = seasonEpisodes[i];
                      final epNum = v['episode']?.toString() ?? '';
                      final epTitle =
                          (arabic['$season:$epNum'] ?? v['name'] ?? v['title'] ?? '').toString();
                      return Tile(
                        margin: EdgeInsets.zero,
                        radius: 13,
                        color: panel,
                        onTap: () => find(v['id']),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  picture(v['thumbnail'], 'حلقة $epNum'),
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [Color(0x990A0A0D), Color(0x000A0A0D)],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 7,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xDD0A0A0D),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: light.withValues(alpha: 0.4), width: 0.8),
                                      ),
                                      child: Text(
                                        'حلقة $epNum',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: light),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                              child: Text(
                                epTitle,
                                textDirection: detectDir(epTitle),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Player extends StatefulWidget {
  final Item item;
  final List<Map<String, String>> subtitles;
  const Player(this.item, {this.subtitles = const [], super.key});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
  late VideoPlayerController video;
  bool showOverlay = true;
  bool failed = false;
  String? selectedSubLang;

  @override
  void initState() {
    super.initState();
    video = VideoPlayerController.networkUrl(Uri.parse(widget.item.url));
    video.initialize().then((_) {
      if (mounted) {
        video.play();
        setState(() => showOverlay = false);
      }
    }).catchError((_) {
      if (mounted) setState(() => failed = true);
    });
  }

  @override
  void dispose() {
    video.dispose();
    super.dispose();
  }

  void togglePlay() {
    if (!video.value.isInitialized) return;
    setState(() {
      if (video.value.isPlaying) {
        video.pause();
        showOverlay = true;
      } else {
        video.play();
        showOverlay = false;
      }
    });
  }

  void pickSubtitle() {
    showDialog(
      context: context,
      builder: (c) => Dialog(
        backgroundColor: panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderSubtle),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 400),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الترجمات المتوفرة',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      Tile(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        scaleOnFocus: false,
                        selected: selectedSubLang == null,
                        onTap: () {
                          setState(() => selectedSubLang = null);
                          Navigator.pop(c);
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('بدون ترجمة', style: TextStyle(fontSize: 14)),
                        ),
                      ),
                      for (final s in widget.subtitles)
                        Tile(
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          scaleOnFocus: false,
                          selected: selectedSubLang == s['url'],
                          onTap: () {
                            setState(() => selectedSubLang = s['url']);
                            Navigator.pop(c);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              s['lang'] ?? 'unknown',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(fontSize: 14, color: Colors.white),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: togglePlay,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: failed
                    ? const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline_rounded, size: 42, color: Color(0xFFFCA5A5)),
                          SizedBox(height: 12),
                          Text('تعذر تشغيل هذا الرابط', style: TextStyle(fontSize: 16, color: Colors.white)),
                        ],
                      )
                    : video.value.isInitialized
                        ? AspectRatio(
                            aspectRatio: video.value.aspectRatio,
                            child: VideoPlayer(video),
                          )
                        : const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: purple, strokeWidth: 3),
                              SizedBox(height: 14),
                              Text('جاري التحميل...', style: TextStyle(fontSize: 14, color: textSoft)),
                            ],
                          ),
              ),
              if (showOverlay || failed)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xCC0A0A0D), Color(0x000A0A0D)],
                      ),
                    ),
                    child: SafeArea(
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.item.name,
                              textDirection: detectDir(widget.item.name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.white),
                            ),
                          ),
                          if (widget.subtitles.isNotEmpty)
                            RoiButton(
                              text: 'الترجمات (${widget.subtitles.length})',
                              icon: Icons.subtitles_outlined,
                              primary: false,
                              onTap: pickSubtitle,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}
// END