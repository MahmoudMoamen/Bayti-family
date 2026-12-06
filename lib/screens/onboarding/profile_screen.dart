import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_button.dart';
import 'family_setup_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _controller = TextEditingController(text: 'Mahmoud');
  Color _color = AppColors.primary;

  static const List<Color> _swatches = <Color>[
    AppColors.primary,
    Color(0xFF2F6FA8),
    Color(0xFFC26B4A),
    Color(0xFF8C6BC4),
    Color(0xFFC2557A),
    Color(0xFF3F8F8A),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _initials {
    final parts = _controller.text.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'M';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  void _continue() {
    AppScope.of(context).completeProfile(
      name: _controller.text,
      color: _color,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FamilySetupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Material(
                color: AppColors.card,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Icon(Icons.arrow_back_rounded, size: 20),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Text('What should we\ncall you?', style: AppText.display),
              const SizedBox(height: 10),
              Text(
                'This is the name your family sees on the map.',
                style: AppText.body.copyWith(fontSize: 15.5),
              ),
              const SizedBox(height: 28),
              Center(
                child: Container(
                  width: 104,
                  height: 104,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(_color, Colors.white, 0.24)!,
                        _color,
                      ],
                    ),
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: _color.withValues(alpha: 0.3),
                        blurRadius: 26,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Text(
                    _initials,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Container(
                height: 58,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.line),
                ),
                alignment: Alignment.center,
                child: TextField(
                  controller: _controller,
                  onChanged: (_) => setState(() {}),
                  textCapitalization: TextCapitalization.words,
                  style: AppText.bodyMedium.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(hintText: 'Your name'),
                ),
              ),
              const SizedBox(height: 22),
              Text('PICK A COLOUR', style: AppText.overline),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final color in _swatches)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GestureDetector(
                        onTap: () => setState(() => _color = color),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == color
                                  ? AppColors.ink
                                  : Colors.transparent,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: color.withValues(alpha: 0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: _color == color
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              PrimaryButton(label: 'Continue', onPressed: _continue),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ),
    );
  }
}
