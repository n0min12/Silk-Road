import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../router/app_router.dart';
import '../../state/auth_provider.dart';
import '../common/password_field.dart';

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
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text('Silk Road Cargo', style: theme.textTheme.labelLarge),
              const SizedBox(height: 32),
              Text('Тавтай морил', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              const Text('Ачаагаа хянахын тулд нэвтэрнэ үү.'),
              const SizedBox(height: 32),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                maxLength: 8,
                validator: Validators.phone,
                decoration: const InputDecoration(
                  labelText: 'Утасны дугаар',
                  hintText: 'Утасны дугаараа оруулна уу',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: 'Нууц үг',
                hint: 'Нууц үгээ оруулна уу',
                validator: Validators.password,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 16),
                Text(
                  auth.error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: auth.busy ? null : _submit,
                child: auth.busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Нэвтрэх'),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Шинэ хэрэглэгч үү?'),
                  TextButton(
                    onPressed: () {
                      auth.clearError();
                      context.go(Routes.register);
                    },
                    child: const Text('Бүртгэл үүсгэх'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
