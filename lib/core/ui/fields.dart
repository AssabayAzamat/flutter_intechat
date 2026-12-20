import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';
import 'type.dart';

/// A labelled input: the label is above the box, never only a placeholder.
class AppTextField extends StatefulWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final IconData? icon;
  final bool password;

  /// "@" in mono before a username.
  final bool username;

  /// Shown with a check once a value is confirmed, e.g. "Available".
  final String? success;
  final String? error;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final int maxLines;
  final int? maxLength;

  /// For a value chosen in a picker: tapping opens it, typing does nothing.
  final bool readOnly;
  final VoidCallback? onTap;

  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.icon,
    this.password = false,
    this.username = false,
    this.success,
    this.error,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.autofillHints,
    this.maxLines = 1,
    this.maxLength,
    this.readOnly = false,
    this.onTap,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  final _focus = FocusNode();
  late bool _hidden = widget.password;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: AppType.body(
              13.5,
              weight: FontWeight.w600,
            ).copyWith(color: c.textSecondary),
          ),
        ),
        const SizedBox(height: 6),
        // The outer ring of a focused input.
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.button),
            boxShadow: [
              BoxShadow(
                color: _focus.hasFocus ? c.primarySoft : Colors.transparent,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Semantics(
            label: widget.label,
            textField: true,
            child: TextFormField(
              focusNode: _focus,
              controller: widget.controller,
              obscureText: _hidden,
              validator: widget.validator,
              onChanged: widget.onChanged,
              onFieldSubmitted: widget.onSubmitted,
              keyboardType: widget.keyboardType,
              autofillHints: widget.autofillHints,
              maxLines: widget.maxLines,
              maxLength: widget.maxLength,
              readOnly: widget.readOnly,
              onTap: widget.onTap,
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: widget.hint,
                errorText: widget.error,
                prefixIcon: widget.username
                    ? Padding(
                        padding: const EdgeInsets.only(left: 16, right: 8),
                        child: Text(
                          '@',
                          style: AppType.mono(15).copyWith(color: c.textMuted),
                        ),
                      )
                    : widget.icon == null
                    ? null
                    : Icon(widget.icon, size: 20),
                prefixIconConstraints: widget.username
                    ? const BoxConstraints()
                    : null,
                suffixIcon: widget.password
                    ? IconButton(
                        tooltip: _hidden ? 'Show password' : 'Hide password',
                        onPressed: () => setState(() => _hidden = !_hidden),
                        icon: Icon(
                          _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                          size: 20,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
        if (widget.success != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(LucideIcons.check, size: 14, color: c.successText),
              const SizedBox(width: 4),
              Text(
                widget.success!,
                style: AppType.body(
                  13,
                  weight: FontWeight.w600,
                ).copyWith(color: c.successText),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
