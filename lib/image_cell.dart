import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Base64文字列を画像データ(Uint8List)に安全に変換するヘルパー
Uint8List? decodeBase64Image(String? value) {
  if (value == null || value.isEmpty) return null;
  try {
    return base64Decode(value);
  } catch (_) {
    return null;
  }
}

/// CSV出力時にBase64文字列をそのまま出さないための簡易判定
bool isImageBase64(String? value) {
  if (value == null || value.length < 100) return false;
  return value.startsWith('/9j/') || // JPEG
      value.startsWith('iVBORw0KGgo') || // PNG
      value.startsWith('UklGR'); // WebP
}

/// 表のセルに表示する画像サムネイル＆拡大・編集・削除ダイアログ
class ImageCell extends StatelessWidget {
  /// 保存済みのBase64文字列（画像なしの場合は空文字またはnull）
  final String? base64Image;

  /// 画像が追加・変更・削除されたときに呼ばれるコールバック（新しいBase64文字列、削除時は空文字）
  final ValueChanged<String> onChanged;

  const ImageCell({
    super.key,
    required this.base64Image,
    required this.onChanged,
  });

  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 70,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final encoded = base64Encode(bytes);
    onChanged(encoded);
  }

  void _openPreviewDialog(BuildContext context) {
    final bytes = decodeBase64Image(base64Image);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('写真'),
          content: bytes != null
              ? ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                    ),
                  ),
                )
              : const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    '写真が登録されていません',
                    textAlign: TextAlign.center,
                  ),
                ),
          actions: [
            if (bytes != null)
              TextButton(
                onPressed: () {
                  onChanged('');
                  Navigator.of(dialogContext).pop();
                },
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('削除'),
              ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('閉じる'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _pickImage(context);
              },
              icon: const Icon(Icons.photo_library, size: 18),
              label: Text(bytes != null ? '変更' : '写真を選ぶ'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bytes = decodeBase64Image(base64Image);

    return InkWell(
      onTap: () => _openPreviewDialog(context),
      borderRadius: BorderRadius.circular(6),
      child: Center(
        child: bytes != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.memory(
                  bytes,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                ),
              )
            : Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Icon(
                  Icons.add_a_photo_outlined,
                  size: 20,
                  color: Colors.grey.shade700,
                ),
              ),
      ),
    );
  }
}
