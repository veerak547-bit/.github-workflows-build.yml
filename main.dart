
import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VkAiApp());
}

const ink = Color(0xFF090D19);
const panel = Color(0xFF151C2D);
const violet = Color(0xFF7659D9);
const cyan = Color(0xFF42D9F5);
const mint = Color(0xFF55E0C0);

const String backendUrl =
    'https://solitary-lab-5d76.kumar9698452.workers.dev';

class VkAiApp extends StatelessWidget {
  const VkAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VK AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ink,
        colorScheme: const ColorScheme.dark(
          primary: violet,
          secondary: cyan,
          surface: panel,
        ),
        useMaterial3: true,
      ),
      home: const ChatHome(),
    );
  }
}

abstract class AiProvider {
  Future<String> answer(String prompt);
}

class OnlineAiProvider implements AiProvider {
  final Uri endpoint = Uri.parse(backendUrl);

  @override
  Future<String> answer(String prompt) async {
    final response = await http
        .post(
          endpoint,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'message': prompt,
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        'Server error: ${response.statusCode} ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid server response');
    }

    final answer = decoded['answer'];

    if (answer is! String || answer.trim().isEmpty) {
      throw Exception('AI answer is empty or invalid');
    }

    return answer.trim();
  }
}

class OfflineAiProvider implements AiProvider {
  @override
  Future<String> answer(String prompt) async {
    throw Exception(
      'Offline AI model is not installed yet.',
    );
  }
}

class ChatMessage {
  ChatMessage(this.text, this.user);

  final String text;
  final bool user;
}

class ChatHome extends StatefulWidget {
  const ChatHome({super.key});

  @override
  State<ChatHome> createState() => _ChatHomeState();
}

class _ChatHomeState extends State<ChatHome> {
  final controller = TextEditingController();
  final scroll = ScrollController();

  final online = OnlineAiProvider();
  final offline = OfflineAiProvider();

  StreamSubscription<List<ConnectivityResult>>? subscription;

  bool connected = false;
  bool busy = false;

  String? attachmentName;

  final List<ChatMessage> messages = [
    ChatMessage(
      'Hello! I am VK AI. How can I help you today?',
      false,
    ),
  ];

  @override
  void initState() {
    super.initState();

    _refreshConnectivity();

    subscription =
        Connectivity().onConnectivityChanged.listen((results) {
      if (!mounted) return;

      setState(() {
        connected = results.any(
          (r) => r != ConnectivityResult.none,
        );
      });
    });
  }

  Future<void> _refreshConnectivity() async {
    try {
      final results =
          await Connectivity().checkConnectivity();

      if (!mounted) return;

      setState(() {
        connected = results.any(
          (r) => r != ConnectivityResult.none,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => connected = false);
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        withData: false,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          attachmentName = result.files.single.name;
        });
      }
    } catch (e) {
      _showError('File selection failed: $e');
    }
  }

  Future<void> _send() async {
    final prompt = controller.text.trim();

    if (prompt.isEmpty || busy) return;

    controller.clear();

    setState(() {
      messages.add(ChatMessage(prompt, true));
      busy = true;
    });

    _scrollToBottom();

    try {
      await _refreshConnectivity();

      final provider = connected ? online : offline;

      final answer = await provider.answer(prompt);

      if (!mounted) return;

      setState(() {
        messages.add(ChatMessage(answer, false));
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        messages.add(
          ChatMessage(
            connected
                ? 'VK AI connection failed.\n\n'
                    'Please check your Cloudflare Worker endpoint, '
                    'API response and server configuration.\n\n'
                    'Details: $e'
                : 'No internet connection detected. '
                    'Offline AI model is not installed yet.',
            false,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() => busy = false);
        _scrollToBottom();
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scroll.hasClients) return;

      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    subscription?.cancel();
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ink,
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [violet, cyan],
                ),
              ),
              child: const Center(
                child: Text(
                  'VK',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VK AI',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Beyond Intelligence',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: connected
                      ? mint.withOpacity(.12)
                      : violet.withOpacity(.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: connected ? mint : violet,
                  ),
                ),
                child: Text(
                  connected ? 'ONLINE' : 'OFFLINE',
                  style: TextStyle(
                    color: connected
                        ? mint
                        : const Color(0xFFB49AFF),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                18, 8, 18, 10,
              ),
              child: Row(
                children: [
                  Icon(
                    connected
                        ? Icons.cloud_done
                        : Icons.cloud_off,
                    color: connected ? mint : cyan,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      connected
                          ? 'Internet connected · Cloud AI ready to test'
                          : 'No internet · Offline model required',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView.builder(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(
                  16, 12, 16, 16,
                ),
                itemCount: messages.length + (busy ? 1 : 0),
                itemBuilder: (context, index) {
                  if (busy && index == messages.length) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: cyan,
                        ),
                      ),
                    );
                  }

                  final item = messages[index];

                  return Align(
                    alignment: item.user
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(
                        maxWidth: 330,
                      ),
                      margin: const EdgeInsets.symmetric(
                        vertical: 6,
                      ),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: item.user
                            ? const Color(0xFF30234E)
                            : panel,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: item.user
                              ? violet.withOpacity(.6)
                              : Colors.white10,
                        ),
                      ),
                      child: Text(
                        item.text,
                        style: const TextStyle(height: 1.4),
                      ),
                    ),
                  );
                },
              ),
            ),

            if (attachmentName != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.attach_file,
                      size: 15,
                      color: cyan,
                    ),
                    Expanded(
                      child: Text(
                        attachmentName!,
                        style: const TextStyle(
                          color: cyan,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() => attachmentName = null);
                      },
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),

            Container(
              margin: const EdgeInsets.fromLTRB(
                12, 6, 12, 12,
              ),
              padding: const EdgeInsets.fromLTRB(
                14, 8, 8, 8,
              ),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF35415B),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: busy ? null : _pickFile,
                    icon: const Icon(
                      Icons.add,
                      color: Colors.white70,
                    ),
                    tooltip: 'Attach file',
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      enabled: !busy,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Message VK...',
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: busy ? null : _send,
                    icon: const Icon(
                      Icons.arrow_upward,
                      color: cyan,
                    ),
                    tooltip: 'Send',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
