import 'package:flutter/material.dart';
import 'package:maren_apps/screens/choose-exercises.dart';
import 'package:maren_apps/screens/home_page_for_specialist.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SpecialistAccountScreen extends StatefulWidget {
  const SpecialistAccountScreen({super.key});

  @override
  State<SpecialistAccountScreen> createState() => _SpecialistAccountScreenState();
}

class _SpecialistAccountScreenState extends State<SpecialistAccountScreen> {
  bool _editProfileExpanded = false;
  bool _settingsExpanded = false;
  bool _isLoading = true;
  bool _notificationsEnabled = true;

  final _supabase = Supabase.instance.client;

  final TextEditingController _nameController  = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  String _displayName  = '';
  String _displayPhone = '';
  String _displayEmail = '';
  String _selectedLanguage = 'English';

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  //  FETCH 
  Future<void> _fetchProfile() async {
    setState(() => _isLoading = true);
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final data = await _supabase
          .from('specialist')
          .select()
          .eq('specialist_id', userId)
          .maybeSingle();

      if (data != null) {
        setState(() {
          _displayName  = data['name']  ?? '';
          _displayPhone = data['phone'] ?? '';
          _displayEmail = data['email'] ?? '';

          _nameController.text  = _displayName;
          _phoneController.text = _displayPhone;
          _emailController.text = _displayEmail;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  //  SAVE PROFILE 
  Future<void> _saveProfile() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      await _supabase.from('specialist').upsert({
        'specialist_id': userId,
        'name':  _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
      }, onConflict: 'specialist_id');

      setState(() {
        _displayName  = _nameController.text.trim();
        _displayPhone = _phoneController.text.trim();
        _displayEmail = _emailController.text.trim();
        _editProfileExpanded = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile saved successfully!'),
          backgroundColor: Color(0xFF8EC8D2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving profile: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  //  CHANGE PASSWORD 
  void _showChangePasswordDialog() {
    final currentPassController = TextEditingController();
    final newPassController     = TextEditingController();
    final confirmPassController = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew     = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Change Password',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentPassController,
                  obscureText: obscureCurrent,
                  decoration: InputDecoration(
                    labelText: 'Current Password',
                    prefixIcon: const Icon(Icons.lock_outline, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(obscureCurrent
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () => setStateDialog(
                          () => obscureCurrent = !obscureCurrent),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF4F9F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: Color(0xFF8EC8D2), width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassController,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: const Icon(Icons.lock_outline, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscureNew ? Icons.visibility_off : Icons.visibility),
                      onPressed: () =>
                          setStateDialog(() => obscureNew = !obscureNew),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF4F9F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: Color(0xFF8EC8D2), width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPassController,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirm New Password',
                    prefixIcon: const Icon(Icons.lock_outline, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirm
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () => setStateDialog(
                          () => obscureConfirm = !obscureConfirm),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF4F9F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: Color(0xFF8EC8D2), width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.black54)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (newPassController.text != confirmPassController.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Passwords do not match!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                if (newPassController.text.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Password must be at least 6 characters!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                try {
                  await _supabase.auth.updateUser(
                    UserAttributes(password: newPassController.text.trim()),
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Password changed successfully!'),
                      backgroundColor: Color(0xFF8EC8D2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8EC8D2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Save',
                  style: TextStyle(color: Colors.black87)),
            ),
          ],
        ),
      ),
    );
  }

  //  NOTIFICATIONS 
  void _showNotificationsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Notifications',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Enable Notifications'),
                subtitle: const Text('Receive alerts and reminders'),
                value: _notificationsEnabled,
                activeColor: const Color(0xFF8EC8D2),
                onChanged: (val) {
                  setStateDialog(() => _notificationsEnabled = val);
                  setState(() => _notificationsEnabled = val);
                },
              ),
              if (_notificationsEnabled) ...[
                const Divider(),
                SwitchListTile(
                  title: const Text('Session Reminders'),
                  value: true,
                  activeColor: const Color(0xFF8EC8D2),
                  onChanged: (_) {},
                ),
                SwitchListTile(
                  title: const Text('New Patient Requests'),
                  value: true,
                  activeColor: const Color(0xFF8EC8D2),
                  onChanged: (_) {},
                ),
              ],
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8EC8D2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Done',
                  style: TextStyle(color: Colors.black87)),
            ),
          ],
        ),
      ),
    );
  }

  //  LANGUAGE 
  void _showLanguageDialog() {
    final languages = ['العربية', 'English'];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Select Language',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: languages.map((lang) {
            return RadioListTile<String>(
              title: Text(lang),
              value: lang,
              groupValue: _selectedLanguage,
              activeColor: const Color(0xFF8EC8D2),
              onChanged: (val) {
                setState(() => _selectedLanguage = val!);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Language changed to $val'),
                    backgroundColor: const Color(0xFF8EC8D2),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.black54)),
          ),
        ],
      ),
    );
  }

  //  PROFESSIONAL CREDENTIALS 
  void _showCredentialsDialog() {
    final licenseController        = TextEditingController();
    final institutionController    = TextEditingController();
    final specializationController = TextEditingController();
    final yearsController          = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Professional Credentials',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInputField(
                controller: licenseController,
                label: 'License Number',
                hint: 'e.g. 123456',
                icon: Icons.badge_outlined,
              ),
              const SizedBox(height: 12),
              _buildInputField(
                controller: institutionController,
                label: 'Institution / Hospital',
                hint: 'e.g. King Faisal Hospital',
                icon: Icons.local_hospital_outlined,
              ),
              const SizedBox(height: 12),
              _buildInputField(
                controller: specializationController,
                label: 'Specialization',
                hint: 'e.g. Physiotherapy',
                icon: Icons.medical_services_outlined,
              ),
              const SizedBox(height: 12),
              _buildInputField(
                controller: yearsController,
                label: 'Years of Experience',
                hint: 'e.g. 5',
                icon: Icons.work_outline,
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.black54)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Credentials saved successfully!'),
                  backgroundColor: Color(0xFF8EC8D2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8EC8D2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Save',
                style: TextStyle(color: Colors.black87)),
          ),
        ],
      ),
    );
  }

  //  LOGOUT 
  void _showLogoutConfirm() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Logout',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.black54)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _supabase.auth.signOut();
              if (mounted) {
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/', (route) => false);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Logout',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  //  BUILD 
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        automaticallyImplyLeading: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
        title: const Row(
          children: [
            Icon(Icons.account_circle, color: Colors.black, size: 28),
            SizedBox(width: 8),
            Text('Account', style: AppTextStyles.h1),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                        
                      ),
                    ),
                    child: const Text(
                      'My Profile',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
            Container(
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar + Name
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.grey,
                          child: Icon(Icons.person,
                              size: 30, color: Colors.white),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Specialist',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18),
                            ),
                            Text(
                              _displayName.isEmpty
                                  ? 'No name entered'
                                  : _displayName,
                              style: TextStyle(
                                fontSize: 14,
                                color: _displayName.isEmpty
                                    ? Colors.black38
                                    : Colors.black54,
                                fontStyle: _displayName.isEmpty
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    const Row(
                      children: [
                        Icon(Icons.person_outline, size: 20),
                        SizedBox(width: 10),
                        Text(
                          'Specialization',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    const Row(
                      children: [
                        Icon(Icons.phone_outlined, size: 20),
                        SizedBox(width: 10),
                        Text(
                          'Contact Info',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 30),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Phone : ${_displayPhone.isEmpty ? 'Not entered' : _displayPhone}',
                            style: TextStyle(
                              fontSize: 13,
                              color: _displayPhone.isEmpty
                                  ? Colors.black38
                                  : Colors.black87,
                              fontStyle: _displayPhone.isEmpty
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                          Text(
                            'Email : ${_displayEmail.isEmpty ? 'Not entered' : _displayEmail}',
                            style: TextStyle(
                              fontSize: 13,
                              color: _displayEmail.isEmpty
                                  ? Colors.black38
                                  : Colors.black87,
                              fontStyle: _displayEmail.isEmpty
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.white54),
                    const SizedBox(height: 16),

                    _buildExpandableButton(
                      icon: Icons.description_outlined,
                      label: 'Edit Profile',
                      isExpanded: _editProfileExpanded,
                      onTap: () => setState(
                          () => _editProfileExpanded = !_editProfileExpanded),
                      expandedContent: _buildEditProfileForm(),
                    ),
                    const SizedBox(height: 12),

                    _buildExpandableButton(
                      icon: Icons.settings_outlined,
                      label: 'Settings',
                      isExpanded: _settingsExpanded,
                      onTap: () => setState(
                          () => _settingsExpanded = !_settingsExpanded),
                      expandedContent: _buildSettingsContent(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
bottomNavigationBar: BottomNavigationBar(
  currentIndex: 2,
  onTap: (i) {
    if (i == 0) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PatientsPage(
            userName: _displayName,
            specialist_id:
                Supabase.instance.client.auth.currentUser?.id ?? '',
          ),
        ),
      );
    } else if (i == 1) {
      //  يفتح قائمة التمارين عرض فقط
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ChooseExerciseScreen(),
        ),
      );
    }
    // i == 2 لا نفعل شيئاً  نحن بالفعل هنا
  },
  backgroundColor: AppColors.primary,
  selectedItemColor: const Color.fromARGB(255, 6, 6, 6),
  items: const [
    BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
    BottomNavigationBarItem(
      icon: Icon(Icons.accessibility_new_outlined),
      label: 'Exercises',
    ),
    BottomNavigationBarItem(icon: Icon(Icons.person), label: 'me'),
  ],
),
    );
  }

  //  HELPERS 
  Widget _buildExpandableButton({
    required IconData icon,
    required String label,
    required bool isExpanded,
    required VoidCallback onTap,
    required Widget expandedContent,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: isExpanded
                  ? const BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    )
                  : BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 10),
                Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 15)),
                const Spacer(),
                Icon(isExpanded
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down),
              ],
            ),
          ),
        ),
        if (isExpanded)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: expandedContent,
          ),
      ],
    );
  }

  Widget _buildEditProfileForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputField(
          controller: _nameController,
          label: 'Full Name',
          hint: 'e.g. Dr. Huda',
          icon: Icons.person_outline,
        ),
        const SizedBox(height: 12),
        _buildInputField(
          controller: _phoneController,
          label: 'Phone Number',
          hint: 'e.g. 0500000000',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 12),
        _buildInputField(
          controller: _emailController,
          label: 'Email',
          hint: 'e.g. drhuda@gmail.com',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saveProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8EC8D2),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text(
              'Save Changes',
              style: TextStyle(
                  color: Colors.black87, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20, color: Colors.black54),
        filled: true,
        fillColor: const Color(0xFFF4F9F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFF8EC8D2), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  Widget _buildSettingsContent() {
    return Column(
      children: [
        _buildSettingsTile(
          icon: Icons.lock_outline,
          label: 'Change Password',
          onTap: _showChangePasswordDialog,
        ),
        _buildSettingsTile(
          icon: Icons.notifications_outlined,
          label: 'Notifications',
          trailing: Switch(
            value: _notificationsEnabled,
            activeColor: const Color(0xFF8EC8D2),
            onChanged: (val) =>
                setState(() => _notificationsEnabled = val),
          ),
          onTap: _showNotificationsDialog,
        ),
        _buildSettingsTile(
          icon: Icons.language,
          label: 'Language',
          subtitle: _selectedLanguage,
          onTap: _showLanguageDialog,
        ),
        _buildSettingsTile(
          icon: Icons.verified_user_outlined,
          label: 'Professional Credentials',
          onTap: _showCredentialsDialog,
        ),
        _buildSettingsTile(
          icon: Icons.logout,
          label: 'Logout',
          isDestructive: true,
          onTap: _showLogoutConfirm,
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String label,
    bool isDestructive = false,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon,
          color: isDestructive ? Colors.red : Colors.black87, size: 20),
      title: Text(
        label,
        style: TextStyle(
          color: isDestructive ? Colors.red : Colors.black87,
          fontSize: 14,
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.black45))
          : null,
      trailing:
          trailing ?? const Icon(Icons.arrow_forward_ios, size: 14),
      onTap: onTap,
      dense: true,
      contentPadding: EdgeInsets.zero,
    );
  }
}