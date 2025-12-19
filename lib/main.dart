import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MonIa(),
    );
  }
}


class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({required this.text, required this.isUser});
}

class MonIa extends StatefulWidget {
  const MonIa({super.key});

  @override
  State<MonIa> createState() => _MonIaState();
}

class _MonIaState extends State<MonIa> {

  final String backendUrl = "http://10.0.2.2:3000/chat";

  final List<ChatMessage> messages = [];
  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  bool isTyping = false;


  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  List<Map<String, String>> _toApiMessages() {
    final last =
    messages.length > 12 ? messages.sublist(messages.length - 12) : messages;

    return last
        .map((m) => {
      "role": m.isUser ? "user" : "assistant",
      "content": m.text,
    })
        .toList();
  }

  Future<String> _callRealAI() async {
    final response = await http.post(
      Uri.parse(backendUrl),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"messages": _toApiMessages()}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body);
      return data["reply"] ?? "Réponse vide.";
    } else {
      return "Erreur backend (${response.statusCode})";
    }
  }

  Future<void> _envoyerMessage() async {
    final texte = controller.text.trim();
    if (texte.isEmpty) return;

    setState(() {
      messages.add(ChatMessage(text: texte, isUser: true));
      controller.clear();
      isTyping = true;
    });
    _scrollBottom();

    try {
      final reponse = await _callRealAI();
      if (!mounted) return;

      setState(() {
        messages.add(ChatMessage(text: reponse, isUser: false));
        isTyping = false;
      });
      _scrollBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        messages.add(ChatMessage(
            text: "Erreur réseau. Backend injoignable.",
            isUser: false));
        isTyping = false;
      });
      _scrollBottom();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
          'Mon IA',
          style: TextStyle(color: Colors.white, fontSize: 22),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(10),
              itemCount: messages.length + (isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (isTyping && index == messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text("IA écrit..."),
                    ),
                  );
                }

                final msg = messages[index];
                final align = msg.isUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft;
                final bgColor =
                msg.isUser ? Colors.blue[200] : Colors.grey[300];

                return Align(
                  alignment: align,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(10),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      msg.text,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: 'Écris un message...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _envoyerMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _envoyerMessage,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}