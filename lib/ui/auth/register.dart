import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../router/app_router.dart';
import '../../state/auth_provider.dart';
import '../common/app_widgets.dart';
import '../common/password_field.dart';
import '../theme/app_theme.dart';
import '../common/form_widgets.dart';

/// Загвар: «03 · Бүртгүүлэх».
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

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              TopBar(leading: CircleIconButton.back(onPressed: _backToLogin)),
              const SizedBox(height: 16),
              const ScreenHeading(
                title: 'Бүртгүүлэх',
                subtitle: 'Шинэ бүртгэл үүсгэх',
              ),
              const SizedBox(height: 32),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                validator: Validators.name,
                decoration: const InputDecoration(labelText: 'Нэр'),
              ),
              const SizedBox(height: 12),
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
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              PasswordField(
                controller: _confirm,
                label: 'Нууц үг давтах',
                validator: (v) => Validators.confirmPassword(v, _password.text),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (auth.error != null) ErrorBanner(auth.error!),
              const SizedBox(height: 28),
              SubmitButton(
                label: 'Бүртгүүлэх',
                busy: auth.busy,
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Бүртгэлтэй юу?', style: AppText.subtitle),
                  TextButton(
                    onPressed: _backToLogin,
                    child: const Text('Нэвтрэх'),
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
