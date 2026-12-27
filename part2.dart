const cine = 'https://v3-cinemeta.strem.io';
const panel = Color(0xFF16161D);

Future<dynamic> getJson(String u) async =>
    jsonDecode(utf8.decode((await http.get(Uri.parse(u)).timeout(const Duration(seconds: 30))).bodyBytes));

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
      child: Container(
          margin: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(width: 3, color: on ? const Color(0xFFA975DB) : Colors.transparent)),
          child: widget.child));
}

Widget poster(BuildContext c, dynamic m) => SizedBox(
    width: 140,
    child: Tile(
        onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => Details(m))),
        child: ClipRRect(borderRadius: BorderRadius.circular(11), child: Image.network(m['poster'] ?? '', fit: BoxFit.cover, errorBuilder: (a, b, d) => Center(child: Text(m['name'] ?? ''))))));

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
  List<Item> live = [];
  String note = '';
  final iptv = TextEditingController();
  final addon = TextEditingController();

  @override
  void initState() {
    super.initState();
    boot();
  }

  Future<void> boot() async {
    final p = await SharedPreferences.getInstance();
    iptv.text = p.getString('m3u') ?? '';
    try {
      movies = (await getJson('$cine/catalog/movie/top.json'))['metas'];
      series = (await getJson('$cine/catalog/series/top.json'))['metas'];
    } catch (e) {
      note = 'تعذر تحميل القوائم';
    }
    if (mounted) setState(() {});
    if (iptv.text.isNotEmpty) loadLive();
  }

  Future<void> loadLive() async {
    try {
      final r = await http.get(Uri.parse(iptv.text.trim())).timeout(const Duration(seconds: 90));
      live = parseM3u(utf8.decode(r.bodyBytes, allowMalformed: true));
      (await SharedPreferences.getInstance()).setString('m3u', iptv.text.trim());
      note = 'القنوات: ${live.length}';
    } catch (e) {
      note = 'رابط IPTV ما اشتغل';
    }
    if (mounted) setState(() {});
  }

  Future<void> addAddon() async {
    final u = addon.text.trim();
    if (!u.endsWith('/manifest.json')) return setState(() => note = 'الرابط لازم ينتهي بـ manifest.json');
    final p = await SharedPreferences.getInstance();
    await p.setStringList('addons', {...?p.getStringList('addons'), u}.toList());
    addon.clear();
    setState(() => note = 'تمت إضافة الإضافة');
  }

  Future<void> search(String q) async {
    try {
      final e = Uri.encodeComponent(q);
      found = [
        ...(await getJson('$cine/catalog/movie/top/search=$e.json'))['metas'],
        ...(await getJson('$cine/catalog/series/top/search=$e.json'))['metas'],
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

  Widget grid(List list) => GridView.extent(maxCrossAxisExtent: 150, childAspectRatio: 0.66, children: [for (final m in list) poster(context, m)]);

  Widget page() {
    if (tab == 0) {
      return ListView(children: [shelf(context, 'أفلام رائجة', movies), shelf(context, 'مسلسلات رائجة', series), Text(note)]);
    }
    if (tab == 1) {
      return Column(children: [
        TextField(decoration: const InputDecoration(hintText: 'ابحث بالإنجليزي'), onSubmitted: search),
        Expanded(child: grid(found)),
      ]);
    }
    if (tab == 2) {
      if (live.isEmpty) return const Center(child: Text('أضف رابط IPTV من الإعدادات'));
      return ListView.builder(
          itemCount: live.length,
          itemBuilder: (c, n) => Tile(
              onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => Player(live[n]))),
              child: ListTile(title: Text(live[n].name), subtitle: Text(live[n].group))));
    }
    if (tab == 3) return grid(library);
    return ListView(children: [
      Text('اشتراك التطبيق ينتهي: ${widget.expires}'),
      TextField(controller: iptv, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'رابط IPTV (M3U)')),
      FilledButton(onPressed: loadLive, child: const Text('حفظ القنوات')),
      TextField(controller: addon, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'رابط إضافة (manifest.json)')),
      FilledButton(onPressed: addAddon, child: const Text('إضافة')),
      Text(note),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: const Color(0xFF0A0A0D),
      body: SafeArea(
          child: Row(children: [
        SizedBox(
            width: 170,
            child: ListView(padding: const EdgeInsets.all(10), children: [
              const Text('Roi TV', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, color: purple, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              for (var i = 0; i < tabs.length; i++)
                Tile(
                    onTap: () {
                      setState(() => tab = i);
                      if (i == 3) openLibrary();
                    },
                    child: Padding(padding: const EdgeInsets.all(12), child: Text(tabs[i], style: TextStyle(color: tab == i ? const Color(0xFFA975DB) : Colors.white)))),
            ])),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: page())),
      ])));
}

class Details extends StatefulWidget {
  final dynamic item;
  const Details(this.item, {super.key});
  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  dynamic meta;
  List streams = [];
  String note = '';

  @override
  void initState() {
    super.initState();
    meta = widget.item;
    getJson('$cine/meta/${meta['type']}/${meta['id']}.json').then((j) {
      if (mounted) setState(() => meta = j['meta']);
    }).catchError((_) {});
  }

  Future<void> find(String id) async {
    setState(() => note = 'جاري البحث...');
    final p = await SharedPreferences.getInstance();
    final out = [];
    for (final a in p.getStringList('addons') ?? <String>[]) {
      try {
        final base = a.replaceAll('/manifest.json', '');
        final j = await getJson('$base/stream/${meta['type']}/$id.json');
        out.addAll((j['streams'] as List).where((s) => s['url'] != null));
      } catch (e) {
        note = '';
      }
    }
    if (mounted) setState(() { streams = out; note = out.isEmpty ? 'ما فيه مصدر، أضف إضافة من الإعدادات' : ''; });
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    final m = jsonEncode({'id': meta['id'], 'type': meta['type'], 'name': meta['name'], 'poster': meta['poster']});
    await p.setStringList('library', {...?p.getStringList('library'), m}.toList());
    if (mounted) setState(() => note = 'انحفظ في مكتبتي');
  }

  @override
  Widget build(BuildContext context) {
    final List videos = meta['videos'] ?? [];
    return Scaffold(
        body: Container(
            decoration: BoxDecoration(image: meta['background'] == null ? null : DecorationImage(image: NetworkImage(meta['background']), fit: BoxFit.cover, colorFilter: const ColorFilter.mode(Color(0xCC0A0A0D), BlendMode.darken))),
            child: ListView(padding: const EdgeInsets.all(32), children: [
              Text(meta['name'] ?? '', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.bold)),
              Text('IMDb ${meta['imdbRating'] ?? '-'}   ${meta['releaseInfo'] ?? ''}'),
              const SizedBox(height: 12),
              Text(meta['description'] ?? '', textDirection: TextDirection.ltr),
              const SizedBox(height: 12),
              Wrap(spacing: 10, children: [
                if (meta['type'] == 'movie') FilledButton(autofocus: true, onPressed: () => find(meta['id']), child: const Text('تشغيل')),
                OutlinedButton(onPressed: save, child: const Text('حفظ')),
              ]),
              Text(note),
              for (final s in streams)
                Tile(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Player(Item(meta['name'], '', s['url'])))),
                    child: ListTile(title: Text('${s['name'] ?? 'مصدر'}'), subtitle: Text('${s['title'] ?? ''}'))),
              for (final v in videos)
                Tile(onTap: () => find(v['id']), child: ListTile(title: Text('موسم ${v['season']} - حلقة ${v['episode'] ?? v['number']}  ${v['name'] ?? v['title'] ?? ''}'))),
            ])));
  }
}

class Player extends StatefulWidget {
  final Item item;
  const Player(this.item, {super.key});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
  late VideoPlayerController video;

  @override
  void initState() {
    super.initState();
    video = VideoPlayerController.networkUrl(Uri.parse(widget.item.url));
    video.initialize().then((_) {
      if (mounted) { video.play(); setState(() {}); }
    }).catchError((_) {});
  }

  @override
  void dispose() {
    video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Center(
          child: video.value.isInitialized
              ? AspectRatio(aspectRatio: video.value.aspectRatio, child: VideoPlayer(video))
              : const CircularProgressIndicator()));
}
// END
