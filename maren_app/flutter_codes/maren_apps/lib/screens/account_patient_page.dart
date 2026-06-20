import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:maren_apps/screens/home_page_for_patient.dart';
import 'package:maren_apps/screens/perform_exercises.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PatientAccountScreen extends StatefulWidget {
  const PatientAccountScreen({super.key});
  @override
  State<PatientAccountScreen> createState() => _PatientAccountScreenState();
}

class _PatientAccountScreenState extends State<PatientAccountScreen> {
  bool _editProfileExpanded  = false;
  bool _settingsExpanded     = false;
  bool _notificationsEnabled = true;
  bool _isLoading            = true;
  bool _isSaving             = false;
  bool _isGettingLocation    = false;
  String _selectedLanguage   = 'العربية';

  final _supabase = Supabase.instance.client;

  final TextEditingController _nameController    = TextEditingController();
  final TextEditingController _phoneController   = TextEditingController();
  final TextEditingController _emailController   = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  String _displayName    = '';
  String _displayPhone   = '';
  String _displayEmail   = '';
  String _displayAddress = '';
  String _patientId      = '';
  String _fileNum        = '';
  
  int index = 2;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  //  FETCH من Supabase 
  Future<void> _fetchProfile() async {
    setState(() => _isLoading = true);
    try {
      final userEmail = _supabase.auth.currentUser?.email ?? '';
      if (userEmail.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final data = await _supabase
          .from('patient')
          .select('patient_id, name, phone, email, address, fileNum')
          .eq('email', userEmail)
          .maybeSingle();

      if (data != null) {
        setState(() {
          _patientId     = data['patient_id']?.toString() ?? '';
          _fileNum       = data['fileNum']?.toString()    ?? '';
          _displayName   = data['name']    ?? '';
          _displayPhone  = data['phone']   ?? '';
          _displayEmail  = data['email']   ?? '';
          _displayAddress = data['address'] ?? '';

          _nameController.text    = _displayName;
          _phoneController.text   = _displayPhone;
          _emailController.text   = _displayEmail;
          _addressController.text = _displayAddress;
        });
      }
    } catch (e) {
      _showSnack('Error loading profile: $e', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  //  SAVE إلى Supabase 
  Future<void> _saveProfile() async {
    if (_patientId.isEmpty) {
      _showSnack('Error: Patient not found.', Colors.red);
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _supabase.from('patient').update({
        'name':    _nameController.text.trim(),
        'phone':   _phoneController.text.trim(),
        'address': _addressController.text.trim(),
      }).eq('patient_id', _patientId);

      setState(() {
        _displayName    = _nameController.text.trim();
        _displayPhone   = _phoneController.text.trim();
        _displayAddress = _addressController.text.trim();
        _editProfileExpanded = false;
      });

      _showSnack('Profile saved successfully!', const Color(0xFF8EC8D2));
    } catch (e) {
      _showSnack('Error saving profile: $e', Colors.red);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  // ─── GET LOCATION 
  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      // التحقق من الصلاحيات
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showSnack('Location permission denied.', Colors.orange);
          setState(() => _isGettingLocation = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showSnack(
            'Location permission permanently denied. Please enable it from settings.',
            Colors.red);
        setState(() => _isGettingLocation = false);
        return;
      }

      // جلب الموقع
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // تحويل الإحداثيات إلى عنوان نصي
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final address = [
          place.street,
          place.subLocality,
          place.locality,
          place.administrativeArea,
          place.country,
        ].where((s) => s != null && s.isNotEmpty).join(', ');

        setState(() {
          _addressController.text = address;
        });

        _showSnack('Location detected successfully!', const Color(0xFF8EC8D2));
      }
    } catch (e) {
      _showSnack('Error getting location: $e', Colors.red);
    } finally {
      setState(() => _isGettingLocation = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: const Text('Change Password',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDialogField(
                  controller: currentPassController,
                  label: 'Current Password',
                  obscure: obscureCurrent,
                  onToggle: () => setStateDialog(
                      () => obscureCurrent = !obscureCurrent),
                ),
                const SizedBox(height: 12),
                _buildDialogField(
                  controller: newPassController,
                  label: 'New Password',
                  obscure: obscureNew,
                  onToggle: () =>
                      setStateDialog(() => obscureNew = !obscureNew),
                ),
                const SizedBox(height: 12),
                _buildDialogField(
                  controller: confirmPassController,
                  label: 'Confirm New Password',
                  obscure: obscureConfirm,
                  onToggle: () => setStateDialog(
                      () => obscureConfirm = !obscureConfirm),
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
                if (newPassController.text !=
                    confirmPassController.text) {
                  _showSnack('Passwords do not match!', Colors.red);
                  return;
                }
                if (newPassController.text.length < 6) {
                  _showSnack(
                      'Password must be at least 6 characters!',
                      Colors.red);
                  return;
                }
                try {
                  await _supabase.auth.updateUser(
                    UserAttributes(
                        password: newPassController.text.trim()),
                  );
                  Navigator.pop(ctx);
                  _showSnack('Password changed successfully!',
                      const Color(0xFF8EC8D2));
                } catch (e) {
                  _showSnack('Error: $e', Colors.red);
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
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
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
                  title: const Text('Exercise Reminders'),
                  value: true,
                  activeColor: const Color(0xFF8EC8D2),
                  onChanged: (_) {},
                ),
                SwitchListTile(
                  title: const Text('Session Updates'),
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

  // LANGUAGE 
  void _showLanguageDialog() {
    final languages = ['العربية', 'English'];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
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
                _showSnack('Language changed to $val',
                    const Color(0xFF8EC8D2));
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

  //  LOGOUT 
  void _showLogoutConfirm() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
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
        backgroundColor: Color(0xFFF4F9F9),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9F9),
      appBar: AppBar(
        // i change this color
        backgroundColor: AppColors.primary,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back,
              color: Colors.black, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Row(
          children: [
            Icon(Icons.account_circle, color: Colors.black, size: 28),
            SizedBox(width: 8),
            Text(
              'Account',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 16),
            // i change this postion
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [            
                  Padding(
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
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Text('Patient',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18)),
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

                        // File Number
                        if (_fileNum.isNotEmpty)
                          _profileRow(
                              Icons.tag, 'File Number: #$_fileNum'),
                        if (_fileNum.isNotEmpty)
                          const SizedBox(height: 10),

                        // Phone
                        _profileRow(
                          Icons.phone_outlined,
                          'Phone: ${_displayPhone.isEmpty ? 'Not entered' : _displayPhone}',
                          isEmpty: _displayPhone.isEmpty,
                        ),
                        const SizedBox(height: 8),

                        // Email
                        _profileRow(
                          Icons.email_outlined,
                          'Email: ${_displayEmail.isEmpty ? 'Not entered' : _displayEmail}',
                          isEmpty: _displayEmail.isEmpty,
                        ),
                        const SizedBox(height: 8),

                        // Address
                        _profileRow(
                          Icons.location_on_outlined,
                          'Address: ${_displayAddress.isEmpty ? 'Not entered' : _displayAddress}',
                          isEmpty: _displayAddress.isEmpty,
                        ),

                        const SizedBox(height: 24),
                        const Divider(color: Colors.white54),
                        const SizedBox(height: 16),

                        // Edit Profile
                        _buildExpandableButton(
                          icon: Icons.description_outlined,
                          label: 'Edit Profile',
                          isExpanded: _editProfileExpanded,
                          onTap: () => setState(() =>
                              _editProfileExpanded =
                                  !_editProfileExpanded),
                          expandedContent: _buildEditProfileForm(),
                        ),
                        const SizedBox(height: 12),

                        // Settings
                        _buildExpandableButton(
                          icon: Icons.settings_outlined,
                          label: 'Settings',
                          isExpanded: _settingsExpanded,
                          onTap: () => setState(() =>
                              _settingsExpanded = !_settingsExpanded),
                          expandedContent: _buildSettingsContent(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // i add this 
       bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (i) {
          setState(() => index = i);
          if(i==0){
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PatientHomeScreen()),
            );
          }else if (i == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PerformExerciseScreen()),
            );
          } else if (i == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PatientAccountScreen()),
            );
          }
        },
        backgroundColor: AppColors.primary,
        selectedItemColor: const Color.fromARGB(255, 6, 6, 6),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.accessibility_new_outlined),
            label: 'Exercises',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'me',
          ),
        ],
      ),
    );
  }

  //  Profile Row 
  Widget _profileRow(IconData icon, String text,
      {bool isEmpty = false}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.black87),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: isEmpty ? Colors.black38 : Colors.black87,
              fontStyle:
                  isEmpty ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ],
    );
  }

  //  Edit Profile Form 
  Widget _buildEditProfileForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputField(
          controller: _nameController,
          label: 'Full Name',
          hint: 'e.g. Reham',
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

        // Address مع زر الموقع
        Stack(
          children: [
            _buildInputField(
              controller: _addressController,
              label: 'Address',
              hint: 'e.g. Riyadh, Saudi Arabia',
              icon: Icons.location_on_outlined,
              maxLines: 2,
            ),
            Positioned(
              right: 8,
              top: 8,
              child: GestureDetector(
                onTap: _isGettingLocation ? null : _getCurrentLocation,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8EC8D2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _isGettingLocation
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.my_location,
                          size: 18, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.info_outline,
                size: 14, color: Colors.black45),
            const SizedBox(width: 4),
            Text(
              'Tap the location icon to auto-detect your address',
              style: TextStyle(
                  fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Save button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8EC8D2),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Save Changes',
                    style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ],
    );
  }

  //  Helpers 
  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline, size: 20),
        suffixIcon: IconButton(
          icon: Icon(
              obscure ? Icons.visibility_off : Icons.visibility),
          onPressed: onToggle,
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
    );
  }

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
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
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
                        fontWeight: FontWeight.w500,
                        fontSize: 15)),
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

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon:
            Icon(icon, size: 20, color: Colors.black54),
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
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 14),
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
          color: isDestructive ? Colors.red : Colors.black87,
          size: 20),
      title: Text(
        label,
        style: TextStyle(
          color: isDestructive ? Colors.red : Colors.black87,
          fontSize: 14,
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle,
              style: const TextStyle(
                  fontSize: 12, color: Colors.black45))
          : null,
      trailing:
          trailing ?? const Icon(Icons.arrow_forward_ios, size: 14),
      onTap: onTap,
      dense: true,
      contentPadding: EdgeInsets.zero,
    );
  }
}