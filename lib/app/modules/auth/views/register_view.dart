import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import '../../../../views/utils/form_validators.dart';
import '../../../config/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/choice_tile.dart';
import '../controllers/auth_controller.dart';
import '../widgets/password_checklist.dart';

/// Creating an account, three or four fields at a time.
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  static const _steps = [
    ('About you', 'Enter your name as it is on your ID.'),
    ('Your contact and ID', 'So we can reach you about your trips.'),
    ('Choose a password', 'This keeps your tickets and details safe.'),
  ];

  /// One form for each step, so that Continue checks only what is on screen.
  final _forms = List.generate(_steps.length, (_) => GlobalKey<FormState>());
  int _step = 0;

  AuthController get controller => Get.find<AuthController>();

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
  }

  void _continue() {
    if (_checkStep(_step)) _goTo(_step + 1);
  }

  bool _checkStep(int step) {
    final invalid = _forms[step].currentState!.validateGranularly();
    if (invalid.isEmpty) return true;
    if (step != _step) _goTo(step);
    // The field may be off the screen, or on a step that isn't showing yet
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!invalid.first.mounted) return;
      Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.1,
        duration: const Duration(milliseconds: 300),
      );
    });
    return false;
  }

  /// Opens the first step with a mistake in it. Returns true if there is none.
  bool _checkAll() {
    for (var step = 0; step < _steps.length; step++) {
      if (!_checkStep(step)) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLast = _step == _steps.length - 1;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Create an account'),
          bottom: _Progress(step: _step, count: _steps.length),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_steps[_step].$1, style: context.text.displaySmall),
                const SizedBox(height: 4),
                Text(_steps[_step].$2,
                    style: context.text.bodyMedium?.copyWith(color: p.muted)),
                const SizedBox(height: 24),
                for (final (index, fields) in [
                  _aboutYou(context),
                  _contact(),
                  _password(),
                ].indexed)
                  Visibility(
                    visible: index == _step,
                    // Keeps what was typed, and lets every step be checked
                    maintainState: true,
                    child: Form(key: _forms[index], child: fields),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: ActionBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLast)
                Obx(() => BusyButton(
                      label: 'Create account',
                      busy: controller.isRegisterLoading.value,
                      onPressed: () => controller.register(_checkAll),
                    ))
              else
                BusyButton(label: 'Continue', onPressed: _continue),
              if (_step == 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: TextButton(
                    onPressed: () => Get.back(),
                    child: const Text('I already have an account'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aboutYou(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(
            'firstName',
            controller.registerFirstNameController,
            label: 'First name',
            hint: 'e.g. Ada',
            icon: Iconsax.user,
            capitalization: TextCapitalization.words,
            validator: FormValidators.registrationName('First name'),
          ),
          const SizedBox(height: 16),
          _field(
            'surname',
            controller.registerSurnameController,
            label: 'Surname',
            hint: 'e.g. Obi',
            icon: Iconsax.user,
            capitalization: TextCapitalization.words,
            validator: FormValidators.registrationName('Surname'),
          ),
          const SizedBox(height: 16),
          _dateOfBirth(context),
          const SizedBox(height: 20),
          _gender(context),
        ],
      );

  Widget _contact() => Column(
        children: [
          _field(
            'email',
            controller.registerEmailController,
            label: 'Email',
            hint: 'name@example.com',
            icon: Iconsax.sms,
            keyboard: TextInputType.emailAddress,
            validator: FormValidators.email,
          ),
          const SizedBox(height: 16),
          _field(
            'phone',
            controller.registerPhoneController,
            label: 'Phone number',
            hint: '08012345678',
            icon: Iconsax.call,
            keyboard: TextInputType.phone,
            validator: FormValidators.registrationPhone,
          ),
          const SizedBox(height: 16),
          _field(
            'nin',
            controller.registerNinController,
            label: 'National Identification Number (NIN)',
            hint: '11-digit NIN',
            icon: Iconsax.card,
            keyboard: TextInputType.number,
            maxLength: 11,
            action: TextInputAction.done,
            validator: (value) {
              final nin = value?.trim() ?? '';
              if (nin.isEmpty) return 'NIN is required';
              if (nin.length != 11) return 'NIN must be exactly 11 digits';
              return null;
            },
          ),
        ],
      );

  Widget _password() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _passwordField(
            controller.registerPasswordController,
            label: 'Password',
            isVisible: controller.isRegisterPasswordVisible,
            onToggle: controller.toggleRegisterPasswordVisibility,
            validator: FormValidators.registrationPassword,
          ),
          const SizedBox(height: 14),
          PasswordChecklist(controller: controller.registerPasswordController),
          const SizedBox(height: 20),
          _passwordField(
            controller.registerConfirmPasswordController,
            label: 'Type it again',
            isVisible: controller.isRegisterConfirmPasswordVisible,
            onToggle: controller.toggleRegisterConfirmPasswordVisibility,
            action: TextInputAction.done,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please confirm your password';
              }
              if (value != controller.registerPasswordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
        ],
      );

  /// A text field that also shows the server's error for [name].
  Widget _field(
    String name,
    TextEditingController text, {
    required String label,
    required String hint,
    required IconData icon,
    required FormFieldValidator<String> validator,
    TextInputType? keyboard,
    TextInputAction action = TextInputAction.next,
    TextCapitalization capitalization = TextCapitalization.none,
    int? maxLength,
  }) =>
      Obx(() => TextFormField(
            controller: text,
            forceErrorText: controller.registerErrors[name],
            onChanged: (_) => controller.registerErrors.remove(name),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: keyboard,
            textInputAction: action,
            textCapitalization: capitalization,
            maxLength: maxLength,
            decoration: InputDecoration(
              labelText: label,
              hintText: hint,
              prefixIcon: Icon(icon),
            ),
            validator: validator,
          ));

  Widget _passwordField(
    TextEditingController text, {
    required String label,
    required RxBool isVisible,
    required VoidCallback onToggle,
    required FormFieldValidator<String> validator,
    TextInputAction action = TextInputAction.next,
  }) =>
      Obx(() => TextFormField(
            controller: text,
            obscureText: !isVisible.value,
            textInputAction: action,
            autovalidateMode: AutovalidateMode.onUnfocus,
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: const Icon(Iconsax.lock),
              suffixIcon: IconButton(
                tooltip: isVisible.value ? 'Hide password' : 'Show password',
                icon: Icon(isVisible.value ? Iconsax.eye : Iconsax.eye_slash),
                onPressed: onToggle,
              ),
            ),
            validator: validator,
          ));

  Widget _dateOfBirth(BuildContext context) => Obx(() {
        final dob = controller.registerDob.value;
        return FormField<DateTime>(
          // A new date needs a new field, so that its old error goes
          key: ValueKey(dob),
          initialValue: dob,
          forceErrorText: controller.registerErrors['dob'],
          validator: (_) => controller.registerDob.value == null
              ? 'Please select your date of birth'
              : null,
          builder: (field) => Semantics(
            button: true,
            child: InkWell(
              onTap: () => _pickDateOfBirth(context),
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                isEmpty: dob == null,
                decoration: InputDecoration(
                  labelText: 'Date of birth',
                  prefixIcon: const Icon(Iconsax.calendar),
                  errorText: field.errorText,
                ),
                // Empty text keeps it as tall as the other fields
                child: Text(dob == null ? '' : Fmt.dayMonthYear(dob),
                    style: context.text.bodyLarge),
              ),
            ),
          ),
        );
      });

  Future<void> _pickDateOfBirth(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.registerDob.value ?? DateTime(1995),
      firstDate: DateTime(1900),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 10)),
      // Quicker than going back month by month
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked == null) return;
    controller.registerDob.value = picked;
    controller.registerErrors.remove('dob');
  }

  Widget _gender(BuildContext context) => Obx(() {
        final chosen = controller.registerGender.value;
        return FormField<String>(
          key: ValueKey(chosen),
          initialValue: chosen,
          forceErrorText: controller.registerErrors['gender'],
          validator: (_) => controller.registerGender.value.isEmpty
              ? 'Please select gender'
              : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gender', style: context.text.titleSmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final (index, gender)
                      in const ['Female', 'Male'].indexed) ...[
                    if (index > 0) const SizedBox(width: 12),
                    Expanded(
                      child: ChoiceTile(
                        title: gender,
                        isSelected: gender == chosen,
                        onTap: () {
                          controller.registerGender.value = gender;
                          controller.registerErrors.remove('gender');
                        },
                      ),
                    ),
                  ],
                ],
              ),
              if (field.errorText != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(field.errorText!,
                      style: context.text.bodySmall
                          ?.copyWith(color: context.palette.danger)),
                ),
            ],
          ),
        );
      });
}

/// How far through the steps the person is.
class _Progress extends StatelessWidget implements PreferredSizeWidget {
  final int step;
  final int count;
  const _Progress({required this.step, required this.count});

  @override
  Size get preferredSize => const Size.fromHeight(12);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Step ${step + 1} of $count',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
        child: Row(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < step
                        ? p.brand
                        : i == step
                            ? p.accent
                            : p.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
