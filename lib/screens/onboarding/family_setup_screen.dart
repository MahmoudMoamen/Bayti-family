import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/backend.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_button.dart';
import '../../widgets/error_banner.dart';

class FamilySetupScreen extends StatefulWidget {
  const FamilySetupScreen({super.key});

  @override
  State<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends State<FamilySetupScreen> {
  late final TextEditingController _familyName;
  final TextEditingController _code = TextEditingController();
  double _radius = 300;
  bool _useCurrentPosition = true;

  @override
  void initState() {
    super.initState();
    _familyName = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_familyName.text.isEmpty) {
      final name = AppScope.of(context).profile?.name ?? '';
      final first = name.trim().isEmpty ? '' : name.trim().split(' ').first;
      _familyName.text = first.isEmpty ? 'My family' : '$first family';
    }
  }

  @override
  void dispose() {
    _familyName.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final shared = controller.backend.mode == BackendMode.firebase;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
          children: [
            Text('Set up your\nfamily', style: AppText.display),
            const SizedBox(height: 10),
            Text(
              shared
                  ? 'Start a new family, or join the one someone already made with their code.'
                  : 'Start a new family, or join one with the code someone shared. This build keeps the family on this phone until Firebase is configured.',
              style: AppText.body.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 26,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.group_add_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                        'Create a family',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: Colors.white,
                        ),
                      ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TextField(
                      controller: _familyName,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Family name',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(
                        Icons.home_outlined,
                        size: 16,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _useCurrentPosition
                              ? 'Home is where this phone is now'
                              : 'Set home later from Settings',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                      Switch(
                        value: _useCurrentPosition,
                        onChanged: (value) =>
                            setState(() => _useCurrentPosition = value),
                        activeThumbColor: Colors.white,
                        activeTrackColor: Colors.white.withValues(alpha: 0.4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'Home radius',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_radius.round()} m',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _radius,
                    min: 100,
                    max: 2000,
                    divisions: 19,
                    activeColor: Colors.white,
                    inactiveColor: Colors.white.withValues(alpha: 0.3),
                    onChanged: (value) => setState(() => _radius = value),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 48,
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: controller.busy
                            ? null
                            : () => controller.createFamily(
                                  name: _familyName.text,
                                  radiusMeters: _radius,
                                  homeLabel: 'Home',
                                  useCurrentPosition: _useCurrentPosition,
                                ),
                        child: const Center(
                          child: Text(
                            'Create family',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.vpn_key_outlined,
                        size: 18,
                        color: AppColors.inkSoft,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Join with a code',
                        style: AppText.subtitle.copyWith(fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: TextField(
                      controller: _code,
                      textCapitalization: TextCapitalization.characters,
                      style: AppText.bodyMedium.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.4,
                      ),
                      decoration: const InputDecoration(hintText: 'BAYTI-7K2M'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SoftButton(
                    label: 'Join family',
                    height: 46,
                    onPressed: controller.busy
                        ? null
                        : () => controller.joinFamily(_code.text),
                  ),
                ],
              ),
            ),
            if (controller.errorMessage != null) ...[
              const SizedBox(height: 16),
              ErrorBanner(
                message: controller.errorMessage!,
                onDismiss: controller.clearError,
              ),
            ],
            const SizedBox(height: 20),
            ModeNote(label: controller.modeLabel, shared: shared),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'You can add or remove members later in Settings.',
                style: AppText.micro.copyWith(color: AppColors.faint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
