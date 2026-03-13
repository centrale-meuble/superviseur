import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:pdfx/pdfx.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';

class WorksheetPage extends StatefulWidget {
  final int workOrderId;
  final String url;
  final String dbName;
  final int uid;
  final String password;

  const WorksheetPage({
    super.key,
    required this.workOrderId,
    required this.url,
    required this.dbName,
    required this.uid,
    required this.password,
  });

  @override
  _WorksheetPageState createState() => _WorksheetPageState();
}

class _WorksheetPageState extends State<WorksheetPage> {
  PdfController? pdfController;
  YoutubePlayerController? youtubeController;
  bool isLoading = true;
  String? errorMessage;
  bool isLandscape = false;
  String contentType = ''; // 'pdf', 'video', 'text'
  String htmlContent = '';
  Uint8List? pdfBytes;

  @override
  void initState() {
    super.initState();
    fetchWorksheetContent();
  }

  // Ø§Ø³ØªØ®Ø±Ø§Ø¬ Ø±Ø§Ø¨Ø· YouTube Ù…Ù† HTML
  String? extractYoutubeUrlFromHtml(String? html) {
    if (html == null || html.isEmpty) return null;

    final regExp = RegExp(
      r'https?://(?:www\.)?(?:youtube\.com/watch\?v=|youtu\.be/)[\w-]+',
      caseSensitive: false,
    );

    final match = regExp.firstMatch(html);
    return match?.group(0);
  }

  Future<void> fetchWorksheetContent() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse(widget.url),
        headers: {
          'Content-Type': 'application/json',
          'Connection': 'keep-alive',
        },
        body: jsonEncode({
          "jsonrpc": "2.0",
          "method": "call",
          "params": {
            "service": "object",
            "method": "execute_kw",
            "args": [
              widget.dbName,
              widget.uid,
              widget.password,
              "mrp.workorder",
              "read",
              [widget.workOrderId],
              {
                "fields": [
                  "name",
                  "worksheet",
                  "worksheet_type",
                  "operation_note",
                  "worksheet_google_slide",
                  "operation_id"
                ]
              }
            ]
          },
          "id": 1
        }),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode != 200) {
        setState(() {
          errorMessage = '❌ Error ${response.statusCode}';
          isLoading = false;
        });
        return;
      }

      final data = jsonDecode(response.body);

      if (data['error'] != null) {
        setState(() {
          errorMessage = data['error']['data']['message'] ??
              data['error']['message'] ??
              'Server error';
          isLoading = false;
        });
        return;
      }

      final result = data['result'];
      if (result == null || result is! List || result.isEmpty) {
        setState(() {
          errorMessage = '❌ No data found';
          isLoading = false;
        });
        return;
      }

      final record = result[0];
      final worksheet = record['worksheet'];
      final worksheetType = record['worksheet_type'];
      final operationNote = record['operation_note'];

      print('📋 worksheet_type: $worksheetType');
      print('📄 worksheet is null/false? ${worksheet == null || worksheet == false}');
      print('📝 operation_note: $operationNote');

      // 1) PDF
      if (worksheetType == 'pdf') {
        if (worksheet != null && worksheet != false) {
          try {
            final bytes = base64Decode(worksheet.toString());
            setState(() {
              contentType = 'pdf';
              pdfBytes = bytes; // ✅ حفظ البيانات
              pdfController = PdfController(
                document: PdfDocument.openData(bytes),
              );
              isLoading = false;
            });
          } catch (e) {
            setState(() {
              errorMessage = '❌ PDF decode error: $e';
              isLoading = false;
            });
          }
        } else {
          setState(() {
            errorMessage = '❌ No PDF content found';
            isLoading = false;
          });
        }
        return;
      }

      // 2) TEXT
      if (worksheetType == 'text') {
        if (operationNote != null && operationNote != false) {
          final noteHtml = operationNote.toString();

          // 2.a) YouTube داخل HTML
          final youtubeUrl = extractYoutubeUrlFromHtml(noteHtml);
          if (youtubeUrl != null) {
            final videoId = YoutubePlayer.convertUrlToId(youtubeUrl);
            if (videoId != null) {
              setState(() {
                contentType = 'video';
                youtubeController = YoutubePlayerController(
                  initialVideoId: videoId,
                  flags: const YoutubePlayerFlags(
                    autoPlay: false,
                    mute: false,
                    enableCaption: true,
                  ),
                );
                isLoading = false;
              });
            } else {
              setState(() {
                errorMessage = '❌ Invalid YouTube URL';
                isLoading = false;
              });
            }
          } else {
            // 2.b) نص HTML بدون YouTube → عرض كنص منسّق
            setState(() {
              contentType = 'text';
              htmlContent = noteHtml;
              isLoading = false;
            });
          }
        } else {
          setState(() {
            errorMessage = '❌ No text content found';
            isLoading = false;
          });
        }
        return;
      }

      // 3) أي نوع آخر غير مدعوم
      setState(() {
        errorMessage = '❌ Unsupported worksheet type: $worksheetType';
        isLoading = false;
      });
    } catch (e) {
      print('🔴 Error in fetchWorksheetContent: $e');
      setState(() {
        errorMessage = '❌ Connection error: $e';
        isLoading = false;
      });
    }
  }


  void toggleOrientation() {
    setState(() {
      isLandscape = !isLandscape;
      if (isLandscape) {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeRight,
          DeviceOrientation.landscapeLeft,
        ]);
      } else {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
      }
    });
  }

  @override
  void dispose() {
    pdfController?.dispose();
    youtubeController?.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  Widget buildContent() {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading content...'),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 60, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: fetchWorksheetContent,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    switch (contentType) {
      case 'video':
        return YoutubePlayerBuilder(
          player: YoutubePlayer(
            controller: youtubeController!,
            showVideoProgressIndicator: true,
            progressIndicatorColor: Colors.red,
            progressColors: const ProgressBarColors(
              playedColor: Colors.red,
              handleColor: Colors.redAccent,
            ),
          ),
          builder: (context, player) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                player,
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    youtubeController!.metadata.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            );
          },
        );

      case 'pdf':
        return PdfView(
          controller: pdfController!,
          builders: PdfViewBuilders<DefaultBuilderOptions>(
            options: const DefaultBuilderOptions(),
            documentLoaderBuilder: (_) => const Center(
              child: CircularProgressIndicator(),
            ),
            pageLoaderBuilder: (_) => const Center(
              child: CircularProgressIndicator(),
            ),
          ),
        );

      case 'text':
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.description, size: 40, color: Colors.blue),
                  SizedBox(width: 12),
                  Text(
                    'Instructions',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: HtmlWidget(
                  htmlContent,
                  textStyle: TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
            ],
          ),
        );

      default:
        return const Center(
          child: Text('Unknown content type'),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    String title = 'Work Instructions';
    Color appBarColor = Colors.blue;

    switch (contentType) {
      case 'video':
        title = 'Video Instructions';
        appBarColor = Colors.red;
        break;
      case 'pdf':
        title = 'PDF Worksheet';
        appBarColor = Colors.blue;
        break;
      case 'text':
        title = 'Work Instructions';
        appBarColor = Colors.green;
        break;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: appBarColor,

        actions: !isLoading && errorMessage == null
            ? [
          // Rotation button (for PDF and Video)
          if (contentType == 'video' || contentType == 'pdf')
            IconButton(
              icon: Icon(
                isLandscape
                    ? Icons.screen_lock_portrait
                    : Icons.screen_lock_landscape,
                size: 28,
              ),
              onPressed: toggleOrientation,
              tooltip: isLandscape ? 'Portrait' : 'Landscape',
            ),

          // ✅ Print button (PDF only)
          if (contentType == 'pdf')
            IconButton(
              icon: const Icon(Icons.print, size: 26),
              onPressed: printPdf,
              tooltip: 'Print',
            ),
        ]
            : null,

      ),
      body: buildContent(),
    );
  }


  /// Print PDF
  /// طباعة PDF
  Future<void> printPdf() async {
    if (pdfBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ No PDF data available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes!,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Print error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }






}