import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';

/// Text field of the eBoleia Motorista design system.
///
/// Rounded (12), discreet border, orange focus, red error and green success
/// states. [obscure] adds the show/hide toggle for passwords; [AppTextField.money]
/// formats for amounts (numeric keyboard, currency suffix).
class AppTextField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hint;
  final String? prefixIcon;
  final Widget? suffix;
  final String? helperText;
  final String? errorText;
  final bool isValid;
  final bool obscure;
  final bool enabled;
  final bool readOnly;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final int maxLines;
  final String? suffixText;

  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.prefixIcon,
    this.suffix,
    this.helperText,
    this.errorText,
    this.isValid = false,
    this.obscure = false,
    this.enabled = true,
    this.readOnly = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.maxLines = 1,
    this.suffixText,
  });

  /// Amount field: decimal keyboard, digits only and a currency suffix (e.g. "Kz").
  const AppTextField.money({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    String currencySuffix = 'Kz',
  })  : prefixIcon = AppIcons.cash,
        suffix = null,
        isValid = false,
        obscure = false,
        readOnly = false,
        keyboardType = const TextInputType.numberWithOptions(decimal: true),
        textInputAction = TextInputAction.done,
        inputFormatters = null,
        onTap = null,
        maxLines = 1,
        suffixText = currencySuffix;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final OutlineInputBorder success = OutlineInputBorder(
      borderRadius: AppRadius.fieldRadius,
      borderSide: const BorderSide(color: AppColors.success, width: 1.5),
    );

    Widget? suffix = widget.suffix;
    if (widget.obscure) {
      suffix = IconButton(
        tooltip: _hidden ? 'Mostrar' : 'Ocultar',
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: AppIcon(_hidden ? AppIcons.eye : AppIcons.eyeOff, variant: AppIconVariant.muted, size: AppIconSize.small),
      );
    } else if (widget.isValid && suffix == null) {
      suffix = const Padding(
        padding: EdgeInsets.all(AppSpacing.sm),
        child: AppIcon(AppIcons.success, variant: AppIconVariant.success, size: AppIconSize.small),
      );
    }

    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      obscureText: _hidden,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters ??
          (widget.suffixText != null ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}'))] : null),
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      style: (widget.suffixText != null ? AppTypography.metric : AppTypography.bodyLarge)
          .copyWith(color: theme.textTheme.bodyMedium?.color),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.helperText,
        errorText: widget.errorText,
        suffixText: widget.suffixText,
        constraints: const BoxConstraints(minHeight: AppSpacing.fieldHeight),
        prefixIcon: widget.prefixIcon == null
            ? null
            : Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: AppIcon(widget.prefixIcon!, variant: AppIconVariant.muted, size: AppIconSize.small),
              ),
        prefixIconConstraints:
            const BoxConstraints(minWidth: AppSpacing.minTapTarget, minHeight: AppSpacing.minTapTarget),
        suffixIcon: suffix,
        enabledBorder: widget.isValid ? success : null,
        focusedBorder: widget.isValid ? success : null,
      ),
    );
  }
}
