import 'package:flutter/material.dart';

import '../theme.dart';

/// Logo VICTORIOUS. Usa assets/images/logo.png quando existir; senão desenha um provisório.
class AppLogo extends StatelessWidget {
  final double size;
  final bool showName;
  const AppLogo({super.key, this.size = 120, this.showName = true});

  @override
  Widget build(BuildContext context) {
    final base = showName ? 'assets/images/logo' : 'assets/images/logo_icon';
    Widget img(String path, Widget Function() onError) => Image.asset(
          path,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => onError(),
        );
    final normal = img('$base.png', () => _FallbackLogo(size: size, showName: showName));
    // No tema claro usa a versão com as partes brancas escurecidas.
    return AppColors.isDark ? normal : img('${base}_dark.png', () => normal);
  }
}

class _FallbackLogo extends StatelessWidget {
  final double size;
  final bool showName;
  const _FallbackLogo({required this.size, required this.showName});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            shaderCallback: (r) => const LinearGradient(
              colors: [AppColors.primary, AppColors.purple],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(r),
            child: Icon(Icons.bolt_rounded, size: size * (showName ? 0.55 : 0.9), color: Colors.white),
          ),
          if (showName)
            Text('VICTORIOUS',
                style: AppTheme.heading(size * 0.13, weight: FontWeight.w300).copyWith(letterSpacing: 2)),
        ],
      ),
    );
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final double height;
  const GradientButton({super.key, required this.label, this.onPressed, this.loading = false, this.height = 52});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled || loading ? 1 : 0.6,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: enabled || loading ? AppColors.gradient : null,
          color: enabled || loading ? null : const Color(0xFF3A3A55),
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: enabled
              ? [BoxShadow(color: AppColors.purple.withOpacity(0.35), blurRadius: 20, offset: const Offset(0, 6))]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(height / 2),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Text(label, style: AppTheme.heading(16, weight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }
}

class AppTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final TextInputAction? action;
  final Widget? prefix;
  final Iterable<String>? autofill;

  const AppTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.validator,
    this.action,
    this.prefix,
    this.autofill,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c));
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      keyboardType: widget.keyboardType,
      textInputAction: widget.action,
      validator: widget.validator,
      autofillHints: widget.autofill,
      style: AppTheme.body(15, color: AppColors.textPrimary),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.surface,
        hintText: widget.hint,
        hintStyle: AppTheme.body(15),
        prefixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 14),
            Icon(widget.icon, color: AppColors.textSecondary, size: 20),
            if (widget.prefix != null) ...[const SizedBox(width: 8), widget.prefix!],
            const SizedBox(width: 10),
          ],
        ),
        suffixIcon: widget.obscure
            ? IconButton(
                icon: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: AppColors.textSecondary, size: 20),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.primary),
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger),
        errorStyle: AppTheme.body(12, color: AppColors.danger),
      ),
    );
  }
}

/// Caixa padrão dos cards (fundo escuro, borda sutil, cantos de 20).
class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor ?? AppColors.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text.toUpperCase(), style: AppTheme.heading(16, weight: FontWeight.w800)),
      );
}

class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBadge(this.icon, {super.key, this.color = AppColors.violet, this.size = 40});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color.withOpacity(0.16), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: size * 0.5),
      );
}

/// Imagem da rede com fundo de reserva (gradiente) enquanto carrega ou se faltar.
class NetImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    const fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2B2550), Color(0xFF151530)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
    if (url == null || url!.isEmpty) return fallback;
    return Image.network(
      url!,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback,
      loadingBuilder: (c, child, p) => p == null ? child : fallback,
    );
  }
}

void showMessage(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error ? const Color(0xFF5A1F2B) : AppColors.surfaceAlt,
    ));
}


/// Botão "Continuar com Google".
class GoogleButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool loading;
  final String label;
  const GoogleButton({super.key, this.onPressed, this.loading = false, this.label = 'Continuar com Google'});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1F1F1F),
          side: AppColors.isDark ? BorderSide.none : const BorderSide(color: Color(0xFFDADCE0), width: 1.4),
          shape: const StadiumBorder(),
        ),
        child: loading
            ? const SizedBox(
                width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Color(0xFF4285F4)))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('G',
                      style: AppTheme.heading(20, weight: FontWeight.w800, color: const Color(0xFF4285F4))),
                  const SizedBox(width: 12),
                  Text(label, style: AppTheme.body(15, weight: FontWeight.w600, color: const Color(0xFF1F1F1F))),
                ],
              ),
      ),
    );
  }
}

/// Botão "Continuar com Apple" (só no iPhone), no padrão visual da Apple.
class AppleButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool loading;
  final String label;
  const AppleButton({super.key, this.onPressed, this.loading = false, this.label = 'Continuar com Apple'});

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark;
    final bg = dark ? Colors.white : Colors.black;
    final fg = dark ? Colors.black : Colors.white;
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.5),
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: loading
            ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.apple, size: 24, color: fg),
                  const SizedBox(width: 10),
                  Text(label, style: AppTheme.body(15, weight: FontWeight.w600, color: fg)),
                ],
              ),
      ),
    );
  }
}

/// Linha "ou" entre as opções de login.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Divider(color: AppColors.border)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text('ou', style: AppTheme.body(13, color: AppColors.textSecondary)),
      ),
      Expanded(child: Divider(color: AppColors.border)),
    ]);
  }
}
