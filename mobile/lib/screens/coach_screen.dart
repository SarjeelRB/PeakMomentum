import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../services/coach_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_states.dart';
import '../widgets/brand_header.dart';
import '../widgets/nav_visibility.dart';
import '../widgets/voice_command_handler.dart';
import 'settings_screen.dart';

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  static const String _historyPrefsKey = 'pm_coach_history';

  final List<ChatMessage> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  bool? _coachConfigured;
  bool _checkingStatus = true;

  final List<({String label, String prompt})> _quickPrompts = const [
    (label: 'Motivate me 🔥', prompt: 'Motivate me right now'),
    (
      label: 'Analyze progress 📊',
      prompt: 'Analyze my habit progress and give advice',
    ),
    (label: 'I feel lazy 😴', prompt: 'I feel lazy today, what should I do?'),
    (label: 'Study plan 📚', prompt: 'Give me a study plan for today'),
    (label: 'Focus strategy', prompt: 'Focus strategy'),
    (
      label: 'What habit to prioritize?',
      prompt: 'What habit to prioritize?',
    ),
  ];

  static ChatMessage _welcomeMessage() => ChatMessage(
        text:
            "Hey! I'm your AI coach inside PeakMomentum. Ask me anything about habits, focus, or motivation. I'm here to keep your momentum high! 🔥",
        isUser: false,
      );

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _refreshCoachStatus();
  }

  Future<void> _refreshCoachStatus() async {
    if (mounted) setState(() => _checkingStatus = true);
    final configured = await CoachService.checkStatus();
    if (!mounted) return;
    setState(() {
      _coachConfigured = configured;
      _checkingStatus = false;
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_historyPrefsKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw);
        final restored = decoded
            .whereType<Map<String, dynamic>>()
            .map(ChatMessage.fromJson)
            .toList();
        if (restored.isNotEmpty && mounted) {
          setState(() => _messages.addAll(restored));
          _scrollToBottom();
          return;
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _messages.add(_welcomeMessage()));
    }
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final persistable = _messages.where((m) => !m.isError).toList();
      final encoded = jsonEncode(persistable.map((m) => m.toJson()).toList());
      await prefs.setString(_historyPrefsKey, encoded);
    } catch (_) {}
  }

  Future<void> _clearChat() async {
    if (_isTyping) return;
    setState(() {
      _messages
        ..clear()
        ..add(_welcomeMessage());
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyPrefsKey);
  }

  Future<void> _sendMessage(String text, {bool isRetry = false}) async {
    if (_isTyping) return;
    final query = text.trim();
    if (query.isEmpty) return;

    if (isRetry) {
      _refreshCoachStatus();
    }

    final historySnapshot = List<ChatMessage>.from(_messages);

    setState(() {
      if (!isRetry) {
        _messages.add(ChatMessage(text: query, isUser: true));
      }
      _isTyping = true;
    });
    if (!isRetry) {
      _textController.clear();
      await _saveHistory();
    }
    _scrollToBottom();

    try {
      final ctx = await CoachContext.fromStorage();
      final reply = await CoachService.sendMessage(query, historySnapshot, ctx);
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(text: reply, isUser: false));
      });
      await _saveHistory();
    } on CoachException catch (e) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
          ChatMessage(
            text: e.userMessage,
            isUser: false,
            isError: true,
            retryPrompt: query,
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
          ChatMessage(
            text: "Can't reach the coach. Check your connection.",
            isUser: false,
            isError: true,
            retryPrompt: query,
          ),
        );
      });
    }
    _scrollToBottom();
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;

        return Scaffold(
          backgroundColor: theme.background,
          appBar: AppBar(
            title: const BrandHeaderTitle(),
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
              // Subheader
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePadding, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: theme.surfaceHigh,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.psychology_outlined,
                        color: theme.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GradientHeading(
                            prefix: 'Peak ',
                            highlighted: 'Coach',
                            style: theme.bodyStrong,
                            baseColor: theme.text,
                          ),
                          GestureDetector(
                            onTap: _checkingStatus ? null : _refreshCoachStatus,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 3.5,
                                  backgroundColor: _checkingStatus
                                      ? theme.textSecondary
                                      : (_coachConfigured == true
                                          ? theme.success
                                          : (_coachConfigured == false
                                              ? theme.warning
                                              : theme.danger)),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _checkingStatus
                                        ? 'Checking status...'
                                        : (_coachConfigured == true
                                            ? 'Online · Powered by Gemini AI'
                                            : (_coachConfigured == false
                                                ? 'Not configured · Tap to retry'
                                                : 'Offline · Tap to retry')),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.caption,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _isTyping ? null : _clearChat,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Clear chat',
                        style: theme.caption,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: theme.hairline, height: 1),

              // Message Thread
              Expanded(
                child: _messages.isEmpty
                    ? AppEmptyState(
                        icon: Icons.psychology_outlined,
                        message: 'Ask your coach anything about habits or focus.',
                        actionLabel: 'Say hello',
                        onAction: () => _sendMessage('Motivate me'),
                      )
                    : CollapsingNavScrollListener(
                        child: RefreshIndicator(
                        color: theme.accent,
                        backgroundColor: theme.surface,
                        onRefresh: _refreshCoachStatus,
                        child: ListView.builder(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pagePadding,
                            vertical: AppSpacing.cardPadding,
                          ),
                          itemCount: _messages.length + (_isTyping ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == _messages.length && _isTyping) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.only(
                                      bottom: AppSpacing.cardGap),
                                  padding: const EdgeInsets.all(
                                      AppSpacing.cardPadding),
                                  decoration: theme.cardDecoration,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2, color: theme.accent),
                                      ),
                                      const SizedBox(width: 8),
                                      Text('Coach is thinking...',
                                          style: theme.caption),
                                    ],
                                  ),
                                ),
                              );
                            }

                            final msg = _messages[index];
                            return Align(
                              alignment: msg.isUser
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(
                                    bottom: AppSpacing.cardGap),
                                padding: const EdgeInsets.all(
                                    AppSpacing.cardPadding),
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.78,
                                ),
                                decoration: BoxDecoration(
                                  color: msg.isUser
                                      ? theme.accent
                                      : theme.surface,
                                  borderRadius: BorderRadius.circular(
                                      AppSpacing.cardRadius),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      msg.text,
                                      style: theme.body.copyWith(
                                        color: msg.isUser
                                            ? theme.onAccent
                                            : (msg.isError
                                                ? theme.danger
                                                : theme.text),
                                        fontWeight: msg.isUser
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                    if (msg.isError &&
                                        msg.retryPrompt != null) ...[
                                      const SizedBox(height: 8),
                                      TextButton.icon(
                                        onPressed: _isTyping
                                            ? null
                                            : () {
                                                final prompt = msg.retryPrompt!;
                                                setState(() =>
                                                    _messages.removeAt(index));
                                                _sendMessage(prompt,
                                                    isRetry: true);
                                              },
                                        icon: Icon(Icons.refresh_outlined,
                                            size: 16, color: theme.accent),
                                        label: Text(
                                          'Retry',
                                          style: theme.caption.copyWith(
                                            color: theme.accent,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(0, 28),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      ),
              ),

              // Quick Prompt Chips
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pagePadding),
                  itemCount: _quickPrompts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final item = _quickPrompts[i];
                    return ActionChip(
                      label: Text(item.label),
                      backgroundColor: theme.surface,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelStyle: theme.caption.copyWith(color: theme.text),
                      onPressed:
                          _isTyping ? null : () => _sendMessage(item.prompt),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),

              // Input Bar
              ValueListenableBuilder<bool>(
                valueListenable: NavVisibilityController.navVisible,
                builder: (context, navVisible, _) {
                  final kbOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
                  final bottomReserve = (navVisible && !kbOpen) ? 68.0 : 0.0;
                  return Container(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.pagePadding,
                      10,
                      AppSpacing.pagePadding,
                      10 + bottomReserve,
                    ),
                    color: theme.surface,
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: AppLocalizations.of(context).voiceCommand,
                            onPressed: _isTyping
                                ? null
                                : () => triggerVoiceCommandFlow(
                                      context,
                                      onFallbackText: (text) =>
                                          _sendMessage(text),
                                    ),
                            icon: Icon(
                              Icons.mic_none_rounded,
                              color: theme.accent,
                              size: 22,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: theme.surfaceHigh,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              style: theme.body,
                              decoration: InputDecoration(
                                hintText:
                                    AppLocalizations.of(context).askCoachHint,
                              ),
                              onSubmitted:
                                  _isTyping ? null : (v) => _sendMessage(v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: theme.accent,
                              foregroundColor: theme.onAccent,
                            ),
                            onPressed: _isTyping
                                ? null
                                : () => _sendMessage(_textController.text),
                            icon: const Icon(Icons.send_outlined, size: 18),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
