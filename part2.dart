const cine = 'https://v3-cinemeta.strem.io';
const tmdbKey = String.fromEnvironment('TMDB');
const panel = Color(0xFF16161D);
const light = Color(0xFFA975DB);

Future<dynamic> getJson(String u) async => jsonDecode(utf8.decode((await http.get(Uri.parse(u)).timeout(const Duration(seconds: 30))).bodyBytes));
Future<dynamic> tmdb(String path) => getJson('https://api.themoviedb.org/3/$path${path.contains('?') ? '&' : '?'}language=ar&api_key=$tmdbKey');
void go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

class Tile extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const Tile({required this.child, required this.onTap, super.key});
  @override
  State<Tile> createState() => _TileState();
}

class _TileState extends State<Tile> {
  bool on = false;
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: widget.onTap,
      onFocusChange: (v) => setState(() => on = v),
      child: Container(margin: const EdgeInsets.all(6), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(width: 3, color: on ? light : Colors.transparent)), child: widget.child));
}

Widget label(String t) => Padding(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10), child: Text(t, style: const TextStyle(fontSize: 17)));
Widget picture(String? u, String alt) => ClipRRect(borderRadius: BorderRadius.circular(11), child: Image.network(u ?? '', fit: BoxFit.cover, width: double.infinity, height: double.infinity, errorBuilder: (a, b, c) => Center(child: Text(alt))));
Widget poster(BuildContext c, dynamic m) => SizedBox(width: 140, child: Tile(onTap: () => go(c, Details(m)), child: picture(m['poster'], m['name'] ?? '')));
Widget shelf(BuildContext c, String title, List list) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.all(8), child: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      SizedBox(height: 215, child: ListView(scrollDirection: Axis.horizontal, children: [for (final m in list) poster(c, m)])),
    ]);

class Home extends StatefulWidget {
  final List<Item> items;
  final String expires;
  const Home(this.items, this.expires, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const tabs = ['الرئيسية', 'البحث', 'البث المباشر', 'مكتبتي', 'الإعدادات'];
  int tab = 0;
  List movies = [], series = [], found = [], library = [];
  List
