import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import '../services/theme_service.dart';
import '../widgets/theme_sheet.dart';
import 'main_shell.dart';

/// Native Flutter landing page matching PeakMomentum's AppTheme colors and features.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final ScrollController _scrollController = ScrollController();
  final ScrollController _tickerController = ScrollController();

  final GlobalKey _signupKey = GlobalKey();
  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _howKey = GlobalKey();
  final GlobalKey _pricingKey = GlobalKey();
  final GlobalKey _faqKey = GlobalKey();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  Timer? _tickerTimer;
  bool _emailError = false;
  bool _passwordError = false;
  bool _signupSuccess = false;
  bool _isSignInMode = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _authError;
  int? _openFaqIndex;

  static const List<String> _tickerItems = [
    '⚡ Build daily habits',
    '🔥 Streak tracking',
    '🧠 Peak AI Coach',
    '🛡️ App Shield Blocker',
    '👨‍👩‍👧 Family Link Sync',
    '🏆 Forge Badges',
    '⏱️ Focus Timer',
    '🌬️ Breathing Exercises',
    '📓 Daily Journal',
    '❄️ Freeze Tokens',
    '📊 Momentum Score',
    '🎨 4 Flutter Themes',
  ];

  static const List<_FeatureItem> _features = [
    _FeatureItem(
      icon: '⚡',
      title: 'Momentum Score',
      description:
          'A live 0–100 score weighing your streak, 7-day consistency, focus minutes, and daily completion — not just checkboxes.',
    ),
    _FeatureItem(
      icon: '🧠',
      title: 'Peak AI Coach',
      description:
          'Chat with your personal AI coach inside PeakMomentum for tailored focus strategies, motivation, and habit prioritization.',
    ),
    _FeatureItem(
      icon: '🛡️',
      title: 'App Shield Blocker',
      description:
          'Set daily limits, max opens, and a mindful breathing pause before opening distracting apps like Instagram, YouTube, X, or TikTok.',
    ),
    _FeatureItem(
      icon: '👨‍👩‍👧',
      title: 'Family Link Sync',
      description:
          'Pair devices with a family code to share streaks, focus minutes, and send instant encouragement kudos.',
    ),
    _FeatureItem(
      icon: '⏱️',
      title: 'Focus Timer',
      description:
          'Lock in deep work sessions with an intention-first timer that feeds directly into your Momentum Score.',
    ),
    _FeatureItem(
      icon: '🏆',
      title: 'Achievements & Badges',
      description:
          'Unlock milestone and Forge Badges with confetti celebrations earned through consistent daily discipline.',
    ),
    _FeatureItem(
      icon: '🌬️',
      title: 'Breathing & Mindfulness',
      description:
          'Built-in guided breathing exercises for calm, focus, and distraction recovery whenever you need a reset.',
    ),
    _FeatureItem(
      icon: '📓',
      title: 'Daily Journal & Mood',
      description:
          'Capture daily reflections, mood check-ins, and personal notes alongside your habit tracker.',
    ),
    _FeatureItem(
      icon: '🎨',
      title: '4 Native Themes',
      description:
          'Switch seamlessly between Dark, Light, Midnight, and Aura — each with a tuned color system across every screen.',
    ),
  ];

  static const List<_StepItem> _steps = [
    _StepItem(
      number: '1',
      title: 'Create your account',
      description:
          'Sign up with your name and email or continue with Google. No credit card, no long survey — jump straight in.',
    ),
    _StepItem(
      number: '2',
      title: 'Add your habits',
      description:
          'Pick from ready-made templates across Morning, Fitness, Deep Work, Study, and Mindfulness — or build custom habits.',
    ),
    _StepItem(
      number: '3',
      title: 'Turn on App Shield',
      description:
          'Guard your attention on distracting apps with mindful breathing delays, session caps, and daily limits.',
    ),
    _StepItem(
      number: '4',
      title: 'Watch your Momentum Score grow',
      description:
          'Every completed habit, focus session, and consistent day lifts your live score and unlocks Forge Badges.',
    ),
    _StepItem(
      number: '5',
      title: 'Sync with Family & Peak AI',
      description:
          'Get personalized nudges from Peak AI Coach and share your streak wins with family accountability.',
    ),
  ];

  static const List<_FaqItem> _faqs = [
    _FaqItem(
      question: 'Is the free plan actually free? No tricks?',
      answer:
          'Yes, fully free — no credit card and no trial that auto-charges. You get core habit tracking, Focus Timer, App Shield basics, and Momentum Score forever.',
    ),
    _FaqItem(
      question: 'How does App Shield help reduce distractions?',
      answer:
          'App Shield lets you configure daily time limits, maximum opens, and a mindful breathing countdown modal before launching distracting social or video apps.',
    ),
    _FaqItem(
      question: 'What is a Momentum Score?',
      answer:
          'It is a live 0–100 score combining your daily habit completion, current streak, 7-day consistency, focus minutes, and freeze token health.',
    ),
    _FaqItem(
      question: 'How does Family Link work?',
      answer:
          'Generate or enter a family code (like PEAK-88) to sync habit progress, streak stats, and exchange encouragement kudos across devices.',
    ),
    _FaqItem(
      question: 'Can I switch themes across the Flutter app?',
      answer:
          'Yes! PeakMomentum ships with Dark, Light, Midnight, and Aura themes. Try switching themes right from the palette button in the top bar.',
    ),
    _FaqItem(
      question: 'Is my data private?',
      answer:
          'Your habit, journal, and shield settings are stored locally on your device by default, with optional sync when you choose to connect.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tickerTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (!_tickerController.hasClients) return;
        final max = _tickerController.position.maxScrollExtent;
        if (max <= 0) return;
        final next = _tickerController.offset + 1.0;
        if (next >= max / 2) {
          _tickerController.jumpTo(0);
        } else {
          _tickerController.jumpTo(next);
        }
      });
    });
  }

  @override
  void dispose() {
    _tickerTimer?.cancel();
    _scrollController.dispose();
    _tickerController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _openApp() {
    if (AuthService.instance.currentUser == null) {
      _scrollTo(_signupKey);
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  Future<void> _handleSignup() async {
    if (_isLoading) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    final emailInvalid = email.isEmpty || !email.contains('@');
    final passwordInvalid = password.length < 6;
    if (emailInvalid || passwordInvalid) {
      setState(() {
        _emailError = emailInvalid;
        _passwordError = passwordInvalid;
        _authError = emailInvalid
            ? 'Please enter a valid email address.'
            : 'Password must be at least 6 characters.';
      });
      return;
    }

    setState(() {
      _emailError = false;
      _passwordError = false;
      _authError = null;
      _isLoading = true;
    });

    try {
      if (_isSignInMode) {
        await AuthService.instance.signInWithEmail(
          email: email,
          password: password,
        );
      } else {
        await AuthService.instance.signUpWithEmail(
          name: name,
          email: email,
          password: password,
        );
      }
      await SyncService.pullHabits();
      if (!mounted) return;
      setState(() {
        _signupSuccess = true;
        _isLoading = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _authError = 'Something went wrong. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleGoogleSignup() async {
    if (_isLoading) return;
    setState(() {
      _emailError = false;
      _passwordError = false;
      _authError = null;
      _isLoading = true;
    });

    try {
      final cred = await AuthService.instance.signInWithGoogle();
      if (!mounted) return;
      if (cred == null) {
        setState(() => _isLoading = false);
        return;
      }
      await SyncService.pullHabits();
      if (!mounted) return;
      setState(() {
        _signupSuccess = true;
        _isLoading = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _authError = 'Google sign-in failed. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _emailError = true;
        _authError = 'Enter your email address above to receive a reset link.';
      });
      return;
    }

    setState(() {
      _emailError = false;
      _authError = null;
      _isLoading = true;
    });

    try {
      await AuthService.instance.sendPasswordResetEmail(email);
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset email sent to $email'),
          backgroundColor: ThemeService.instance.current.primary,
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.message;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance.current;
        final width = MediaQuery.of(context).size.width;
        final isWide = width >= 840;
        final isTablet = width >= 600 && width < 840;

        if (!kIsWeb) {
          return _buildNativeWelcome(theme);
        }

        return Scaffold(
          backgroundColor: theme.bg,
          body: Stack(
            children: [
              CustomScrollView(
                controller: _scrollController,
                slivers: [
                  // Top spacer for sticky nav bar
                  const SliverToBoxAdapter(child: SizedBox(height: 76)),

                  // HERO
                  SliverToBoxAdapter(
                    child: _buildHero(theme, isWide),
                  ),

                  // TICKER
                  SliverToBoxAdapter(
                    child: _buildTicker(theme),
                  ),

                  // EMAIL SIGNUP
                  SliverToBoxAdapter(
                    child: Container(
                      key: _signupKey,
                      child: _buildSignupSection(theme),
                    ),
                  ),

                  // FEATURES
                  SliverToBoxAdapter(
                    child: Container(
                      key: _featuresKey,
                      child: _buildFeaturesSection(theme, isWide, isTablet),
                    ),
                  ),

                  // HOW IT WORKS
                  SliverToBoxAdapter(
                    child: Container(
                      key: _howKey,
                      child: _buildHowItWorksSection(theme),
                    ),
                  ),

                  // PRICING
                  SliverToBoxAdapter(
                    child: Container(
                      key: _pricingKey,
                      child: _buildPricingSection(theme, isWide),
                    ),
                  ),

                  // FAQ
                  SliverToBoxAdapter(
                    child: Container(
                      key: _faqKey,
                      child: _buildFaqSection(theme),
                    ),
                  ),

                  // FINAL CTA
                  SliverToBoxAdapter(
                    child: _buildFinalCta(theme),
                  ),

                  // FOOTER
                  SliverToBoxAdapter(
                    child: _buildFooter(theme, isWide),
                  ),
                ],
              ),

              // STICKY TOP NAV
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _buildNavBar(theme, isWide, width),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNativeWelcome(AppTheme theme) {
    return Scaffold(
      backgroundColor: theme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: theme.primary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: theme.primary.withOpacity(0.35)),
                          ),
                          child: Center(
                            child: Icon(Icons.bolt_rounded, color: theme.primary, size: 20),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'PEAKMOMENTUM',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.epilogue(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: theme.primary,
                              letterSpacing: 2.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Switch Theme (${theme.name})',
                    onPressed: () => ThemeSheet.show(context),
                    icon: Icon(Icons.palette_outlined, color: theme.primary, size: 20),
                    style: IconButton.styleFrom(
                      backgroundColor: theme.cardBg,
                      side: BorderSide(color: theme.border.withOpacity(0.7)),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Text(
                      'Welcome to PeakMomentum',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.epilogue(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: theme.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Text(
                        'Sign up or sign in to sync your habits, streaks, and Focus Timer.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          color: theme.textSub,
                          height: 1.5,
                        ),
                      ),
                    ),
                    Container(
                      key: _signupKey,
                      child: _buildSignupSection(theme),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavBar(AppTheme theme, bool isWide, double width) {
    final showOpenApp = width >= 520;
    return Container(
      decoration: BoxDecoration(
        color: theme.bg.withOpacity(0.92),
        border: Border(bottom: BorderSide(color: theme.border.withOpacity(0.6))),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              // Brand
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: theme.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.primary.withOpacity(0.35)),
                      ),
                      child: Center(
                        child: Icon(Icons.bolt_rounded, color: theme.primary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'PEAKMOMENTUM',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.epilogue(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: theme.primary,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (isWide) ...[
                _navLink('Features', () => _scrollTo(_featuresKey), theme),
                const SizedBox(width: 24),
                _navLink('How it works', () => _scrollTo(_howKey), theme),
                const SizedBox(width: 24),
                _navLink('Pricing', () => _scrollTo(_pricingKey), theme),
                const SizedBox(width: 24),
                _navLink('FAQ', () => _scrollTo(_faqKey), theme),
                const SizedBox(width: 20),
              ],

              // Live Theme Switcher button matching Flutter app
              IconButton(
                tooltip: 'Switch Theme (${theme.name})',
                onPressed: () => ThemeSheet.show(context),
                icon: Icon(Icons.palette_outlined, color: theme.primary, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: theme.cardBg,
                  side: BorderSide(color: theme.border.withOpacity(0.7)),
                ),
              ),
              if (showOpenApp) ...[
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _openApp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.primaryDark,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'OPEN APP',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _navLink(String label, VoidCallback onTap, AppTheme theme) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: theme.textSub,
          ),
        ),
      ),
    );
  }

  Widget _buildHero(AppTheme theme, bool isWide) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 48 : 20,
        vertical: isWide ? 72 : 48,
      ),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.0,
          colors: [
            theme.primary.withOpacity(0.14),
            theme.bg,
          ],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              // Beta badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: theme.primary.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF22C55E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'FLUTTER + PWA · FREE EARLY ACCESS',
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: theme.primary,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Brand Icon Card
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: theme.primary.withOpacity(0.45), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: theme.primary.withOpacity(0.32),
                      blurRadius: 40,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(Icons.bolt_rounded, color: theme.primary, size: 46),
                ),
              ),

              const SizedBox(height: 28),

              // Headline
              Text(
                'Build Habits',
                textAlign: TextAlign.center,
                style: GoogleFonts.epilogue(
                  fontSize: isWide ? 68 : 42,
                  fontWeight: FontWeight.w900,
                  color: theme.text,
                  height: 0.98,
                  letterSpacing: -2.0,
                ),
              ),
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: [theme.primary, theme.secondary, theme.tertiary],
                ).createShader(bounds),
                child: Text(
                  'That Actually Stick.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.epilogue(
                    fontSize: isWide ? 68 : 42,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.05,
                    letterSpacing: -2.0,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: Text(
                  'PeakMomentum turns your daily goals into a living system — with streaks, Peak AI coaching, App Shield protection, Family Link, Focus Timer, and a live Momentum Score.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(
                    fontSize: isWide ? 17 : 15,
                    fontWeight: FontWeight.w500,
                    color: theme.textSub,
                    height: 1.7,
                  ),
                ),
              ),

              const SizedBox(height: 36),

              // Action buttons
              Wrap(
                spacing: 14,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: _openApp,
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: Text(
                      'LAUNCH APP NOW',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primary,
                      foregroundColor: theme.primaryDark,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 6,
                      shadowColor: theme.primary.withOpacity(0.45),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => _scrollTo(_howKey),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.text,
                      side: BorderSide(color: theme.border, width: 1.5),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      'See How It Works →',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 48),

              // Stats Strip
              Wrap(
                spacing: 32,
                runSpacing: 20,
                alignment: WrapAlignment.center,
                children: [
                  _heroStat('10+', 'Core Modules', theme),
                  _heroStat('AI', 'Peak Coach', theme),
                  _heroStat('Shield', 'App Blocker', theme),
                  _heroStat('4', 'App Themes', theme),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroStat(String value, String label, AppTheme theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border.withOpacity(0.6)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.epilogue(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: theme.primary,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: GoogleFonts.manrope(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: theme.textSub,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicker(AppTheme theme) {
    final doubled = [..._tickerItems, ..._tickerItems];
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: theme.cardBg,
        border: Border.symmetric(
          horizontal: BorderSide(color: theme.border.withOpacity(0.6)),
        ),
      ),
      child: ListView.builder(
        controller: _tickerController,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: doubled.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: theme.primary.withOpacity(0.7),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  doubled[index],
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.textSub,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSignupSection(AppTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 64),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: theme.cardHighBg,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: theme.primary.withOpacity(0.3)),
              boxShadow: [
                BoxShadow(
                  color: theme.primary.withOpacity(0.08),
                  blurRadius: 40,
                ),
              ],
            ),
            child: (_signupSuccess || AuthService.instance.currentUser != null)
                ? Column(
                    children: [
                      const Text('🎉', style: TextStyle(fontSize: 44)),
                      const SizedBox(height: 12),
                      Text(
                        "You're in!",
                        style: GoogleFonts.epilogue(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: theme.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your PeakMomentum workspace is ready. Jump right into your habits, App Shield, and Focus Timer.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          color: theme.textSub,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _openApp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primary,
                          foregroundColor: theme.primaryDark,
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'OPEN PEAKMOMENTUM →',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      const Text('⚡', style: TextStyle(fontSize: 34)),
                      const SizedBox(height: 12),
                      Text(
                        _isSignInMode ? 'Welcome Back' : 'Join PeakMomentum',
                        style: GoogleFonts.epilogue(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: theme.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isSignInMode
                            ? 'Sign in to sync your habits, streaks, and Focus Timer across devices.'
                            : 'Create your account and start building your first habit in under 2 minutes. No credit card needed.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          color: theme.textSub,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: theme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: _isLoading
                                    ? null
                                    : () => setState(() {
                                          _isSignInMode = false;
                                          _authError = null;
                                        }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: !_isSignInMode ? theme.primary : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Create Account',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: !_isSignInMode ? theme.primaryDark : theme.textSub,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: _isLoading
                                    ? null
                                    : () => setState(() {
                                          _isSignInMode = true;
                                          _authError = null;
                                        }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _isSignInMode ? theme.primary : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Sign In',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _isSignInMode ? theme.primaryDark : theme.textSub,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (!_isSignInMode) ...[
                        _styledInput(
                          controller: _nameController,
                          hint: 'Your name',
                          theme: theme,
                        ),
                        const SizedBox(height: 12),
                      ],
                      _styledInput(
                        controller: _emailController,
                        hint: 'Your email address',
                        theme: theme,
                        isError: _emailError,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      _styledInput(
                        controller: _passwordController,
                        hint: 'Password (min. 6 characters)',
                        theme: theme,
                        isError: _passwordError,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off : Icons.visibility,
                            color: theme.textSub,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      if (_isSignInMode) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading ? null : _handleForgotPassword,
                            child: Text(
                              'Forgot password?',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.primary,
                              ),
                            ),
                          ),
                        ),
                      ] else
                        const SizedBox(height: 14),
                      if (_authError != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF4D4D).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFFF4D4D).withOpacity(0.45),
                            ),
                          ),
                          child: Text(
                            _authError!,
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFFF4D4D),
                            ),
                          ),
                        ),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleSignup,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primary,
                            foregroundColor: theme.primaryDark,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: _isLoading
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: theme.primaryDark,
                                  ),
                                )
                              : Text(
                                  _isSignInMode ? 'SIGN IN →' : 'CREATE FREE ACCOUNT →',
                                  style: GoogleFonts.manrope(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: Divider(color: theme.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'OR',
                              style: GoogleFonts.manrope(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.textSub,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: theme.border)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isLoading ? null : _handleGoogleSignup,
                          icon: Icon(Icons.g_mobiledata_rounded, color: theme.text, size: 24),
                          label: Text(
                            'Continue with Google',
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: theme.text,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: theme.border, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _styledInput({
    required TextEditingController controller,
    required String hint,
    required AppTheme theme,
    bool isError = false,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: GoogleFonts.manrope(
        color: theme.text,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.manrope(color: theme.textSub.withOpacity(0.7)),
        filled: true,
        fillColor: theme.surfaceVariant,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isError ? const Color(0xFFFF4D4D) : theme.border,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isError ? const Color(0xFFFF4D4D) : theme.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturesSection(AppTheme theme, bool isWide, bool isTablet) {
    final crossAxisCount = isWide ? 3 : (isTablet ? 2 : 1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                label: 'EVERYTHING YOU NEED',
                title: 'Not just a habit tracker.\nA full momentum system.',
                subtitle:
                    'Every feature in our Flutter app is built around protecting your focus and compounding your daily wins.',
                theme: theme,
              ),
              const SizedBox(height: 36),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  mainAxisExtent: 210,
                ),
                itemCount: _features.length,
                itemBuilder: (context, index) {
                  final f = _features[index];
                  return Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: theme.cardBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: theme.border.withOpacity(0.7)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: theme.primary.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(f.icon, style: const TextStyle(fontSize: 22)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          f.title,
                          style: GoogleFonts.epilogue(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: theme.text,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Text(
                            f.description,
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              color: theme.textSub,
                              height: 1.55,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHowItWorksSection(AppTheme theme) {
    return Container(
      width: double.infinity,
      color: theme.cardBg.withOpacity(0.45),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 64),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                label: 'SIMPLE BY DESIGN',
                title: 'From zero to streak\nin under 5 minutes.',
                theme: theme,
              ),
              const SizedBox(height: 36),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  children: _steps.map((step) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: theme.primary.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: theme.primary.withOpacity(0.35),
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                step.number,
                                style: GoogleFonts.epilogue(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: theme.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  step.title,
                                  style: GoogleFonts.epilogue(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: theme.text,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  step.description,
                                  style: GoogleFonts.manrope(
                                    fontSize: 14,
                                    color: theme.textSub,
                                    height: 1.65,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPricingSection(AppTheme theme, bool isWide) {
    final cards = [
      _PricingCard(
        plan: 'FREE',
        price: '₹0',
        unit: '/mo',
        description: 'Everything you need to start building habits and see real results.',
        features: const [
          _PricingFeature('Up to 5 habits', true),
          _PricingFeature('Momentum Score', true),
          _PricingFeature('Focus Timer', true),
          _PricingFeature('App Shield basics', true),
          _PricingFeature('2 Freeze Tokens/month', true),
          _PricingFeature('Peak AI Coach', false),
          _PricingFeature('Family Link Sync', false),
        ],
        ctaText: 'GET STARTED FREE',
        featured: false,
        onTap: () => _scrollTo(_signupKey),
        theme: theme,
      ),
      _PricingCard(
        plan: 'PRO',
        badge: 'MOST POPULAR',
        price: '₹199',
        unit: '/mo',
        description: "For people serious about building a life they're proud of.",
        features: const [
          _PricingFeature('Unlimited habits', true),
          _PricingFeature('Peak AI Coach (unlimited)', true),
          _PricingFeature('Full App Shield + Breathing Pause', true),
          _PricingFeature('Family Link Sync & Kudos', true),
          _PricingFeature('5 Freeze Tokens/month', true),
          _PricingFeature('All 4 Flutter Themes', true),
          _PricingFeature('Weekly Review Insights', true),
        ],
        ctaText: 'START 7-DAY TRIAL',
        featured: true,
        onTap: () => _scrollTo(_signupKey),
        theme: theme,
      ),
      _PricingCard(
        plan: 'YEARLY',
        price: '₹1499',
        unit: '/yr',
        description: 'Everything in Pro. Save ₹889 — 4 months free.',
        features: const [
          _PricingFeature('Everything in Pro', true),
          _PricingFeature('Save 37% annually', true),
          _PricingFeature('Accountability Tracking', true),
          _PricingFeature('Early access to new features', true),
          _PricingFeature('Forge Badge — Yearly Legend', true),
        ],
        ctaText: 'GET YEARLY DEAL',
        featured: false,
        onTap: () => _scrollTo(_signupKey),
        theme: theme,
      ),
    ];

    return Container(
      width: double.infinity,
      color: theme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 64),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                label: 'SIMPLE PRICING',
                title: "Start free.\nGo premium when you're ready.",
                subtitle: 'No hidden fees. The free plan is genuinely useful from day one.',
                theme: theme,
              ),
              const SizedBox(height: 40),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: cards
                      .map((c) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: c,
                            ),
                          ))
                      .toList(),
                )
              else
                Column(
                  children: cards
                      .map((c) => Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: c,
                          ))
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFaqSection(AppTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 64),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                label: 'FAQ',
                title: 'Questions people\nactually ask.',
                theme: theme,
              ),
              const SizedBox(height: 32),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Column(
                  children: List.generate(_faqs.length, (i) {
                    final faq = _faqs[i];
                    final isOpen = _openFaqIndex == i;
                    return Container(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: theme.border.withOpacity(0.7)),
                        ),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () {
                              setState(() {
                                _openFaqIndex = isOpen ? null : i;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      faq.question,
                                      style: GoogleFonts.manrope(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: theme.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: theme.cardHighBg,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        isOpen ? '−' : '+',
                                        style: GoogleFonts.manrope(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: theme.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (isOpen)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  faq.answer,
                                  style: GoogleFonts.manrope(
                                    fontSize: 14,
                                    color: theme.textSub,
                                    height: 1.7,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinalCta(AppTheme theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 72),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.bg,
            theme.primary.withOpacity(0.08),
            theme.bg,
          ],
        ),
      ),
      child: Column(
        children: [
          const Text('⚡', style: TextStyle(fontSize: 52)),
          const SizedBox(height: 16),
          Text(
            'Your streak starts',
            textAlign: TextAlign.center,
            style: GoogleFonts.epilogue(
              fontSize: 42,
              fontWeight: FontWeight.w900,
              color: theme.text,
              height: 1.05,
              letterSpacing: -1.5,
            ),
          ),
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [theme.primary, theme.tertiary],
            ).createShader(bounds),
            child: Text(
              'today.',
              textAlign: TextAlign.center,
              style: GoogleFonts.epilogue(
                fontSize: 42,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                height: 1.05,
                letterSpacing: -1.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text(
              'Every person who built something great started with one consistent day. This is yours.',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontSize: 15,
                color: theme.textSub,
                height: 1.65,
              ),
            ),
          ),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: _openApp,
            icon: const Icon(Icons.bolt_rounded, size: 18),
            label: Text(
              'START BUILDING FREE',
              style: GoogleFonts.manrope(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.primary,
              foregroundColor: theme.primaryDark,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(AppTheme theme, bool isWide) {
    return Container(
      width: double.infinity,
      color: theme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bolt_rounded, color: theme.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'PEAKMOMENTUM',
                    style: GoogleFonts.epilogue(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: theme.primary,
                      letterSpacing: 2.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Build habits that compound. Track the momentum that matters.',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: theme.textSub,
                ),
              ),
              const SizedBox(height: 24),
              Divider(color: theme.border.withOpacity(0.7)),
              const SizedBox(height: 16),
              Text(
                '© 2026 PeakMomentum. Built with ⚡ by Sarjeel.',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: theme.textSub,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader({
    required String label,
    required String title,
    String? subtitle,
    required AppTheme theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: theme.primary,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: GoogleFonts.epilogue(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            color: theme.text,
            height: 1.08,
            letterSpacing: -1.0,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Text(
              subtitle,
              style: GoogleFonts.manrope(
                fontSize: 15,
                color: theme.textSub,
                height: 1.65,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FeatureItem {
  final String icon;
  final String title;
  final String description;
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
  });
}

class _StepItem {
  final String number;
  final String title;
  final String description;
  const _StepItem({
    required this.number,
    required this.title,
    required this.description,
  });
}

class _FaqItem {
  final String question;
  final String answer;
  const _FaqItem({
    required this.question,
    required this.answer,
  });
}

class _PricingFeature {
  final String text;
  final bool included;
  const _PricingFeature(this.text, this.included);
}

class _PricingCard extends StatelessWidget {
  final String plan;
  final String? badge;
  final String price;
  final String unit;
  final String description;
  final List<_PricingFeature> features;
  final String ctaText;
  final bool featured;
  final VoidCallback onTap;
  final AppTheme theme;

  const _PricingCard({
    required this.plan,
    this.badge,
    required this.price,
    required this.unit,
    required this.description,
    required this.features,
    required this.ctaText,
    required this.featured,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: featured ? theme.cardHighBg : theme.bg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: featured ? theme.primary.withOpacity(0.6) : theme.border,
              width: featured ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                plan,
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: theme.primary,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    price,
                    style: GoogleFonts.epilogue(
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      color: theme.text,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      unit,
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.textSub,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                description,
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: theme.textSub,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 22),
              ...features.map(
                (f) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Text(
                        f.included ? '✓' : '—',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: f.included ? theme.primary : theme.textSub.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          f.text,
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            color: f.included ? theme.text : theme.textSub.withOpacity(0.6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: featured
                    ? ElevatedButton(
                        onPressed: onTap,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primary,
                          foregroundColor: theme.primaryDark,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          ctaText,
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      )
                    : OutlinedButton(
                        onPressed: onTap,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.text,
                          side: BorderSide(color: theme.border, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          ctaText,
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        if (badge != null)
          Positioned(
            top: -12,
            left: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: theme.primary,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                badge!,
                style: GoogleFonts.manrope(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: theme.primaryDark,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
