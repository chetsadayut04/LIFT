import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/theme/app_colors.dart';
import 'auth_provider.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authProvider.notifier)
          .updatePassword(_passwordController.text);

      ref.read(passwordRecoveryProvider.notifier).completeRecovery();

      if (mounted) {
        final lang = ref.read(languageProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    lang == AppLanguage.th
                        ? 'เปลี่ยนรหัสผ่านใหม่สำเร็จแล้ว!'
                        : 'Password updated successfully!',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.surfaceElevated,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.primary, width: 0.5),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _passwordController.clear();
        _confirmPasswordController.clear();
        setState(() {
          _errorMessage = _getFriendlyErrorMessage(e, ref.read(languageProvider));
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _cancelAndSignOut() async {
    await ref.read(authProvider.notifier).signOut();
    ref.read(passwordRecoveryProvider.notifier).completeRecovery();
  }

  String _getFriendlyErrorMessage(dynamic e, AppLanguage lang) {
    final isTh = lang == AppLanguage.th;
    final str = e.toString();
    if (str.contains('weak_password') ||
        str.contains('should be at least 6 characters')) {
      return isTh
          ? 'รหัสผ่านต้องมีความยาวอย่างน้อย 6 ตัวอักษร'
          : 'Password must be at least 6 characters';
    }
    if (str.contains('AuthRetryableFetchException') ||
        str.contains('ClientFailed to fetch') ||
        str.contains('Failed to fetch') ||
        str.contains('network') ||
        str.contains('SocketException') ||
        str.contains('Network') ||
        str.contains('Failed host lookup') ||
        str.contains('statusCode: null')) {
      return isTh
          ? 'ไม่สามารถเชื่อมต่อกับเซิร์ฟเวอร์ได้ กรุณาตรวจสอบอินเทอร์เน็ต หรือรอสักครู่แล้วลองใหม่อีกครั้ง'
          : 'Unable to reach the server. Check your internet connection and try again.';
    }
    return isTh
        ? 'เกิดข้อผิดพลาดในการตั้งรหัสผ่านใหม่ กรุณาลองใหม่อีกครั้ง'
        : 'Could not reset password. Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final isTh = lang == AppLanguage.th;
    const bg = AppColors.bg;
    const surfaceSolid = AppColors.surface;
    const border = AppColors.border;
    const accent = AppColors.primary;
    const textPrimary = AppColors.textPrimary;
    const textMuted = AppColors.textMuted;

    final userEmail = ref.watch(authProvider)?.email;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: surfaceSolid,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: border, width: 1.0),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Icon header
                      Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.lock_reset_rounded,
                            color: accent,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Title
                      Text(
                        isTh ? 'ตั้งรหัสผ่านใหม่' : 'Set New Password',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.barlowCondensed(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Subtitle
                      Text(
                        userEmail != null
                            ? (isTh
                                ? 'สำหรับบัญชี: $userEmail\nกรุณากรอกรหัสผ่านใหม่ที่คุณต้องการใช้งาน'
                                : 'Account: $userEmail\nEnter your new password below')
                            : (isTh
                                ? 'กรุณากรอกรหัสผ่านใหม่ที่คุณต้องการใช้งาน'
                                : 'Enter your new password below'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.sarabun(
                          fontSize: 13,
                          color: textMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Error Display
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.errorSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.5),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: AppColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // New Password Field
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: GoogleFonts.sarabun(
                          color: textPrimary,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: isTh
                              ? 'รหัสผ่านใหม่ (อย่างน้อย 6 ตัวอักษร)'
                              : 'New password (at least 6 characters)',
                          hintStyle: GoogleFonts.sarabun(
                            color: textMuted,
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            color: textMuted,
                            size: 18,
                          ),
                          suffixIcon: IconButton(
                            tooltip: isTh
                                ? (_obscurePassword ? 'แสดงรหัสผ่าน' : 'ซ่อนรหัสผ่าน')
                                : (_obscurePassword ? 'Show password' : 'Hide password'),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: textMuted,
                              size: 18,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return isTh
                                ? 'กรุณากรอกรหัสผ่านใหม่'
                                : 'Please enter a new password';
                          }
                          if (val.length < 6) {
                            return isTh
                                ? 'รหัสผ่านต้องยาวอย่างน้อย 6 ตัวอักษร'
                                : 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Confirm Password Field
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirm,
                        style: GoogleFonts.sarabun(
                          color: textPrimary,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: isTh
                              ? 'ยืนยันรหัสผ่านใหม่อีกครั้ง'
                              : 'Confirm new password',
                          hintStyle: GoogleFonts.sarabun(
                            color: textMuted,
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.lock_clock_outlined,
                            color: textMuted,
                            size: 18,
                          ),
                          suffixIcon: IconButton(
                            tooltip: isTh
                                ? (_obscureConfirm ? 'แสดงรหัสผ่าน' : 'ซ่อนรหัสผ่าน')
                                : (_obscureConfirm ? 'Show password' : 'Hide password'),
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: textMuted,
                              size: 18,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscureConfirm = !_obscureConfirm;
                              });
                            },
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return isTh
                                ? 'กรุณายืนยันรหัสผ่านใหม่'
                                : 'Please confirm your new password';
                          }
                          if (val != _passwordController.text) {
                            return isTh
                                ? 'รหัสผ่านทั้งสองช่องไม่ตรงกัน'
                                : 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // Submit Button
                      FilledButton(
                        onPressed: _isLoading ? null : _updatePassword,
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: AppColors.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onPrimary,
                                ),
                              )
                            : Text(
                                isTh ? 'บันทึกรหัสผ่านใหม่' : 'Save New Password',
                                style: GoogleFonts.sarabun(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),

                      // Cancel & Sign out button
                      TextButton(
                        onPressed: _isLoading ? null : _cancelAndSignOut,
                        child: Text(
                          isTh
                              ? 'ยกเลิกและกลับหน้าเข้าสู่ระบบ'
                              : 'Cancel and return to sign in',
                          style: GoogleFonts.sarabun(
                            color: textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
