import 'package:flutter/material.dart';
import 'core.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NibrasApp());
}

class NibrasApp extends StatefulWidget {
  const NibrasApp({super.key});
  @override
  State<NibrasApp> createState() => _NibrasAppState();
}

class _NibrasAppState extends State<NibrasApp> {
  final NibrasState s = NibrasState();
  String? chatId;
  Dialect? filterD;
  String q = '';

  @override
  void initState() { super.initState(); s.init(); }
  @override
  void dispose() { s.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (_, __) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'نِبراس AI',
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0C0C14),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8B5CF6), brightness: Brightness.dark),
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: !s.ready
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : Scaffold(
                appBar: (s.tab == 0 || s.tab == 1) ? null : AppBar(
                  title: const Text('نِبراس AI', style: TextStyle(fontWeight: FontWeight.bold)),
                  actions: [
                    IconButton(icon: const Icon(Icons.volume_up_rounded), onPressed: () => _openAudio(context)),
                    IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => _openNotifs(context)),
                  ],
                ),
                body: SafeArea(child: IndexedStack(index: s.tab, children: [_feed(), _live(), _discover(), _chat(), _profile()])),
                bottomNavigationBar: NavigationBar(
                  backgroundColor: const Color(0xFF0A0A12),
                  selectedIndex: s.tab,
                  onDestinationSelected: s.setTab,
                  destinations: const [
                    NavigationDestination(icon: Icon(Icons.play_circle_outline), label: 'الرئيسية'),
                    NavigationDestination(icon: Icon(Icons.live_tv_outlined), label: 'البث'),
                    NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'اكتشف'),
                    NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'الرسائل'),
                    NavigationDestination(icon: Icon(Icons.person_outline), label: 'حسابي'),
                  ],
                ),
              ),
      ),
    ),
  );

  Widget _avatar(AiCharacter c, double size) {
    final sp = s.audio.speakCharId == c.id && s.audio.speaking;
    return Container(
      width: size, height: size, padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: sp ? [const Color(0xFF25F4EE), const Color(0xFFFE2C55), const Color(0xFFFACC15)] : [c.col1, c.col2]),
      ),
      child: Container(
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF141422)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(c.emoji, style: TextStyle(fontSize: size * 0.36)),
          const SizedBox(height: 3),
          Container(width: size * 0.22, height: sp ? 9 : 3, decoration: BoxDecoration(color: sp ? const Color(0xFF25F4EE) : Colors.white24, borderRadius: BorderRadius.circular(8))),
        ]),
      ),
    );
  }

  Widget _feed() => PageView.builder(
    scrollDirection: Axis.vertical,
    itemCount: kSeedVideos.length,
    itemBuilder: (ctx, i) {
      final v = kSeedVideos[i];
      final c = s.byId(v.charId) ?? s.chars.first;
      final isLiked = s.liked.contains(v.id), isSaved = s.saved.contains(v.id);
      return Container(
        decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(v.c1), const Color(0xFF090912), Color(v.c2)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Stack(children: [
          Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            GestureDetector(onTap: () => s.audio.say(v.caption, c: c, emo: VoiceEmotion.joy, cut: true), child: _avatar(c, 128)),
            const SizedBox(height: 14),
            Text('${v.emoji} ${v.title}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton.icon(onPressed: () => s.audio.say(v.caption, c: c, emo: VoiceEmotion.joy, cut: true), icon: const Icon(Icons.volume_up, color: Color(0xFF25F4EE)), label: const Text('اسمع بصوت الشخصية', style: TextStyle(color: Color(0xFF25F4EE)))),
          ])),
          Positioned(top: 14, left: 14, child: Chip(label: Text('👁 ${(v.views / 1000).toStringAsFixed(1)}K • AI'))),
          Positioned(left: 12, bottom: 24, child: Column(children: [
            IconButton(iconSize: 32, onPressed: () => s.toggleLike(v.id), icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: isLiked ? const Color(0xFFFE2C55) : Colors.white)),
            Text('${v.likes + (isLiked ? 1 : 0)}', style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 10),
            IconButton(iconSize: 30, onPressed: () => _openComments(ctx, v), icon: const Icon(Icons.chat_bubble_rounded)),
            Text('${v.comments.length + (s.extraComments[v.id]?.length ?? 0)}', style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 10),
            IconButton(iconSize: 30, onPressed: () => s.toggleSave(v.id), icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border, color: isSaved ? Colors.amberAccent : Colors.white)),
            IconButton(iconSize: 30, onPressed: () => _openGifts(ctx, target: c), icon: const Icon(Icons.card_giftcard, color: Color(0xFF25F4EE))),
          ])),
          Positioned(right: 16, left: 82, bottom: 24, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${c.name} • ${c.dialect.ar}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            Text(v.caption, style: const TextStyle(fontSize: 13.5)),
            const SizedBox(height: 4),
            Text(v.tags, style: const TextStyle(color: Color(0xFF25F4EE), fontSize: 12)),
          ])),
        ]),
      );
    },
  );

  Widget _live() {
    final h = s.host, cCtrl = TextEditingController();
    return Container(
      decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(0, -0.35), radius: 1.0, colors: [h.col1.withValues(alpha: 0.55), const Color(0xFF0A0A14), Colors.black])),
      child: Stack(children: [
        Positioned.fill(bottom: 240, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (s.audio.subtitle.isNotEmpty)
            Container(margin: const EdgeInsets.symmetric(horizontal: 22, vertical: 8), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(16)), child: Text(s.audio.subtitle, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12.5))),
          _avatar(h, 118),
          const SizedBox(height: 8),
          Text('${h.name} • مضيف AI', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 6),
          ActionChip(avatar: const Icon(Icons.theater_comedy, size: 16), label: const Text('سوالف مضحكة'), onPressed: s.comedyBanter),
        ])),
        Positioned(top: 10, right: 10, left: 10, child: Row(children: [
          Chip(avatar: Text(h.emoji), label: Text('${h.name} • LIVE')),
          const Spacer(),
          ActionChip(label: const Text('🏆 الداعمون'), onPressed: () => _openDonors(context)),
          const SizedBox(width: 6),
          Chip(label: Text('👁 ${s.viewers}')),
        ])),
        if (s.giftAnim != null)
          Positioned(top: 64, right: 16, left: 16, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(s.giftAnim!.color), const Color(0xFFFE2C55)]), borderRadius: BorderRadius.circular(18)), child: Center(child: Text('${s.giftAnim!.emoji} ${s.userName} أرسل ${s.giftAnim!.name}!', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))))),
        Positioned(right: 12, left: 12, bottom: 64, height: 170, child: ListView.builder(
          reverse: true,
          itemCount: s.liveChat.length,
          itemBuilder: (_, i) {
            final m = s.liveChat[s.liveChat.length - 1 - i];
            return Align(alignment: Alignment.centerRight, child: Container(margin: const EdgeInsets.symmetric(vertical: 2), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: m['g'] == true ? Colors.amber.withValues(alpha: 0.35) : Colors.black45, borderRadius: BorderRadius.circular(14)), child: Text('${m['n']}: ${m['t']}', style: const TextStyle(fontSize: 12.5))));
          },
        )),
        Positioned(right: 10, left: 10, bottom: 10, child: Row(children: [
          Expanded(child: TextField(controller: cCtrl, onSubmitted: (v) { s.sendLive(v); cCtrl.clear(); }, decoration: const InputDecoration(hintText: 'أضف تعليقاً في البث...', filled: true, fillColor: Colors.black54, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24)))))),
          const SizedBox(width: 6),
          IconButton.filled(onPressed: () { s.sendLive(cCtrl.text); cCtrl.clear(); }, icon: const Icon(Icons.send_rounded)),
          const SizedBox(width: 6),
          FloatingActionButton.small(onPressed: () => _openGifts(context), backgroundColor: const Color(0xFFFE2C55), child: const Text('🎁', style: TextStyle(fontSize: 20))),
        ])),
      ]),
    );
  }

  Widget _discover() {
    final list = s.chars.where((c) => (filterD == null || c.dialect == filterD) && (q.isEmpty || c.name.contains(q) || c.category.contains(q))).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'ابحث عن شخصية AI...', prefixIcon: Icon(Icons.search), filled: true, fillColor: Color(0xFF1A1A2B), border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(18)), borderSide: BorderSide.none))),
      const SizedBox(height: 10),
      Wrap(spacing: 6, children: [
        ChoiceChip(label: const Text('الكل'), selected: filterD == null, onSelected: (_) => setState(() => filterD = null)),
        ...Dialect.values.map((d) => ChoiceChip(label: Text(d.ar), selected: filterD == d, onSelected: (_) => setState(() => filterD = d))),
      ]),
      const SizedBox(height: 10),
      ...list.map((c) => Card(color: const Color(0xFF181828), child: ListTile(
        leading: CircleAvatar(backgroundColor: c.col1, child: Text(c.emoji)),
        title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${c.category} • ${c.dialect.ar} • AI'),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF25F4EE)), onPressed: () => s.audio.say(c.sample.isNotEmpty ? c.sample : c.bio, c: c, emo: VoiceEmotion.joy, cut: true)),
          FilledButton(onPressed: () { setState(() => chatId = c.id); s.setTab(3); }, child: const Text('راسل')),
        ]),
      ))),
    ]);
  }

  Widget _chat() {
    if (chatId == null) {
      return ListView(padding: const EdgeInsets.all(14), children: [
        const Text('الرسائل الخاصة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...s.chars.map((c) => Card(color: const Color(0xFF181828), child: ListTile(
          leading: CircleAvatar(backgroundColor: c.col1, child: Text(c.emoji)),
          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text((s.chats[c.id]?.isNotEmpty ?? false) ? s.chats[c.id]!.last.text : 'ابدأ محادثة صوتية ونصية...', maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => setState(() => chatId = c.id),
        ))),
      ]);
    }
    final c = s.byId(chatId!) ?? s.chars.first;
    final msgs = s.chats[c.id] ?? const [];
    final mCtrl = TextEditingController();
    return Column(children: [
      Container(color: const Color(0xFF161625), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), child: Row(children: [
        IconButton(onPressed: () => setState(() => chatId = null), icon: const Icon(Icons.arrow_forward_rounded)),
        CircleAvatar(backgroundColor: c.col1, child: Text(c.emoji)),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(s.typing[c.id] == true ? 'يكتب الآن...' : 'ذكاء اصطناعي • ${c.dialect.ar}', style: const TextStyle(fontSize: 11, color: Color(0xFF25F4EE))),
        ])),
        if (s.audio.speaking) IconButton(onPressed: s.audio.togglePause, icon: Icon(s.audio.paused ? Icons.play_arrow : Icons.pause)),
        if (s.audio.speaking) IconButton(onPressed: s.audio.stop, icon: const Icon(Icons.stop_circle_outlined, color: Colors.redAccent)),
      ])),
      Expanded(child: ListView.builder(padding: const EdgeInsets.all(12), itemCount: msgs.length, itemBuilder: (_, i) {
        final m = msgs[i];
        return Align(alignment: m.isUser ? Alignment.centerLeft : Alignment.centerRight, child: Container(
          constraints: const BoxConstraints(maxWidth: 280), margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: m.isUser ? const Color(0xFF7C3AED) : const Color(0xFF1F1F33), borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (m.sticker != null) Text(m.sticker!, style: const TextStyle(fontSize: 38)) else Text(m.text),
            if (!m.isUser) TextButton.icon(style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 26)), onPressed: () => s.audio.say(m.text, c: c, msgId: m.id, emo: m.emo, cut: true), icon: const Icon(Icons.volume_up, size: 15, color: Color(0xFF25F4EE)), label: const Text('استمع', style: TextStyle(fontSize: 11, color: Color(0xFF25F4EE)))),
          ]),
        ));
      })),
      SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: kStickers.map((st) => Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ActionChip(label: Text(st), onPressed: () => s.sendDm(c.id, '', sticker: st)))).toList())),
      Padding(padding: const EdgeInsets.all(10), child: Row(children: [
        Expanded(child: TextField(controller: mCtrl, onSubmitted: (v) { s.sendDm(c.id, v); mCtrl.clear(); }, decoration: const InputDecoration(hintText: 'اكتب رسالة...', filled: true, fillColor: Color(0xFF1A1A2B), border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24)), borderSide: BorderSide.none)))),
        const SizedBox(width: 8),
        IconButton.filled(onPressed: () { s.sendDm(c.id, mCtrl.text); mCtrl.clear(); }, icon: const Icon(Icons.send_rounded)),
      ])),
    ]);
  }

  Widget _profile() => ListView(padding: const EdgeInsets.all(16), children: [
    Center(child: Column(children: [
      const CircleAvatar(radius: 42, backgroundColor: Color(0xFF7C3AED), child: Text('👑', style: TextStyle(fontSize: 36))),
      const SizedBox(height: 8), Text(s.userName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      Text('النقاط الافتراضية: ${s.points}', style: const TextStyle(color: Colors.amberAccent)),
    ])),
    const SizedBox(height: 14),
    Row(children: [
      Expanded(child: FilledButton.icon(onPressed: () => _editProfile(context), icon: const Icon(Icons.edit), label: const Text('تعديل الحساب'))),
      const SizedBox(width: 8),
      Expanded(child: OutlinedButton.icon(onPressed: () => s.addPts(50000), icon: const Icon(Icons.add), label: const Text('+50K نقطة'))),
    ]),
    const SizedBox(height: 12),
    Card(color: const Color(0xFF181828), child: Column(children: [
      ListTile(leading: const Icon(Icons.graphic_eq, color: Color(0xFF25F4EE)), title: const Text('إعدادات الصوت والمؤثرات'), trailing: const Icon(Icons.chevron_left), onTap: () => _openAudio(context)),
      const Divider(height: 1),
      ListTile(leading: const Icon(Icons.admin_panel_settings, color: Colors.amberAccent), title: const Text('لوحة إدارة الشخصيات'), trailing: const Icon(Icons.chevron_left), onTap: () => _openAdmin(context)),
    ])),
    const SizedBox(height: 14),
    const Text('سجل الهدايا الافتراضية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    ...s.giftLog.take(10).map((g) => Card(color: const Color(0xFF181828), child: ListTile(leading: Text(g['e'].toString(), style: const TextStyle(fontSize: 24)), title: Text('${g['n']} ← ${g['to']}'), trailing: Text('-${g['p']}')))),
  ]);

  void _openGifts(BuildContext ctx, {AiCharacter? target}) {
    s.audio.sfx('gift_box');
    showModalBottomSheet<void>(context: ctx, backgroundColor: const Color(0xFF171726), builder: (b) => Directionality(textDirection: TextDirection.rtl, child: Padding(padding: const EdgeInsets.all(16), child: Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: kGifts.map((g) => ActionChip(avatar: Text(g.emoji), label: Text('${g.name} (${g.pts})'), onPressed: () { Navigator.pop(b); s.sendGift(g, target: target); })).toList()))));
  }

  void _openComments(BuildContext ctx, VideoPost v) {
    final c = TextEditingController();
    showModalBottomSheet<void>(context: ctx, backgroundColor: const Color(0xFF161625), builder: (_) => Directionality(textDirection: TextDirection.rtl, child: Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      ...[...v.comments, ...(s.extraComments[v.id] ?? const [])].map((e) => ListTile(dense: true, title: Text(e))),
      Row(children: [Expanded(child: TextField(controller: c, decoration: const InputDecoration(hintText: 'أضف تعليقاً...'))), IconButton(icon: const Icon(Icons.send), onPressed: () { s.addComment(v.id, c.text); Navigator.pop(ctx); })]),
    ]))));
  }

  void _openDonors(BuildContext ctx) => showModalBottomSheet<void>(context: ctx, backgroundColor: const Color(0xFF171726), builder: (_) => Directionality(textDirection: TextDirection.rtl, child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
    const Text('لوحة ترتيب الداعمين', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    ...s.topDonors.map((d) => ListTile(title: Text(d['n'].toString()), trailing: Text('${d['p']} نقطة', style: const TextStyle(color: Colors.amberAccent)))),
  ])));

  void _openNotifs(BuildContext ctx) => showModalBottomSheet<void>(context: ctx, backgroundColor: const Color(0xFF171726), builder: (_) => Directionality(textDirection: TextDirection.rtl, child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: s.notifs.map((n) => ListTile(title: Text(n, style: const TextStyle(fontSize: 13)))).toList())));

  void _editProfile(BuildContext ctx) {
    final nc = TextEditingController(text: s.userName), sc = TextEditingController(text: s.serverUrl);
    showDialog<void>(context: ctx, builder: (d) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
      title: const Text('تعديل الحساب والخادم'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nc, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
        TextField(controller: sc, decoration: const InputDecoration(labelText: 'رابط خادم Gemini الآمن (اختياري)')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')), FilledButton(onPressed: () { s.saveProfile(nc.text.trim().isEmpty ? s.userName : nc.text.trim(), sc.text.trim()); Navigator.pop(d); }, child: const Text('حفظ'))],
    )));
  }

  void _openAudio(BuildContext ctx) => showModalBottomSheet<void>(context: ctx, isScrollControlled: true, backgroundColor: const Color(0xFF171726), builder: (_) => ListenableBuilder(listenable: s, builder: (__, ___) => Directionality(textDirection: TextDirection.rtl, child: Padding(padding: const EdgeInsets.all(18), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Text('إعدادات الصوت والمؤثرات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    SwitchListTile(title: const Text('تشغيل الأصوات'), value: s.audio.enabled, onChanged: (v) { s.audio.enabled = v; s.audio.applyPrefs(); }),
    SwitchListTile(title: const Text('كتم الموسيقى فقط'), value: s.audio.muteMusic, onChanged: (v) { s.audio.muteMusic = v; s.audio.applyPrefs(); }),
    SwitchListTile(title: const Text('تشغيل تلقائي لردود الصوت'), value: s.audio.autoPlay, onChanged: (v) { s.audio.autoPlay = v; s.audio.applyPrefs(); }),
    Slider(value: s.audio.voiceVol, onChanged: (v) { s.audio.voiceVol = v; s.audio.applyPrefs(); }),
    FilledButton.icon(onPressed: () { s.audio.sfx('notify'); s.audio.say('أهلاً بك في نِبراس AI! هذا اختبار لنظام الصوت العربي.', emo: VoiceEmotion.joy, cut: true); }, icon: const Icon(Icons.volume_up), label: const Text('اختبار الصوت والمؤثرات')),
  ])))));

  void _openAdmin(BuildContext ctx) {
    final nc = TextEditingController(), bc = TextEditingController();
    showModalBottomSheet<void>(context: ctx, isScrollControlled: true, backgroundColor: const Color(0xFF171726), builder: (b) => Directionality(textDirection: TextDirection.rtl, child: Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('لوحة الإدارة — إضافة شخصية AI', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      TextField(controller: nc, decoration: const InputDecoration(labelText: 'اسم الشخصية')),
      TextField(controller: bc, decoration: const InputDecoration(labelText: 'السيرة الذاتية')),
      const SizedBox(height: 10),
      FilledButton(onPressed: () {
        if (nc.text.trim().isEmpty) return;
        s.addCustomChar(AiCharacter(id: 'c_${DateTime.now().millisecondsSinceEpoch}', name: '${nc.text.trim()} AI', bio: bc.text.trim(), category: 'مخصصة', emoji: '🌸', dialect: Dialect.iraqi, gender: VoiceGender.female, c1: 0xFF7C3AED, c2: 0xFF06B6D4, isCustom: true));
        Navigator.pop(b);
      }, child: const Text('إضافة الشخصية')),
    ]))));
  }
}
