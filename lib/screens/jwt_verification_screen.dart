import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/jws_verification_service.dart';

/// JWT検証画面
/// JWTトークンを手動入力してJWS検証を行います
class JwtVerificationScreen extends StatefulWidget {
  const JwtVerificationScreen({super.key});

  @override
  State<JwtVerificationScreen> createState() => _JwtVerificationScreenState();
}

class _JwtVerificationScreenState extends State<JwtVerificationScreen> {
  final TextEditingController _tokenController = TextEditingController();
  final JwsVerificationService _jwsService = JwsVerificationService();
  
  bool _isVerifying = false;
  Map<String, dynamic>? _verificationResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('JWT検証'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'JWTトークンを入力してください',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _tokenController,
              maxLines: 5,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'eyJhbGciOiJFUzI1NiIsInR5cCI6IkpXVCJ9...',
                labelText: 'JWTトークン',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isVerifying ? null : _verifyToken,
                    child: _isVerifying
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('検証実行'),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _pasteFromClipboard,
                  child: const Text('貼り付け'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _clearInput,
                  child: const Text('クリア'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_verificationResult != null) ...[
              const Text(
                '検証結果',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _buildVerificationResult(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// JWTトークンの検証を実行します
  Future<void> _verifyToken() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty) {
      _showSnackBar('JWTトークンを入力してください');
      return;
    }

    setState(() {
      _isVerifying = true;
      _verificationResult = null;
    });

    try {
      final result = await _jwsService.verifyJws(token);
      setState(() {
        _verificationResult = result;
      });
    } catch (e) {
      _showSnackBar('検証中にエラーが発生しました: ${e.toString()}');
    } finally {
      setState(() {
        _isVerifying = false;
      });
    }
  }

  /// クリップボードからトークンを貼り付けます
  Future<void> _pasteFromClipboard() async {
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      if (clipboardData?.text != null) {
        setState(() {
          _tokenController.text = clipboardData!.text!;
        });
      }
    } catch (e) {
      _showSnackBar('クリップボードからの貼り付けに失敗しました');
    }
  }

  /// 入力フィールドをクリアします
  void _clearInput() {
    setState(() {
      _tokenController.clear();
      _verificationResult = null;
    });
  }

  /// 検証結果を表示するウィジェットを構築します
  Widget _buildVerificationResult() {
    if (_verificationResult == null) return const SizedBox.shrink();

    final isValid = _verificationResult!['isValid'] as bool;
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isValid ? Icons.check_circle : Icons.error,
                    color: isValid ? Colors.green : Colors.red,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isValid ? '検証成功' : '検証失敗',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isValid ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _verificationResult!['message'] ?? '',
                style: const TextStyle(fontSize: 14),
              ),
              if (isValid && _verificationResult!['payload'] != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'ペイロード:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _formatJson(_verificationResult!['payload']),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              if (isValid && _verificationResult!['protectedHeader'] != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'プロテクトヘッダー:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _formatJson(_verificationResult!['protectedHeader']),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              if (!isValid && _verificationResult!['error'] != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'エラー詳細:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _verificationResult!['error'].toString(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// JSONオブジェクトを整形された文字列に変換します
  String _formatJson(dynamic json) {
    try {
      return json.toString();
    } catch (e) {
      return 'JSON形式エラー: ${e.toString()}';
    }
  }

  /// スナックバーを表示します
  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }
}