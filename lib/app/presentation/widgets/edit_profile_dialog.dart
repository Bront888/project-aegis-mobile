import 'package:flutter/material.dart';

import '../../../features/patient/domain/entities/patient_profile.dart';
import '../../../features/patient/domain/repositories/patient_profile_repository.dart';

/// Shows the shared "Edit profile" dialog and returns the saved profile, or
/// null when the person cancels. It works for every role because it uses the
/// common `PATCH /users/me` endpoint through [repository].
Future<PatientProfile?> showEditProfileDialog(
  BuildContext context, {
  required PatientProfileRepository repository,
  required String fullName,
  required String phoneNumber,
  required String address,
  String? profilePicture,
}) {
  return showDialog<PatientProfile>(
    context: context,
    builder: (_) => _EditProfileDialog(
      repository: repository,
      fullName: fullName,
      phoneNumber: phoneNumber,
      address: address,
      profilePicture: profilePicture,
    ),
  );
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({
    required this.repository,
    required this.fullName,
    required this.phoneNumber,
    required this.address,
    this.profilePicture,
  });

  final PatientProfileRepository repository;
  final String fullName;
  final String phoneNumber;
  final String address;
  final String? profilePicture;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.fullName,
  );
  late final TextEditingController _phoneController = TextEditingController(
    text: widget.phoneNumber,
  );
  late final TextEditingController _addressController = TextEditingController(
    text: widget.address,
  );
  late final TextEditingController _pictureController = TextEditingController(
    text: widget.profilePicture ?? '',
  );

  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _pictureController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final picture = _pictureController.text.trim();
      final profile = await widget.repository.updateProfile(
        fullName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        residentialAddress: _addressController.text.trim(),
        profilePicture: picture.isEmpty ? null : picture,
      );
      if (mounted) Navigator.of(context).pop(profile);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'We couldn’t save your profile. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: 'Phone number'),
            ),
            TextField(
              controller: _addressController,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            TextField(
              controller: _pictureController,
              decoration: const InputDecoration(
                labelText: 'Profile photo reference',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }
}
