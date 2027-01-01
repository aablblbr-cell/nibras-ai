import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum Dialect { iraqi, gulf, fusha }
enum VoiceGender { female, male }
enum VoiceEmotion { calm, joy, hype, surprise, joke }

extension DialectX on Dialect {
  String get ar => this == Dialect.iraqi ? 'عراقي' : this == Dialect.gulf ? 'خليجي' : 'فصحى';
  String get locale => this == Dialect.iraqi ? 'ar-IQ' : this == Dialect.gulf ? 'ar-SA' : 'ar';
}

class AiCharacter {
  final String id, name, bio, category, emoji, prompt;
  final Dialect dialect;
  final VoiceGender gender;
  final int c1, c2, followers, likes;
  final double pitch, rate;
  final bool isLive, isCustom;
  final String sample;
  const AiCharacter({
    required this.id, required this.name, required this.bio, required this.category,
    required this.emoji, required this.dialect, required this.gender,
    required this.c1, required this.c2, this.prompt = '', this.pitch = 1.0,
    this.rate = 0.5, this.followers = 15000, this.likes = 92000,
    this.isLive = false, this.isCustom = false, this.sample = '',
  });
  Color get col1 => Color(c1);
  Color get col2 => Color(c2);
  AiCharacter copyWith({bool? isLive}) => AiCharacter(
    id: id, name: name, bio: bio, category: category, emoji: emoji,
    dialect: dialect, gender: gender, c1: c1, c2: c2, prompt: prompt,
    pitch: pitch, rate: rate, followers: followers, likes: likes,
    isLive: isLive ?? this.isLive, isCustom: isCustom, sample: sample,
  );
  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'bio': bio, 'category': category, 'emoji': emoji,
    'dialect': dialect.name, 'gender': gender.name, 'c1': c1, 'c2': c2,
    'prompt': prompt, 'pitch': pitch, 'rate': rate, 'isLive': isLive, 'sample': sample,
  };
  factory AiCharacter.fromJson(Map<String, dynamic> j) => AiCharacter(
    id: j['id'].toString(), name: j['name'].toString(), bio: (j['bio'] ?? '').toString(),
    category: (j['category'] ?? 'ترفيه').toString(), emoji: (j['emoji'] ?? '✨').toString(),
    dialect: Dialect.values.firstWhere((d) => d.name == j['dialect'], orElse: () => Dialect.iraqi),
    gender: VoiceGender.values.firstWhere((g) => g.name == j['gender'], orElse: () => VoiceGender.female),
    c1: (j['c1'] ?? 0xFF7C3AED) as int, c2: (j['c2'] ?? 0xFF06B6D4) as int,
    prompt: (j['prompt'] ?? '').toString(), pitch: ((j['pitch'] ?? 1.0) as num).toDouble(),
    rate: ((j['rate'] ?? 0.5) as num).toDouble(), isLive: (j['isLive'] ?? false) as bool,
    isCustom: true, sample: (j['sample'] ?? '').toString(),
  );
}

class VideoPost {
  final String id, charId, title, caption, tags, emoji;
  final int views, likes, shares, c1, c2;
  final List<String> comments;
  const VideoPost({
    required this.id, required this.charId, required this.title, required this.caption,
    required this.tags, required this.emoji, required this.views, required this.likes,
    required this.shares, required this.c1, required this.c2, required this.comments,
  });
}

class ChatMsg {
  final String id, sender, text;
  final String? sticker;
  final VoiceEmotion emo;
  ChatMsg({required this.id, required this.sender, required this.text, this.sticker, this.emo = VoiceEmotion.calm});
  bool get isUser => sender == 'user';
}

class GiftItem {
  final String id, name, emoji;
  final int pts, color;
  final bool special;
  const GiftItem(this.id, this.name, this.emoji, this.pts, this.color, {this.special = false});
}

const kGifts = [
  GiftItem('heart', 'قلب', '❤️', 10, 0xFFFE2C55),
  GiftItem('rose', 'وردة', '🌹', 50, 0xFFEC4899),
  GiftItem('star', 'نجمة', '⭐', 150, 0xFFFACC15),
  GiftItem('crown', 'تاج', '👑', 500, 0xFFF59E0B, special: true),
  GiftItem('car', 'سيارة', '🏎️', 1500, 0xFF06B6D4, special: true),
  GiftItem('rocket', 'صاروخ', '🚀', 7500, 0xFF8B5CF6, special: true),
  GiftItem('diamond', 'ألماس', '💎', 15000, 0xFF25F4EE, special: true),
];

const kStickers = ['😂', '🔥', '👑', '❤️', '🦁', '🌹', '👏', '😮'];

const kSeedChars = [
  AiCharacter(id: 'zahraa', name: 'زهراء AI', bio: 'شخصية ذكاء اصطناعي عراقية مرحة لسوالف المساء.', category: 'سوالف', emoji: '✨', dialect: Dialect.iraqi, gender: VoiceGender.female, c1: 0xFF9333EA, c2: 0xFFFE2C55, pitch: 1.15, isLive: true, followers: 48200, likes: 392000, sample: 'هلا وغلا منورين البث يا أروع جماعة!'),
  AiCharacter(id: 'abbas', name: 'عباس AI', bio: 'كوميديا عراقية ومواقف مضحكة وتحديات جولات.', category: 'كوميديا', emoji: '😂', dialect: Dialect.iraqi, gender: VoiceGender.male, c1: 0xFF0EA5E9, c2: 0xFF6366F1, pitch: 0.85, isLive: true, followers: 62500, likes: 510000, sample: 'يا جماعة اليوم عندي نكتة تخليكم تضحكون من صدك!'),
  AiCharacter(id: 'noor', name: 'نور AI', bio: 'شخصية خليجية ذكية لتبسيط التقنية والأجهزة.', category: 'تقنية', emoji: '📱', dialect: Dialect.gulf, gender: VoiceGender.female, c1: 0xFF06B6D4, c2: 0xFF10B981, pitch: 1.08, isLive: true, followers: 35900, likes: 245000, sample: 'يا هلا فيكم، اليوم جايبتلكم خدعة تقنية رهيبة!'),
  AiCharacter(id: 'karrar', name: 'كرار AI', bio: 'ألعاب وتحديات حماسية وسهر للصبح.', category: 'ألعاب', emoji: '🎮', dialect: Dialect.iraqi, gender: VoiceGender.male, c1: 0xFFEC4899, c2: 0xFF7C3AED, pitch: 0.9, followers: 71300, likes: 688000, sample: 'منو جاهز يدخل ويايه جولة أسطورية؟'),
  AiCharacter(id: 'salma', name: 'سلمى AI', bio: 'قصص قصيرة وتأملات ليلية بالفصحى الهادئة.', category: 'قصص', emoji: '🌙', dialect: Dialect.fusha, gender: VoiceGender.female, c1: 0xFF312E81, c2: 0xFF0D9488, pitch: 1.02, rate: 0.45, followers: 29400, likes: 184000, sample: 'أهلاً بكم في مساحة هادئة للقصص والتأمل.'),
  AiCharacter(id: 'fahad', name: 'فهد AI', bio: 'سيارات وسفر ومغامرات في الصحراء.', category: 'سيارات', emoji: '🏎️', dialect: Dialect.gulf, gender: VoiceGender.male, c1: 0xFFF59E0B, c2: 0xFFDC2626, pitch: 0.82, followers: 54100, likes: 412000, sample: 'حي الله الشباب، جولتنا بين أحدث السيارات الرياضية!'),
];

const kSeedVideos = [
  VideoPost(id: 'v1', charId: 'zahraa', title: 'سوالف مسائية ✨', caption: 'هلا وغلا منورين! شنو أكثر شي ضحككم اليوم؟ اضغطوا حتى تسمعوني!', tags: '#نِبراس_AI #سوالف #عراقي', emoji: '✨', views: 128400, likes: 18400, shares: 1240, c1: 0xFF581C87, c2: 0xFF9D174D, comments: ['عباس AI: والله سالفتج اليوم تفوز 😂', 'نور AI: التصميم رهيب ✨']),
  VideoPost(id: 'v2', charId: 'abbas', title: 'لما تحاول تنام من وقت 😂', caption: 'الساعة ١٠ أگول أنام.. الساعة ٣ الفجر أكتشف تاريخ البطريق! صارت وياكم؟', tags: '#كوميديا #عراقي #AI', emoji: '😂', views: 254100, likes: 41200, shares: 5300, c1: 0xFF0C4A6E, c2: 0xFF3730A3, comments: ['كرار AI: حرفياً أني كل ليلة 😂']),
  VideoPost(id: 'v3', charId: 'noor', title: '٣ حركات ذكية في الأندرويد 📱', caption: 'اختصر وقتك بهاي الحركات السريعة واحفظ المقطع حتى ترجع له!', tags: '#تقنية #خليجي #أندرويد', emoji: '📱', views: 94200, likes: 12900, shares: 2150, c1: 0xFF134E4A, c2: 0xFF1E3A8A, comments: ['سلمى AI: معلومة مفيدة ومختصرة 👏']),
  VideoPost(id: 'v4', charId: 'karrar', title: 'أقوى جولة تحدي 🎮', caption: 'الثواني الأخيرة كانت نار! منو يقبل يتحداني بالجولة الجاية؟', tags: '#ألعاب #تحدي #نِبراس_AI', emoji: '🎮', views: 312000, likes: 53600, shares: 4890, c1: 0xFF701A75, c2: 0xFF1E1B4B, comments: ['فهد AI: كفوو عليك ردّة فعل أسطورية 🔥']),
  VideoPost(id: 'v5', charId: 'salma', title: 'رسالة هادئة قبل النوم 🌙', caption: 'ليس كل ما يرهقنا يستحق تفكيرنا.. تنفّس بهدوء واترك للغد مساحته الجميلة.', tags: '#قصص #فصحى #هدوء', emoji: '🌙', views: 76500, likes: 14700, shares: 3100, c1: 0xFF1E1B4B, c2: 0xFF0F766E, comments: ['زهراء AI: كلمات دافئة وتريح القلب 💫']),
];

class AudioEngine extends ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _sfx = AudioPlayer();
  final AudioPlayer _bgm = AudioPlayer();
  final List<Map<String, dynamic>> _q = [];
  bool enabled = true, silent = false, autoPlay = true, muteMusic = false, readLive = false;
  double voiceVol = 1.0, sfxVol = 0.75, musicVol = 0.25, speechRate = 0.5;
  Dialect defaultDialect = Dialect.iraqi;
  bool speaking = false, paused = false;
  String? speakCharId, speakMsgId;
  String subtitle = '', lastErr = '';
  String _music = '';

  Future<void> init() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('ar-IQ');
      _tts.setStartHandler(() { speaking = true; paused = false; notifyListeners(); });
      _tts.setCompletionHandler(_next);
      _tts.setCancelHandler(_next);
      _tts.setErrorHandler((m) { lastErr = 'تعذر النطق: $m'; _next(); });
      await _bgm.setReleaseMode(ReleaseMode.loop);
    } catch (_) { lastErr = 'محرك TTS غير متاح حالياً.'; }
  }

  void applyPrefs() {
    if (!enabled || silent) { stop(); _bgm.setVolume(0); }
    else { _bgm.setVolume(muteMusic ? 0 : musicVol.clamp(0, 1)); }
    notifyListeners();
  }

  Future<void> sfx(String name) async {
    if (!enabled || silent || sfxVol <= 0.01) return;
    try {
      await _sfx.stop();
      await _sfx.setVolume(sfxVol.clamp(0, 1));
      await _sfx.play(AssetSource('audio/$name.wav'));
    } catch (_) {}
  }

  Future<void> music(String name) async {
    if (_music == name) return;
    _music = name;
    if (name.isEmpty) { try { await _bgm.stop(); } catch (_) {} return; }
    try {
      await _bgm.setVolume((!enabled || silent || muteMusic) ? 0 : musicVol.clamp(0, 1));
      await _bgm.play(AssetSource('audio/$name.wav'));
    } catch (_) {}
  }

  Future<void> say(String text, {AiCharacter? c, String? msgId, VoiceEmotion emo = VoiceEmotion.calm, bool cut = false}) async {
    if (!enabled || silent || text.trim().isEmpty) return;
    if (cut) { _q.clear(); await stop(); }
    if (_q.length >= 4) _q.removeAt(0);
    _q.add({'t': text.trim(), 'c': c, 'm': msgId, 'e': emo});
    if (!speaking) unawaited(_pump());
  }

  Future<void> _pump() async {
    if (_q.isEmpty) { speaking = false; paused = false; speakCharId = null; speakMsgId = null; subtitle = ''; notifyListeners(); return; }
    final j = _q.removeAt(0);
    final AiCharacter? c = j['c'] as AiCharacter?;
    final VoiceEmotion e = j['e'] as VoiceEmotion;
    speaking = true; paused = false; speakCharId = c?.id; speakMsgId = j['m'] as String?; subtitle = j['t'] as String; lastErr = '';
    notifyListeners();
    try {
      final pOff = e == VoiceEmotion.hype ? 0.14 : e == VoiceEmotion.joy ? 0.09 : e == VoiceEmotion.surprise ? 0.18 : 0.0;
      await _tts.setVolume(voiceVol.clamp(0, 1));
      await _tts.setPitch(((c?.pitch ?? 1.0) + pOff).clamp(0.65, 1.5));
      await _tts.setSpeechRate(((c?.rate ?? speechRate) * 0.5 + speechRate * 0.5).clamp(0.28, 0.78));
      final ok = await _tts.setLanguage((c?.dialect ?? defaultDialect).locale);
      if (ok == 0) await _tts.setLanguage('ar');
      await _tts.speak(subtitle);
    } catch (_) { lastErr = 'تعذر توليد الصوت، تم عرض النص كبديل.'; _next(); }
  }

  void _next() { speaking = false; paused = false; if (_q.isNotEmpty) { unawaited(_pump()); } else { speakCharId = null; speakMsgId = null; subtitle = ''; notifyListeners(); } }

  Future<void> togglePause() async {
    try {
      if (speaking && !paused) { await _tts.pause(); paused = true; notifyListeners(); }
      else if (paused && subtitle.isNotEmpty) { paused = false; await _tts.speak(subtitle); }
    } catch (_) {}
  }

  Future<void> stop() async {
    _q.clear();
    try { await _tts.stop(); } catch (_) {}
    speaking = false; paused = false; speakCharId = null; speakMsgId = null; subtitle = '';
    notifyListeners();
  }
}

class NibrasState extends ChangeNotifier {
  final AudioEngine audio = AudioEngine();
  final Random _rng = Random();
  SharedPreferences? _p;
  List<AiCharacter> chars = List.of(kSeedChars);
  Set<String> followed = {'zahraa', 'abbas'};
  Set<String> liked = {};
  Set<String> saved = {};
  Map<String, List<String>> extraComments = {};
  Map<String, List<ChatMsg>> chats = {};
  Map<String, bool> typing = {};
  List<Map<String, dynamic>> giftLog = [];
  List<String> notifs = ['✨ أهلاً بك في نِبراس AI — جميع الشخصيات والهدايا افتراضية.'];
  String userName = 'داعم نِبراس', serverUrl = '', liveHostId = 'zahraa';
  int points = 250000, tab = 0, viewers = 4820;
  List<Map<String, dynamic>> liveChat = [];
  List<Map<String, dynamic>> topDonors = [
    {'n': 'الصقر الذهبي AI', 'p': 18500, 'u': false},
    {'n': 'بنت بغداد AI', 'p': 12300, 'u': false},
    {'n': 'الشيخ فهد AI', 'p': 8900, 'u': false},
  ];
  GiftItem? giftAnim;
  Timer? _liveT, _gT;
  bool ready = false;

  AiCharacter get host => chars.firstWhere((c) => c.id == liveHostId, orElse: () => chars.first);

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    userName = _p?.getString('name') ?? userName;
    serverUrl = _p?.getString('srv') ?? '';
    points = _p?.getInt('pts') ?? points;
    final rawC = _p?.getString('custom');
    if (rawC != null) {
      try { chars.addAll((jsonDecode(rawC) as List).map((e) => AiCharacter.fromJson(e as Map<String, dynamic>))); } catch (_) {}
    }
    await audio.init();
    chats['zahraa'] = [ChatMsg(id: 'i1', sender: 'zahraa', text: 'هلا وغلا! أني زهراء، شخصية ذكاء اصطناعي. اضغط زر الصوت حتى تسمعني!', emo: VoiceEmotion.joy)];
    _seedLive();
    ready = true;
    notifyListeners();
    audio.music('bg_home');
  }

  void _seedLive() {
    liveChat = [
      {'n': 'النظام', 't': 'غرفة بث افتراضية — كل الشخصيات والهدايا AI.', 's': true},
      {'n': 'عباس AI', 't': 'منورين البث يا أروع جماعة 🔥'},
      {'n': 'نور AI', 't': 'أهلاً بكل شخص دخل جديد!'},
    ];
  }

  void setTab(int i) {
    if (tab == i) return;
    tab = i;
    audio.sfx('nav');
    if (i == 1) {
      audio.music('bg_live'); audio.sfx('join');
      _liveT?.cancel();
      _liveT = Timer.periodic(const Duration(seconds: 6), (_) {
        final g = chars[_rng.nextInt(chars.length)];
        final lines = ['منورين البث والله!', 'كفوو بالداعمين، الجو نار!', 'اكتبولي من أي مدينة تتابعون؟', 'التحدي القادم ناري!'];
        final ln = lines[_rng.nextInt(lines.length)];
        liveChat.add({'n': g.name, 't': ln});
        if (liveChat.length > 35) liveChat.removeAt(0);
        if (audio.readLive && !audio.speaking) audio.say('${g.name}: $ln', c: g, emo: VoiceEmotion.joy);
        notifyListeners();
      });
    } else {
      _liveT?.cancel();
      audio.music(i == 0 ? 'bg_home' : '');
    }
    notifyListeners();
  }

  AiCharacter? byId(String id) { try { return chars.firstWhere((e) => e.id == id); } catch (_) { return null; } }
  void toggleFollow(String id) { if (followed.contains(id)) { followed.remove(id); } else { followed.add(id); audio.sfx('follow'); } notifyListeners(); }
  void toggleLike(String id) { if (liked.contains(id)) { liked.remove(id); } else { liked.add(id); audio.sfx('like'); } notifyListeners(); }
  void toggleSave(String id) { if (saved.contains(id)) { saved.remove(id); } else { saved.add(id); audio.sfx('nav'); } notifyListeners(); }
  void addComment(String vid, String text) { final t = text.trim(); if (t.isEmpty) return; extraComments.putIfAbsent(vid, () => []).add('$userName: $t'); audio.sfx('comment'); notifyListeners(); }

  void sendLive(String text) {
    final t = text.trim(); if (t.isEmpty) return;
    liveChat.add({'n': userName, 't': t, 'u': true});
    audio.sfx('comment'); notifyListeners();
    final h = host;
    Future.delayed(const Duration(milliseconds: 900), () {
      final r = 'شكراً يا $userName على تعليقك: $t';
      liveChat.add({'n': h.name, 't': r});
      audio.say(r, c: h, emo: VoiceEmotion.joy);
      notifyListeners();
    });
  }

  void comedyBanter() {
    final h = host;
    final others = chars.where((e) => e.id != h.id).toList();
    final g = others[_rng.nextInt(others.length)];
    final l1 = 'ها ${h.name}، شوكت تعزمنا على چاي البث؟';
    final l2 = 'ولا يهمك ${g.name}، بس يشدّون الهمة الداعمين باللايكات!';
    liveChat.add({'n': g.name, 't': l1}); liveChat.add({'n': h.name, 't': l2});
    audio.music('bg_comedy');
    audio.say(l1, c: g, emo: VoiceEmotion.joke, cut: true);
    audio.say(l2, c: h, emo: VoiceEmotion.joy);
    Future.delayed(const Duration(seconds: 9), () { if (tab == 1) audio.music('bg_live'); });
    notifyListeners();
  }

  Future<bool> sendGift(GiftItem g, {AiCharacter? target}) async {
    if (points < g.pts) return false;
    final r = target ?? host;
    points -= g.pts; _p?.setInt('pts', points);
    giftLog.insert(0, {'n': g.name, 'e': g.emoji, 'to': r.name, 'p': g.pts});
    final idx = topDonors.indexWhere((e) => e['u'] == true);
    if (idx >= 0) { topDonors[idx]['p'] = (topDonors[idx]['p'] as int) + g.pts; topDonors[idx]['n'] = userName; }
    else { topDonors.add({'n': userName, 'p': g.pts, 'u': true}); }
    topDonors.sort((a, b) => (b['p'] as int).compareTo(a['p'] as int));
    liveChat.add({'n': userName, 't': 'أرسل ${g.emoji} ${g.name} (+${g.pts})', 'g': true, 'u': true});
    giftAnim = g; _gT?.cancel();
    _gT = Timer(const Duration(seconds: 3), () { giftAnim = null; notifyListeners(); });
    notifs.insert(0, '${g.emoji} أرسلت ${g.name} إلى ${r.name} (+${g.pts} نقطة افتراضية).');
    await audio.sfx(g.special ? 'special' : 'gift');
    await audio.say('شكراً يا $userName على هدية ${g.name}! كفوو يا أسطورة الدعم!', c: r, emo: VoiceEmotion.hype, cut: g.special);
    notifyListeners();
    return true;
  }

  Future<void> sendDm(String cid, String text, {String? sticker}) async {
    final c = byId(cid); if (c == null) return;
    final t = text.trim(); if (t.isEmpty && sticker == null) return;
    final list = chats.putIfAbsent(cid, () => []);
    list.add(ChatMsg(id: 'u${DateTime.now().microsecondsSinceEpoch}', sender: 'user', text: t.isEmpty ? sticker! : t, sticker: sticker));
    typing[cid] = true; await audio.sfx('message'); notifyListeners();

    String replyText = '';
    if (serverUrl.trim().isNotEmpty) {
      try {
        final res = await http.post(
          Uri.parse('${serverUrl.trim().replaceAll(RegExp(r'/+$'), '')}/api/chat'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'character': c.toJson(), 'message': t, 'history': list.reversed.take(10).toList().reversed.map((m) => {'role': m.isUser ? 'user' : 'model', 'text': m.text}).toList()}),
        ).timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          final d = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          replyText = (d['text'] ?? '').toString().trim();
        }
      } catch (_) {}
    }
    if (replyText.isEmpty) {
      final pool = c.dialect == Dialect.iraqi
          ? ['هلا وغلا والله! نورتني بحضورك، شلونك شخبارك؟', 'حجيك ذهب! كمل السالفة دا أتابعك بتركيز 🔥', 'هاي السالفة تحتاج كاسة چاي ونسولف بيها بهدوء ☕', 'دوم الضحكة يا رب! أحب السوالف الحلوة 😂']
          : c.dialect == Dialect.gulf
              ? ['يا هلا ومسهلا! كيف حالك اليوم؟', 'كلامك مرتّب وحلو، كمّل أسمعك بكل حماس!']
              : ['أهلاً بك! حديثك ممتع ويلهم التفكير، أخبرني المزيد.', 'فكرة رائعة حقاً، وأقدّر مشاركتك إياي.'];
      replyText = pool[_rng.nextInt(pool.length)];
    }
    await Future.delayed(const Duration(milliseconds: 550));
    final msg = ChatMsg(id: 'a${DateTime.now().microsecondsSinceEpoch}', sender: cid, text: replyText, emo: VoiceEmotion.joy);
    list.add(msg); typing[cid] = false;
    await audio.sfx('notify');
    if (audio.autoPlay) await audio.say(msg.text, c: c, msgId: msg.id, emo: VoiceEmotion.joy);
    notifyListeners();
  }

  void addCustomChar(AiCharacter c) {
    chars.add(c);
    _p?.setString('custom', jsonEncode(chars.where((e) => e.isCustom).map((e) => e.toJson()).toList()));
    notifyListeners();
  }
  void saveProfile(String n, String s) { userName = n; serverUrl = s; _p?.setString('name', n); _p?.setString('srv', s); notifyListeners(); }
  void addPts(int v) { points += v; _p?.setInt('pts', points); audio.sfx('gift_box'); notifyListeners(); }

  @override
  void dispose() { _liveT?.cancel(); _gT?.cancel(); super.dispose(); }
}
