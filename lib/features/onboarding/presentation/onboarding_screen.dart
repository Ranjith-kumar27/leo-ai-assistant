import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/router/app_router.dart';
import 'package:leo_ai_assistant/core/theme/app_colors.dart';
import 'package:leo_ai_assistant/features/chat/presentation/widgets/leo_avatar.dart';
import 'package:leo_ai_assistant/features/settings/domain/entities/assistant_settings.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Polished 3-step onboarding experience introducing Leo and setting preferences.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  int _currentPage = 0;
  AiProvider _selectedProvider = AiProvider.leoLocal;
  bool _isSaving = false;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _nextOrFinish() async {
    if (_currentPage < 2) {
      await _pageController.nextPage(
        duration: AppConstants.animNormal,
        curve: Curves.easeOutCubic,
      );
      return;
    }

    if (_isSaving) return;
    setState(() => _isSaving = true);

    final result = await ref
        .read(settingsControllerProvider.notifier)
        .completeOnboarding(
          userName: _nameController.text,
          provider: _selectedProvider,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    result.fold(
      onSuccess: (_) => context.go(AppRoutes.chat),
      onFailure: (failure) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _currentPage < 2
                    ? () => _pageController.animateToPage(
                        2,
                        duration: AppConstants.animNormal,
                        curve: Curves.easeOutCubic,
                      )
                    : null,
                child: Text(_currentPage < 2 ? 'Skip' : ''),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                children: <Widget>[
                  const _IntroSlide(
                    title: 'Meet Leo',
                    subtitle: 'Your AI-powered personal assistant designed to keep your thoughts, tasks, and day calmly organized.',
                    highlights: <(IconData, String)>[
                      (
                        Icons.chat_bubble_outline_rounded,
                        'Natural chat & smart planning',
                      ),
                      (
                        Icons.task_alt_rounded,
                        'Create tasks straight from conversation',
                      ),
                      (
                        Icons.sticky_note_2_outlined,
                        'Capture & search notes effortlessly',
                      ),
                    ],
                  ),
                  const _IntroSlide(
                    title: 'Private by default',
                    subtitle: 'Start instantly with Leo Local offline intelligence, or connect Google Gemini / OpenAI using your encrypted API key.',
                    highlights: <(IconData, String)>[
                      (
                        Icons.offline_bolt_outlined,
                        'Works offline out of the box',
                      ),
                      (
                        Icons.lock_outline_rounded,
                        'API keys secured in Keychain / Keystore',
                      ),
                      (
                        Icons.tune_rounded,
                        'Switch AI providers anytime in Settings',
                      ),
                    ],
                  ),
                  _SetupSlide(
                    nameController: _nameController,
                    selectedProvider: _selectedProvider,
                    onProviderChanged: (provider) =>
                        setState(() => _selectedProvider = provider),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spaceLg,
                AppConstants.spaceSm,
                AppConstants.spaceLg,
                AppConstants.spaceLg,
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(3, (index) {
                      final active = index == _currentPage;
                      return AnimatedContainer(
                        duration: AppConstants.animFast,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusPill,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppConstants.spaceLg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isSaving ? null : _nextOrFinish,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _currentPage < 2
                                  ? 'Continue'
                                  : 'Start chatting with Leo',
                            ),
                    ),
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

class _IntroSlide extends StatelessWidget {
  const _IntroSlide({
    required this.title,
    required this.subtitle,
    required this.highlights,
  });

  final String title;
  final String subtitle;
  final List<(IconData, String)> highlights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceLg),
      child: Column(
        children: <Widget>[
          const SizedBox(height: AppConstants.spaceLg),
          const LeoAvatar(size: 84, showGlow: true),
          const SizedBox(height: AppConstants.spaceLg),
          Text(
            title,
            style: theme.textTheme.headlineLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Text(
            subtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.textTheme.bodyMedium?.color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.spaceXl),
          for (final item in highlights) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusSm,
                      ),
                    ),
                    child: Icon(
                      item.$1,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceMd),
                  Expanded(
                    child: Text(item.$2, style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _SetupSlide extends StatelessWidget {
  const _SetupSlide({
    required this.nameController,
    required this.selectedProvider,
    required this.onProviderChanged,
  });

  final TextEditingController nameController;
  final AiProvider selectedProvider;
  final ValueChanged<AiProvider> onProviderChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: AppConstants.spaceSm),
          Text('Personalize Leo', style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppConstants.spaceXs),
          Text(
            'Choose what Leo should call you and your starting AI engine.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Text('Your name', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppConstants.spaceSm),
          TextField(
            controller: nameController,
            textCapitalization: TextCapitalization.words,
            maxLength: 32,
            decoration: const InputDecoration(
              hintText: 'e.g. Ranjith',
              prefixIcon: Icon(Icons.person_outline_rounded),
              counterText: '',
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Text('AI engine', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppConstants.spaceSm),
          for (final provider in AiProvider.values) ...<Widget>[
            InkWell(
              onTap: () => onProviderChanged(provider),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              child: AnimatedContainer(
                duration: AppConstants.animFast,
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                decoration: BoxDecoration(
                  color: selectedProvider == provider
                      ? theme.colorScheme.primary.withValues(alpha: 0.1)
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  border: Border.all(
                    color: selectedProvider == provider
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline,
                    width: selectedProvider == provider ? 1.6 : 1,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      selectedProvider == provider
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: selectedProvider == provider
                          ? theme.colorScheme.primary
                          : theme.textTheme.bodyMedium?.color,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            provider.label,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            provider.subtitle,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    if (!provider.requiresApiKey)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusPill,
                          ),
                        ),
                        child: Text(
                          'Recommended',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: AppConstants.spaceSm),
          Text(
            'Tip: For Gemini or OpenAI, add your API key anytime in Settings after setup.',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
