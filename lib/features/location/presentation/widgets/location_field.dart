import 'package:flutter/material.dart';

import '../../domain/location.dart';
import '../pages/location_picker_page.dart';

/// A form field that shows the chosen "Town, LGA, State" and opens the shared
/// picker. It writes the three ids and the label into the given controllers,
/// so a sign-up form can save and send them like any other field.
class LocationField extends StatelessWidget {
  const LocationField({
    required this.stateId,
    required this.lgaId,
    required this.townId,
    required this.label,
    required this.repository,
    this.mode = NotListedMode.patient,
    this.requests,
    this.title = 'Where are you?',
    this.labelText = 'State, LGA and town',
    this.enabled = true,
    super.key,
  });

  final TextEditingController stateId;
  final TextEditingController lgaId;
  final TextEditingController townId;

  /// Holds the text shown to the person. Never sent to the server.
  final TextEditingController label;
  final LocationRepository repository;
  final NotListedMode mode;
  final TownRequestRepository? requests;
  final String title;
  final String labelText;
  final bool enabled;

  Future<void> _open(BuildContext context, FormFieldState<String> field) async {
    final choice = await Navigator.of(context).push<PlaceChoice>(
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(
          repository: repository,
          mode: mode,
          requests: requests,
          title: title,
        ),
      ),
    );
    if (choice == null) return;
    stateId.text = '${choice.state.id}';
    lgaId.text = '${choice.lga.id}';
    townId.text = '${choice.town.id}';
    label.text = choice.label;
    field.didChange(choice.label);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: label.text,
      validator: (_) => townId.text.trim().isEmpty
          ? 'Choose your state, LGA and town from the list'
          : null,
      builder: (field) {
        return InkWell(
          onTap: enabled ? () => _open(context, field) : null,
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: labelText,
              prefixIcon: const Icon(Icons.location_on_outlined),
              suffixIcon: const Icon(Icons.chevron_right),
              errorText: field.errorText,
            ),
            child: Text(
              label.text.isEmpty ? 'Choose from the list' : label.text,
              style: label.text.isEmpty
                  ? TextStyle(color: Theme.of(context).hintColor)
                  : null,
            ),
          ),
        );
      },
    );
  }
}
