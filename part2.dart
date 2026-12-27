const cine = 'https://v3-cinemeta.strem.io';
const tmdbKey = String.fromEnvironment('TMDB');
const panel = Color(0xFF16161D);
const light = Color(0xFFA975DB);
const bg = Color(0xFF0A0A0D);

Future<dynamic> getJson(String u) async => jsonDecode(utf8.decode((await http.get(Uri.parse(u)).timeout(const Duration(seconds: 30))).bodyBytes));
Future<dynamic> tmdb(String path) => getJson('https://api.themoviedb.org/3/$path${path.contains('?') ? '&' : '?'}language=ar&api_key=$tmdbKey');
void go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

class Tile extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color fill;
  const Tile({required this.child, required this.onTap, this.fill = panel, super.key});
  @override
  State<Tile> createState() => _TileState();
}

class _TileState extends State<Tile> {
  bool on = false;
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(30),
      onFocusChange: (v) => setState(() => on = v),
      child: Container(margin: const EdgeInsets.all(4), decoration: BoxDecoration(color: widget.fill, borderRadius: BorderRadius.circular(16), border: Border.all(width: 3, color: on ? light : Colors.transparent)), child: widget.child));
}

Widget label(String t) => Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8), child: Text(t, style: const TextStyle(fontSize: 15)));
Widget picture(String? u, String alt) => ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(u ?? '', fit: BoxFit.cover, width: double.infinity, height: double.infinity, errorBuilder: (a, b, c) => Center(child: Text(alt))));

Widget card(BuildContext c, dynamic m, [int? n]) => SizedBox(
    width: 140,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
          height: 195,
          child: Tile(
              onTap: () => go(c, Details(m)),
              child: Stack(fit: StackFit.expand, children: [
                picture(m['poster'], m['name'] ?? ''),
                if (n != null) Positioned(bottom: 0, right: 6, child: Text('$n', style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w900, shadows: [Shadow(color: purple, blurRadius: 12)]))),
              ]))),
      Text(m['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
      Text('★ ${m['imdbRating'] ?? '-'}   ${m['releaseInfo'] ?? ''}', style: const TextStyle(fontSize: 12, color: Color(0xFFF5C518))),
    ]));

Widget shelf(BuildContext c, String title, List list, {bool ranked = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      SizedBox(height: 245, child: ListView(scrollDirection: Axis.horizontal, children: [
        for (var i = 0; i < list.length && (!ranked || i < 10); i++) card(c, list[i], ranked ? i + 1 : null)
      ])),
    ]));

class Home extends StatefulWidget {
  final List<Item> items;
  final String expires;
  const Home(this.items, this.expires, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 1;
  List movies = [], series = [], found = [], library = [];
  List<Item> live = [];
  String note = '';
  String? heroName, heroStory;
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
      if (mounted) setState(() {});
      final f = await tmdb('find/${movies.first['id']}?external_source=imdb_id');
      heroName = f['movie_results'][0]['title'];
      heroStory = f['movie_results'][0]['overview'];
    } catch (e) {
      debugPrint('$e');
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

  Future<void> openTab(int i) async {
    setState(() => tab = i);
    if (i != 5) return;
    final p = await SharedPreferences.getInstance();
    library = [for (final s in p.getStringList('library') ?? []) jsonDecode(s)];
    if (mounted) setState(() {});
  }

  Widget tabButton(int i, String t) => Tile(onTap: () => openTab(i), fill: tab == i ? purple : panel, child: label(t));

  Widget grid(List list) => GridView.extent(padding: const EdgeInsets.all(20), maxCrossAxisExtent: 150, childAspectRatio: 0.55, children: [for (final m in list) card(context, m)]);

  Widget hero() {
    if (movies.isEmpty) return const SizedBox(height: 260, child: Center(child: CircularProgressIndicator()));
    final m = movies.first;
    return SizedBox(height: 310, child: Stack(fit: StackFit.expand, children: [
      if (m['background'] != null || m['poster'] != null) Image.network(m['background'] ?? m['poster'], fit: BoxFit.cover),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [bg, Color(0x990A0A0D), Color(0x110A0A0D)]))),
      Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(heroName ?? m['name'] ?? '', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
        Text('★ ${m['imdbRating'] ?? '-'}   ${m['releaseInfo'] ?? ''}', style: const TextStyle(color: Color(0xFFF5C518))),
        SizedBox(width: 460, child: Text(heroStory ?? m['description'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis)),
        Tile(onTap: () => go(context, Details(m)), fill: purple, child: label('▶ شاهد الآن')),
      ])),
    ]));
  }

  Widget field(TextEditingController c, String title, VoidCallback run) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title),
        TextField(controller: c, textDirection: TextDirection.ltr, decoration: const InputDecoration(filled: true, border: OutlineInputBorder())),
        Tile(onTap: run, child: label('حفظ')),
        const SizedBox(height: 14),
      ]);

  Widget page() {
    if (tab == 0) {
      return Column(children: [
        SizedBox(width: 500, child: TextField(decoration: const InputDecoration(hintText: 'ابحث بالإنجليزي', filled: true), onSubmitted: search)),
        Expanded(child: grid(found)),
      ]);
    }
    if (tab == 1) return ListView(children: [hero(), shelf(context, 'أفضل 10 أفلام', movies, ranked: true), shelf(context, 'مسلسلات رائجة', series)]);
    if (tab == 2) return grid(movies);
    if (tab == 3) return grid(series);
    if (tab == 4) {
      if (live.isEmpty) return const Center(child: Text('أضف رابط IPTV من الإعدادات'));
      return ListView.builder(itemCount: live.length, itemBuilder: (c, n) => Tile(onTap: () => go(c, Player(live[n])), child: ListTile(title: Text(live[n].name), subtitle: Text(live[n].group))));
    }
    if (tab == 5) return grid(library);
    return Center(child: SizedBox(width: 540, child: ListView(padding: const EdgeInsets.all(16), children: [
      Text('اشتراكك ينتهي: ${widget.expires}'),
      const SizedBox(height: 14),
      field(iptv, 'اشتراك IPTV (M3U)', loadLive),
      field(addon, 'إضافة مشغل (manifest.json)', addAddon),
      Text(note),
    ])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: bg,
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), child: Row(children: [
          Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFEEE8FA), borderRadius: BorderRadius.circular(10)), child: const Text('Roi', style: TextStyle(color: Color(0xFF7052A8), fontStyle: FontStyle.italic, fontFamily: 'serif', fontWeight: FontWeight.bold))),
          const SizedBox(width: 8),
          const Text('Roi TV', style: TextStyle(fontSize: 17, color: light, fontWeight: FontWeight.bold)),
          Expanded(child: Center(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            tabButton(0, 'البحث'), tabButton(1, 'الرئيسية'), tabButton(2, 'الأفلام'), tabButton(3, 'المسلسلات'), tabButton(4, 'البث المباشر'),
          ])))),
          tabButton(5, 'مكتبتي'),
          tabButton(6, 'الإعدادات'),
        ])),
        Expanded(child: page()),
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
  String note = '';
  String? name, story;
  int season = 1;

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
      }
      if (mounted) setState(() {});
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
    final m = jsonEncode({'id': meta['id'], 'type': meta['type'], 'name': meta['name'], 'poster': meta['poster'], 'imdbRating': meta['imdbRating']});
    await p.setStringList('library', {...?p.getStringList('library'), m}.toList());
    if (mounted) setState(() => note = 'انحفظ في مكتبتي');
  }

  @override
  Widget build(BuildContext context) {
    final List videos = meta['videos'] ?? [];
    final seasons = {for (final v in videos) if ((v['season'] ?? 0) > 0) v['season'] as int}.toList()..sort();
    return Scaffold(backgroundColor: bg, body: Stack(fit: StackFit.expand, children: [
      if (meta['background'] != null) Image.network(meta['background'], fit: BoxFit.cover),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0xF70A0A0D), Color(0xCC0A0A0D), Color(0x330A0A0D)]))),
      ListView(padding: const EdgeInsets.fromLTRB(48, 60, 48, 30), children: [
        Text(name ?? meta['name'] ?? '', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
        Text('★ ${meta['imdbRating'] ?? '-'}    ${meta['releaseInfo'] ?? ''}    ${meta['runtime'] ?? ''}', style: const TextStyle(color: Color(0xFFF5C518), fontSize: 18)),
        Wrap(children: [
          if (meta['type'] == 'movie') Tile(onTap: () => find(meta['id']), fill: purple, child: label('▶ تشغيل')),
          Tile(onTap: save, child: label('+ مكتبتي')),
        ]),
        Align(alignment: AlignmentDirectional.centerStart, child: SizedBox(width: 620, child: Text((story ?? '').isNotEmpty ? story! : meta['description'] ?? '', style: const TextStyle(fontSize: 17, height: 1.6)))),
        Text(note),
        Wrap(children: [for (final s in seasons) Tile(onTap: () => setState(() => season = s), fill: s == season ? purple : panel, child: label('الموسم $s'))]),
        Wrap(children: [
          for (final v in videos.where((v) => v['season'] == season))
            SizedBox(width: 230, child: Tile(onTap: () => find(v['id']), child: Column(children: [
              SizedBox(height: 120, child: picture(v['thumbnail'], '')),
              Padding(padding: const EdgeInsets.all(8), child: Text('${v['episode']}. ${v['name'] ?? v['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis)),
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
