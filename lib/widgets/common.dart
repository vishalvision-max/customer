import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:customer_app/core/constants.dart';
import 'package:customer_app/core/state.dart';
import 'package:customer_app/core/strings.dart';

typedef Translator = String Function(String key, {Map<String, String>? params});

String formatDate(DateTime date, {String? locale}) {
  return DateFormat('dd MMM, yyyy', locale).format(date);
}

String jobStatusLabel(JobStatus status, Translator t) {
  switch (status) {
    case JobStatus.open:
      return t('statusOpen');
    case JobStatus.inProgress:
      return t('statusInProgress');
    case JobStatus.completed:
      return t('statusCompleted');
    case JobStatus.rejected:
      return t('statusRejected');
  }
}

Color jobStatusColor(JobStatus status) {
  switch (status) {
    case JobStatus.open:
      return AppColors.secondary;
    case JobStatus.inProgress:
      return AppColors.primary;
    case JobStatus.completed:
      return AppColors.success;
    case JobStatus.rejected:
      return AppColors.danger;
  }
}

// === CUSTOM BUTTON ===
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color? color;
  final bool outlined;
  final bool compact;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.color,
    this.outlined = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final verticalPadding = compact ? 10.0 : 14.0;
    final buttonStyle = outlined
        ? OutlinedButton.styleFrom(
            foregroundColor: color ?? AppColors.primary,
            side: BorderSide(color: color ?? AppColors.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
          )
        : ElevatedButton.styleFrom(
            backgroundColor: color ?? AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
          );

    final child = isLoading
        ? const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
            ),
          )
        : Text(
            text,
            style: TextStyle(
              fontSize: compact ? 14 : 16,
              fontWeight: FontWeight.w600,
            ),
          );

    return SizedBox(
      width: compact ? null : double.infinity,
      child: outlined
          ? OutlinedButton(
              onPressed: isLoading ? null : onPressed,
              style: buttonStyle,
              child: child,
            )
          : ElevatedButton(
              onPressed: isLoading ? null : onPressed,
              style: buttonStyle,
              child: child,
            ),
    );
  }
}

// === CUSTOM TEXT FIELD ===
class AppTextField extends StatelessWidget {
  final String label;
  final String? hintText;
  final IconData? icon;
  final TextEditingController? controller;
  final int maxLines;
  final int? maxLength;
  final bool obscureText;
  final bool readOnly;
  final bool dense;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final Widget? suffixIcon;
  final InputBorder? border;

  const AppTextField({
    super.key,
    required this.label,
    this.hintText,
    this.icon,
    this.controller,
    this.maxLines = 1,
    this.maxLength,
    this.obscureText = false,
    this.readOnly = false,
    this.dense = false,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.onTap,
    this.suffixIcon,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final divider = AppThemeColors.divider(context);
    final surface = AppThemeColors.surface(context);
    final textPrimary = AppThemeColors.textPrimary(context);
    final textSecondary = AppThemeColors.textSecondary(context);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 4.0 : 8.0),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        obscureText: obscureText,
        readOnly: readOnly,
        keyboardType: keyboardType,
        onChanged: onChanged,
        onTap: onTap,
        style: theme.textTheme.bodyLarge?.copyWith(color: textPrimary),
        decoration: InputDecoration(
          prefixIcon: icon != null
              ? Icon(icon, color: theme.colorScheme.primary)
              : null,
          prefixIconConstraints: BoxConstraints(minWidth: dense ? 40 : 44),
          suffixIcon: suffixIcon,
          labelText: label,
          hintText: hintText,
          filled: true,
          fillColor: surface,
          contentPadding: EdgeInsets.symmetric(
            horizontal: dense ? 14 : 16,
            vertical: dense ? 12 : 16,
          ),
          labelStyle: (dense
                  ? theme.textTheme.bodySmall
                  : theme.textTheme.bodyMedium)
              ?.copyWith(
                color: textSecondary,
              ),
          hintStyle: (dense
                  ? theme.textTheme.bodySmall
                  : theme.textTheme.bodyMedium)
              ?.copyWith(
                color: textSecondary.withOpacity(0.7),
              ),
          border: border,
          enabledBorder:
              border ??
              OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: divider),
              ),
          focusedBorder:
              border ??
              OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: theme.colorScheme.primary,
                  width: 1.5,
                ),
              ),
          disabledBorder: border,
          errorBorder: border,
          focusedErrorBorder: border,
          counterText: '',
        ),
      ),
    );
  }
}

class PhoneNumberField extends StatefulWidget {
  final String label;
  final String hintText;
  final String countryCode;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool dense;

  const PhoneNumberField({
    super.key,
    required this.label,
    required this.hintText,
    required this.controller,
    this.countryCode = '+91',
    this.onChanged,
    this.dense = false,
  });

  @override
  State<PhoneNumberField> createState() => _PhoneNumberFieldState();
}

class _PhoneNumberFieldState extends State<PhoneNumberField> {
  late final FocusNode _focusNode;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() => _hasFocus = _focusNode.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = AppThemeColors.surface(context);
    final divider = AppThemeColors.divider(context);
    final textPrimary = AppThemeColors.textPrimary(context);
    final textSecondary = AppThemeColors.textSecondary(context);
    final focusedFill = theme.colorScheme.primary.withOpacity(0.08);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: (widget.dense
                  ? theme.textTheme.labelMedium
                  : theme.textTheme.labelLarge)
              ?.copyWith(
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
        ),
        SizedBox(height: widget.dense ? 6 : 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: widget.dense ? 10 : 12,
            vertical: widget.dense ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: _hasFocus ? focusedFill : surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.transparent),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(_hasFocus ? 0.06 : 0.04),
                blurRadius: _hasFocus ? 12 : 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.dense ? 8 : 10,
                  vertical: widget.dense ? 6 : 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.phone,
                      size: widget.dense ? 16 : 18,
                      color: theme.colorScheme.primary,
                    ),
                    SizedBox(width: widget.dense ? 4 : 6),
                    Text(
                      widget.countryCode,
                      style: (widget.dense
                              ? theme.textTheme.bodySmall
                              : theme.textTheme.bodyMedium)
                          ?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: widget.dense ? 8 : 12),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  keyboardType: TextInputType.phone,
                  onChanged: widget.onChanged,
                  focusNode: _focusNode,
                  cursorColor: theme.colorScheme.primary,
                  style: (widget.dense
                          ? theme.textTheme.bodyMedium
                          : theme.textTheme.bodyLarge)
                      ?.copyWith(
                        color: textPrimary,
                      ),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: (widget.dense
                            ? theme.textTheme.bodySmall
                            : theme.textTheme.bodyMedium)
                        ?.copyWith(
                          color: textSecondary.withOpacity(0.7),
                        ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: widget.dense ? 8 : 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const SectionTitle({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0, top: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppThemeColors.textSecondary(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const EmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.inbox,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: AppThemeColors.textSecondary(context)),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppThemeColors.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppThemeColors.card(context),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: AppThemeColors.divider(context).withOpacity(0.5),
          width: 0.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isEmphasis;
  final bool translateValue;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.isEmphasis = false,
    this.translateValue = true,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.bodyMedium;
    final controller = Get.isRegistered<AppController>()
        ? Get.find<AppController>()
        : null;
    final displayValue = (translateValue && controller != null)
        ? controller.translateForUi(value)
        : value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: baseStyle?.copyWith(
                color: AppThemeColors.textSecondary(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              displayValue,
              style: baseStyle?.copyWith(
                fontWeight: isEmphasis ? FontWeight.w600 : FontWeight.w400,
                color: AppThemeColors.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AmountAdjuster extends StatelessWidget {
  final double value;
  final double step;
  final double min;
  final ValueChanged<double> onChanged;

  const AmountAdjuster({
    super.key,
    required this.value,
    required this.onChanged,
    this.step = 50,
    this.min = 0,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    );
    return Row(
      children: [
        IconButton(
          onPressed: value - step < min ? null : () => onChanged(value - step),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Expanded(
          child: Text(
            currency.format(value),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: () => onChanged(value + step),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

class StarRating extends StatelessWidget {
  final double rating;
  final int max;
  final double size;
  final Color? color;

  const StarRating({
    super.key,
    required this.rating,
    this.max = 5,
    this.size = 18,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final filled = rating.floor();
    final hasHalf = (rating - filled) >= 0.5;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(max, (index) {
        if (index < filled) {
          return Icon(
            Icons.star,
            color: color ?? AppColors.secondary,
            size: size,
          );
        }
        if (index == filled && hasHalf) {
          return Icon(
            Icons.star_half,
            color: color ?? AppColors.secondary,
            size: size,
          );
        }
        return Icon(
          Icons.star_border,
          color: color ?? AppColors.secondary,
          size: size,
        );
      }),
    );
  }
}

class StarRatingInput extends StatelessWidget {
  final double rating;
  final int max;
  final ValueChanged<double> onChanged;

  const StarRatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
    this.max = 5,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        max,
        (index) => IconButton(
          onPressed: () => onChanged(index + 1.0),
          icon: Icon(
            index < rating ? Icons.star : Icons.star_border,
            color: AppColors.secondary,
          ),
        ),
      ),
    );
  }
}

class LanguageToggle extends StatelessWidget {
  final AppLanguage value;
  final ValueChanged<AppLanguage> onChanged;

  const LanguageToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<AppLanguage>(
      segments: const [
        ButtonSegment(value: AppLanguage.en, label: Text('EN')),
        ButtonSegment(value: AppLanguage.hi, label: Text('हिंदी')),
      ],
      selected: {value},
      onSelectionChanged: (selection) {
        if (selection.isEmpty) return;
        onChanged(selection.first);
      },
      showSelectedIcon: false,
      style: ButtonStyle(
        backgroundColor: MaterialStateProperty.resolveWith(
          (states) => states.contains(MaterialState.selected)
              ? AppColors.primary.withOpacity(0.12)
              : Colors.transparent,
        ),
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  final Job job;
  final List<Widget>? actions;
  final bool showCustomer;
  final bool showVendor;
  final bool showDescription;
  final Translator? translator;

  const JobCard({
    super.key,
    required this.job,
    this.actions,
    this.showCustomer = true,
    this.showVendor = true,
    this.showDescription = true,
    this.translator,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    );
    final t = translator ?? (String key, {Map<String, String>? params}) => key;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    job.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  currency.format(job.amount),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: jobStatusColor(job.status).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    jobStatusLabel(job.status, t),
                    style: TextStyle(
                      color: jobStatusColor(job.status),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (showCustomer)
              Text(
                '${t('customer')}: ${job.customerName}',
                style: TextStyle(color: AppThemeColors.textSecondary(context)),
              ),
            if (showVendor && job.vendorName != null)
              Text(
                '${t('vendor')}: ${job.vendorName}',
                style: TextStyle(color: AppThemeColors.textSecondary(context)),
              ),
            Text(
              '${t('location')}: ${job.location}',
              style: TextStyle(color: AppThemeColors.textSecondary(context)),
            ),
            Text(
              '${t('date')}: ${formatDate(job.date)}',
              style: TextStyle(color: AppThemeColors.textSecondary(context)),
            ),
            if (showDescription) ...[
              const SizedBox(height: 10),
              Text(job.description),
            ],
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(spacing: 10, runSpacing: 8, children: actions!),
            ],
          ],
        ),
      ),
    );
  }
}
