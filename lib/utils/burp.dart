import 'package:proxypin/network/channel/host_port.dart';
import 'package:proxypin/network/http/http.dart';
import 'package:proxypin/network/http/http_client.dart';

/// 批量发送到 Burp 的结果
class BurpSendResult {
  final int success;
  final int failed;
  final Object? lastError;

  const BurpSendResult({required this.success, required this.failed, this.lastError});
}

/// 将抓包请求发送到 Burp Suite 代理（127.0.0.1:8080）。
class BurpSender {
  static const String host = '127.0.0.1';
  static const int port = 8080;

  /// 复用重放发包逻辑发送单个请求。
  ///
  /// [HttpRequest.copy] 会完整保留 Header、Cookie 以及原始 Body 字节（含二进制 /
  /// Multipart）；[HttpClients.proxyRequest] 通过代理建立 TLS 时由
  /// `Channel.startSecureSocket` 的 `onBadCertificate` 忽略自签名证书校验，
  /// 可直接连接 Burp 的 MITM 证书。
  static Future<void> send(HttpRequest request, {Duration timeout = const Duration(seconds: 30)}) async {
    final httpRequest = request.copy(uri: request.requestUrl);
    await HttpClients.proxyRequest(httpRequest, proxyInfo: ProxyInfo.of(host, port), timeout: timeout);
  }

  /// 批量发送请求，逐个发送并统计成功/失败数量。
  static Future<BurpSendResult> sendAll(List<HttpRequest> requests,
      {Duration timeout = const Duration(seconds: 30)}) async {
    var success = 0;
    var failed = 0;
    Object? lastError;
    for (final request in requests) {
      try {
        await send(request, timeout: timeout);
        success++;
      } catch (e) {
        failed++;
        lastError = e;
      }
    }
    return BurpSendResult(success: success, failed: failed, lastError: lastError);
  }
}
