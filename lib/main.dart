import 'image_cell.dart';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';



void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const _storageKeyTheme = 'custom_theme_settings_v1';

  String _seedColorKey = 'indigo';
  String _bgColorKey = 'default';

  static const Map<String, Map<String, dynamic>> _seedColorPresets = {
    'indigo': {'label': '藍色（標準）', 'color': Colors.indigo},
    'teal': {'label': '青磁・深緑（一升瓶）', 'color': Colors.teal},
    'amber': {'label': '琥珀色（古酒）', 'color': Colors.amber},
    'deepOrange': {'label': '朱色（和風）', 'color': Colors.deepOrange},
    'purple': {'label': '藤紫', 'color': Colors.deepPurple},
    'blueGrey': {'label': '墨色（シック）', 'color': Colors.blueGrey},
  };

  static const Map<String, Map<String, dynamic>> _bgColorPresets = {
    'default': {
      'label': '標準（クリーンホワイト）',
      'color': Color(0xFFFAFAFA),
      'isDark': false,
    },
    'washi': {
      'label': '和紙・生成り（クリーム）',
      'color': Color(0xFFF7F3E8),
      'isDark': false,
    },
    'paleBlue': {
      'label': '薄藍（淡い水色）',
      'color': Color(0xFFEEF3F8),
      'isDark': false,
    },
    'paleGreen': {
      'label': '若草（淡い緑）',
      'color': Color(0xFFEFF6F0),
      'isDark': false,
    },
    'sakura': {
      'label': '薄桜（淡いピンク）',
      'color': Color(0xFFFAF0F2),
      'isDark': false,
    },
    'darkNavy': {
      'label': '夜長モード（濃紺ダーク）',
      'color': Color(0xFF161B26),
      'isDark': true,
    },
  };

  @override
  void initState() {
    super.initState();
    _loadThemeSettings();
  }

  Future<void> _loadThemeSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKeyTheme);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map;
        final seed = decoded['seedColorKey']?.toString() ?? 'indigo';
        final bg = decoded['bgColorKey']?.toString() ?? 'default';
        setState(() {
          if (_seedColorPresets.containsKey(seed)) _seedColorKey = seed;
          if (_bgColorPresets.containsKey(bg)) _bgColorKey = bg;
        });
      } catch (_) {}
    }
  }

  Future<void> _updateThemeSettings(String seedKey, String bgKey) async {
    setState(() {
      _seedColorKey = seedKey;
      _bgColorKey = bgKey;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKeyTheme,
      jsonEncode({
        'seedColorKey': seedKey,
        'bgColorKey': bgKey,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seedPreset =
        _seedColorPresets[_seedColorKey] ?? _seedColorPresets['indigo']!;
    final bgPreset =
        _bgColorPresets[_bgColorKey] ?? _bgColorPresets['default']!;

    final seedColor = seedPreset['color'] as Color;
    final bgColor = bgPreset['color'] as Color;
    final isDark = bgPreset['isDark'] as bool;

    return MaterialApp(
      title: 'マイリスト',
      locale: const Locale('ja', 'JP'),
  supportedLocales: const [
    Locale('ja', 'JP'),
  ],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.mouse,
          PointerDeviceKind.touch,
          PointerDeviceKind.trackpad,
        },
      ),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: isDark ? Brightness.dark : Brightness.light,
        ),
        scaffoldBackgroundColor: bgColor,
        appBarTheme: AppBarTheme(
          backgroundColor: isDark ? const Color(0xFF1E2534) : bgColor,
          surfaceTintColor: Colors.transparent,
        ),
        useMaterial3: true,
      ),
      home: RecordTablePage(
        seedColorKey: _seedColorKey,
        bgColorKey: _bgColorKey,
        seedColorPresets: _seedColorPresets,
        bgColorPresets: _bgColorPresets,
        onThemeChanged: _updateThemeSettings,
      ),
    );
  }
}

class RecordTablePage extends StatefulWidget {
  final String seedColorKey;
  final String bgColorKey;
  final Map<String, Map<String, dynamic>> seedColorPresets;
  final Map<String, Map<String, dynamic>> bgColorPresets;
  final Future<void> Function(String seedKey, String bgKey) onThemeChanged;

  const RecordTablePage({
    super.key,
    required this.seedColorKey,
    required this.bgColorKey,
    required this.seedColorPresets,
    required this.bgColorPresets,
    required this.onThemeChanged,
  });

  @override
  State<RecordTablePage> createState() => _RecordTablePageState();
}

class _RecordTablePageState extends State<RecordTablePage> {
  static const _storageKeyTables = 'custom_multi_tables_v1';
  static const _storageKeyActiveId = 'custom_active_table_id_v1';
  static const _storageKeyLastBackup = 'custom_last_backup_date_v1';

  static const List<String> _baseTokuteiMeishoOptions = [
    '純米大吟醸',
    '大吟醸',
    '純米吟醸',
    '吟醸',
    '特別純米',
    '純米酒',
    '特別本醸造',
    '本醸造',
    '普通酒',
    'その他（どぶろく・貴醸酒等）',
  ];

  static const List<String> _basePrefectures = [
    '海外',
    '北海道', '青森県', '岩手県', '宮城県', '秋田県', '山形県', '福島県',
    '茨城県', '栃木県', '群馬県', '埼玉県', '千葉県', '東京都', '神奈川県',
    '新潟県', '富山県', '石川県', '福井県', '山梨県', '長野県', '岐阜県',
    '静岡県', '愛知県', '三重県', '滋賀県', '京都府', '大阪府', '兵庫県',
    '奈良県', '和歌山県', '鳥取県', '島根県', '岡山県', '広島県', '山口県',
    '徳島県', '香川県', '愛媛県', '高知県', '福岡県', '佐賀県', '長崎県',
    '熊本県', '大分県', '宮崎県', '鹿児島県', '沖縄県',
  ];

  List<Map<String, dynamic>> _tables = [];
  String _activeTableId = '';
  String? _lastBackupDate;
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _searchTargetColId = 'ALL';

  String? _sortColumnId;
  bool _sortAscending = true;

  String _viewMode = 'auto';

  final ScrollController _horizontalScrollController = ScrollController();

  Map<String, dynamic> get _currentTable {
    for (final t in _tables) {
      if (t['id'] == _activeTableId) {
        return t;
      }
    }
    return _tables.first;
  }

  List<Map<String, dynamic>> get _columns => _currentTable['columns'] as List<Map<String, dynamic>>;

  List<Map<String, dynamic>> get _records => _currentTable['records'] as List<Map<String, dynamic>>;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  Future<bool> _exportTextAsFile({
    required String content,
    required String fileName,
    required String mimeType,
    bool addUtf8Bom = false,
  }) async {
    try {
      final bodyBytes = utf8.encode(content);
      final bytes = addUtf8Bom
          ? Uint8List.fromList([0xEF, 0xBB, 0xBF, ...bodyBytes])
          : Uint8List.fromList(bodyBytes);

      final isDesktop = !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.macOS ||
              defaultTargetPlatform == TargetPlatform.linux);

      if (isDesktop) {
        final outputPath = await FilePicker.platform.saveFile(
          dialogTitle: '保存先を選択してください',
          fileName: fileName,
          bytes: bytes,
        );
        return outputPath != null;
      } else if (!kIsWeb) {
        final tempDir = Directory.systemTemp;
        final tempFile = File('${tempDir.path}/$fileName');
        await tempFile.writeAsBytes(bytes, flush: true);
        final xFile = XFile(tempFile.path, mimeType: mimeType);
        await Share.shareXFiles([xFile], subject: fileName);
        return true;
      } else {
        final xFile = XFile.fromData(
          bytes,
          name: fileName,
          mimeType: mimeType,
        );
        await Share.shareXFiles([xFile], subject: fileName);
        return true;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ファイルの書き出しに失敗しました: $e')),
        );
      }
      return false;
    }
  }

  Future<String?> _pickAndReadTextFile({
    required List<String> allowedExtensions,
  }) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return null;

      final pickedFile = result.files.first;
      Uint8List? bytes = pickedFile.bytes;

      if (bytes == null && !kIsWeb && pickedFile.path != null) {
        bytes = await File(pickedFile.path!).readAsBytes();
      }

      if (bytes == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ファイルの中身を取得できませんでした（別の保存場所から試してください）'),
            ),
          );
        }
        return null;
      }

      var text = utf8.decode(bytes, allowMalformed: true);
      if (text.startsWith('\uFEFF')) {
        text = text.substring(1);
      }
      return text;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ファイル選択エラー: $e')),
        );
      }
      return null;
    }
  }

  List<String> _buildMergedOptions(String colId, List<String> baseList) {
    final result = List<String>.from(baseList);
    for (final rec in _records) {
      final val = (rec[colId] ?? '').trim();
      if (val.isNotEmpty && !result.contains(val)) {
        result.add(val);
      }
    }
    return result;
  }

  List<Map<String, dynamic>> _parseTablesList(List rawList) {
    return rawList.map<Map<String, dynamic>>((raw) {
      final map = Map<String, dynamic>.from(raw as Map);
      final cols = (map['columns'] as List)
          .map<Map<String, dynamic>>((c) => Map<String, String>.from(c as Map))
          .toList();
      final recs = (map['records'] as List)
          .map<Map<String, dynamic>>((r) => Map<String, String>.from(r as Map))
          .toList();
      return <String, dynamic>{
        'id': map['id'].toString(),
        'name': map['name'].toString(),
        'columns': cols,
        'records': recs,
      };
    }).toList();
  }

  Map<String, dynamic> _createDefaultSakeTable(String id, String name) {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'columns': <Map<String, dynamic>>[
        {'id': 'col_brand', 'label': '銘柄'},
        {'id': 'col_reading', 'label': '読み方'},
        {'id': 'col_brewery', 'label': '蔵元'},
        {'id': 'col_pref', 'label': '都道府県'},
        {'id': 'col_grade', 'label': '特定名称'},
        {'id': 'col_polish', 'label': '精米歩合(%)'},
        {'id': 'col_rating', 'label': '評価'},
        {'id': 'col_date', 'label': '記録日'},
        {'id': 'col_note', 'label': '味の印象・メモ'},
      ],
      'records': <Map<String, dynamic>>[
        {
          'col_brand': 'サンプル銘柄',
          'col_reading': 'さんぷるめいがら',
          'col_brewery': 'サンプル酒造',
          'col_pref': '山形県',
          'col_grade': '純米吟醸',
          'col_polish': '55',
          'col_rating': '4',
          'col_date': '2026-12-14',
          'col_note': '穏やかな吟醸香と透明感のある旨味。食中酒に最適。',
        },
      ],
    };
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final tablesJson = prefs.getString(_storageKeyTables);
    final savedActiveId = prefs.getString(_storageKeyActiveId);
    final savedBackupDate = prefs.getString(_storageKeyLastBackup);

    if (tablesJson != null) {
      final rawList = jsonDecode(tablesJson) as List;
      final loadedTables = _parseTablesList(rawList);

      if (loadedTables.isNotEmpty) {
        final exists = loadedTables.any((t) => t['id'] == savedActiveId);
        setState(() {
          _tables = loadedTables;
          _activeTableId =
              exists ? savedActiveId! : loadedTables.first['id'].toString();
          _lastBackupDate = savedBackupDate;
          _isLoading = false;
        });
        return;
      }
    }

    const defaultId = 'table_sake_1';
    setState(() {
      _tables = <Map<String, dynamic>>[
        _createDefaultSakeTable(defaultId, '日本酒リスト'),
      ];
      _activeTableId = defaultId;
      _lastBackupDate = savedBackupDate;
      _isLoading = false;
    });
    await _saveData();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKeyTables, jsonEncode(_tables));
    await prefs.setString(_storageKeyActiveId, _activeTableId);
  }

  Future<void> _recordBackupDate() async {
    final today = DateTime.now().toIso8601String().split('T').first;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKeyLastBackup, today);
    setState(() {
      _lastBackupDate = today;
    });
  }

  void _resetSearchAndSort() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _searchTargetColId = 'ALL';
      _sortColumnId = null;
      _sortAscending = true;
    });
  }

  Future<void> _openThemeSettingsDialog() async {
    String selectedSeed = widget.seedColorKey;
    String selectedBg = widget.bgColorKey;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('画面の色・背景設定'),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '背景色',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.bgColorPresets.entries.map((entry) {
                          final key = entry.key;
                          final data = entry.value;
                          final color = data['color'] as Color;
                          final label = data['label'].toString();
                          final isSelected = selectedBg == key;

                          return ChoiceChip(
                            selected: isSelected,
                            avatar: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey),
                              ),
                            ),
                            label: Text(label,
                                style: const TextStyle(fontSize: 12)),
                            onSelected: (_) async {
                              setDialogState(() => selectedBg = key);
                              await widget.onThemeChanged(
                                  selectedSeed, selectedBg);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'テーマカラー（ボタン・強調色）',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.seedColorPresets.entries.map((entry) {
                          final key = entry.key;
                          final data = entry.value;
                          final color = data['color'] as Color;
                          final label = data['label'].toString();
                          final isSelected = selectedSeed == key;

                          return ChoiceChip(
                            selected: isSelected,
                            avatar: CircleAvatar(
                              backgroundColor: color,
                              radius: 9,
                            ),
                            label: Text(label,
                                style: const TextStyle(fontSize: 12)),
                            onSelected: (_) async {
                              setDialogState(() => selectedSeed = key);
                              await widget.onThemeChanged(
                                  selectedSeed, selectedBg);
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('完了'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStarRow(String rawValue, {double size = 16}) {
    final score = int.tryParse(rawValue.trim()) ?? 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return Icon(
          i < score ? Icons.star : Icons.star_border,
          size: size,
          color: i < score ? Colors.amber.shade700 : Colors.grey.shade400,
        );
      }),
    );
  }

  Widget _buildCellWidget(String label, String rawValue) {
    if (isImageBase64(rawValue)) {
      final bytes = decodeBase64Image(rawValue);
      if (bytes != null) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.memory(
            bytes,
            width: 40,
            height: 40,
            fit: BoxFit.cover,
          ),
        );
      }
    }

    if (label.contains('評価')) {
      final score = int.tryParse(rawValue.trim());
      if (score != null && score >= 1 && score <= 5) {
        return _buildStarRow(rawValue, size: 16);
      }
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Text(
        rawValue,
        overflow: TextOverflow.ellipsis,
        maxLines: 2,
      ),
    );
  }

  Widget _buildCardListView(List<int> filteredIndices) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 84),
      itemCount: filteredIndices.length,
      itemBuilder: (context, listIdx) {
        final originalIndex = filteredIndices[listIdx];
        final record = _records[originalIndex];

        final firstCol = _columns.first;
        final firstId = firstCol['id'].toString();
        final titleText = (record[firstId] ?? '').trim();

        String readingText = '';
        String? readingColId;
        for (final cm in _columns) {
          if ((cm['label'] ?? '') == '読み方') {
            readingColId = cm['id'].toString();
            readingText = (record[readingColId] ?? '').trim();
            break;
          }
        }

        String ratingText = '';
        String? ratingColId;
        for (final cm in _columns) {
          if ((cm['label'] ?? '').contains('評価')) {
            ratingColId = cm['id'].toString();
            ratingText = (record[ratingColId] ?? '').trim();
            break;
          }
        }

        final chipItems = <Map<String, dynamic>>[];
        final noteItems = <Map<String, dynamic>>[];
        final imageItems = <Map<String, dynamic>>[];

                for (int i = 1; i < _columns.length; i++) {
          final cm = _columns[i];
          final cId = cm['id'].toString();
          final cLabel = (cm['label'] ?? '').toString();
          if (cId == readingColId || cId == ratingColId) continue;

          final val = (record[cId] ?? '').trim();
          if (val.isEmpty) continue;

          // 列名に「画像」「写真」を含むか、画像データなら imageItems へ
          if (cLabel.contains('画像') || cLabel.contains('写真') || isImageBase64(val)) {
            if (isImageBase64(val)) {
              imageItems.add({'label': cLabel, 'value': val});
            }
            continue;
          }

          final isNote = cLabel.contains('メモ') ||
              cLabel.contains('印象') ||
              cLabel.contains('感想');
          if (isNote) {
            noteItems.add({'label': cLabel, 'value': val});
          } else {
            chipItems.add({'label': cLabel, 'value': val});
          }
        }

        

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 1.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openRecordDialog(existingIndex: originalIndex),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (readingText.isNotEmpty)
                              Text(
                                readingText,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            Text(
                              titleText.isEmpty ? '（未入力）' : titleText,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (ratingText.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _buildStarRow(ratingText, size: 18),
                      ],
                    ],
                  ),
                  if (imageItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: imageItems.map((m) {
                        final bytes = decodeBase64Image(m['value'].toString());
                        if (bytes == null) return const SizedBox.shrink();
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            bytes,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  
                  if (chipItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: chipItems.map((m) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${m['label']}: ${m['value']}',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  if (noteItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ...noteItems.map((m) {
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${m['value']}',
                          style: const TextStyle(fontSize: 13, height: 1.4),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _buildFullBackupJson() {
    final payload = {
      'app': 'custom_record_table',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'activeTableId': _activeTableId,
      'tables': _tables,
    };
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(payload);
  }

  Future<String?> _restoreFromJsonString(
    String jsonText,
    String restoreMode,
    BuildContext dialogContext,
  ) async {
    try {
      final trimmed = jsonText.trim();
      if (trimmed.isEmpty) {
        return 'ファイルの中身が空です（0バイトのファイルが選ばれています）';
      }

      final decoded = jsonDecode(trimmed);
      List rawTables;
      String? importedActiveId;

      if (decoded is Map && decoded['tables'] is List) {
        rawTables = decoded['tables'] as List;
        importedActiveId = decoded['activeTableId']?.toString();
      } else if (decoded is List) {
        rawTables = decoded;
      } else {
        return 'リストデータが見つかりません（別の種類のファイルが選ばれています）';
      }

      final parsedTables = _parseTablesList(rawTables);
      if (parsedTables.isEmpty) {
        return 'リストデータが0件です';
      }

      if (restoreMode == 'overwrite') {
        final hasActive = parsedTables.any((t) => t['id'] == importedActiveId);
        setState(() {
          _tables = parsedTables;
          _activeTableId = hasActive
              ? importedActiveId!
              : parsedTables.first['id'].toString();
        });
      } else {
        final now = DateTime.now().millisecondsSinceEpoch;
        final existingNames =
            _tables.map((t) => t['name'].toString()).toSet();
        final merged = <Map<String, dynamic>>[];

        for (int i = 0; i < parsedTables.length; i++) {
          final t = Map<String, dynamic>.from(parsedTables[i]);
          var newName = t['name'].toString();
          if (existingNames.contains(newName)) {
            newName = '$newName (復元)';
          }
          existingNames.add(newName);

          merged.add(<String, dynamic>{
            ...t,
            'id': 'table_${now}_$i',
            'name': newName,
          });
        }
        setState(() {
          _tables.addAll(merged);
          _activeTableId = merged.first['id'].toString();
        });
      }

      _resetSearchAndSort();
      await _saveData();

      if (dialogContext.mounted) {
        Navigator.pop(dialogContext);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${parsedTables.length}個のリストを復元しました')),
        );
      }
      return null;
    } catch (e) {
      return '復元エラー: $e';
    }
  }

  Future<void> _openFullBackupDialog() async {
    final backupJsonText = _buildFullBackupJson();
    final restoreController = TextEditingController();
    String restoreMode = 'merge';
    String? errorMessage;
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final defaultFileName = 'マイリスト_バックアップ_$todayStr.json';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final colorScheme = Theme.of(dialogContext).colorScheme;
            return AlertDialog(
              title: const Text('データの保存・引継ぎ'),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            border: Border.all(color: Colors.red.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            errorMessage!,
                            style: TextStyle(
                              color: Colors.red.shade900,
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.save_alt, size: 20),
                                SizedBox(width: 6),
                                Text(
                                  '1. 今のデータをファイルに保存する',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'スマホの「ファイル」やGoogleドライブ、自分宛てのLINEなどに保存しておくと、機種変更や万が一のときも安心です。',
                              style: TextStyle(fontSize: 12.5, height: 1.4),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _lastBackupDate != null
                                  ? '前回の保存日: $_lastBackupDate'
                                  : '※ まだ一度も保存されていません',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _lastBackupDate != null
                                    ? colorScheme.primary
                                    : Colors.deepOrange,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () async {
                                  final ok = await _exportTextAsFile(
                                    content: backupJsonText,
                                    fileName: defaultFileName,
                                    mimeType: 'application/json',
                                  );
                                  if (ok) {
                                    await _recordBackupDate();
                                    setDialogState(() {
                                      errorMessage = null;
                                    });
                                  }
                                },
                                icon: const Icon(Icons.file_download),
                                label: const Text('保存用ファイルを書き出す・送る'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          border: Border.all(color: colorScheme.outlineVariant),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.folder_open, size: 20),
                                SizedBox(width: 6),
                                Text(
                                  '2. 保存したファイルから復元する',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: restoreMode,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: '復元のしかた',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'merge',
                                  child: Text('今のリストを残したまま、別リストとして追加'),
                                ),
                                DropdownMenuItem(
                                  value: 'overwrite',
                                  child: Text('今のデータを消して、ファイルの内容に戻す'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() => restoreMode = val);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final text = await _pickAndReadTextFile(
                                    allowedExtensions: ['json', 'txt'],
                                  );
                                  if (text != null && dialogContext.mounted) {
                                    final err = await _restoreFromJsonString(
                                      text,
                                      restoreMode,
                                      dialogContext,
                                    );
                                    if (err != null && dialogContext.mounted) {
                                      setDialogState(() {
                                        errorMessage = err;
                                      });
                                    }
                                  }
                                },
                                icon: const Icon(Icons.upload_file),
                                label: const Text('保存ファイルを選んで復元する'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text(
                          'テキストのコピー・貼り付けを使う（上級者向け）',
                          style: TextStyle(fontSize: 12),
                        ),
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                      ClipboardData(text: backupJsonText));
                                  await _recordBackupDate();
                                  setDialogState(() {
                                    errorMessage = null;
                                  });
                                },
                                icon: const Icon(Icons.copy, size: 16),
                                label: const Text('全データをコピー'),
                              ),
                            ],
                          ),
                          TextField(
                            controller: restoreController,
                            maxLines: 4,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'コピーしたテキストをここに貼り付け',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () async {
                                final err = await _restoreFromJsonString(
                                  restoreController.text,
                                  restoreMode,
                                  dialogContext,
                                );
                                if (err != null && dialogContext.mounted) {
                                  setDialogState(() {
                                    errorMessage = err;
                                  });
                                }
                              },
                              child: const Text('貼り付けたテキストから復元'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('閉じる'),
                ),
              ],
            );
          },
        );
      },
    );

    restoreController.dispose();
  }

  Future<void> _sortByColumn(String colId, bool ascending) async {
    setState(() {
      _sortColumnId = colId;
      _sortAscending = ascending;

      _records.sort((a, b) {
        final rawA = (a[colId] ?? '').trim();
        final rawB = (b[colId] ?? '').trim();

        if (rawA.isEmpty && rawB.isEmpty) return 0;
        if (rawA.isEmpty) return 1;
        if (rawB.isEmpty) return -1;

        final numA = double.tryParse(rawA);
        final numB = double.tryParse(rawB);
        int result;
        if (numA != null && numB != null) {
          result = numA.compareTo(numB);
        } else {
          result = rawA.toLowerCase().compareTo(rawB.toLowerCase());
        }

        return ascending ? result : -result;
      });
    });

    await _saveData();
  }

  Future<void> _openCreateTableDialog() async {
    final controller = TextEditingController();
    String templateType = 'sake';

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('新しいリストを作成'),
              content: SizedBox(
                width: 440,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        labelText: 'リストの名前（例：東北の銘酒、購入予定リスト）',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: templateType,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: '初期項目のテンプレート',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'sake',
                          child: Text('マイリストテンプレート（銘柄・読み方・蔵元・都道府県・評価など）'),
                        ),
                        DropdownMenuItem(
                          value: 'blank',
                          child: Text('シンプルテンプレート（タイトル・メモのみ）'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => templateType = val);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('キャンセル'),
                ),
                FilledButton(
                  onPressed: () {
                    if (controller.text.trim().isNotEmpty) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  child: const Text('作成'),
                ),
              ],
            );
          },
        );
      },
    );

    final name = controller.text.trim();
    controller.dispose();

    if (created == true && name.isNotEmpty) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final newId = 'table_$now';

      Map<String, dynamic> newTable;
      if (templateType == 'sake') {
        newTable = <String, dynamic>{
          'id': newId,
          'name': name,
          'columns': <Map<String, dynamic>>[
            {'id': 'col_${now}_1', 'label': '銘柄'},
            {'id': 'col_${now}_2', 'label': '読み方'},
            {'id': 'col_${now}_3', 'label': '蔵元'},
            {'id': 'col_${now}_4', 'label': '都道府県'},
            {'id': 'col_${now}_5', 'label': '特定名称'},
            {'id': 'col_${now}_6', 'label': '精米歩合(%)'},
            {'id': 'col_${now}_7', 'label': '評価'},
            {'id': 'col_${now}_8', 'label': '記録日'},
            {'id': 'col_${now}_9', 'label': '味の印象・メモ'},
          ],
          'records': <Map<String, dynamic>>[],
        };
      } else {
        newTable = <String, dynamic>{
          'id': newId,
          'name': name,
          'columns': <Map<String, dynamic>>[
            {'id': 'col_${now}_1', 'label': 'タイトル'},
            {'id': 'col_${now}_2', 'label': 'メモ'},
          ],
          'records': <Map<String, dynamic>>[],
        };
      }

      setState(() {
        _tables.add(newTable);
        _activeTableId = newId;
      });
      _resetSearchAndSort();
      await _saveData();
    }
  }

  Future<void> _openManageCurrentTableDialog() async {
    final controller =
        TextEditingController(text: _currentTable['name'].toString());

    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('リストの設定'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'リストの名前',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            if (_tables.length > 1)
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, 'delete'),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('このリストを削除'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  Navigator.pop(dialogContext, 'rename');
                }
              },
              child: const Text('名前を保存'),
            ),
          ],
        );
      },
    );

    final newName = controller.text.trim();
    controller.dispose();

    if (action == 'rename' && newName.isNotEmpty) {
      setState(() {
        _currentTable['name'] = newName;
      });
      await _saveData();
    } else if (action == 'delete' && _tables.length > 1) {
      setState(() {
        _tables.removeWhere((t) => t['id'] == _activeTableId);
        _activeTableId = _tables.first['id'].toString();
      });
      _resetSearchAndSort();
      await _saveData();
    }
  }

  String _escapeCsvCell(String value) {
    final needsQuotes =
        value.contains(',') || value.contains('\n') || value.contains('"');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  String _buildCsvString() {
    final buffer = StringBuffer();
    final headerLine = _columns
        .map((col) => _escapeCsvCell((col['label'] ?? '').toString()))
        .join(',');
    buffer.writeln(headerLine);

    for (final record in _records) {
      final rowLine = _columns.map((col) {
        final colId = col['id'].toString();
        final raw = (record[colId] ?? '').toString();
        final exportVal = isImageBase64(raw) ? '[画像]' : raw;
        return _escapeCsvCell(exportVal);
      }).join(',');
      buffer.writeln(rowLine);
    }
    return buffer.toString();
  }

  List<List<String>> _parseCsvText(String input) {
    final rows = <List<String>>[];
    var currentRow = <String>[];
    final currentField = StringBuffer();
    var inQuotes = false;

    final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    for (int i = 0; i < normalized.length; i++) {
      final char = normalized[i];
      if (inQuotes) {
        if (char == '"') {
          if (i + 1 < normalized.length && normalized[i + 1] == '"') {
            currentField.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          currentField.write(char);
        }
      } else {
        if (char == '"') {
          inQuotes = true;
        } else if (char == ',') {
          currentRow.add(currentField.toString());
          currentField.clear();
        } else if (char == '\n') {
          currentRow.add(currentField.toString());
          currentField.clear();
          rows.add(currentRow);
          currentRow = <String>[];
        } else {
          currentField.write(char);
        }
      }
    }

    if (currentField.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(currentField.toString());
      rows.add(currentRow);
    }

    return rows
        .where((r) => !(r.length == 1 && r.first.trim().isEmpty))
        .toList();
  }

  Future<void> _openCsvExportDialog() async {
    final csvText = _buildCsvString();
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final tableName = _currentTable['name'].toString();
    final fileName = '${tableName}_$todayStr.csv';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Excel用ファイル出力（$tableName）'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'ExcelやGoogleスプレッドシートでそのまま開ける形式（.csv）で保存します。',
                  style: TextStyle(fontSize: 13.5, height: 1.4),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    final ok = await _exportTextAsFile(
                      content: csvText,
                      fileName: fileName,
                      mimeType: 'text/csv',
                      addUtf8Bom: true,
                    );
                    if (ok && dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                    if (ok && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Excel用ファイル（.csv）を出力しました')),
                      );
                    }
                  },
                  icon: const Icon(Icons.table_view),
                  label: const Text('Excel用ファイル（.csv）を保存・共有'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: csvText));
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('表データをコピーしました')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('文字としてコピーする'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('閉じる'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _applyCsvImport(
    String rawCsvText,
    String importMode,
    String newTableName,
    BuildContext dialogContext,
  ) async {
    final parsed = _parseCsvText(rawCsvText);
    if (parsed.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('有効なデータが見つかりませんでした')),
        );
      }
      return;
    }

    if (dialogContext.mounted) {
      Navigator.pop(dialogContext);
    }

    final headers = parsed.first;
    final dataRows = parsed.skip(1).toList();
    final now = DateTime.now().millisecondsSinceEpoch;

    if (importMode == 'new_table') {
      final newCols = <Map<String, dynamic>>[];
      for (int c = 0; c < headers.length; c++) {
        final rawLabel = headers[c].trim();
        final label = rawLabel.isEmpty ? '項目${c + 1}' : rawLabel;
        newCols.add({'id': 'col_${now}_$c', 'label': label});
      }

      final newRecs = <Map<String, dynamic>>[];
      for (final row in dataRows) {
        final rec = <String, String>{};
        for (int c = 0; c < newCols.length; c++) {
          rec[newCols[c]['id']!] = c < row.length ? row[c] : '';
        }
        newRecs.add(rec);
      }

      final newTableId = 'table_$now';
      final tName =
          newTableName.trim().isEmpty ? 'インポートリスト' : newTableName.trim();

      setState(() {
        _tables.add(<String, dynamic>{
          'id': newTableId,
          'name': tName,
          'columns': newCols,
          'records': newRecs,
        });
        _activeTableId = newTableId;
      });
      _resetSearchAndSort();
      await _saveData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('「$tName」を作成し、${newRecs.length}件を取り込みました')),
        );
      }
    } else {
      int addedCount = 0;
      setState(() {
        final colIndexToId = <int, String>{};
        for (int c = 0; c < headers.length; c++) {
          final rawLabel = headers[c].trim();
          final hLabel = rawLabel.isEmpty ? '項目${c + 1}' : rawLabel;

          Map<String, dynamic>? existingCol;
          for (final col in _columns) {
            if (col['label'] == hLabel) {
              existingCol = col;
              break;
            }
          }

          if (existingCol != null) {
            colIndexToId[c] = existingCol['id'].toString();
          } else {
            final newColId = 'col_${now}_$c';
            _columns.add({'id': newColId, 'label': hLabel});
            colIndexToId[c] = newColId;
          }
        }

        for (final row in dataRows) {
          final rec = <String, String>{};
          for (int c = 0; c < headers.length; c++) {
            final targetId = colIndexToId[c]!;
            rec[targetId] = c < row.length ? row[c] : '';
          }
          _records.add(rec);
          addedCount++;
        }
      });
      await _saveData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$addedCount件のデータを追加しました')),
        );
      }
    }
  }

  Future<void> _openCsvImportDialog() async {
    final csvController = TextEditingController();
    final tableNameController = TextEditingController(
      text: 'インポート_${_tables.length + 1}',
    );
    String importMode = 'new_table';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Excel・CSVファイル読込'),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Excel等で保存したCSVファイル（.csv）を選んで取り込めます。',
                        style: TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: importMode,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: '取り込み方法',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'new_table',
                            child: Text('新しいリストとして作成する'),
                          ),
                          DropdownMenuItem(
                            value: 'append',
                            child:
                                Text('現在のリスト（${_currentTable['name']}）に行を追加する'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => importMode = val);
                          }
                        },
                      ),
                      if (importMode == 'new_table') ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: tableNameController,
                          decoration: const InputDecoration(
                            labelText: '新しいリストの名前',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () async {
                          final text = await _pickAndReadTextFile(
                            allowedExtensions: ['csv', 'txt'],
                          );
                          if (text != null && dialogContext.mounted) {
                            await _applyCsvImport(
                              text,
                              importMode,
                              tableNameController.text,
                              dialogContext,
                            );
                          }
                        },
                        icon: const Icon(Icons.folder_open),
                        label: const Text('CSVファイルを選んで取り込む'),
                      ),
                      const SizedBox(height: 8),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text(
                          'テキストを直接貼り付ける（上級者向け）',
                          style: TextStyle(fontSize: 12),
                        ),
                        children: [
                          TextField(
                            controller: csvController,
                            maxLines: 5,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                            ),
                            decoration: const InputDecoration(
                              hintText: '銘柄,蔵元,都道府県,特定名称,評価\n田酒,西田酒造店,青森県,特別純米,5',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () async {
                                await _applyCsvImport(
                                  csvController.text,
                                  importMode,
                                  tableNameController.text,
                                  dialogContext,
                                );
                              },
                              child: const Text('貼り付けた文字から取り込む'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('閉じる'),
                ),
              ],
            );
          },
        );
      },
    );

    csvController.dispose();
    tableNameController.dispose();
  }

  Widget _buildHybridComboField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required List<String> options,
    required void Function(VoidCallback) setDialogState,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        onChanged: (_) => setDialogState(() {}),
        decoration: InputDecoration(
          labelText: label,
          hintText: hintText,
          border: const OutlineInputBorder(),
          suffixIcon: PopupMenuButton<String>(
            tooltip: '候補から選ぶ',
            icon: const Icon(Icons.arrow_drop_down),
            onSelected: (selected) {
              setDialogState(() {
                controller.text = selected;
              });
            },
            itemBuilder: (context) {
              return options.map((opt) {
                return PopupMenuItem<String>(
                  value: opt,
                  child: Text(opt),
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openRecordDialog({int? existingIndex}) async {
    if (_columns.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('先に「列を追加」から項目を作成してください')),
      );
      return;
    }

    final isEdit = existingIndex != null;
    final initialData = isEdit ? _records[existingIndex] : <String, String>{};
    final todayStr = DateTime.now().toIso8601String().split('T').first;

    final controllers = <String, TextEditingController>{};
    for (final col in _columns) {
      final id = col['id'].toString();
      final label = col['label'].toString();
      var initVal = (initialData[id] ?? '').toString();
      if (!isEdit &&
          initVal.isEmpty &&
          (label.contains('日') || label.toLowerCase().contains('date'))) {
        initVal = todayStr;
      }
      controllers[id] = TextEditingController(text: initVal);
    }

    final dialogResult = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(isEdit ? '記録の編集' : '新規記録を追加'),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _columns.map((col) {
                      final id = col['id'].toString();
                      final label = col['label'].toString();
                      final ctrl = controllers[id]!;

                      if (label.contains('評価')) {
                        final currentStar = int.tryParse(ctrl.text.trim()) ?? 0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: label,
                              border: const OutlineInputBorder(),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                            ),
                            child: Row(
                              children: [
                                ...List.generate(5, (i) {
                                  final starVal = i + 1;
                                  return IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: Icon(
                                      starVal <= currentStar
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: starVal <= currentStar
                                          ? Colors.amber.shade700
                                          : Colors.grey,
                                      size: 28,
                                    ),
                                    onPressed: () {
                                      setDialogState(() {
                                        ctrl.text = starVal.toString();
                                      });
                                    },
                                  );
                                }),
                                const SizedBox(width: 8),
                                Text(
                                  currentStar > 0 ? '★$currentStar' : '未選択',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (label == '特定名称') {
                        final options = _buildMergedOptions(
                            id, _baseTokuteiMeishoOptions);
                        return _buildHybridComboField(
                          controller: ctrl,
                          label: label,
                          hintText: '直接入力（例: 極寒純米）または右の▼から選択',
                          options: options,
                          setDialogState: setDialogState,
                        );
                      }

                      if (label == '都道府県' || label == '産地') {
                        final options =
                            _buildMergedOptions(id, _basePrefectures);
                        return _buildHybridComboField(
                          controller: ctrl,
                          label: label,
                          hintText: '直接入力または▼から選択',
                          options: options,
                          setDialogState: setDialogState,
                        );
                      }

                      if (label.contains('日') ||
                          label.toLowerCase().contains('date')) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                            controller: ctrl,
                            decoration: InputDecoration(
                              labelText: label,
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.calendar_today, size: 18),
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: dialogContext,
                                    initialDate: DateTime.tryParse(ctrl.text) ??
                                        DateTime.now(),
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100),
                                  );
                                  if (picked != null) {
                                    setDialogState(() {
                                      ctrl.text = picked
                                          .toIso8601String()
                                          .split('T')
                                          .first;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        );
                      }

                                            // 「画像」または「写真」を含む列だけ画像専用にする
                      if (label.contains('画像') || label.contains('写真')) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: label,
                              border: const OutlineInputBorder(),
                            ),
                            child: Row(
                              children: [
                                ImageCell(
                                  base64Image: ctrl.text,
                                  onChanged: (newBase64) {
                                    setDialogState(() {
                                      ctrl.text = newBase64;
                                    });
                                  },
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    isImageBase64(ctrl.text)
                                        ? '画像をタップして拡大・変更・削除'
                                        : 'アイコンをタップして写真を選択',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final isMultiLine = label.contains('メモ') ||
                          label.contains('印象') ||
                          label.contains('感想');

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextField(
                          controller: ctrl,
                          maxLines: isMultiLine ? 3 : 1,
                          decoration: InputDecoration(
                            labelText: label,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              actions: [
                if (isEdit)
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, {'action': 'delete'});
                    },
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('削除'),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('キャンセル'),
                ),
                FilledButton(
                  onPressed: () {
                    final newRecord = <String, String>{};
                    for (final col in _columns) {
                      final id = col['id'].toString();
                      newRecord[id] = controllers[id]!.text;
                    }
                    Navigator.pop(
                      dialogContext,
                      {'action': 'save', 'record': newRecord},
                    );
                  },
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
      },
    );

    for (final c in controllers.values) {
      c.dispose();
    }

    if (dialogResult != null) {
      if (dialogResult['action'] == 'delete' && isEdit) {
        setState(() {
          _records.removeAt(existingIndex);
        });
        await _saveData();
      } else if (dialogResult['action'] == 'save') {
        final newRecord = dialogResult['record'] as Map<String, String>;
        setState(() {
          if (isEdit) {
            _records[existingIndex] = newRecord;
          } else {
            _records.add(newRecord);
          }
        });
        await _saveData();
      }
    }
  }

  Future<void> _openAddColumnDialog() async {
    final controller = TextEditingController();
    const quickSuggestions = [
      '画像',
      '酒米（原料米）',
      '酵母',
      '日本酒度',
      '酸度',
      'アルコール度数',
      '火入れ・生酒',
      '飲んだ温度帯',
      '購入店・価格',
    ];

    final newLabel = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('列（項目）を追加'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: '新しい項目名',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '候補から選ぶ：',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: quickSuggestions.map((label) {
                    return ActionChip(
                      label: Text(label, style: const TextStyle(fontSize: 12)),
                      onPressed: () {
                        controller.text = label;
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () {
                final text = controller.text.trim();
                if (text.isNotEmpty) Navigator.pop(dialogContext, text);
              },
              child: const Text('追加'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (newLabel != null) {
      final newId = 'col_${DateTime.now().millisecondsSinceEpoch}';
      setState(() {
        _columns.add({'id': newId, 'label': newLabel});
      });
      await _saveData();
    }
  }

  Future<void> _moveColumn(int fromIndex, int toIndex) async {
    if (toIndex < 0 || toIndex >= _columns.length) return;
    setState(() {
      final moved = _columns.removeAt(fromIndex);
      _columns.insert(toIndex, moved);
    });
    await _saveData();
  }

  Future<void> _openEditColumnDialog(int colIndex) async {
    final targetCol = _columns[colIndex];
    final colId = targetCol['id'].toString();
    final controller =
        TextEditingController(text: targetCol['label'].toString());
    final canMoveLeft = colIndex > 0;
    final canMoveRight = colIndex < _columns.length - 1;

    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('列の編集・並び替え・削除'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: '項目名',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '列の位置を移動',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: canMoveLeft
                            ? () => Navigator.pop(dialogContext, 'move_left')
                            : null,
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('左へ移動'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: canMoveRight
                            ? () => Navigator.pop(dialogContext, 'move_right')
                            : null,
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: const Text('右へ移動'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'delete'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('この列を削除'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  Navigator.pop(dialogContext, 'rename');
                }
              },
              child: const Text('名前を変更'),
            ),
          ],
        );
      },
    );

    final updatedLabel = controller.text.trim();
    controller.dispose();

    if (action == 'rename' && updatedLabel.isNotEmpty) {
      setState(() {
        _columns[colIndex]['label'] = updatedLabel;
      });
      await _saveData();
    } else if (action == 'move_left') {
      await _moveColumn(colIndex, colIndex - 1);
    } else if (action == 'move_right') {
      await _moveColumn(colIndex, colIndex + 1);
    } else if (action == 'delete') {
      setState(() {
        _columns.removeAt(colIndex);
        for (final rec in _records) {
          rec.remove(colId);
        }
        if (_searchTargetColId == colId) {
          _searchTargetColId = 'ALL';
        }
        if (_sortColumnId == colId) {
          _sortColumnId = null;
        }
      });
      await _saveData();
    }
  }

  List<int> _getFilteredRecordIndices() {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      return List<int>.generate(_records.length, (i) => i);
    }

    final matchedIndices = <int>[];
    for (int i = 0; i < _records.length; i++) {
      final rec = _records[i];
      if (_searchTargetColId == 'ALL') {
        final hit = _columns.any((col) {
          final val = (rec[col['id']] ?? '').toLowerCase();
          return val.contains(q);
        });
        if (hit) matchedIndices.add(i);
      } else {
        final val = (rec[_searchTargetColId] ?? '').toLowerCase();
        if (val.contains(q)) matchedIndices.add(i);
      }
    }
    return matchedIndices;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final validSearchTarget = _searchTargetColId == 'ALL' ||
            _columns.any((c) => c['id'] == _searchTargetColId)
        ? _searchTargetColId
        : 'ALL';

    final filteredIndices = _getFilteredRecordIndices();

    final sortColumnIndex = _sortColumnId == null
        ? null
        : _columns.indexWhere((c) => c['id'] == _sortColumnId);
    final validSortColumnIndex =
        (sortColumnIndex != null && sortColumnIndex >= 0)
            ? sortColumnIndex
            : null;

    final screenWidth = MediaQuery.of(context).size.width;
    final useCardView = _viewMode == 'card' ||
        (_viewMode == 'auto' && screenWidth < 640);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: DropdownButton<String>(
                value: _activeTableId,
                isExpanded: true,
                isDense: true,
                underline: const SizedBox(),
                style: Theme.of(context).textTheme.titleLarge,
                items: _tables.map((table) {
                  return DropdownMenuItem<String>(
                    value: table['id'].toString(),
                    child: Text(
                      table['name'].toString(),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  );
                }).toList(),
                onChanged: (selectedId) {
                  if (selectedId != null && selectedId != _activeTableId) {
                    setState(() {
                      _activeTableId = selectedId;
                    });
                    _resetSearchAndSort();
                    _saveData();
                  }
                },
              ),
            ),
            IconButton(
              tooltip: 'リストの名前変更・削除',
              icon: const Icon(Icons.settings, size: 20),
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              onPressed: _openManageCurrentTableDialog,
            ),
            IconButton(
              tooltip: '新しいリストを作成',
              icon: const Icon(Icons.create_new_folder_outlined, size: 20),
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              onPressed: _openCreateTableDialog,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '画面の色・背景設定',
            icon: const Icon(Icons.palette_outlined),
            onPressed: _openThemeSettingsDialog,
          ),
          if (screenWidth >= 740) ...[
            TextButton.icon(
              onPressed: _openAddColumnDialog,
              icon: const Icon(Icons.view_column),
              label: const Text('列を追加'),
            ),
            TextButton.icon(
              onPressed: _openCsvImportDialog,
              icon: const Icon(Icons.upload_file),
              label: const Text('Excel・CSV読込'),
            ),
            TextButton.icon(
              onPressed: _openCsvExportDialog,
              icon: const Icon(Icons.table_view),
              label: const Text('Excel用出力'),
            ),
            TextButton.icon(
              onPressed: _openFullBackupDialog,
              icon: const Icon(Icons.save_alt),
              label: const Text('データの保存・引継ぎ'),
            ),
          ] else
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (val) {
                if (val == 'add_col') _openAddColumnDialog();
                if (val == 'csv_in') _openCsvImportDialog();
                if (val == 'csv_out') _openCsvExportDialog();
                if (val == 'backup') _openFullBackupDialog();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'add_col', child: Text('列を追加')),
                PopupMenuItem(value: 'csv_in', child: Text('Excel・CSV読込')),
                PopupMenuItem(value: 'csv_out', child: Text('Excel用出力')),
                PopupMenuItem(value: 'backup', child: Text('データの保存・引継ぎ')),
              ],
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: '絞り込み',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(
                  width: 165,
                  child: DropdownButtonFormField<String>(
                    initialValue: validSearchTarget,
                    decoration: const InputDecoration(
                      labelText: '検索対象列',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'ALL',
                        child: Text('すべての列'),
                      ),
                      ..._columns.map((col) {
                        return DropdownMenuItem<String>(
                          value: col['id'].toString(),
                          child: Text((col['label'] ?? '').toString()),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _searchTargetColId = val);
                      }
                    },
                  ),
                ),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: 'auto',
                      label: Text(
                        '自動',
                        style: TextStyle(fontSize: 12),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    ButtonSegment(
                      value: 'table',
                      icon: Icon(Icons.table_chart, size: 15),
                      label: Text(
                        '表',
                        style: TextStyle(fontSize: 12),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    ButtonSegment(
                      value: 'card',
                      icon: Icon(Icons.view_agenda, size: 15),
                      label: Text(
                        'カード',
                        style: TextStyle(fontSize: 12),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ],
                  selected: {_viewMode},
                  onSelectionChanged: (newSelection) {
                    setState(() {
                      _viewMode = newSelection.first;
                    });
                  },
                ),
                Text(
                  '表示: ${filteredIndices.length} / ${_records.length} 件',
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _columns.isEmpty
                ? const Center(child: Text('列がありません。右上の「列を追加」から作成してください。'))
                : _records.isEmpty
                    ? const Center(child: Text('データがありません。右下の＋から追加してください。'))
                    : filteredIndices.isEmpty
                        ? const Center(child: Text('検索条件に一致するデータがありません。'))
                        : useCardView
                            ? _buildCardListView(filteredIndices)
                            : SingleChildScrollView(
                                scrollDirection: Axis.vertical,
                                padding: const EdgeInsets.only(bottom: 72),
                                child: SingleChildScrollView(
                                  controller: _horizontalScrollController,
                                  scrollDirection: Axis.horizontal,
                                  child: DataTable(
                                    sortColumnIndex: validSortColumnIndex,
                                    sortAscending: _sortAscending,
                                    border: TableBorder.all(
                                      color: colorScheme.outlineVariant,
                                    ),
                                    headingRowColor: WidgetStateProperty.all(
                                      colorScheme.primaryContainer
                                          .withValues(alpha: 0.45),
                                    ),
                                    columns: List.generate(_columns.length,
                                        (colIndex) {
                                      final col = _columns[colIndex];
                                      final colId = col['id'].toString();
                                      return DataColumn(
                                        onSort: (_, ascending) =>
                                            _sortByColumn(colId, ascending),
                                        label: InkWell(
                                          onTap: () =>
                                              _openEditColumnDialog(colIndex),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 4),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  (col['label'] ?? '')
                                                      .toString(),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(
                                                  Icons.edit,
                                                  size: 14,
                                                  color: colorScheme.primary,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                    rows: filteredIndices.map((originalIndex) {
                                      final record = _records[originalIndex];
                                      return DataRow(
                                        cells: _columns.map((colMap) {
                                          final colId = colMap['id'].toString();
                                          final label =
                                              (colMap['label'] ?? '')
                                                  .toString();
                                          final val = (record[colId] ?? '')
                                              .toString();
                                          return DataCell(
                                            _buildCellWidget(label, val),
                                            onTap: () => _openRecordDialog(
                                                existingIndex: originalIndex),
                                          );
                                        }).toList(),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openRecordDialog(),
        icon: const Icon(Icons.add),
        label: const Text('記録を追加'),
      ),
    );
  }
}
