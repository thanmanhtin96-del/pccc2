import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };
  runApp(const PcccPhoenixApp());
}

class PcccPhoenixApp extends StatelessWidget {
  const PcccPhoenixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PCCC Phượng Hoàng',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFF97316),
          secondary: Color(0xFF38BDF8),
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class DocEntry {
  final String id;
  final String title;
  final String category;
  final String content;
  bool isEnabled;

  DocEntry({
    required this.id,
    required this.title,
    required this.category,
    required this.content,
    this.isEnabled = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'content': content,
        'isEnabled': isEnabled,
      };

  factory DocEntry.fromJson(Map<String, dynamic> j) => DocEntry(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? 'Tài liệu').toString(),
        category: (j['category'] ?? 'PCCC').toString(),
        content: (j['content'] ?? '').toString(),
        isEnabled: j['isEnabled'] is bool ? j['isEnabled'] as bool : true,
      );
}

class ChatMessageItem {
  final String sender;
  final String text;
  final bool isUser;
  final List<String> citations;

  ChatMessageItem({
    required this.sender,
    required this.text,
    required this.isUser,
    this.citations = const [],
  });
}

class AnimatedPhoenixAvatar extends StatefulWidget {
  final double size;
  final VoidCallback? onTap;
  final String? badgeText;

  const AnimatedPhoenixAvatar({
    super.key,
    this.size = 96,
    this.onTap,
    this.badgeText,
  });

  @override
  State<AnimatedPhoenixAvatar> createState() => _AnimatedPhoenixAvatarState();
}

class _AnimatedPhoenixAvatarState extends State<AnimatedPhoenixAvatar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _safeAsset(String path, double s) {
    return Image.asset(
      path,
      width: s,
      height: s,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.local_fire_department,
        color: Color(0xFFF97316),
        size: 32,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final wave = math.sin(_ctrl.value * math.pi);
          final sway = math.cos(_ctrl.value * math.pi);
          final bobY = -5.0 * wave;
          final bodyAngle = 0.065 * sway;
          final leftWingAngle = -0.28 + 0.56 * wave;
          final rightWingAngle = 0.28 - 0.56 * wave;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: Offset(0, bobY),
                child: Transform.rotate(
                  angle: bodyAngle,
                  child: SizedBox(
                    width: s,
                    height: s,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.rotate(
                          angle: leftWingAngle,
                          alignment: const Alignment(-0.18, -0.05),
                          child: _safeAsset('assets/phoenix/phoenix_left_wing.png', s),
                        ),
                        Transform.rotate(
                          angle: rightWingAngle,
                          alignment: const Alignment(0.18, -0.05),
                          child: _safeAsset('assets/phoenix/phoenix_right_wing.png', s),
                        ),
                        _safeAsset('assets/phoenix/phoenix_body.png', s),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.badgeText != null)
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF97316), width: 1),
                  ),
                  child: Text(
                    widget.badgeText!,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFEF3C7),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _promptCtrl = TextEditingController();
  final TextEditingController _apiKeyCtrl = TextEditingController();
  final ScrollController _chatScrollCtrl = ScrollController();

  String _apiKey = '';
  String _selectedCategory = 'Tất cả';
  bool _isFloatingBubbleMode = false;
  bool _isSending = false;

  final List<String> _categories = ['Tất cả', 'PCCC', 'Kiến trúc'];
  final List<DocEntry> _docs = [];
  final List<ChatMessageItem> _messages = [
    ChatMessageItem(
      sender: 'Phượng Hoàng PCCC',
      text:
          'Xin chào! Phượng hoàng đã sẵn sàng trên Xiaomi 15. Bạn có thể chọn danh mục (Tất cả / PCCC / Kiến trúc), quản lý tài liệu, hoặc bấm vào biểu tượng Phượng Hoàng để thu gọn/mở rộng.',
      isUser: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadDefaultDocsImmediately();
    _initData();
  }

  void _loadDefaultDocsImmediately() {
    _docs.clear();
    _docs.addAll([
      DocEntry(
        id: 'doc_1',
        title: 'QCVN 06:2022/BXD & Sửa đổi 1:2023 (An toàn cháy)',
        category: 'PCCC',
        content:
            'Quy định bậc chịu lửa của nhà và công trình, khoảng cách phòng cháy chống cháy, đường cho xe chữa cháy tiếp cận và giải pháp ngăn cháy lan.',
      ),
      DocEntry(
        id: 'doc_2',
        title: 'TCVN 7336:2021 (Hệ thống chữa cháy Sprinkler tự động)',
        category: 'PCCC',
        content:
            'Yêu cầu thiết kế mạng lưới đường ống cấp nước, bố trí đầu phun sprinkler tự động, cường độ phun và nguồn nước dự trữ chữa cháy.',
      ),
      DocEntry(
        id: 'doc_3',
        title: 'TCVN 13967:2024 & Quy hoạch Kiến trúc công trình',
        category: 'Kiến trúc',
        content:
            'Quy định về thoát nạn, lối ra thoát hiểm, mật độ xây dựng, khoảng lùi và giải pháp tổ chức mặt bằng an toàn cho công trình.',
      ),
    ]);
  }

  Future<void> _initData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString('gemini_api_key') ?? '';
      final rawDocs = prefs.getString('pccc_docs_v1');

      if (!mounted) return;
      setState(() {
        _apiKey = savedKey;
        _apiKeyCtrl.text = savedKey;
        if (rawDocs != null && rawDocs.isNotEmpty) {
          final list = jsonDecode(rawDocs) as List<dynamic>;
          final loaded = list
              .map((e) => DocEntry.fromJson(e as Map<String, dynamic>))
              .toList();
          if (loaded.isNotEmpty) {
            _docs
              ..clear()
              ..addAll(loaded);
          }
        }
      });
    } catch (_) {}
  }

  Future<void> _saveDocs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'pccc_docs_v1',
        jsonEncode(_docs.map((d) => d.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _saveApiKey() async {
    _apiKey = _apiKeyCtrl.text.trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('gemini_api_key', _apiKey);
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu Gemini API Key')),
      );
    }
  }

  Future<void> _importDocument() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'md', 'csv', 'json'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      final textContent = f.bytes != null
          ? utf8.decode(f.bytes!, allowMalformed: true)
          : 'Tài liệu đã nạp: ${f.name}';

      setState(() {
        _docs.add(DocEntry(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: f.name,
          category: _selectedCategory == 'Kiến trúc' ? 'Kiến trúc' : 'PCCC',
          content: textContent,
          isEnabled: true,
        ));
      });
      await _saveDocs();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể nạp file: $e')),
        );
      }
    }
  }

  void _showAddTextDocDialog() {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String cat = 'PCCC';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Thêm tài liệu văn bản'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Tên quy chuẩn / tài liệu'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: cat,
                items: const [
                  DropdownMenuItem(value: 'PCCC', child: Text('PCCC')),
                  DropdownMenuItem(value: 'Kiến trúc', child: Text('Kiến trúc')),
                ],
                onChanged: (v) => cat = v ?? 'PCCC',
                decoration: const InputDecoration(labelText: 'Danh mục'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: bodyCtrl,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Nội dung trích dẫn / điều khoản'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty || bodyCtrl.text.trim().isEmpty) return;
              setState(() {
                _docs.add(DocEntry(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: titleCtrl.text.trim(),
                  category: cat,
                  content: bodyCtrl.text.trim(),
                  isEnabled: true,
                ));
              });
              await _saveDocs();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  List<DocEntry> get _activeFilteredDocs {
    return _docs.where((d) {
      if (!d.isEnabled) return false;
      if (_selectedCategory == 'Tất cả') return true;
      return d.category == _selectedCategory;
    }).toList();
  }

  Future<void> _sendQuestion() async {
    final q = _promptCtrl.text.trim();
    if (q.isEmpty || _isSending) return;

    if (_apiKey.isEmpty) {
      setState(() {
        _messages.add(ChatMessageItem(
          sender: 'Hệ thống',
          text: 'Vui lòng nhập Gemini API Key (nút Key ở góc trên) trước khi gửi câu hỏi.',
          isUser: false,
        ));
      });
      return;
    }

    _promptCtrl.clear();
    setState(() {
      _messages.add(ChatMessageItem(sender: 'Bạn', text: q, isUser: true));
      _isSending = true;
    });

    final sources = _activeFilteredDocs;
    final contextBuffer = StringBuffer();
    final citationTitles = <String>[];

    for (final d in sources) {
      citationTitles.add('${d.title} [${d.category}]');
      final snippet = d.content.length > 900 ? d.content.substring(0, 900) : d.content;
      contextBuffer.writeln('--- Nguồn: ${d.title} (${d.category}) ---');
      contextBuffer.writeln(snippet);
    }

    const systemInstruction =
        'Bạn là trợ lý tư vấn PCCC và Kiến trúc xây dựng tại Việt Nam. '
        'Hãy trả lời rõ ràng, chính xác và nêu rõ nguồn tài liệu tham chiếu khi áp dụng quy định.';

    final promptBody = [
      'Câu hỏi: $q',
      'Danh mục đang lọc: $_selectedCategory',
      'Tài liệu nguồn:',
      contextBuffer.toString(),
    ].join('\n\n');

    final models = ['gemini-3.5-flash-lite', 'gemini-3.8-flash'];
    String replyText = 'Không có phản hồi từ máy chủ.';
    bool succeeded = false;

    try {
      for (final modelName in models) {
        final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$_apiKey',
        );
        final resp = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemInstruction}
              ]
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': promptBody}
                ]
              }
            ],
            'generationConfig': {'temperature': 0.25},
          }),
        );

        if (resp.statusCode == 200) {
          final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
          final candidates = decoded['candidates'] as List<dynamic>?;
          if (candidates != null && candidates.isNotEmpty) {
            final content = candidates.first['content'] as Map<String, dynamic>?;
            final parts = content?['parts'] as List<dynamic>?;
            if (parts != null && parts.isNotEmpty) {
              replyText = (parts.first['text'] ?? replyText).toString().trim();
            }
          }
          succeeded = true;
          break;
        } else if (resp.statusCode == 404 || resp.statusCode == 429 || resp.statusCode == 503) {
          replyText = 'Lỗi API (${resp.statusCode}): ${resp.body}';
          continue;
        } else {
          replyText = 'Lỗi API (${resp.statusCode}): ${resp.body}';
          break;
        }
      }

      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessageItem(
          sender: 'Phượng Hoàng PCCC',
          text: replyText,
          isUser: false,
          citations: succeeded ? citationTitles : const [],
        ));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessageItem(
          sender: 'Hệ thống',
          text: 'Lỗi kết nối: $e',
          isUser: false,
        ));
      });
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_chatScrollCtrl.hasClients) {
          _chatScrollCtrl.animateTo(
            _chatScrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  void _openLibrarySheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          builder: (ctx, scrollCtrl) => Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Kho tài liệu PCCC & Kiến trúc',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.note_add, color: Color(0xFF38BDF8)),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showAddTextDocDialog();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.upload_file, color: Color(0xFFF97316)),
                          onPressed: () async {
                            await _importDocument();
                            setModalState(() {});
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: _docs.length,
                    itemBuilder: (ctx, idx) {
                      final d = _docs[idx];
                      return Card(
                        color: const Color(0xFF0F172A),
                        child: ListTile(
                          leading: Checkbox(
                            value: d.isEnabled,
                            onChanged: (val) async {
                              setModalState(() => d.isEnabled = val ?? true);
                              setState(() {});
                              await _saveDocs();
                            },
                          ),
                          title: Text(d.title, style: const TextStyle(fontSize: 13)),
                          subtitle: Text('Danh mục: ${d.category}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () async {
                              setModalState(() => _docs.removeAt(idx));
                              setState(() {});
                              await _saveDocs();
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openApiKeyDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Cấu hình Gemini API Key'),
        content: TextField(
          controller: _apiKeyCtrl,
          decoration: const InputDecoration(hintText: 'AIza...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
          ElevatedButton(
            onPressed: () async {
              await _saveApiKey();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Lưu Key'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isFloatingBubbleMode) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: SafeArea(
          child: Center(
            child: AnimatedPhoenixAvatar(
              size: 132,
              badgeText: 'MỞ TRỢ LÝ',
              onTap: () => setState(() => _isFloatingBubbleMode = false),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: Row(
          children: [
            const AnimatedPhoenixAvatar(size: 38),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'PCCC Phượng Hoàng (${_activeFilteredDocs.length} nguồn)',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.library_books),
            tooltip: 'Kho tài liệu',
            onPressed: _openLibrarySheet,
          ),
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: 'API Key',
            onPressed: _openApiKeyDialog,
          ),
          IconButton(
            icon: const Icon(Icons.minimize),
            tooltip: 'Thu gọn Phượng Hoàng',
            onPressed: () => setState(() => _isFloatingBubbleMode = true),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFF162032),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Text('Danh mục: ', style: TextStyle(fontSize: 12, color: Colors.white70)),
                const SizedBox(width: 6),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((cat) {
                        final selected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(cat, style: const TextStyle(fontSize: 12)),
                            selected: selected,
                            onSelected: (_) => setState(() => _selectedCategory = cat),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _chatScrollCtrl,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final m = _messages[i];
                return Align(
                  alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
                    decoration: BoxDecoration(
                      color: m.isUser ? const Color(0xFF7C2D12) : const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: m.isUser ? const Color(0xFFF97316) : const Color(0xFF334155),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.sender,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFFDBA74)),
                        ),
                        const SizedBox(height: 4),
                        Text(m.text, style: const TextStyle(fontSize: 13.5, height: 1.4)),
                        if (m.citations.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Divider(height: 1, color: Colors.white24),
                          const SizedBox(height: 6),
                          Text(
                            'Nguồn tham chiếu: ${m.citations.join(" • ")}',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF7DD3FC)),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isSending)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: LinearProgressIndicator(),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
            color: const Color(0xFF1E293B),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promptCtrl,
                    minLines: 1,
                    maxLines: 3,
                    onSubmitted: (_) => _sendQuestion(),
                    decoration: InputDecoration(
                      hintText: 'Hỏi về quy chuẩn PCCC, kiến trúc...',
                      filled: true,
                      fillColor: const Color(0xFF0F172A),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isSending ? null : _sendQuestion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF97316),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  child: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
