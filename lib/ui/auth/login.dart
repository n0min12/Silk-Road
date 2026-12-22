import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../router/app_router.dart';
import '../../state/auth_provider.dart';
import '../common/app_widgets.dart';
import '../common/mascot.dart';
import '../common/password_field.dart';
import '../common/form_widgets.dart';

/// Загвар: «02 · Нэвтрэх».
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // Амжилттай бол router redirect өөрөө нүүр рүү шилжүүлнэ.
    await context.read<AuthProvider>().login(
      phone: _phone.text,
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
            children: [
              const ScreenHeading(title: 'Нэвтрэх', subtitle: 'Тавтай морил'),
              const SizedBox(height: 20),
              const Center(child: MascotImage(Mascot.wave, size: 120)),
              const SizedBox(height: 24),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                maxLength: 8,
                validator: Validators.phone,
                decoration: const InputDecoration(
                  labelText: 'Утасны дугаар',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              PasswordField(
                controller: _password,
                label: 'Нууц үг',
                validator: Validators.password,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (auth.error != null) ErrorBanner(auth.error!),
              const SizedBox(height: 24),
              SubmitButton(
                label: 'Нэвтрэх',
                busy: auth.busy,
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  auth.clearError();
                  context.go(Routes.register);
                },
                child: const Text('Бүртгэл үүсгэх'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
