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
    setState(() => note = 'تمت الإضافة');
  }

  Future<void> search(String q) async {
    try {
      final e = Uri.encodeComponent(q);
      found = [...(await getJson('$cine/catalog/movie/top/search=$e.json'))['metas'], ...(await getJson('$cine/catalog/series/top/search=$e.json'))['metas']];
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

  Widget field(TextEditingController c, String title, String button, VoidCallback run) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 8),
        TextField(controller: c, textDirection: TextDirection.ltr, decoration: const InputDecoration(filled: true, border: OutlineInputBorder())),
        Tile(onTap: run, child: label(button)),
      ]));

  Widget page() {
    if (tab == 0) return ListView(children: [shelf(context, 'أفلام رائجة', movies), shelf(context, 'مسلسلات رائجة', series), Text(note)]);
    if (tab == 1) {
      return Column(children: [
        TextField(decoration: const InputDecoration(hintText: 'ابحث بالإنجليزي'), onSubmitted: search),
        Expanded(child: grid(found)),
      ]);
    }
    if (tab == 2) {
      if (live.isEmpty) return const Center(child: Text('أضف رابط IPTV من الإعدادات'));
      return ListView.builder(itemCount: live.length, itemBuilder: (c, n) => Tile(onTap: () => go(c, Player(live[n])), child: ListTile(title: Text(live[n].name), subtitle: Text(live[n].group))));
    }
    if (tab == 3) return grid(library);
    return Center(child: SizedBox(width: 560, child: ListView(children: [
      Padding(padding: const EdgeInsets.all(8), child: Text('اشتراكك ينتهي: ${widget.expires}')),
      field(iptv, 'اشتراك IPTV (M3U)', 'حفظ القنوات', loadLive),
      field(addon, 'إضافة مشغل (manifest.json)', 'إضافة', addAddon),
      Text(note),
    ])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: const Color(0xFF0A0A0D),
      body: SafeArea(child: Row(children: [
        SizedBox(width: 170, child: ListView(padding: const EdgeInsets.all(10), children: [
          const Text('Roi TV', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, color: purple, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          for (var i = 0; i < tabs.length; i++)
            Tile(
                onTap: () {
                  setState(() => tab = i);
                  if (i == 3) openLibrary();
                },
                child: Padding(padding: const EdgeInsets.all(12), child: Text(tabs[i], style: TextStyle(color: tab == i ? light : Colors.white)))),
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
  String? name, story;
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
      if (mounted) setState(() {});
      final f = await tmdb('find/${meta['id']}?external_source=imdb_id');
      final list = f[meta['type'] == 'movie' ? 'movie_results' : 'tv_results'] as List;
      if (list.isNotEmpty) {
        name = list[0]['title'] ?? list[0]['name'];
        story = list[0]['overview'];
        if (meta['type'] != 'movie') tvId = list[0]['id'];
      }
      if (mounted) setState(() {});
      pick(season);
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> pick(int s) async {
    setState(() => season = s);
    if (tvId == null) return;
    try {
      final j = await tmdb('tv/$tvId/season/$s');
      if (mounted) setState(() => arabic = {for (final e in j['episodes']) '$s:${e['episode_number']}': e['name']});
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> find(String id) async {
    setState(() => note = 'جاري البحث...');
    final p = await SharedPreferences.getInstance();
    final out = [];
    for (final a in p.getStringList('addons') ?? <String>[]) {
      try {
        final j = await getJson('${a.replaceAll('/manifest.json', '')}/stream/${meta['type']}/$id.json');
        out.addAll((j['streams'] as List).where((s) => s['url'] != null));
      } catch (e) {
        debugPrint('$e');
      }
    }
    if (!mounted) return;
    setState(() => note = out.isEmpty ? 'ما فيه مصدر، أضف إضافة من الإعدادات' : '');
    if (out.isEmpty) return;
    showDialog(context: context, builder: (c) => SimpleDialog(title: const Text('اختر المصدر'), children: [
          for (final s in out) Tile(onTap: () => go(c, Player(Item(meta['name'], '', s['url']))), child: label('${s['name'] ?? 'مصدر'}  ${s['title'] ?? ''}'))
        ]));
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
    final seasons = {for (final v in videos) if ((v['season'] ?? 0) > 0) v['season'] as int}.toList()..sort();
    return Scaffold(body: Stack(fit: StackFit.expand, children: [
      if (meta['background'] != null) Image.network(meta['background'], fit: BoxFit.cover),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0xF70A0A0D), Color(0xCC0A0A0D), Color(0x330A0A0D)]))),
      ListView(padding: const EdgeInsets.fromLTRB(48, 60, 48, 30), children: [
        Text(name ?? meta['name'] ?? '', style: const TextStyle(fontSize: 52, fontWeight: FontWeight.bold)),
        Wrap(children: [
          if (meta['type'] == 'movie') Tile(onTap: () => find(meta['id']), child: label('▶ تشغيل')),
          Tile(onTap: save, child: label('+ مكتبتي')),
        ]),
        Text('IMDb ${meta['imdbRating'] ?? '-'}    ${meta['releaseInfo'] ?? ''}    ${meta['runtime'] ?? ''}', style: const TextStyle(color: light, fontSize: 18)),
        const SizedBox(height: 10),
        Align(alignment: AlignmentDirectional.centerStart, child: SizedBox(width: 620, child: Text((story ?? '').isNotEmpty ? story! : meta['description'] ?? '', style: const TextStyle(fontSize: 17, height: 1.6)))),
        Text(note),
        Wrap(children: [for (final s in seasons) Tile(onTap: () => pick(s), child: label(s == season ? '● الموسم $s' : 'الموسم $s'))]),
        Wrap(children: [
          for (final v in videos.where((v) => v['season'] == season))
            SizedBox(width: 230, child: Tile(onTap: () => find(v['id']), child: Column(children: [
              SizedBox(height: 120, child: picture(v['thumbnail'], '')),
              Padding(padding: const EdgeInsets.all(8), child: Text('${v['episode']}. ${arabic['$season:${v['episode']}'] ?? v['name'] ?? v['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]))),
        ]),
      ]),
    ]));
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
  Widget build(BuildContext context) => Scaffold(body: Center(child: video.value.isInitialized ? AspectRatio(aspectRatio: video.value.aspectRatio, child: VideoPlayer(video)) : const CircularProgressIndicator()));
}
// END
