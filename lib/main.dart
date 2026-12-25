import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NexaApp());
}

class NexaApp extends StatelessWidget {
  const NexaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFF7F5F0);
    const inkColor = Color(0xFF1E242B);

    return MaterialApp(
      title: 'nexa',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: bgColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2B3A4A),
          surface: bgColor,
          onSurface: inkColor,
        ),
      ),
      home: const NexaShell(),
    );
  }
}

class NexaShell extends StatefulWidget {
  const NexaShell({super.key});

  @override
  State<NexaShell> createState() => _NexaShellState();
}

class _NexaShellState extends State<NexaShell> {
  int _currentIndex = 0;
  bool _isListening = true;
  Offset _stopButtonOffset = const Offset(16, 480);

  double _brightness = 0.85;
  double _volume = 0.65;
  String _pcHost = '';
  String _lastPickedFile = 'None';
  String? _lastPhotoPath;

  final ImagePicker _picker = ImagePicker();
  final TextEditingController _chatController = TextEditingController();
  final TextEditingController _pcController = TextEditingController();

  final List<_ToolItem> _tools = const [
    _ToolItem('Read Chart', Icons.show_chart, 'Pick chart image & preview'),
    _ToolItem('PDF Merge & Convert', Icons.picture_as_pdf, 'Select PDF files'),
    _ToolItem('Image Enhancer', Icons.auto_fix_high, 'Pick photo from gallery'),
    _ToolItem('PC Sync (Windows)', Icons.laptop_windows, 'Save LAN IP & ping'),
    _ToolItem('PDF to Image', Icons.image_outlined, 'Select PDF file'),
    _ToolItem('Image to PDF', Icons.insert_drive_file_outlined, 'Pick images'),
    _ToolItem('All Languages', Icons.translate, 'Quick language notes'),
    _ToolItem('Alarm / Task / Alert', Icons.alarm, 'Quick reminder toast'),
    _ToolItem('Skip YouTube Ad', Icons.smart_display_outlined, 'Open YouTube'),
    _ToolItem('Instagram Search', Icons.search, 'Open Instagram'),
    _ToolItem('Play Store Manager', Icons.shop_outlined, 'Open Play Store'),
  ];

  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      sender: 'Nexa',
      text: 'Ready. Try: "call 100", "sms 98...", "youtube", "files".',
      isUser: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _pcHost = prefs.getString('pc_host') ?? '';
      _pcController.text = _pcHost;
      _brightness = prefs.getDouble('brightness') ?? 0.85;
      _volume = prefs.getDouble('volume') ?? 0.65;
      _isListening = prefs.getBool('listening') ?? true;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pc_host', _pcHost);
    await prefs.setDouble('brightness', _brightness);
    await prefs.setDouble('volume', _volume);
    await prefs.setBool('listening', _isListening);
  }

  @override
  void dispose() {
    _chatController.dispose();
    _pcController.dispose();
    super.dispose();
  }

  void _showStatus(String title, String detail) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title — $detail'), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      _showStatus('Error', 'Cannot open link');
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
      if (photo == null) return;
      setState(() => _lastPhotoPath = photo.path);
      _showStatus('Camera', 'Photo captured');
    } catch (e) {
      _showStatus('Camera Error', '$e');
    }
  }

  Future<void> _pickFiles({List<String>? extensions}) async {
    try {
      final res = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: extensions == null ? FileType.any : FileType.custom,
        allowedExtensions: extensions,
      );
      if (res == null || res.files.isEmpty) return;
      setState(() => _lastPickedFile = res.files.map((f) => f.name).join(', '));
      _showStatus('Files', 'Selected ${res.files.length} file(s)');
    } catch (e) {
      _showStatus('Picker Error', '$e');
    }
  }

  void _openQuickControlSheet(String label) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              if (label == 'Volume Control') ...[
                Text('Volume Level: ${(_volume * 100).round()}%'),
                Slider(
                  value: _volume,
                  onChanged: (v) {
                    setSheetState(() => _volume = v);
                    setState(() {});
                    _savePrefs();
                  },
                ),
              ] else if (label == 'Screen Brightness') ...[
                Text('Brightness Dimmer: ${(_brightness * 100).round()}%'),
                Slider(
                  value: _brightness,
                  min: 0.25,
                  max: 1.0,
                  onChanged: (v) {
                    setSheetState(() => _brightness = v);
                    setState(() {});
                    _savePrefs();
                  },
                ),
              ] else if (label == 'Take Photo' || label == 'Flashlight') ...[
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _takePhoto();
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Open Camera'),
                ),
              ] else if (label == 'Call / SMS') ...[
                Wrap(
                  spacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openUrl('tel:');
                      },
                      icon: const Icon(Icons.call),
                      label: const Text('Dialer'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openUrl('sms:');
                      },
                      icon: const Icon(Icons.sms),
                      label: const Text('SMS'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _runTool(_ToolItem item) {
    switch (item.title) {
      case 'Read Chart':
      case 'Image Enhancer':
        _picker.pickImage(source: ImageSource.gallery).then((img) {
          if (img == null) return;
          setState(() => _lastPhotoPath = img.path);
          _showStatus(item.title, 'Loaded ${img.name}');
        });
        break;
      case 'PDF Merge & Convert':
      case 'PDF to Image':
        _pickFiles(extensions: ['pdf']);
        break;
      case 'Image to PDF':
        _pickFiles(extensions: ['jpg', 'jpeg', 'png']);
        break;
      case 'PC Sync (Windows)':
        setState(() => _currentIndex = 2);
        break;
      case 'Skip YouTube Ad':
        _openUrl('https://m.youtube.com');
        break;
      case 'Instagram Search':
        _openUrl('https://www.instagram.com/explore/');
        break;
      case 'Play Store Manager':
        _openUrl('https://play.google.com/store');
        break;
      default:
        _showStatus(item.title, item.subtitle);
    }
  }

  void _sendMessage() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    final lower = text.toLowerCase();
    String reply = 'Saved: "$text"';

    if (lower.startsWith('call ')) {
      final num = text.substring(5).trim();
      _openUrl('tel:$num');
      reply = 'Opening dialer for $num';
    } else if (lower.startsWith('sms ')) {
      final num = text.substring(4).trim();
      _openUrl('sms:$num');
      reply = 'Opening SMS for $num';
    } else if (lower.contains('youtube')) {
      _openUrl('https://m.youtube.com');
      reply = 'Opening YouTube';
    } else if (lower.contains('files') || lower.contains('pdf')) {
      _pickFiles();
      reply = 'Opening file picker';
    }

    setState(() {
      _messages.add(_ChatMessage(sender: 'You', text: text, isUser: true));
      _messages.add(_ChatMessage(sender: 'Nexa', text: reply, isUser: false));
      _chatController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(),
      _buildChatTab(),
      _buildPcSyncTab(),
      _buildToolsTab(),
      _buildSettingsTab(),
    ];

    final dimAlpha = ((1.0 - _brightness) * 0.55).clamp(0.0, 0.55);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F5F0),
        surfaceTintColor: Colors.transparent,
        title: const Text('NEXA', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFE6E2D8),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('LOCAL-FIRST', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: pages),
          if (dimAlpha > 0)
            IgnorePointer(child: Container(color: Colors.black.withOpacity(dimAlpha))),
          if (_currentIndex == 0)
            Positioned(
              left: _stopButtonOffset.dx,
              top: _stopButtonOffset.dy,
              child: GestureDetector(
                onPanUpdate: (details) {
                  final size = MediaQuery.of(context).size;
                  setState(() {
                    _stopButtonOffset = Offset(
                      (_stopButtonOffset.dx + details.delta.dx).clamp(8.0, size.width - 120.0),
                      (_stopButtonOffset.dy + details.delta.dy).clamp(8.0, size.height - 170.0),
                    );
                  });
                },
                onTap: () {
                  setState(() => _isListening = false);
                  _savePrefs();
                  _showStatus('STOP', 'Listening paused');
                },
                child: Material(
                  elevation: 4,
                  color: const Color(0xFFD93829),
                  borderRadius: BorderRadius.circular(24),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 9, color: Colors.white),
                        SizedBox(width: 6),
                        Text('STOP', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                        SizedBox(width: 6),
                        Icon(Icons.drag_indicator, size: 16, color: Colors.white70),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFFF3F0E8),
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.devices_outlined), selectedIcon: Icon(Icons.devices), label: 'PC Sync'),
          NavigationDestination(icon: Icon(Icons.build_outlined), selectedIcon: Icon(Icons.build), label: 'Tools'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    const quickControls = [
      'Flashlight',
      'Volume Control',
      'Screen Brightness',
      'Take Photo',
      'Call / SMS',
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        const SizedBox(height: 8),
        Center(
          child: GestureDetector(
            onTap: () {
              setState(() => _isListening = !_isListening);
              _savePrefs();
              _showStatus('Nexa Mic', _isListening ? 'Listening' : 'Paused');
            },
            child: Container(
              width: 124,
              height: 124,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1A2936),
                boxShadow: [
                  BoxShadow(
                    color: _isListening
                        ? const Color(0xFF38BDF8).withOpacity(0.45)
                        : Colors.black26,
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(Icons.mic, size: 46, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _isListening ? 'Listening for "Hey Nexa"...' : 'Nexa Paused',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 24),
        const Text('Quick Controls', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: quickControls
              .map(
                (label) => ActionChip(
                  label: Text(label),
                  backgroundColor: Colors.white,
                  onPressed: () => _openQuickControlSheet(label),
                ),
              )
              .toList(),
        ),
        if (_lastPhotoPath != null) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(_lastPhotoPath!), height: 140, fit: BoxFit.cover),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Tools & Features', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            TextButton(onPressed: () => setState(() => _currentIndex = 3), child: const Text('See all')),
          ],
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.85,
          ),
          itemBuilder: (context, index) {
            final item = _tools[index];
            return _ToolCard(item: item, onTap: () => _runTool(item));
          },
        ),
      ],
    );
  }

  Widget _buildChatTab() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              return Align(
                alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: msg.isUser ? const Color(0xFF1E242B) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(msg.text, style: TextStyle(color: msg.isUser ? Colors.white : Colors.black87)),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatController,
                  decoration: InputDecoration(
                    hintText: 'Type command or ask Nexa...',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _sendMessage, icon: const Icon(Icons.send)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPcSyncTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Windows LAN Companion', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                TextField(
                  controller: _pcController,
                  decoration: const InputDecoration(
                    labelText: 'PC IP / Host (e.g. 192.168.1.10:8080)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton(
                      onPressed: () {
                        setState(() => _pcHost = _pcController.text.trim());
                        _savePrefs();
                        _showStatus('PC Sync', _pcHost.isEmpty ? 'Cleared' : 'Saved $_pcHost');
                      },
                      child: const Text('Save Host'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () => _showStatus('PC Status', _pcHost.isEmpty ? 'No PC set' : 'Target: $_pcHost'),
                      child: const Text('Ping'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToolsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.white,
          child: ListTile(
            title: const Text('Last Picked Files'),
            subtitle: Text(_lastPickedFile),
            trailing: IconButton(
              icon: const Icon(Icons.share),
              onPressed: () {
                if (_lastPhotoPath != null) {
                  Share.shareXFiles([XFile(_lastPhotoPath!)]);
                } else {
                  Share.share('Nexa file: $_lastPickedFile');
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        ..._tools.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ToolCard(item: item, onTap: () => _runTool(item)),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          title: const Text('Wake word ("Hey Nexa")'),
          value: _isListening,
          onChanged: (v) {
            setState(() => _isListening = v);
            _savePrefs();
          },
        ),
        ListTile(
          title: const Text('Reset STOP button position'),
          leading: const Icon(Icons.refresh),
          onTap: () => setState(() => _stopButtonOffset = const Offset(16, 480)),
        ),
      ],
    );
  }
}

class _ToolItem {
  final String title;
  final IconData icon;
  final String subtitle;
  const _ToolItem(this.title, this.icon, this.subtitle);
}

class _ChatMessage {
  final String sender;
  final String text;
  final bool isUser;
  const _ChatMessage({required this.sender, required this.text, required this.isUser});
}

class _ToolCard extends StatelessWidget {
  final _ToolItem item;
  final VoidCallback onTap;
  const _ToolCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(item.icon, size: 22, color: const Color(0xFF1E242B)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
