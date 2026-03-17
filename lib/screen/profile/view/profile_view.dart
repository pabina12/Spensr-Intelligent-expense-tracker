import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/profile/view/Notification_screen.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/screen/subscription/view/premium_page.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:spensr/theme/app_theme_manager.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:spensr/config/api_config.dart';

class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  final ImagePicker _imagePicker = ImagePicker();
  XFile? _selectedImage;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<ProfileViewModel>().loadUserData());
  }

  // ── Permission handler ──────────────────────────────────────────────────────
  Future<bool> _requestPermission(Permission permission) async {
    final status = await permission.status;
    if (status.isGranted) return true;
    if (status.isDenied) {
      final result = await permission.request();
      return result.isGranted;
    }
    if (status.isPermanentlyDenied) {
      _showPermissionDeniedDialog();
      return false;
    }
    return false;
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Permission Required"),
        content: const Text(
          "This feature requires permission to access your camera or gallery. Please enable it in your device settings.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // ── Image picking ───────────────────────────────────────────────────────────
  Future<void> _pickFromCamera() async {
    final hasPermission = await _requestPermission(Permission.camera);
    if (!hasPermission) return;
    final XFile? photo = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    if (photo != null) {
      setState(() => _selectedImage = photo);
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (image != null) {
        setState(() => _selectedImage = image);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to access gallery. Please try using the camera instead.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showImagePickerSheet(bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF0A1633) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera),
                title: const Text('Open Camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickFromCamera();
                },
              ),
              ListTile(
                leading: const Icon(Icons.browse_gallery),
                title: const Text('Open Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickFromGallery();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm           = context.watch<ProfileViewModel>();
    final themeManager = context.watch<AppThemeManager>();
    final isDark       = themeManager.isDark;

    final bgColor       = isDark ? const Color(0xFF071126) : const Color(0xFFF0F4FF);
    final cardColor     = isDark ? const Color(0xFF0A1633) : Colors.white;
    final titleColor    = isDark ? Colors.white : const Color(0xFF1A1D23);
    final subtitleColor = isDark ? Colors.white38 : Colors.black38;
    final menuTextColor  = isDark ? Colors.white : const Color(0xFF1A1D23);
    final menuTrailColor = isDark ? Colors.white24 : Colors.black26;
    final logoutBG      = isDark ? const Color(0xFF1B2544) : const Color(0xFFEEF2FF);

    return Scaffold(
      backgroundColor: bgColor,
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
          : SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(35),
                      boxShadow: isDark
                          ? []
                          : [const BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, 4))],
                    ),
                    child: Column(
                      children: [
                        _buildProfileHeader(vm, titleColor, subtitleColor, isDark),
                        const SizedBox(height: 25),
                        _buildUpgradeCard(context, vm, isDark),
                        const SizedBox(height: 25),
                        _buildMenuSection(context, vm, menuTextColor, menuTrailColor, subtitleColor, themeManager, isDark),
                        const SizedBox(height: 30),
                        _buildLogoutButton(context, vm, logoutBG, titleColor),
                      ],
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
    );
  }

  // ── Profile Header ──────────────────────────────────────────────────────────
  Widget _buildProfileHeader(
    ProfileViewModel vm,
    Color titleColor,
    Color subtitleColor,
    bool isDark,
  ) {
    final Color planColor = switch (vm.planKey) {
      'trial'     => Colors.blue,
      'elite'     => Colors.purple,
      'royal'     => Colors.orange,
      'unlimited' => Colors.green,
      _           => Colors.grey,
    };

    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 55,
              backgroundColor: Colors.white10,
              backgroundImage: _selectedImage != null
                  ? FileImage(File(_selectedImage!.path)) as ImageProvider
                  : NetworkImage(vm.profileImage),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                onTap: _isUploading ? null : () => _showImagePickerSheet(isDark),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? const Color(0xFF0A1633) : Colors.white,
                      width: 2,
                    ),
                  ),
                  child: _isUploading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.edit, color: Colors.white, size: 14),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Text(
          'Hey, ${vm.name}!',
          style: TextStyle(color: titleColor, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        if (vm.email.isNotEmpty)
          Text(vm.email, style: TextStyle(color: subtitleColor, fontSize: 13)),
        const SizedBox(height: 10),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: planColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: planColor.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    vm.planKey == 'none' ? Icons.lock_outline : Icons.workspace_premium,
                    color: planColor,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    vm.planName,
                    style: TextStyle(color: planColor, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            if (vm.timeLeft.isNotEmpty && vm.planKey != 'unlimited') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                ),
                child: Text(
                  vm.timeLeft,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
            if (vm.planKey == 'unlimited') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.withOpacity(0.5)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.all_inclusive, color: Colors.green, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'Never expires',
                      style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ── Edit Profile Bottom Sheet ───────────────────────────────────────────────
  void _showEditProfileSheet(BuildContext context, ProfileViewModel vm, bool isDark) {
    final nameController   = TextEditingController(text: vm.name);
    final emailController  = TextEditingController(text: vm.email);
    final phoneController  = TextEditingController();
    File? pickedImage;
    bool isSaving = false;

    final sheetBG   = isDark ? const Color(0xFF0A1633) : Colors.white;
    final inputBG   = isDark ? const Color(0xFF1A2550) : const Color(0xFFF5F7FF);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final hintColor = isDark ? Colors.white38 : Colors.black38;
    final labelColor = isDark ? Colors.white60 : Colors.black54;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              top: 24,
              left: 24,
              right: 24,
            ),
            decoration: BoxDecoration(
              color: sheetBG,
              borderRadius: const BorderRadius.only(
                topLeft:  Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Edit Profile',
                      style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: hintColor),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ── Avatar picker with camera/gallery ─────────────────────────
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      showModalBottomSheet(
                        context: ctx,
                        backgroundColor: isDark ? const Color(0xFF0A1633) : Colors.white,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (_) => SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.camera),
                                  title: const Text('Open Camera'),
                                  onTap: () async {
                                    Navigator.pop(ctx);
                                    final hasPermission = await _requestPermission(Permission.camera);
                                    if (!hasPermission) return;
                                    final photo = await _imagePicker.pickImage(
                                      source: ImageSource.camera,
                                      imageQuality: 80,
                                    );
                                    if (photo != null) {
                                      setSheetState(() => pickedImage = File(photo.path));
                                    }
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.browse_gallery),
                                  title: const Text('Open Gallery'),
                                  onTap: () async {
                                    Navigator.pop(ctx);
                                    final image = await _imagePicker.pickImage(
                                      source: ImageSource.gallery,
                                      maxWidth: 512,
                                      maxHeight: 512,
                                      imageQuality: 80,
                                    );
                                    if (image != null) {
                                      setSheetState(() => pickedImage = File(image.path));
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 45,
                          backgroundColor: Colors.white10,
                          backgroundImage: pickedImage != null
                              ? FileImage(pickedImage!) as ImageProvider
                              : NetworkImage(vm.profileImage),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Color(0xFF6366F1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                _inputField(
                  controller: nameController,
                  label: 'Full Name',
                  icon: Icons.person_outline,
                  bgColor: inputBG,
                  textColor: textColor,
                  hintColor: hintColor,
                  labelColor: labelColor,
                ),
                const SizedBox(height: 14),
                _inputField(
                  controller: emailController,
                  label: 'Email Address',
                  icon: Icons.email_outlined,
                  bgColor: inputBG,
                  textColor: textColor,
                  hintColor: hintColor,
                  labelColor: labelColor,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 14),
                _inputField(
                  controller: phoneController,
                  label: 'Phone Number',
                  icon: Icons.phone_outlined,
                  bgColor: inputBG,
                  textColor: textColor,
                  hintColor: hintColor,
                  labelColor: labelColor,
                  keyboardType: TextInputType.phone,
                  hint: '+977 98XXXXXXXX',
                ),
                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            setSheetState(() => isSaving = true);
                            await _saveProfile(
                              context: context,
                              ctx: ctx,
                              vm: vm,
                              name: nameController.text.trim(),
                              email: emailController.text.trim(),
                              phone: phoneController.text.trim(),
                              image: pickedImage,
                            );
                            setSheetState(() => isSaving = false);
                          },
                    child: isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            'Save Changes',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Input field helper ──────────────────────────────────────────────────────
  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color bgColor,
    required Color textColor,
    required Color hintColor,
    required Color labelColor,
    TextInputType keyboardType = TextInputType.text,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: labelColor, fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: TextStyle(color: textColor, fontSize: 15),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: hintColor, size: 20),
              hintText: hint ?? 'Enter $label',
              hintStyle: TextStyle(color: hintColor, fontSize: 14),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  // ── Save profile ────────────────────────────────────────────────────────────
  Future<void> _saveProfile({
    required BuildContext context,
    required BuildContext ctx,
    required ProfileViewModel vm,
    required String name,
    required String email,
    required String phone,
    File? image,
  }) async {
    try {
      final token = await TokenService.getToken();
      if (token == null) return;

      final uri     = Uri.parse('${ApiConfig.baseUrl}/api/auth/profile/update');
      final request = http.MultipartRequest('PATCH', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['name']  = name
        ..fields['email'] = email
        ..fields['phone'] = phone;

      if (image != null) {
        request.files.add(await http.MultipartFile.fromPath('profileImage', image.path));
      }

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (!context.mounted) return;

      if (response.statusCode == 200) {
        await context.read<ProfileViewModel>().loadUserData();
        Navigator.pop(ctx);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Colors.green),
        );
      } else {
        final err = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err['message'] ?? 'Update failed'), backgroundColor: Colors.redAccent),
        );
      }
    } catch (e) {
      debugPrint('Profile update error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Network error. Please try again.'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  // ── Upgrade card ────────────────────────────────────────────────────────────
  Widget _buildUpgradeCard(BuildContext context, ProfileViewModel vm, bool isDark) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PremiumPage(userEmail: vm.email)),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFEEF2FF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF00D2FF), Color(0xFF3A7BD5)]),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vm.planKey == 'none' ? "Upgrade Your Plan" : "Manage Your Plan",
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF1A1D23),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    vm.planKey == 'none' ? "Unlock premium features" : "View or change your subscription",
                    style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: isDark ? Colors.white38 : Colors.black26, size: 14),
          ],
        ),
      ),
    );
  }

  // ── Menu section ────────────────────────────────────────────────────────────
  Widget _buildMenuSection(
    BuildContext context,
    ProfileViewModel vm,
    Color textColor,
    Color trailColor,
    Color subtitleColor,
    AppThemeManager themeManager,
    bool isDark,
  ) {
    return Column(
      children: [
        _menuItem(Icons.person_outline, "Personal Details", Colors.blueAccent, textColor, trailColor, () {
          _showEditProfileSheet(context, vm, isDark);
        }),
        _menuItem(Icons.workspace_premium_outlined, "Choose a Plan", Colors.blue, textColor, trailColor, () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => PremiumPage(userEmail: vm.email)));
        }),
        _menuItem(Icons.notifications_active_outlined, "Notifications", Colors.orangeAccent, textColor, trailColor, () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()));
        }),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(isDark ? Icons.dark_mode : Icons.light_mode, color: Colors.cyan),
          title: Text("Theme", style: TextStyle(color: textColor, fontSize: 16)),
          subtitle: Text(
            isDark ? "Dark mode" : "Light mode",
            style: TextStyle(color: subtitleColor, fontSize: 12),
          ),
          trailing: Switch(
            value: !isDark,
            activeColor: const Color(0xFF6366F1),
            onChanged: (_) => themeManager.toggleTheme(),
            thumbIcon: WidgetStateProperty.resolveWith(
              (states) => Icon(isDark ? Icons.dark_mode : Icons.light_mode, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _menuItem(IconData icon, String title, Color iconColor, Color textColor, Color trailColor, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconColor),
      title: Text(title, style: TextStyle(color: textColor, fontSize: 16)),
      trailing: Icon(Icons.arrow_forward_ios, color: trailColor, size: 14),
      contentPadding: EdgeInsets.zero,
    );
  }

  // ── Logout button ────────────────────────────────────────────────────────────
  Widget _buildLogoutButton(BuildContext context, ProfileViewModel vm, Color bgColor, Color textColor) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 0,
        ),
        onPressed: () => _confirmLogout(context, vm),
        child: Text("Logout", style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  void _confirmLogout(BuildContext context, ProfileViewModel vm) {
    final isDark = context.read<AppThemeManager>().isDark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF0A1633) : Colors.white,
        title: Text("Logout", style: TextStyle(color: isDark ? Colors.white : Colors.black)),
        content: Text("Confirm logout from Spensr?", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              await TokenService.clear();
              context.read<ProfileViewModel>().clearProfile();
              context.read<TransactionService>().clearData();
              context.read<GetTransactionViewModel>().clearTransactions();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                  (r) => false,
                );
              }
            },
            child: const Text("Logout", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}