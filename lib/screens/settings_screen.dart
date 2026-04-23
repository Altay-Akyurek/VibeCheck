import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/theme_provider.dart';
import '../providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentColor = ref.watch(themeColorProvider);
    final currentThemeMode = ref.watch(themeModeProvider);

    // Birbirinden farklı canlı renk seçenekleri
    final List<Color> colorOptions = [
      const Color(0xFFFFB300), // Amber (Default)
      const Color(0xFF6366F1), // Indigo
      const Color(0xFFEC4899), // Neon Pink
      const Color(0xFF10B981), // Emerald Green
      const Color(0xFF8B5CF6), // Violet
      const Color(0xFF06B6D4), // Cyan
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('settings'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tema Rengi Bölümü
              Text(
                'theme_color'.tr(),
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'theme_color_subtitle'.tr(),
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 16),
              
              // Renk Paleti Grid
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ...colorOptions.map((color) {
                    final isSelected = currentColor.value == color.value;
                    return _ColorCircle(
                      color: color,
                      isSelected: isSelected,
                      onTap: () => ref.read(themeColorProvider.notifier).changeColor(color),
                    );
                  }),
                  
                  // Özel Renk Seçici Butonu
                  GestureDetector(
                    onTap: () => _showColorPalette(context, ref, currentColor),
                    child: Builder(
                      builder: (context) {
                        final bool isCustomColor = !colorOptions.any((c) => c.value == currentColor.value);
                        
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: isCustomColor ? currentColor : colorScheme.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isCustomColor 
                                  ? colorScheme.onSurface 
                                  : colorScheme.onSurface.withOpacity(0.1),
                              width: isCustomColor ? 3 : 1.5,
                            ),
                            boxShadow: [
                              if (isCustomColor)
                                BoxShadow(
                                  color: currentColor.withOpacity(0.3),
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                )
                              else
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                            ],
                          ),
                          child: isCustomColor
                              ? const Icon(Icons.check, color: Colors.white, size: 26)
                              : Container(
                                  margin: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: SweepGradient(
                                      colors: [
                                        Colors.red, Colors.orange, Colors.yellow, 
                                        Colors.green, Colors.blue, Colors.indigo, 
                                        Colors.purple, Colors.red,
                                      ],
                                    ),
                                  ),
                                  child: const Icon(Icons.add, color: Colors.white, size: 24),
                                ),
                        );
                      }
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),
              const Divider(height: 1, thickness: 0.5),
              const SizedBox(height: 32),

              // Arka Plan / Tema Seçimi Bölümü
              Text(
                'background_mode'.tr(),
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 24),
              
              SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    label: Text('system_mode'.tr()),
                    icon: const Icon(Icons.settings_suggest_outlined),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    label: Text('light_mode'.tr()),
                    icon: const Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    label: Text('dark_mode'.tr()),
                    icon: const Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: <ThemeMode>{currentThemeMode},
                onSelectionChanged: (Set<ThemeMode> newSelection) {
                  ref.read(themeModeProvider.notifier).changeMode(newSelection.first);
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: colorScheme.primary.withOpacity(0.2),
                  selectedForegroundColor: colorScheme.primary,
                ),
              ),

              const SizedBox(height: 48),
              const Divider(height: 1),
              const SizedBox(height: 48),

              // Dil Seçimi Bölümü
              Text(
                'language'.tr(),
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 24),
              
              // Dil Seçimi Kartları
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Türkçe', style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: context.locale.languageCode == 'tr' 
                    ? Icon(Icons.check_circle, color: colorScheme.primary)
                    : const Icon(Icons.circle_outlined),
                onTap: () {
                  context.setLocale(const Locale('tr'));
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('English', style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: context.locale.languageCode == 'en' 
                    ? Icon(Icons.check_circle, color: colorScheme.primary)
                    : const Icon(Icons.circle_outlined),
                onTap: () {
                  context.setLocale(const Locale('en'));
                },
              ),

              // Çıkış Yap Butonu (Dinamik ve Premium Tasarım)
              const SizedBox(height: 16),
              _LogoutButton(onTap: () async {
                final confirm = await showGeneralDialog<bool>(
                  context: context,
                  barrierDismissible: true,
                  barrierLabel: '',
                  barrierColor: Colors.black54,
                  transitionDuration: const Duration(milliseconds: 400),
                  pageBuilder: (context, anim1, anim2) {
                    return Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.logout_rounded,
                                  color: Colors.red,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'logout_title'.tr(),
                                style: GoogleFonts.inter(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'logout_confirm'.tr(),
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  fontSize: 15,
                                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                                ),
                              ),
                              const SizedBox(height: 32),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                      ),
                                      child: Text(
                                        'cancel'.tr(),
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w600,
                                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                      ),
                                      child: Text(
                                        'logout'.tr(),
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  transitionBuilder: (context, anim1, anim2, child) {
                    return FadeTransition(
                      opacity: anim1,
                      child: ScaleTransition(
                        scale: CurvedAnimation(
                          parent: anim1,
                          curve: Curves.easeOutBack,
                        ).drive(Tween<double>(begin: 0.8, end: 1.0)),
                        child: child,
                      ),
                    );
                  },
                );

                if (confirm == true) {
                  await ref.read(authServiceProvider).signOut();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                }
              }),
              const SizedBox(height: 64),
            ],
          ),
        ),
      ),
    );
  }

  void _showColorPalette(BuildContext context, WidgetRef ref, Color initialColor) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Consumer(
        builder: (context, ref, child) {
          final theme = Theme.of(context);
          final currentColor = ref.watch(themeColorProvider);
          
          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
              boxShadow: [
                BoxShadow(
                  color: currentColor.withOpacity(0.1),
                  blurRadius: 40,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Container(
                  width: 50,
                  height: 6,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'select_color'.tr(),
                            style: GoogleFonts.inter(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'theme_color_subtitle'.tr(),
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        style: IconButton.styleFrom(
                          backgroundColor: theme.colorScheme.onSurface.withOpacity(0.05),
                        ),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 10),
                        // Modern Renk Çarkı Tasarımı
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.onSurface.withOpacity(0.02),
                            border: Border.all(
                              color: theme.colorScheme.onSurface.withOpacity(0.05),
                              width: 1,
                            ),
                          ),
                          child: _ColorWheel(
                            initialColor: currentColor,
                            onColorChanged: (color) {
                              ref.read(themeColorProvider.notifier).changeColor(color);
                            },
                          ),
                        ),
                        const SizedBox(height: 40),
                        // Dinamik Ön İzleme Paneli
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: currentColor.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: currentColor.withOpacity(0.2), width: 2),
                          ),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: currentColor,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: currentColor.withOpacity(0.4),
                                      blurRadius: 15,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: const Icon(Icons.palette_rounded, color: Colors.white, size: 28),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'theme_color'.tr(),
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18,
                                        color: currentColor,
                                      ),
                                    ),
                                    Text(
                                      'ok'.tr().toUpperCase(),
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                        letterSpacing: 1.2,
                                        color: theme.colorScheme.onSurface.withOpacity(0.4),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: currentColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                child: Icon(Icons.check_rounded, weight: 24),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ColorWheel extends StatefulWidget {
  final Color initialColor;
  final ValueChanged<Color> onColorChanged;

  const _ColorWheel({
    required this.initialColor,
    required this.onColorChanged,
  });

  @override
  State<_ColorWheel> createState() => _ColorWheelState();
}

class _ColorWheelState extends State<_ColorWheel> {
  late double _hue;
  late double _saturation;
  final double _wheelSize = 260;

  @override
  void initState() {
    super.initState();
    final hsv = HSVColor.fromColor(widget.initialColor);
    _hue = hsv.hue;
    _saturation = hsv.saturation;
  }

  void _handleGesture(Offset localPosition) {
    final center = Offset(_wheelSize / 2, _wheelSize / 2);
    final dx = localPosition.dx - center.dx;
    final dy = localPosition.dy - center.dy;
    
    final distance = math.sqrt(dx * dx + dy * dy);
    final radius = _wheelSize / 2;
    
    if (distance <= radius) {
      setState(() {
        // Hue calculation (0-360)
        _hue = (math.atan2(dy, dx) * 180 / math.pi + 360) % 360;
        // Saturation calculation (0-1)
        _saturation = distance / radius;
        
        final newColor = HSVColor.fromAHSV(1.0, _hue, _saturation, 1.0).toColor();
        widget.onColorChanged(newColor);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (details) => _handleGesture(details.localPosition),
      onPanDown: (details) => _handleGesture(details.localPosition),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Çark Boyaması
          CustomPaint(
            size: Size(_wheelSize, _wheelSize),
            painter: _ColorWheelPainter(),
          ),
          
          // Seçici İmleci (Selector handle)
          Builder(
            builder: (context) {
              final angle = _hue * math.pi / 180;
              final radius = _saturation * (_wheelSize / 2);
              final x = (_wheelSize / 2) + radius * math.cos(angle);
              final y = (_wheelSize / 2) + radius * math.sin(angle);
              
              return Positioned(
                left: x - 12,
                top: y - 12,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black26, width: 2),
                    boxShadow: const [
                      BoxShadow(blurRadius: 4, color: Colors.black26),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ColorWheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    for (double i = 0; i < 360; i += 1) {
      final hue = i;
      final angle = hue * math.pi / 180;
      
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white,
            HSVColor.fromAHSV(1.0, hue, 1.0, 1.0).toColor(),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));

      // Draw thin slices to create the wheel
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + radius * math.cos(angle),
          center.dy + radius * math.sin(angle),
        )
        ..lineTo(
          center.dx + radius * math.cos((hue + 1.5) * math.pi / 180),
          center.dy + radius * math.sin((hue + 1.5) * math.pi / 180),
        )
        ..close();
      
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class _ColorCircle extends StatelessWidget {
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorCircle({
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: theme.colorScheme.onSurface, width: 3)
              : null,
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 12,
                spreadRadius: 2,
              )
            else
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: isSelected
            ? const Icon(Icons.check, color: Colors.white, size: 24)
            : null,
      ),
    );
  }
}

class _LogoutButton extends StatefulWidget {
  final VoidCallback onTap;
  const _LogoutButton({required this.onTap});

  @override
  State<_LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<_LogoutButton> with SingleTickerProviderStateMixin {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        HapticFeedback.lightImpact();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 60,
        decoration: BoxDecoration(
          color: _isPressed 
              ? Colors.red.withOpacity(0.15) 
              : colorScheme.surface.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isPressed 
                ? Colors.red.withOpacity(0.5) 
                : colorScheme.onSurface.withOpacity(0.1),
            width: 1.5,
          ),
          boxShadow: [
            if (_isPressed)
              BoxShadow(
                color: Colors.red.withOpacity(0.2),
                blurRadius: 15,
                spreadRadius: 2,
              ),
          ],
        ),
        child: Stack(
          children: [
            // Dinamik Arka Plan Parlaması (Sadece basıldığında)
            if (_isPressed)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [
                        Colors.red.withOpacity(0.1),
                        Colors.transparent,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            
            // İçerik
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _isPressed ? Colors.red : Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.power_settings_new_rounded,
                      color: _isPressed ? Colors.white : Colors.red,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'logout'.tr(),
                    style: GoogleFonts.inter(
                      color: _isPressed ? Colors.red : colorScheme.onSurface.withOpacity(0.7),
                      fontSize: 16,
                      fontWeight: _isPressed ? FontWeight.w800 : FontWeight.w600,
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
