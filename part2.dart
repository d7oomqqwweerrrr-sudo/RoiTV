class Home extends StatefulWidget {
  final List<Item> items;
  final String expires;
  const Home(this.items, this.expires, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const tabs = {'search': 'البحث', 'movie': 'الأفلام', 'series': 'المسلسلات', 'live': 'البث المباشر', 'settings': 'الإعدادات'};
  String tab = 'live', query = '';

  @override
  Widget build(BuildContext context) {
    final list = widget.items.where((i) => tab == 'search' ? query.isNotEmpty && i.name.toLowerCase().contains(query) : i.type == tab).toList();
    return Scaffold(body: SafeArea(child: Column(children: [
      SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            const Text('Roi  ', style: TextStyle(fontSize: 28, color: purple)),
            for (final t in tabs.entries)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ChoiceChip(label: Text(t.value), selected: tab == t.key, onSelected: (_) => setState(() => tab = t.key))),
          ])),
      if (tab == 'search') TextField(decoration: const InputDecoration(hintText: 'اكتب اسم العمل أو القناة'), onChanged: (v) => setState(() => query = v.toLowerCase())),
      Expanded(
          child: tab == 'settings'
              ? Center(child: Text('اشتراكك ينتهي: ${widget.expires}', style: const TextStyle(fontSize: 22)))
              : list.isEmpty
                  ? const Center(child: Text('لا يوجد محتوى'))
                  : ListView.builder(itemCount: list.length, itemBuilder: (c, n) => ListTile(title: Text(list[n].name), subtitle: Text(list[n].group), onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => Player(list[n])))))),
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
  int tries = 0;

  @override
  void initState() {
    super.initState();
    start();
  }

  void start() {
    video = VideoPlayerController.networkUrl(Uri.parse(widget.item.url));
    video.addListener(watch);
    video.initialize().then((_) {
      if (mounted) { video.play(); setState(() {}); }
    }).catchError((_) {});
  }

  void watch() {
    if (!video.value.hasError || tries >= 5) return;
    tries++;
    video.removeListener(watch);
    final old = video;
    Future.delayed(const Duration(seconds: 3), () {
      old.dispose();
      if (mounted) setState(start);
    });
  }

  @override
  void dispose() {
    video.removeListener(watch);
    video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: video.value.isInitialized ? AspectRatio(aspectRatio: video.value.aspectRatio, child: VideoPlayer(video)) : const CircularProgressIndicator()));
}
