import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_scaffold.dart';
import 'verify_phone_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscure = true;
  String? _generalError;
  Map<String, String> _serverErrors = {};

  String? _validateName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введите имя.';
    if (text.length < 3) return 'Имя должно быть не короче 3 символов.';
    if (text.length > 50) return 'Имя должно быть не длиннее 50 символов.';
    return null;
  }

  String? _validatePhone(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введите телефон.';
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final isValidPrefix =
        text.startsWith('+7') || text.startsWith('7') || text.startsWith('8');
    if (!isValidPrefix || digits.length != 11) {
      return 'Формат: +77001234567, 77001234567 или 87001234567.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Введите пароль.';
    if (text.length < 6) return 'Пароль должен быть не короче 6 символов.';
    return null;
  }

  void _clearServerError(String field) {
    if (!_serverErrors.containsKey(field) && _generalError == null) return;
    setState(() {
      _serverErrors = Map.of(_serverErrors)..remove(field);
      _generalError = null;
    });
  }

  void _goToVerify(String phone) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => VerifyPhonePage(phone: phone),
      ),
    );
  }

  Future<void> _register() async {
    setState(() {
      _serverErrors = {};
      _generalError = null;
    });

    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final response = await ApiService().register(
        _nameController.text.trim(),
        _phoneController.text.trim(),
        _passwordController.text.trim(),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (response['access_token'] != null) {
        _goToVerify(_phoneController.text.trim());
      } else {
        setState(() {
          _generalError = 'Не удалось зарегистрироваться. Попробуйте ещё раз.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (e is ApiValidationException) {
          _serverErrors = e.fieldErrors;
          _generalError = e.message;
        } else {
          _generalError = ApiService.messageFromError(e);
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    return Form(
      key: _formKey,
      child: AuthScaffold(
        title: 'Создать аккаунт',
        subtitle: 'Заполните данные — займёт меньше минуты',
        showBack: true,
        children: [
          AppTextField(
            controller: _nameController,
            label: 'Имя',
            hint: 'Как к вам обращаться',
            icon: Icons.person_outline_rounded,
            textInputAction: TextInputAction.next,
            validator: _validateName,
            onChanged: (_) => _clearServerError('username'),
            errorText: _serverErrors['username'],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _phoneController,
            label: 'Телефон',
            hint: '+77001234567',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: _validatePhone,
            onChanged: (_) => _clearServerError('phone'),
            errorText: _serverErrors['phone'],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _passwordController,
            label: 'Пароль',
            hint: 'Минимум 6 символов',
            icon: Icons.lock_outline_rounded,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            validator: _validatePassword,
            onChanged: (_) => _clearServerError('password'),
            onSubmitted: (_) => _isLoading ? null : _register(),
            errorText: _serverErrors['password'],
            suffix: IconButton(
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: inkMuted,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          if (_generalError != null) ...[
            const SizedBox(height: AppSpacing.md),
            InlineError(message: _generalError!),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Зарегистрироваться',
            onPressed: _isLoading ? null : _register,
            isLoading: _isLoading,
            size: AppButtonSize.lg,
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Уже есть аккаунт? Войти'),
            ),
          ),
        ],
      ),
    );
  }
}

