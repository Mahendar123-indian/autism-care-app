import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../constants/app_constants.dart';
import '../../widgets/common_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  final List<_OnboardData> _pages = [
    _OnboardData(
      emoji: '🧩',
      title: 'Personalized\nAutism Care',
      subtitle: 'AI-powered dietary plans and care routines tailored specifically for each child\'s unique needs.',
      color: const Color(0xFF5B8DEF),
      bgColor: const Color(0xFFEEF4FF),
    ),
    _OnboardData(
      emoji: '🥗',
      title: 'Smart Nutrition\nPlanning',
      subtitle: 'WHO-aligned food charts, autism-friendly meal timetables, and real-time dietary recommendations.',
      color: const Color(0xFF7EC8A4),
      bgColor: const Color(0xFFEEFAF4),
    ),
    _OnboardData(
      emoji: '💊',
      title: 'Medication &\nProgress Tracking',
      subtitle: 'Doctor-prescribed reminders, behavioral mood logs, and visual progress dashboards.',
      color: const Color(0xFFFF8C69),
      bgColor: const Color(0xFFFFF3EE),
    ),
  ];

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut);
    } else {
      _finishOnboarding();
    }
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: TextButton(
                  onPressed: _finishOnboarding,
                  child: Text('Skip',
                      style: TextStyle(
                          color: Colors.grey.shade400, fontSize: 14,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ),

            // Page view
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _OnboardPage(data: _pages[i], size: size),
              ),
            ),

            // Indicators & button
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 40),
              child: Column(
                children: [
                  SmoothPageIndicator(
                    controller: _controller,
                    count: _pages.length,
                    effect: ExpandingDotsEffect(
                      dotWidth: 8, dotHeight: 8,
                      expansionFactor: 4,
                      activeDotColor: _pages[_currentPage].color,
                      dotColor: Colors.grey.shade200,
                    ),
                  ),
                  const SizedBox(height: 28),
                  GradientButton(
                    label: _currentPage == _pages.length - 1
                        ? 'Get Started' : 'Next',
                    onTap: _nextPage,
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

class _OnboardPage extends StatelessWidget {
  final _OnboardData data;
  final Size         size;

  const _OnboardPage({required this.data, required this.size});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 32),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Illustration circle
        Container(
          width: size.width * 0.65,
          height: size.width * 0.65,
          decoration: BoxDecoration(
            color: data.bgColor,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(data.emoji,
                style: TextStyle(fontSize: size.width * 0.25)),
          ),
        ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),

        const SizedBox(height: 44),

        Text(data.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 30, fontWeight: FontWeight.w800,
              color: AppColors.textPrimary, height: 1.2,
              fontFamily: 'Nunito'),
        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0),

        const SizedBox(height: 16),

        Text(data.subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 15, color: AppColors.textSecondary,
              height: 1.6, fontWeight: FontWeight.w400),
        ).animate().fadeIn(delay: 400.ms),
      ],
    ),
  );
}

class _OnboardData {
  final String emoji, title, subtitle;
  final Color  color, bgColor;

  _OnboardData({
    required this.emoji, required this.title,
    required this.subtitle, required this.color, required this.bgColor,
  });
}