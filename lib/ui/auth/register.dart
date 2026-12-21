import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../router/app_router.dart';
import '../../state/auth_provider.dart';
import '../common/password_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // Роль энд дамжигдахгүй: repository үргэлж «user» ролоор бүртгэнэ.
    await context.read<AuthProvider>().register(
      name: _name.text,
      phone: _phone.text,
      password: _password.text,
    );
  }

  void _backToLogin() {
    context.read<AuthProvider>().clearError();
    context.go(Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Буцах',
          icon: const Icon(Icons.arrow_back),
          onPressed: _backToLogin,
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              Text('Бүртгүүлэх', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              const Text('Ачаагаа бүртгэхийн тулд бүртгэл үүсгэнэ үү.'),
              const SizedBox(height: 24),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                validator: Validators.name,
                decoration: const InputDecoration(
                  labelText: 'Нэр',
                  hintText: 'Нэрээ оруулна уу',
                ),
              ),
              const SizedBox(height: 16),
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
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _confirm,
                label: 'Нууц үг давтах',
                hint: 'Нууц үгээ давтан оруулна уу',
                validator: (v) => Validators.confirmPassword(v, _password.text),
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
                    : const Text('Бүртгүүлэх'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
