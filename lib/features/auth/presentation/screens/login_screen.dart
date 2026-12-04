import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../providers/auth_provider.dart';

/// Pantalla de acceso por número celular con verificación OTP en dos pasos
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static const int _otpLength = 4;
  static const int _initialResendSeconds = 40;

  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late final List<TextEditingController> _otpControllers;
  late final List<FocusNode> _otpFocusNodes;

  bool _codeSent = false;
  bool _isSendingCode = false;
  bool _isResendingOverlay = false;
  bool _rememberSession = true;
  int _resendSeconds = _initialResendSeconds;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    const defaultCode = ['1', '2', '3', '4'];
    _otpControllers = List.generate(
      _otpLength,
      (index) => TextEditingController(text: defaultCode[index]),
    );
    _otpFocusNodes = List.generate(_otpLength, (_) => FocusNode());
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _currentOtp => _otpControllers.map((c) => c.text.trim()).join();

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = _initialResendSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  /// Simula el envío del código SMS tras validar el número telefónico
  Future<void> _sendVerificationCode() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      AppSnackBar.showError(context, 'Por favor ingresa tu número de celular.');
      return;
    }
    if (phone.length < 8) {
      AppSnackBar.showError(context, 'El número debe tener al menos 8 dígitos.');
      return;
    }

    setState(() => _isSendingCode = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    setState(() {
      _isSendingCode = false;
      _codeSent = true;
    });
    _startResendCountdown();

    AppSnackBar.showInfo(context, 'Código de verificación enviado por SMS: 1234');
  }

  /// Reenvía el código mostrando un loading sobre toda la pantalla
  Future<void> _resendVerificationCode() async {
    if (_isResendingOverlay || _resendSeconds > 0) return;

    setState(() => _isResendingOverlay = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    setState(() => _isResendingOverlay = false);
    _startResendCountdown();

    AppSnackBar.showInfo(context, 'Código de verificación reenviado por SMS: 1234');
  }

  void _backToPhoneStep() {
    _resendTimer?.cancel();
    setState(() {
      _codeSent = false;
      _resendSeconds = _initialResendSeconds;
    });
  }

  void _onOtpDigitChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.length > 1) {
      // Soporta pegado o autocompletado de múltiples dígitos
      for (var i = 0; i < _otpLength; i++) {
        _otpControllers[i].text = i < digits.length ? digits[i] : '';
      }
      final targetIndex = digits.length >= _otpLength ? _otpLength - 1 : digits.length;
      _otpFocusNodes[targetIndex].requestFocus();
      setState(() {});
      return;
    }

    if (digits.isNotEmpty) {
      _otpControllers[index].text = digits;
      _otpControllers[index].selection = const TextSelection.collapsed(offset: 1);
      if (index < _otpLength - 1) {
        _otpFocusNodes[index + 1].requestFocus();
      } else {
        _otpFocusNodes[index].unfocus();
      }
    } else if (index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }
    setState(() {});
  }

  /// Inicia sesión con el token criptográfico y preferencia de persistencia
  Future<void> _submit() async {
    final code = _currentOtp;
    if (code.length < _otpLength) {
      AppSnackBar.showError(context, 'Ingresa los $_otpLength dígitos del código de verificación.');
      return;
    }

    final phone = _phoneController.text.trim();
    final success = await ref.read(authNotifierProvider.notifier).login(
          phone,
          code,
          remember: _rememberSession,
        );
    if (!success && mounted) {
      AppSnackBar.showError(context, 'No fue posible autenticar el investigador.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final theme = Theme.of(context);

    return PopScope(
      canPop: !_codeSent,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _codeSent) {
          _backToPhoneStep();
        }
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Stack(
          children: [
            SafeArea(
              child: _codeSent
                  ? _buildOtpVerificationStep(context, authState)
                  : _buildPhoneStep(context, authState),
            ),
            if (_isResendingOverlay) ...[
              ModalBarrier(
                dismissible: false,
                color: Colors.black.withValues(alpha: 0.35),
              ),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBgColor(context),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: AppTheme.primaryGreen),
                      const SizedBox(height: 14),
                      Text(
                        'Reenviando código...',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAppLogo(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.borderColor(context), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Center(
          child: Text('🛸', style: TextStyle(fontSize: 46)),
        ),
      ),
    );
  }

  Widget _buildPhoneStep(BuildContext context, AuthState authState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 26.0, vertical: 24.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildAppLogo(context),
              const SizedBox(height: 24),
              Text(
                'Rick & Morty',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: AppTheme.textColor(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Explorer App',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.subtextColor(context),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 36),
              Text(
                'Número de celular',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor(context),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    color: AppTheme.textColor(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    icon: const Icon(
                      Icons.phone_android,
                      color: AppTheme.primaryGreen,
                      size: 22,
                    ),
                    hintText: 'Ingresa tu número de celular',
                    hintStyle: TextStyle(
                      color: AppTheme.subtextColor(context),
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Ingresa tu número de celular';
                    }
                    if (val.trim().length < 8) {
                      return 'Mínimo 8 dígitos requeridos';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: (authState.isLoading || _isSendingCode)
                    ? null
                    : _sendVerificationCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.35),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isSendingCode
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        'VERIFICAR NÚMERO',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          letterSpacing: 0.4,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtpVerificationStep(BuildContext context, AuthState authState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? AppTheme.portalGreen : AppTheme.primaryGreen;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildAppLogo(context),
            const SizedBox(height: 24),
            Text(
              'Verificar Código',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: AppTheme.textColor(context),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Hemos enviado un código de $_otpLength dígitos a:\n${_phoneController.text.trim()}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.subtextColor(context),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 28),
          Row(
            children: [
              Expanded(child: Divider(color: AppTheme.borderColor(context))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Código de seguridad',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.subtextColor(context),
                  ),
                ),
              ),
              Expanded(child: Divider(color: AppTheme.borderColor(context))),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(
              _otpLength,
              (index) => _buildOtpBox(context, index, accentColor),
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: _resendSeconds > 0
                ? Text(
                    'Reenviar código en ${_resendSeconds}s',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.subtextColor(context),
                    ),
                  )
                : TextButton(
                    onPressed: _isResendingOverlay ? null : _resendVerificationCode,
                    child: Text(
                      'Reenviar código',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Checkbox(
                value: _rememberSession,
                activeColor: AppTheme.primaryGreen,
                onChanged: (val) => setState(() => _rememberSession = val ?? true),
              ),
              Expanded(
                child: Text(
                  'Recordar sesión en este dispositivo',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: authState.isLoading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              elevation: 2,
              shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.35),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: authState.isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text(
                    'INICIAR SESIÓN',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      letterSpacing: 0.4,
                    ),
                  ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildOtpBox(BuildContext context, int index, Color accentColor) {
    return SizedBox(
      width: 60,
      height: 64,
      child: TextField(
        controller: _otpControllers[index],
        focusNode: _otpFocusNodes[index],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: AppTheme.textColor(context),
        ),
        onChanged: (val) => _onOtpDigitChanged(index, val),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: AppTheme.surfaceColor(context),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppTheme.borderColor(context)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppTheme.borderColor(context)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: accentColor, width: 1.8),
          ),
        ),
      ),
    );
  }
}
