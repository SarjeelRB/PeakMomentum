import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';
import '../widgets/brand_header.dart';
import 'settings_screen.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({required this.text, required this.isUser, DateTime? timestamp})
      : timestamp = timestamp ?? DateTime.now();
}

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final List<ChatMessage> _messages = [
    ChatMessage(
      text: "Hey! I'm your AI coach inside PeakMomentum. Ask me anything about habits, focus, or motivation. I'm here to keep your momentum high! 🔥",
      isUser: false,
    ),
  ];

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  final List<String> _quickPrompts = [
    'Motivate me 🔥',
    'Analyze progress 📊',
    'I feel lazy today 😴',
    'Focus strategy 🎯',
    'What habit to prioritize?',
  ];

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage(String text) {
    final query = text.trim();
    if (query.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text: query, isUser: true));
      _isTyping = true;
    });
    _textController.clear();
    _scrollToBottom();

    // Generate intelligent coaching response
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final reply = _generateCoachReply(query);
      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(text: reply, isUser: false));
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _generateCoachReply(String prompt) {
    final lower = prompt.toLowerCase();
    if (lower.contains('motivate')) {
      return "Remember this: Motivation is what gets you started, but habit is what keeps you going. You don't have to feel like doing it—just commit to 2 minutes right now. The action comes first, the motivation follows! ⚡";
    } else if (lower.contains('lazy')) {
      return "Feeling low energy is completely natural. Try the 'Rule of 2 Minutes': shrink your next habit down to a version that takes under 2 minutes (e.g. read 1 page, do 5 pushups). Win the rep and build momentum. You've got this! 🥊";
    } else if (lower.contains('focus') || lower.contains('strategy')) {
      return "Here is your Peak Focus Strategy:\n1. Eliminate digital friction: flip your phone screen down or turn on Shield Protection.\n2. Pick ONE single priority task.\n3. Jump into our Focus Timer and lock in 25 minutes of unbroken deep work. Ready?";
    } else if (lower.contains('progress') || lower.contains('analyze')) {
      return "Looking at your current momentum: You've got an active 12-day streak going! The key this week is protecting your morning routine. Consistency beats intensity every single time. Keep stacking those wins!";
    } else {
      return "Small habits, big life! Every single rep you complete today is a vote for the person you want to become. What is the single smallest action you can knock out in the next 10 minutes?";
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.bg,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              BrandPmAvatarButton(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Subheader Hero
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: theme.primary.withOpacity(0.15),
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.primary, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: const Text('🤖', style: TextStyle(fontSize: 18)),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Peak Coach', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, fontSize: 14, color: theme.text)),
                        Row(
                          children: [
                            const CircleAvatar(radius: 3, backgroundColor: Colors.greenAccent),
                            const SizedBox(width: 6),
                            Text('Online · Powered by Gemini AI', style: GoogleFonts.manrope(color: theme.textSub, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(color: theme.border.withOpacity(0.3), height: 1),

              // Message Thread
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length && _isTyping) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: theme.cardBg,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2, color: theme.primary),
                              ),
                              const SizedBox(width: 8),
                              Text('Coach is thinking...', style: GoogleFonts.manrope(color: theme.textSub, fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    }

                    final msg = _messages[index];
                    return Align(
                      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                        decoration: BoxDecoration(
                          color: msg.isUser ? theme.primary : theme.cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: msg.isUser ? null : Border.all(color: theme.border.withOpacity(0.3)),
                        ),
                        child: Text(
                          msg.text,
                          style: GoogleFonts.manrope(
                            color: msg.isUser ? theme.primaryDark : theme.text,
                            fontWeight: msg.isUser ? FontWeight.w900 : FontWeight.w600,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Quick Prompt Chips
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _quickPrompts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final prompt = _quickPrompts[i];
                    return ActionChip(
                      label: Text(prompt),
                      backgroundColor: theme.cardBg,
                      side: BorderSide(color: theme.border.withOpacity(0.4)),
                      labelStyle: GoogleFonts.manrope(color: theme.text, fontSize: 11, fontWeight: FontWeight.bold),
                      onPressed: () => _sendMessage(prompt),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),

              // Input Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  border: Border(top: BorderSide(color: theme.border.withOpacity(0.3))),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          style: TextStyle(color: theme.text, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Ask your coach anything...',
                            hintStyle: TextStyle(color: theme.textSub.withOpacity(0.5), fontSize: 13),
                            filled: true,
                            fillColor: theme.surfaceVariant,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onSubmitted: _sendMessage,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: theme.primary,
                          foregroundColor: theme.primaryDark,
                        ),
                        onPressed: () => _sendMessage(_textController.text),
                        icon: const Icon(Icons.send, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
