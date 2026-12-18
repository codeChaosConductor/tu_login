import 'package:material_ui/material_ui.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:auth_totp/auth_totp.dart';

import 'package:tu_login/strings.dart' as strings;
import 'package:tu_login/core/file_downloader.dart';
import 'package:tu_login/ui/scaffold_messenger/scaffold_messenger_controller.dart';
import 'package:tu_login/core/local_storage.dart' as storage;

class WebviewAutologin extends StatefulWidget {
  final String initialUrl;
  final String zihLoginUsername;
  final String zihLoginPassword;
  final String zihLoginTotpSecret;
  final String tuEmail;
  final String slubPassword;

  const WebviewAutologin({
    required this.initialUrl,
    required this.zihLoginUsername,
    required this.zihLoginPassword,
    required this.zihLoginTotpSecret,
    required this.tuEmail,
    required this.slubPassword,
    super.key,
  });

  @override
  State<WebviewAutologin> createState() => _WebviewAutologinState();
}

class _WebviewAutologinState extends State<WebviewAutologin> {
  late InAppWebViewController webViewController;
  TextEditingController searchBar = TextEditingController();
  bool isNewURL = false;
  String newURL = '';

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        final navigator = Navigator.of(context);
        if (await webViewController.canGoBack()) {
          webViewController.goBack();
          return;
        } else {
          webViewController.webStorage.sessionStorage.clear();
          navigator.pop('');
          return;
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          title: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: Colors.black45,
            ),
            width: double.infinity,
            alignment: Alignment.center,
            height: 30,
            child: TextField(
              textAlignVertical: TextAlignVertical.top,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.only(bottom: 10),
              ),
              onChanged: (value) {
                isNewURL = true;
                newURL = value;
              },
              controller: searchBar,
              style: const TextStyle(fontSize: 15),
              autocorrect: false,
              onSubmitted: (value) {
                webViewController.loadUrl(
                  urlRequest: URLRequest(url: WebUri(value)),
                );
              },
            ),
          ),
          actions: [
            IconButton(
              onPressed: () {
                Navigator.pop(context, searchBar.text);
              },
              icon: const Icon(Icons.close, size: 30),
            ),
          ],
        ),
        body: InAppWebView(
          onWebViewCreated: (controller) {
            webViewController = controller;
          },
          initialUrlRequest: URLRequest(url: WebUri(widget.initialUrl)),
          initialSettings: InAppWebViewSettings(
            forceDark: ForceDark.ON,
            algorithmicDarkeningAllowed: true,
            incognito: true,
            userAgent: 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            preferredContentMode: UserPreferredContentMode.DESKTOP,
            // apply cleaner solution

            useWideViewPort: true,
            loadWithOverviewMode: true,
            builtInZoomControls: true,
            supportZoom: true,
            displayZoomControls: false,
          ),
          onLoadStart: (controller, url) {
            setState(() {
              searchBar.text = url.toString();
            });
          },
          onLoadStop: (controller, url) {
            if (url.toString().contains(
              'raumbuchung.slub-dresden.de/Web/index.php',
            )) {
              final String jsLoginSlub = '''
              document.getElementsByClassName('btn btn-large btn-primary btn-block')[0].click();
              ''';
              webViewController.evaluateJavascript(source: jsLoginSlub);
            }

            if (url.toString().contains('studentenwerk-dresden')) {
              print('called');

              final String jsManageCookies = '''
                  const banner = document.getElementById('cookieconsent');
                  if (banner && window.getComputedStyle(banner).display === 'block') {
                    const essentialBtn = document.getElementById('cookieconsent_essentiell');
                    if (essentialBtn) {
                      essentialBtn.click();
                    }
                  }
              ''';

              webViewController.evaluateJavascript(source: jsManageCookies);
            }

            if (url.toString().contains('login.slub-dresden.de')) {
              final String jsLoginSlub =
                  '''
              document.getElementById('txtUsername').value = '${widget.tuEmail}';
              document.getElementById('txtPassword').value = '${widget.slubPassword}';
              document.getElementById('btnLogin').click();
              ''';
              webViewController.evaluateJavascript(source: jsLoginSlub);
            }

            // set to mobile view on certain links
            if (url.toString().contains('raumbuchung.slub-dresden.de')) {
              controller.setSettings(
                settings: InAppWebViewSettings(
                  forceDark: ForceDark.ON,
                  algorithmicDarkeningAllowed: true,
                  incognito: true,
                  userAgent: 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                  preferredContentMode: UserPreferredContentMode.MOBILE,

                  useWideViewPort: true,
                  loadWithOverviewMode: true,
                  builtInZoomControls: true,
                  supportZoom: true,
                  displayZoomControls: false,
                ),
              );
            }

            // login for zih portal
            if (url.toString().contains('idp.tu-dresden.de')) {
              String generatedTOTPCode = AuthTOTP.generateTOTPCode(
                secretKey: widget.zihLoginTotpSecret,
                interval: 30,
                digits: 6,
              );

              final String jsLoginIdp =
                  '''if (document.getElementById('username')!=null) {
                  document.getElementById('username').value = '${widget.zihLoginUsername}';
                  document.getElementById('password').value = '${widget.zihLoginPassword}';
                  document.getElementsByName('_eventId_proceed')[0].click();}
                  if (document.getElementById('fudis_otp_input')!=null) {
                  document.getElementById('fudis_otp_input').value = '$generatedTOTPCode';
                  document.getElementsByName('_eventId_proceed')[0].click();
                  }''';

              webViewController.evaluateJavascript(source: jsLoginIdp);
            }

            // login to selma portal
            if (url.toString().contains('selma.tu-dresden.de')) {
              final String jsLoginSelma =
                  '''if (document.getElementById('logIn_btn').value == 'Anmelden') {
                  document.getElementById('field_user').value = '${widget.zihLoginUsername}';
                  document.getElementById('field_pass').value = '${widget.zihLoginPassword}';
                  document.getElementById('logIn_btn').click();
                  }''';

              webViewController.evaluateJavascript(source: jsLoginSelma);
            }

            // login to opal (selecting tu dresden and proceeding)
            if (url.toString().contains('bildungsportal.sachsen.de/opal/')) {
              final String jsLoginOpal = '''if (document.getElementsByClassName('form-select')[0].name == 'wayfselection') {
                  document.getElementsByClassName('form-select')[0].value = 13;
                  document.getElementsByClassName('btn btn-highlight btn-custom')[0].click();
                  }''';

              webViewController.evaluateJavascript(source: jsLoginOpal);
            }
          },
          onDownloadStartRequest: (controller, downloadStartRequest) async {
            try {
              int downloadIndex = 0;
              String dailyDownloadIndex = storage.LocalStorage.getString(
                strings.downloadIndex,
                '',
              );

              if (dailyDownloadIndex.isEmpty) {
                downloadIndex = 0;
              } else {
                if (dailyDownloadIndex.contains(
                  '${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}',
                )) {
                  downloadIndex = int.parse(dailyDownloadIndex.split('_')[1]);
                } else {
                  downloadIndex = 0;
                }
              }
              dailyDownloadIndex =
                  '${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}_${downloadIndex}';
              storage.LocalStorage.setString(
                strings.downloadIndex,
                '${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}_${downloadIndex + 1}',
              );

              CookieManager cookieManager = CookieManager.instance();
              List<Cookie> cookies = await cookieManager.getCookies(
                url: downloadStartRequest.url,
              );

              String cookieString = cookies
                  .map((cookie) => '${cookie.name}=${cookie.value}')
                  .join('; ');

              Map<String, String> headers = {'Cookie': cookieString};
              ScaffoldMessengerController(
                context: context,
                displayDuration: Duration(seconds: 3),
              ).showMessage(
                'Downloading ${downloadStartRequest.suggestedFilename}',
              );
              await FileDownloader.byUrl(
                downloadStartRequest.url.toString(),
                downloadStartRequest.suggestedFilename != null
                    ? '${dailyDownloadIndex}_${downloadStartRequest.suggestedFilename}'
                    : 'tu_login_download_${dailyDownloadIndex}',
                headers,
              );
            } catch (e, st) {
              debugPrint('Release download error: $e\n$st');
              ScaffoldMessengerController(
                context: context,
                displayDuration: Duration(seconds: 3),
              ).showMessage(
                'Error downloading: ${downloadStartRequest.suggestedFilename}',
              );
            }
          },
        ),
      ),
    );
  }
}
