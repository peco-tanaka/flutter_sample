import 'dart:convert';
import 'package:jose/jose.dart';

/// JWS検証サービス
/// ES256アルゴリズムを使用してJWS（JSON Web Signature）の検証を行います
class JwsVerificationService {
  /// JWSトークンを検証します
  /// 
  /// [jwsToken] - 検証するJWSトークン（Compact形式）
  /// 戻り値: 検証結果とペイロード情報を含むマップ
  Future<Map<String, dynamic>> verifyJws(String jwsToken) async {
    try {
      // JWSオブジェクトを作成
      final jws = JsonWebSignature.fromCompactSerialization(jwsToken);
      
      // 公開鍵を含むキーストアを作成
      final keyStore = JsonWebKeyStore()..addKey(_loadPublicKey());
      
      // JWS検証を実行
      final isVerified = await jws.verify(keyStore);
      
      if (isVerified) {
        // ペイロードを取得
        final payload = json.decode(jws.unverifiedPayload.stringContent);
        
        return {
          'isValid': true,
          'payload': payload,
          'protectedHeader': jws.unverifiedPayload.protectedHeader?.toJson() ?? {},
          'message': 'JWS検証が成功しました',
        };
      } else {
        return {
          'isValid': false,
          'message': 'JWS署名の検証に失敗しました',
        };
      }
    } catch (e) {
      return {
        'isValid': false,
        'error': e.toString(),
        'message': 'JWS検証に失敗しました: ${e.toString()}',
      };
    }
  }

  /// 公開鍵を読み込みます
  /// 
  /// 実際の実装では、Next.jsアプリケーションから取得した公開鍵を使用します
  JsonWebKey _loadPublicKey() {
    // ES256用の公開鍵をJWK形式で定義
    // 実際の運用では、Next.jsアプリから提供される公開鍵を使用
    return JsonWebKey.fromJson({
      'kty': 'EC',
      'crv': 'P-256',
      'x': 'base64url_encoded_x_coordinate',
      'y': 'base64url_encoded_y_coordinate',
      'use': 'sig',
      'alg': 'ES256',
    });
  }

  /// JWTペイロードから特定のクレームを抽出します
  /// 
  /// [payload] - JWTペイロード
  /// [claimName] - 抽出するクレーム名
  dynamic extractClaim(Map<String, dynamic> payload, String claimName) {
    return payload[claimName];
  }

  /// JWTの有効期限をチェックします
  /// 
  /// [payload] - JWTペイロード
  /// 戻り値: 有効期限内の場合true、期限切れの場合false
  bool isTokenValid(Map<String, dynamic> payload) {
    final exp = payload['exp'];
    if (exp == null) return true; // expクレームがない場合は有効とみなす
    
    final expirationTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
    return DateTime.now().isBefore(expirationTime);
  }

  /// JWTの発行者（issuer）を検証します
  /// 
  /// [payload] - JWTペイロード
  /// [expectedIssuer] - 期待する発行者
  bool verifyIssuer(Map<String, dynamic> payload, String expectedIssuer) {
    final iss = payload['iss'];
    return iss == expectedIssuer;
  }

  /// JWTの対象者（audience）を検証します
  /// 
  /// [payload] - JWTペイロード
  /// [expectedAudience] - 期待する対象者
  bool verifyAudience(Map<String, dynamic> payload, String expectedAudience) {
    final aud = payload['aud'];
    if (aud is String) {
      return aud == expectedAudience;
    } else if (aud is List) {
      return aud.contains(expectedAudience);
    }
    return false;
  }
}