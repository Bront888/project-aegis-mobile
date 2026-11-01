import 'authenticated_user.dart';

enum SignupStepCategory {
  personalDetails,
  contactVerification,
  accountSecurity,
  professionalDetails,
  pharmacyDetails,
  nationalIdentity,
  vehicleDetails,
  supportingDocuments,
  reviewAndSubmit,
  completion,
}

class SignupStepDefinition {
  const SignupStepDefinition({
    required this.category,
    required this.title,
    required this.description,
    required this.fieldKeys,
  });

  final SignupStepCategory category;
  final String title;
  final String description;
  final List<String> fieldKeys;

  bool get requiresValidation => fieldKeys.isNotEmpty;
}

class SignupStepPlan {
  const SignupStepPlan._();

  static List<SignupStepDefinition> forRole(UserRole role) {
    switch (role) {
      case UserRole.patient:
        return const [
          SignupStepDefinition(
            category: SignupStepCategory.personalDetails,
            title: 'Personal details',
            description: 'Tell us a little about you.',
            fieldKeys: ['full_name', 'email', 'phone_number'],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.contactVerification,
            title: 'Contact verification',
            description:
                'Confirm the contact details we will use for your account.',
            fieldKeys: [],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.accountSecurity,
            title: 'Account security',
            description: 'Create a secure password for your OSBRONT account.',
            fieldKeys: ['password', 'confirm_password'],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.completion,
            title: 'You are ready',
            description: 'Your account details are ready to be submitted.',
            fieldKeys: [],
          ),
        ];
      case UserRole.pharmacist:
        return const [
          SignupStepDefinition(
            category: SignupStepCategory.personalDetails,
            title: 'Personal details',
            description: 'Start with your basic personal information.',
            fieldKeys: [
              'full_name',
              'email',
              'phone_number',
              'date_of_birth',
              'residential_address',
              'profile_picture',
            ],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.professionalDetails,
            title: 'Professional details',
            description:
                'Provide the information that establishes your professional credentials.',
            fieldKeys: [
              'pcn_number',
              'license_number',
              'license_expiry_date',
              'professional_document',
              'professional_position',
            ],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.pharmacyDetails,
            title: 'Pharmacy details',
            description: 'Tell us about the pharmacy you are associated with.',
            fieldKeys: ['pharmacy_id'],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.nationalIdentity,
            title: 'National identity',
            description:
                'We use your identity details for verification and safety.',
            fieldKeys: [
              'government_id_type',
              'government_id_number',
              'government_id_document',
            ],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.supportingDocuments,
            title: 'Supporting documents',
            description:
                'Review the professional and identity documents attached to your application.',
            fieldKeys: [],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.reviewAndSubmit,
            title: 'Review and submit',
            description:
                'Check your application before sending it for verification.',
            fieldKeys: [],
          ),
        ];
      case UserRole.courier:
        return const [
          SignupStepDefinition(
            category: SignupStepCategory.personalDetails,
            title: 'Personal details',
            description: 'Start with your basic personal information.',
            fieldKeys: [
              'full_name',
              'email',
              'phone_number',
              'date_of_birth',
              'residential_address',
              'profile_picture',
            ],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.nationalIdentity,
            title: 'National identity',
            description:
                'We use your identity details for verification and safety.',
            fieldKeys: [
              'government_id_type',
              'government_id_number',
              'government_id_document',
            ],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.vehicleDetails,
            title: 'Vehicle details',
            description:
                'Provide the vehicle and driving information used for deliveries.',
            fieldKeys: [
              'vehicle_type',
              'vehicle_registration_number',
              'driver_license_number',
              'driver_license_expiry_date',
            ],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.supportingDocuments,
            title: 'Supporting documents',
            description:
                'Review the documents required for your courier application.',
            fieldKeys: ['profile_document', 'driver_license_document'],
          ),
          SignupStepDefinition(
            category: SignupStepCategory.reviewAndSubmit,
            title: 'Review and submit',
            description:
                'Check your application before sending it for verification.',
            fieldKeys: [],
          ),
        ];
      case UserRole.admin:
        return const [];
    }
  }
}
