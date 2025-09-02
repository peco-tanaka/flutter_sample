import 'package:flutter/material.dart';
import '../services/jws_verification_service.dart';

/// JWS検証テスト画面
/// JwsVerificationServiceのロジックを検証するためのテスト画面
class JwsTestScreen extends StatefulWidget {
  const JwsTestScreen({super.key});

  @override
  State<JwsTestScreen> createState() => _JwsTestScreenState();
}

class _JwsTestScreenState extends State<JwsTestScreen> {
  final JwsVerificationService _jwsService = JwsVerificationService();
  final List<Map<String, dynamic>> _testResults = [];
  bool _isRunning = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('JWS検証テスト'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: _isRunning ? null : _runTests,
              child: _isRunning
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Text('テスト実行中...'),
                      ],
                    )
                  : const Text('JWS検証テストを実行'),
            ),
            const SizedBox(height: 16),
            if (_testResults.isNotEmpty) ...[
              const Text(
                'テスト結果',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: _testResults.length,
                  itemBuilder: (context, index) {
                    final result = _testResults[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          result['passed'] ? Icons.check_circle : Icons.error,
                          color: result['passed'] ? Colors.green : Colors.red,
                        ),
                        title: Text(result['testName']),
                        subtitle: Text(result['description']),
                        onTap: () => _showTestDetails(result),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// テストを実行します
  Future<void> _runTests() async {
    setState(() {
      _isRunning = true;
      _testResults.clear();
    });

    await _testInvalidToken();
    await _testEmptyToken();
    await _testMalformedToken();
    await _testValidTokenStructure();
    await _testValidToken();

    setState(() {
      _isRunning = false;
    });
  }

  /// 無効なトークンのテスト
  Future<void> _testInvalidToken() async {
    const testToken = 'invalid.jwt.token';
    final result = await _jwsService.verifyJws(testToken);
    
    _testResults.add({
      'testName': '無効なトークンテスト',
      'description': '無効なJWTトークンが正しく拒否されるかテスト',
      'passed': !result['isValid'],
      'details': result,
    });
  }

  /// 空のトークンのテスト
  Future<void> _testEmptyToken() async {
    const testToken = '';
    final result = await _jwsService.verifyJws(testToken);
    
    _testResults.add({
      'testName': '空のトークンテスト',
      'description': '空のトークンが正しく拒否されるかテスト',
      'passed': !result['isValid'],
      'details': result,
    });
  }

  /// 不正な形式のトークンのテスト
  Future<void> _testMalformedToken() async {
    const testToken = 'eyJhbGciOiJFUzI1NiJ9.invalid_payload';
    final result = await _jwsService.verifyJws(testToken);
    
    _testResults.add({
      'testName': '不正な形式のトークンテスト',
      'description': '不正な形式のJWTトークンが正しく拒否されるかテスト',
      'passed': !result['isValid'],
      'details': result,
    });
  }

  /// 有効なトークン構造のテスト（署名は無効）
  Future<void> _testValidTokenStructure() async {
    // 有効な構造だが署名が無効なJWTトークン
    const testToken = 'eyJhbGciOiJFUzI1NiIsInR5cCI6IkpXVCJ9.'
        'eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.'
        'invalid_signature';
    final result = await _jwsService.verifyJws(testToken);
    
    _testResults.add({
      'testName': '有効な構造・無効な署名テスト',
      'description': '構造は有効だが署名が無効なトークンが正しく拒否されるかテスト',
      'passed': !result['isValid'],
      'details': result,
    });
  }

  /// 有効なトークンのテスト
  Future<void> _testValidToken() async {
    // テスト用の有効なJWTトークン（実際のES256署名付き）
    // 注意: これは実際の公開鍵と対応する秘密鍵で署名されたトークンが必要
    const testToken = 'eyJhbGciOiJFUzI1NiIsInR5cCI6IkpXVCJ9.'
        'eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.'
        'valid_signature_here';
    final result = await _jwsService.verifyJws(testToken);
    
    _testResults.add({
      'testName': '有効なトークンテスト',
      'description': '正しい署名を持つJWTトークンが成功するかテスト（現在は失敗予定）',
      'passed': result['isValid'],
      'details': result,
    });
  }

  /// テスト詳細を表示します
  void _showTestDetails(Map<String, dynamic> testResult) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(testResult['testName']),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'テスト結果: ${testResult['passed'] ? '成功' : '失敗'}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: testResult['passed'] ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(height: 8),
              Text(testResult['description']),
              const SizedBox(height: 16),
              const Text(
                '詳細:',
                style: TextStyle(fontWeight: FontWeight.bold),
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
                  testResult['details'].toString(),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }
}