import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_scaffold.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscureOld = true;
  bool _obscureNew = true;
  String? _error;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _change() async {
    if (!_formKey.currentState!.validate()) return;
    if (_newCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Пароли не совпадают');
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final success = await ApiService().changePassword(
        oldPassword: _oldCtrl.text,
        newPassword: _newCtrl.text,
      );
      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Пароль успешно изменён')),
        );
        Navigator.pop(context);
      } else {
        setState(() => _error = 'Не удалось изменить пароль');
      }
    } catch (e) {
      if (mounted) setState(() => _error = ApiService.messageFromError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    return Form(
      key: _formKey,
      child: AuthScaffold(
        title: 'Смена пароля',
        subtitle: 'Введите старый пароль и придумайте новый',
        showBack: true,
        children: [
          AppTextField(
            controller: _oldCtrl,
            label: 'Старый пароль',
            icon: Icons.lock_outline_rounded,
            obscureText: _obscureOld,
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Введите старый пароль' : null,
            suffix: IconButton(
              icon: Icon(
                _obscureOld
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: inkMuted,
              ),
              onPressed: () => setState(() => _obscureOld = !_obscureOld),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _newCtrl,
            label: 'Новый пароль',
            icon: Icons.lock_rounded,
            obscureText: _obscureNew,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Введите новый пароль';
              if (v.length < 6) return 'Минимум 6 символов';
              return null;
            },
            suffix: IconButton(
              icon: Icon(
                _obscureNew
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: inkMuted,
              ),
              onPressed: () => setState(() => _obscureNew = !_obscureNew),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _confirmCtrl,
            label: 'Подтвердите пароль',
            icon: Icons.lock_rounded,
            obscureText: _obscureNew,
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Подтвердите пароль' : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            InlineError(message: _error!),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Сменить пароль',
            onPressed: _isLoading ? null : _change,
            isLoading: _isLoading,
            size: AppButtonSize.lg,
          ),
        ],
      ),
    );
  }
}
