import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/upload_problem.dart';
import '../../domain/repositories/document_upload_repository.dart';

/// A form field that replaces a typed "document reference". The person taps to
/// choose a file, it uploads, and the resulting reference is written to
/// [controller] so the existing registration payload keeps working.
class DocumentUploadField extends StatefulWidget {
  const DocumentUploadField({
    required this.controller,
    required this.label,
    required this.kind,
    required this.repository,
    this.hint,
    this.required = true,
    this.enabled = true,
    this.icon = Icons.upload_file_outlined,
    super.key,
  });

  final TextEditingController controller;
  final String label;

  /// Passed to the upload service, for example `government_id`.
  final String kind;
  final DocumentUploadRepository repository;
  final String? hint;
  final bool required;
  final bool enabled;
  final IconData icon;

  @override
  State<DocumentUploadField> createState() => _DocumentUploadFieldState();
}

class _DocumentUploadFieldState extends State<DocumentUploadField> {
  String? _fileName;
  bool _busy = false;
  String? _failure;

  bool get _attached => widget.controller.text.trim().isNotEmpty;

  Future<void> _pick(FormFieldState<String> field) async {
    if (_busy || !widget.enabled) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      final document = await widget.repository.pickAndUpload(
        kind: widget.kind,
      );
      if (!mounted) return;
      if (document != null) {
        widget.controller.text = document.reference;
        _fileName = document.fileName;
        field.didChange(document.reference);
      }
    } on UploadException catch (error) {
      if (!mounted) return;
      _failure = error.message;
    } catch (_) {
      if (!mounted) return;
      _failure = 'Upload failed. Check your connection and try again.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _remove(FormFieldState<String> field) {
    widget.controller.clear();
    setState(() {
      _fileName = null;
      _failure = null;
    });
    field.didChange('');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: FormField<String>(
        initialValue: widget.controller.text,
        validator: (_) {
          if (widget.required && !_attached) {
            return 'Upload ${widget.label.toLowerCase()}';
          }
          return null;
        },
        builder: (field) {
          final attached = _attached;
          final error = _failure ?? field.errorText;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: attached
                    ? AppTheme.osbrontBlue.withValues(alpha: 0.07)
                    : colors.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: widget.enabled && !_busy ? () => _pick(field) : null,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: error != null
                            ? colors.error
                            : attached
                                ? AppTheme.osbrontBlue
                                : colors.outlineVariant,
                        width: attached || error != null ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: _busy
                              ? const SizedBox(
                                  key: ValueKey('busy'),
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Icon(
                                  attached
                                      ? Icons.check_circle_rounded
                                      : widget.icon,
                                  key: ValueKey(attached),
                                  color: attached
                                      ? AppTheme.osbrontBlue
                                      : colors.onSurfaceVariant,
                                ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _busy
                                    ? 'Uploading...'
                                    : attached
                                        ? (_fileName ?? 'Document attached')
                                        : (widget.hint ??
                                            'Tap to choose a photo or file'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (attached && !_busy)
                          IconButton(
                            tooltip: 'Remove ${widget.label}',
                            onPressed:
                                widget.enabled ? () => _remove(field) : null,
                            icon: const Icon(Icons.close_rounded),
                          )
                        else if (!_busy)
                          Text(
                            'Upload',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppTheme.osbrontBlue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text(
                    error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
