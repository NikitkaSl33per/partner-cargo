import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_scaffold.dart';
import 'reset_password_page.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _phoneController = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _sendCode() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final phone = _phoneController.text.trim();
      final response = await ApiService().forgotPassword(phone);
      final resetPhone = (response['phone'] as String?) ?? phone;
      final devCode = response['dev_code']?.toString();

      if (!mounted) return;
      if (devCode != null && devCode.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Код для сброса: $devCode')),
        );
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResetPasswordPage(
            phone: resetPhone,
            initialCode: devCode,
          ),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = ApiService.messageFromError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Восстановление',
      subtitle: 'Введите номер телефона — отправим код для сброса пароля',
      showBack: true,
      children: [
        AppTextField(
          controller: _phoneController,
          label: 'Телефон',
          hint: '+77001234567',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _sendCode(),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.md),
          InlineError(message: _error!),
        ],
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: 'Получить код',
          onPressed: _loading ? null : _sendCode,
          isLoading: _loading,
          size: AppButtonSize.lg,
        ),
      ],
    );
  }
}
