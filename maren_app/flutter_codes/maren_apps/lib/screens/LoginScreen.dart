// ignore: file_names
import 'package:flutter/material.dart';
import 'package:maren_apps/screens/home_page_for_patient.dart';
import 'package:maren_apps/screens/home_page_for_specialist.dart';
import 'package:maren_apps/tools/auth_service.dart';
import 'package:maren_apps/tools/snacl_bar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// مراحل شاشة نسيان كلمة المرور
enum ForgotStep { none, enterEmail, enterCode, newPassword }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  //  حالة عامة 
  bool isSpecialistSelected = true;
  bool isSignUp             = false;
  bool isLodin              = false;
  bool _obscurePass         = true;
  bool _obscureConfirm      = true;

  //  حالة Forgot Password 
  ForgotStep _forgotStep        = ForgotStep.none;
  bool       _forgotLoading     = false;
  bool       _obscureNewPass    = true;
  bool       _obscureConfirmNew = true;

  //  Controllers 
  final TextEditingController nameController            = TextEditingController();
  final TextEditingController emailController           = TextEditingController();
  final TextEditingController phoneController           = TextEditingController();
  final TextEditingController passwordController        = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  // Controllers خاصة  Forgot Password
  final TextEditingController _forgotEmailController        = TextEditingController();
  final TextEditingController _forgotCodeController         = TextEditingController();
  final TextEditingController _newPasswordController        = TextEditingController();
  final TextEditingController _confirmNewPasswordController = TextEditingController();

  final AuthService _authService = AuthService();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    _forgotEmailController.dispose();
    _forgotCodeController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    super.dispose();
  }

  
  //  Sign Up
 
  void handleSignUp() async {
    final name            = nameController.text.trim();
    final email           = emailController.text.trim();
    final phone           = phoneController.text.trim();
    final password        = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (name.isEmpty)                          { showSnckBar(context, "Please enter your name"); return; }
    if (email.isEmpty || !email.contains('@')) { showSnckBar(context, "Please enter a valid email"); return; }
    if (phone.isEmpty)                         { showSnckBar(context, "Please enter your phone number"); return; }
    if (password.length < 6)                   { showSnckBar(context, "Password must be at least 6 characters"); return; }
    if (password != confirmPassword)           { showSnckBar(context, "Passwords do not match"); return; }

    setState(() => isLodin = true);

    try {
      final result = await _authService.signup(email, password);

      if (result == null) {
        final user = Supabase.instance.client.auth.currentUser;

        if (user == null) {
          showSnckBar(context, "User not created");
          setState(() => isLodin = false);
          return;
        }

        if (isSpecialistSelected) {
          await Supabase.instance.client.from('specialist').insert({
            'specialist_id': user.id,
            'name':          name,
            'email':         email,
            'phone':         phone,
          });
        } else {
          await Supabase.instance.client.from('patient').insert({
            'name':  name,
            'email': email,
            'phone': phone,
          });
        }

        showSnckBar(context, "Signup Successful! Now turn to Login");
        _clearAll();
        setState(() => isSignUp = false);
      } else {
        showSnckBar(context, "Signup Failed: $result");
      }
    } catch (e) {
      debugPrint(e.toString());
      showSnckBar(context, e.toString());
    }

    setState(() => isLodin = false);
  }

 
  //  Log In
  
  void handleLogIn() async {
    final email    = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showSnckBar(context, "Enter email and password");
      return;
    }

    setState(() => isLodin = true);

    final result = await _authService.login(email, password);

    if (result == null) {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        showSnckBar(context, "User not found");
        setState(() => isLodin = false);
        return;
      }

      final specialistData = await Supabase.instance.client
          .from('specialist')
          .select()
          .eq('specialist_id', user.id)
          .maybeSingle();

      final patientData = await Supabase.instance.client
          .from('patient')
          .select()
          .eq('email', email)
          .maybeSingle();

      if (specialistData != null) {
        final name   = specialistData['name'] ?? '';
        final userId = user.id;
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => PatientsPage(userName: name, specialist_id: userId),
            ),
          );
        }
      } else if (patientData != null) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const PatientHomeScreen()),
          );
        }
      } else {
        showSnckBar(context, "User not found in any table");
      }
    } else {
      showSnckBar(context, "Login Failed: $result");
    }

    setState(() => isLodin = false);
  }

  
  //  Forgot  Step 1: إرسال كود
  
  Future<void> _sendResetCode() async {
    final email = _forgotEmailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      showSnckBar(context, "Please enter a valid email");
      return;
    }

    setState(() => _forgotLoading = true);

    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);

      showSnckBar(context, "A verification code was sent to your email");
      setState(() => _forgotStep = ForgotStep.enterCode);
    } on AuthException catch (e) {
      showSnckBar(context, e.message);
    } catch (e) {
      showSnckBar(context, e.toString());
    }

    setState(() => _forgotLoading = false);
  }

  
  //  Forgot Step 2: التحقق من الكود
  
  Future<void> _verifyResetCode() async {
    final email = _forgotEmailController.text.trim();
    final code  = _forgotCodeController.text.trim();

    if (code.length < 6) {
      showSnckBar(context, "Please enter the full verification code");
      return;
    }

    setState(() => _forgotLoading = true);

    try {
      await Supabase.instance.client.auth.verifyOTP(
        email: email,
        token: code,
        type: OtpType.recovery, 
      );

      showSnckBar(context, "Code verified successfully");
      setState(() => _forgotStep = ForgotStep.newPassword);
    } on AuthException catch (e) {
      showSnckBar(context, "Invalid or expired code: ${e.message}");
    } catch (e) {
      showSnckBar(context, e.toString());
    }

    setState(() => _forgotLoading = false);
  }

  
  //  Forgot  Step 3: تعيين كلمة مرور جديدة
  
  Future<void> _saveNewPassword() async {
    final newPass     = _newPasswordController.text.trim();
    final confirmPass = _confirmNewPasswordController.text.trim();

    if (newPass.length < 6) {
      showSnckBar(context, "Password must be at least 6 characters");
      return;
    }
    if (newPass != confirmPass) {
      showSnckBar(context, "Passwords do not match");
      return;
    }

    setState(() => _forgotLoading = true);

    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: newPass),
      );

      showSnckBar(context, "Password updated successfully! Please log in.");
      _resetForgotFlow();
    } on AuthException catch (e) {
      showSnckBar(context, e.message);
    } catch (e) {
      showSnckBar(context, e.toString());
    }

    setState(() => _forgotLoading = false);
  }

  
  void _clearAll() {
    nameController.clear();
    emailController.clear();
    phoneController.clear();
    passwordController.clear();
    confirmPasswordController.clear();
  }

  void _resetForgotFlow() {
    _forgotEmailController.clear();
    _forgotCodeController.clear();
    _newPasswordController.clear();
    _confirmNewPasswordController.clear();
    setState(() => _forgotStep = ForgotStep.none);
  }

  void switchToSignUp() { _clearAll(); setState(() => isSignUp = true); }
  void switchToLogIn()  { _clearAll(); setState(() => isSignUp = false); }

  
  @override
  Widget build(BuildContext context) {
    if (_forgotStep != ForgotStep.none) {
      return _buildForgotPasswordScreen();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ── Toggle ──
                  Container(
                    height: 45,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0E0E0),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      children: [
                        _toggleButton('Specialist', isSpecialistSelected,
                            () => setState(() => isSpecialistSelected = true)),
                        _toggleButton('Patient', !isSpecialistSelected,
                            () => setState(() => isSpecialistSelected = false)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // ── Logo ──
                  Image.asset(
                    'images/maren.png',
                    height: 150,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      height: 150, width: 150,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD6E9EE),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: Icon(Icons.image_not_supported, size: 60, color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // ── Form ──
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F7F9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSignUp) ...[
                          _buildField(controller: nameController,  hint: 'Full Name',    icon: Icons.person_outline),
                          const SizedBox(height: 14),
                          _buildField(controller: emailController, hint: 'Email',        icon: Icons.email_outlined, keyboard: TextInputType.emailAddress),
                          const SizedBox(height: 14),
                          _buildField(controller: phoneController, hint: 'Phone Number', icon: Icons.phone_outlined,  keyboard: TextInputType.phone),
                          const SizedBox(height: 14),
                          _buildField(
                            controller: passwordController, hint: 'Password', icon: Icons.lock_outline,
                            obscure: _obscurePass,
                            toggleObscure: () => setState(() => _obscurePass = !_obscurePass),
                          ),
                          const SizedBox(height: 14),
                          _buildField(
                            controller: confirmPasswordController, hint: 'Confirm Password', icon: Icons.lock_outline,
                            obscure: _obscureConfirm,
                            toggleObscure: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isLodin ? null : handleSignUp,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF99CAD6),
                                foregroundColor: Colors.black87,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: isLodin
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Text('Sign up', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            ),
                          ),
                          const SizedBox(height: 14),
                          GestureDetector(
                            onTap: switchToLogIn,
                            child: const Text('Back to Log in',
                              style: TextStyle(color: Color(0xFF99CAD6), fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
                          ),
                        ] else ...[
                          _buildField(controller: emailController, hint: 'Email', icon: Icons.email_outlined, keyboard: TextInputType.emailAddress),
                          const SizedBox(height: 14),
                          _buildField(
                            controller: passwordController, hint: 'Password', icon: Icons.lock_outline,
                            obscure: _obscurePass,
                            toggleObscure: () => setState(() => _obscurePass = !_obscurePass),
                          ),
                          const SizedBox(height: 10),

                          // ── Forgot Password ──
                          Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                              onTap: () {
                                _forgotEmailController.text = emailController.text.trim();
                                setState(() => _forgotStep = ForgotStep.enterEmail);
                              },
                              child: const Text('Forgot Password?',
                                style: TextStyle(color: Color(0xFF99CAD6), fontWeight: FontWeight.w600, fontSize: 13)),
                            ),
                          ),
                          const SizedBox(height: 18),

                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: isLodin ? null : handleLogIn,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF99CAD6),
                                    foregroundColor: Colors.black87,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  child: isLodin
                                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                      : const Text('Log in', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: switchToSignUp,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE0E0E0),
                                    foregroundColor: Colors.black87,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  child: const Text('Sign up', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  
  //  Forgot Password Screen
  
  Widget _buildForgotPasswordScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () {
            if (_forgotStep == ForgotStep.enterEmail) {
              _resetForgotFlow();
            } else if (_forgotStep == ForgotStep.enterCode) {
              setState(() => _forgotStep = ForgotStep.enterEmail);
            } else {
              showSnckBar(context, "Please set your new password to continue");
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Column(
              children: [
                // ── أيقونة ──
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6E9EE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    _forgotStep == ForgotStep.newPassword
                        ? Icons.lock_reset_rounded
                        : _forgotStep == ForgotStep.enterCode
                            ? Icons.mark_email_read_outlined
                            : Icons.lock_outline_rounded,
                    size: 40, color: const Color(0xFF99CAD6),
                  ),
                ),
                const SizedBox(height: 24),

                Text(
                  _forgotStep == ForgotStep.enterEmail ? 'Forgot Password?'
                      : _forgotStep == ForgotStep.enterCode ? 'Enter Verification Code'
                      : 'Set New Password',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 10),

                Text(
                  _forgotStep == ForgotStep.enterEmail
                      ? "Enter your email and we'll send you a 6-digit verification code."
                      : _forgotStep == ForgotStep.enterCode
                          ? "We sent a code to ${_forgotEmailController.text.trim()}.\nPlease enter it below."
                          : "Almost done! Enter your new password.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54, fontSize: 14, height: 1.5),
                ),
                const SizedBox(height: 30),

                _buildStepIndicator(),
                const SizedBox(height: 30),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F7F9),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5)),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_forgotStep == ForgotStep.enterEmail) ...[
                        _buildField(
                          controller: _forgotEmailController,
                          hint: 'Email',
                          icon: Icons.email_outlined,
                          keyboard: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 24),
                        _buildForgotButton(label: 'Send Code', onTap: _sendResetCode),

                      ] else if (_forgotStep == ForgotStep.enterCode) ...[
                        TextField(
                          controller: _forgotCodeController,
                          keyboardType: TextInputType.number,
                          maxLength: 8,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 12),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '● ● ● ● ● ● ● ●',
                            hintStyle: TextStyle(color: Colors.black26, fontSize: 18, letterSpacing: 8),
                            border: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.black12)),
                            enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.black12)),
                            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF99CAD6), width: 1.5)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: _forgotLoading ? null : _sendResetCode,
                          child: const Text("Didn't receive the code? Resend",
                            style: TextStyle(color: Color(0xFF99CAD6), fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                        const SizedBox(height: 24),
                        _buildForgotButton(label: 'Verify Code', onTap: _verifyResetCode),

                      ] else if (_forgotStep == ForgotStep.newPassword) ...[
                        _buildField(
                          controller: _newPasswordController,
                          hint: 'New Password',
                          icon: Icons.lock_outline,
                          obscure: _obscureNewPass,
                          toggleObscure: () => setState(() => _obscureNewPass = !_obscureNewPass),
                        ),
                        const SizedBox(height: 14),
                        _buildField(
                          controller: _confirmNewPasswordController,
                          hint: 'Confirm New Password',
                          icon: Icons.lock_outline,
                          obscure: _obscureConfirmNew,
                          toggleObscure: () => setState(() => _obscureConfirmNew = !_obscureConfirmNew),
                        ),
                        const SizedBox(height: 24),
                        _buildForgotButton(label: 'Save Password', onTap: _saveNewPassword),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    final steps = ['Email', 'Verify', 'Password'];
    final currentIndex = _forgotStep == ForgotStep.enterEmail ? 0
        : _forgotStep == ForgotStep.enterCode ? 1 : 2;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          final isCompleted = i ~/ 2 < currentIndex;
          return Expanded(
            child: Container(height: 2, color: isCompleted ? const Color(0xFF99CAD6) : const Color(0xFFE0E0E0)),
          );
        }
        final stepIndex = i ~/ 2;
        final isActive  = stepIndex == currentIndex;
        final isDone    = stepIndex < currentIndex;
        return Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 32, height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone || isActive ? const Color(0xFF99CAD6) : const Color(0xFFE0E0E0),
              ),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text('${stepIndex + 1}',
                        style: TextStyle(color: isActive ? Colors.white : Colors.black45, fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
            const SizedBox(height: 4),
            Text(steps[stepIndex],
              style: TextStyle(
                fontSize: 11,
                color: isActive || isDone ? const Color(0xFF99CAD6) : Colors.black38,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              )),
          ],
        );
      }),
    );
  }

  Widget _buildForgotButton({required String label, required VoidCallback onTap}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _forgotLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF99CAD6),
          foregroundColor: Colors.black87,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        child: _forgotLoading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  
  
  Widget _toggleButton(String label, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFD6E9EE) : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
            boxShadow: isSelected
                ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))]
                : [],
          ),
          alignment: Alignment.center,
          child: Text(label,
            style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.black87 : Colors.black54)),
        ),
      ),
    );
  }

  
  //  Field Builder
  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    bool obscure = false,
    VoidCallback? toggleObscure,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      obscureText: obscure,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.black87, size: 20),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.black54),
        suffixIcon: toggleObscure != null
            ? IconButton(
                icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: Colors.black45, size: 20),
                onPressed: toggleObscure,
              )
            : null,
        border: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.black12)),
        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.black12)),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF99CAD6), width: 1.5)),
      ),
    );
  }
}
