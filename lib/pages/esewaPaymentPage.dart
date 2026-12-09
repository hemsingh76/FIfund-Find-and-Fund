import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/esewa_service.dart';

/// Shows eSewa's payment page and returns an EsewaOutcome when it ends.
/// (Going back without paying returns null.)
class esewaPaymentPage extends StatefulWidget {
  final String projectTitle;
  final int amount;

  const esewaPaymentPage({
    super.key,
    required this.projectTitle,
    required this.amount,
  });

  @override
  State<esewaPaymentPage> createState() => _esewaPaymentPageState();
}

class _esewaPaymentPageState extends State<esewaPaymentPage> {
  late final WebViewController _controller;
  late final String _transactionUuid;

  bool _pageLoading = true;
  bool _verifying = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();

    _transactionUuid = EsewaService.newTransactionUuid();
    final fields = EsewaService.formFields(
      amount: widget.amount,
      transactionUuid: _transactionUuid,
    );
    // the form, written the way a browser sends it
    final body = Uri(queryParameters: fields).query;

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigate,
          onPageFinished: (_) {
            if (mounted) setState(() => _pageLoading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) {
              _finish(EsewaOutcome.failure(
                  'Could not load eSewa. Check your internet connection.'));
            }
          },
        ),
      )
      ..loadRequest(
        Uri.parse(EsewaService.formUrl),
        method: LoadRequestMethod.post,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: Uint8List.fromList(utf8.encode(body)),
      );
  }

  // Watch every address the WebView is about to open. When eSewa sends the
  // user back to our success or failure address, stop and handle it here.
  NavigationDecision _onNavigate(NavigationRequest request) {
    final url = request.url;

    if (url.startsWith(EsewaService.successUrl)) {
      _handleSuccess(Uri.parse(url));
      return NavigationDecision.prevent;
    }
    if (url.startsWith(EsewaService.failureUrl)) {
      _finish(EsewaOutcome.failure('The payment was cancelled or failed.'));
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  Future<void> _handleSuccess(Uri uri) async {
    if (_finished || _verifying) return;
    setState(() => _verifying = true);

    final data = uri.queryParameters['data'];
    if (data == null || data.isEmpty) {
      _finish(EsewaOutcome.failure('eSewa did not send the payment details.'));
      return;
    }

    final outcome = await EsewaService.verifySuccess(
      data,
      expectedUuid: _transactionUuid,
      expectedAmount: widget.amount,
    );
    _finish(outcome);
  }

  void _finish(EsewaOutcome outcome) {
    if (_finished) return;
    _finished = true;
    if (mounted) Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Pay Rs ${widget.amount} with eSewa')),
      body: Column(
        children: [
          // reminder while eSewa's test server is used
          Container(
            width: double.infinity,
            color: Colors.orange.shade50,
            padding: const EdgeInsets.all(8),
            child: const Text(
              'TEST MODE. No real money is used. Test login: eSewa ID '
              '9711111111, 9711111112, or 9711111113; password Test@123; '
              'MPIN 1122; token 123456.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          if (_pageLoading && !_verifying) const LinearProgressIndicator(),
          Expanded(
            child: Stack(
              children: [
                WebViewWidget(controller: _controller),
                if (_verifying)
                  Positioned.fill(
                    child: Container(
                      color: Colors.white,
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Verifying your payment...'),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
