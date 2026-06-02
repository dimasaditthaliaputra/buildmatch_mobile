import 'package:buildmatch_mobile/core/theme/app_colors.dart';
import 'package:buildmatch_mobile/core/theme/app_text_styles.dart';
import 'package:buildmatch_mobile/core/utils/screen_size.dart';
import 'package:buildmatch_mobile/core/widgets/global_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ProfileFormFieldWidget extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  const ProfileFormFieldWidget({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.onChanged,
    this.inputFormatters,
  });

  @override
  State<ProfileFormFieldWidget> createState() => _ProfileFormFieldWidgetState();
}

class _ProfileFormFieldWidgetState extends State<ProfileFormFieldWidget> {
  final _fieldKey = GlobalKey<FormFieldState<String>>();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant ProfileFormFieldWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    super.dispose();
  }

  void _handleControllerChanged() {
    if (_fieldKey.currentState != null) {
      if (_fieldKey.currentState!.value != widget.controller.text) {
        _fieldKey.currentState!.didChange(widget.controller.text);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double labelFontSize = (context.screenWidth * 0.038).clamp(13.0, 16.0);
    final double inputFontSize = (context.screenWidth * 0.038).clamp(13.0, 15.0);

    return FormField<String>(
      key: _fieldKey,
      validator: widget.validator,
      initialValue: widget.controller.text,
      builder: (FormFieldState<String> state) {
        final hasError = state.hasError;

        // Auto-assign digitsOnly formatter for numbers and phone types if no formatters are specified
        final formatters = widget.inputFormatters ??
            ((widget.keyboardType == TextInputType.number || widget.keyboardType == TextInputType.phone)
                ? [FilteringTextInputFormatter.digitsOnly]
                : null);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.label,
              style: AppTextStyles.bodyMedium.copyWith(
                fontSize: labelFontSize,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(
                  color: hasError ? Colors.redAccent : AppColors.primaryDarkGrey.withAlpha(70),
                  width: hasError ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                crossAxisAlignment: widget.maxLines > 1
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  if (widget.prefixIcon != null) ...[
                    const SizedBox(width: 14),
                    Padding(
                      padding: EdgeInsets.only(
                        top: widget.maxLines > 1 ? 14 : 0,
                      ),
                      child: IconTheme(
                        data: IconThemeData(
                          color: hasError
                              ? Colors.redAccent
                              : AppColors.primary.withValues(alpha: 0.8),
                        ),
                        child: widget.prefixIcon!,
                      ),
                    ),
                  ],
                  Expanded(
                    child: GlobalTextField(
                      controller: widget.controller,
                      hintText: widget.hintText ?? '',
                      maxLines: widget.maxLines,
                      keyboardType: widget.keyboardType,
                      inputFormatters: formatters,
                      onChanged: (val) {
                        state.didChange(val);
                        if (widget.onChanged != null) widget.onChanged!(val);
                      },
                      fillColor: Colors.transparent,
                      textStyle: AppTextStyles.bodyMedium.copyWith(
                        fontSize: inputFontSize,
                        color: AppColors.textPrimary,
                      ),
                      hintStyle: AppTextStyles.bodyMedium.copyWith(
                        fontSize: inputFontSize,
                        color: AppColors.textSecondaryDark.withOpacity(0.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      // Clear border inside GlobalTextField since the container handles it
                      border: InputBorder.none,
                    ),
                  ),
                  if (widget.suffixIcon != null) ...[
                    IconTheme(
                      data: IconThemeData(
                        color: hasError
                            ? Colors.redAccent
                            : AppColors.textSecondaryDark.withOpacity(0.7),
                      ),
                      child: widget.suffixIcon!,
                    ),
                    const SizedBox(width: 14),
                  ],
                ],
              ),
            ),
            if (hasError) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 12.0),
                child: Text(
                  state.errorText!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.redAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
