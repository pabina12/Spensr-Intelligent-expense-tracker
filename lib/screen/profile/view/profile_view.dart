import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:spensr/screen/profile/view/Notification_screen.dart';
import 'package:spensr/screen/profile/viewmodel/notification_viewmodel.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/services/currency_service.dart';
import 'package:spensr/services/token_service.dart';
import 'package:spensr/screen/profile/viewmodel/profile_viewmodel.dart';
import 'package:spensr/screen/authentication/view/login_page.dart';
import 'package:spensr/screen/subscription/view/premium_page.dart';
import 'package:spensr/services/transaction_service.dart';
import 'package:spensr/theme/app_theme_manager.dart';
import 'package:spensr/screen/home/budget/view/budget_management_screen.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:spensr/config/api_config.dart';
import 'package:spensr/screen/report/view/export_screen.dart';

class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<ProfileViewModel>().loadUserData());
  }
Widget _buildAvatar({required String imageUrl, required String name, double radius = 55}) {
  final colors = [
    Colors.indigo, Colors.teal, Colors.deepOrange,
    Colors.purple, Colors.green, Colors.blue, Colors.pink,
  ];
  final color = colors[(name.isNotEmpty ? name.codeUnitAt(0) : 0) % colors.length];
  final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';

  if (imageUrl.isNotEmpty) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.white10,
      backgroundImage: NetworkImage(imageUrl),
    );
  }

  return CircleAvatar(
    radius: radius,
    backgroundColor: color,
    child: Text(
      letter,
      style: TextStyle(
        color: Colors.white,
        fontSize: radius * 0.8,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}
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

  Future<void> _uploadProfilePicture(File imageFile) async {
    setState(() => _isUploading = true);
    try {
      final token = await TokenService.getToken();
      if (token == null) return;

      final uri = Uri.parse(ApiConfig.uploadProfilePicture);
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(
          await http.MultipartFile.fromPath('profileImage', imageFile.path),
        );

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newImageUrl = data['data']['profileImage'] as String;
        context.read<ProfileViewModel>().updateProfileImage(newImageUrl);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture updated!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        final err = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err['message'] ?? 'Upload failed'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      debugPrint('Upload error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Network error. Please try again.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _pickFromCamera() async {
    final hasPermission = await _requestPermission(Permission.camera);
    if (!hasPermission) return;
    final XFile? photo = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    if (photo != null) await _uploadProfilePicture(File(photo.path));
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (image != null) await _uploadProfilePicture(File(image.path));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to access gallery. Please try using the camera instead.',
            ),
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

  Future<bool> _updateProfile({required String name}) async {
    try {
      final token = await TokenService.getToken();
      if (token == null) return false;

      final uri = Uri.parse(ApiConfig.updateProfile);
      final response = await http.patch(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'name': name}),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          context.read<ProfileViewModel>().updateName(name);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
        return true;
      } else {
        final err = jsonDecode(response.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(err['message'] ?? 'Update failed'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      debugPrint('Update profile error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Network error. Please try again.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final themeManager = context.watch<AppThemeManager>();
    final isDark = themeManager.isDark;

    final bgColor = isDark ? const Color(0xFF071126) : const Color(0xFFF0F4FF);
    final cardColor = isDark ? const Color(0xFF0A1633) : Colors.white;
    final titleColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final subtitleColor = isDark ? Colors.white38 : Colors.black38;
    final menuTextColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final menuTrailColor = isDark ? Colors.white24 : Colors.black26;
    final logoutBG = isDark ? const Color(0xFF1B2544) : const Color(0xFFEEF2FF);

    return Scaffold(
      backgroundColor: bgColor,
      body: vm.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.blueAccent),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(
                      vertical: 30,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(35),
                      boxShadow: isDark
                          ? []
                          : [
                              const BoxShadow(
                                color: Colors.black12,
                                blurRadius: 20,
                                offset: Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Column(
                      children: [
                        _buildProfileHeader(
                          vm,
                          titleColor,
                          subtitleColor,
                          isDark,
                        ),
                        const SizedBox(height: 25),
                        _buildUpgradeCard(context, vm, isDark),
                        const SizedBox(height: 25),
                        _buildMenuSection(
                          context,
                          vm,
                          menuTextColor,
                          menuTrailColor,
                          subtitleColor,
                          themeManager,
                          isDark,
                        ),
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

  ImageProvider _profileImageProvider(String url) {
    if (url.startsWith('http') || url.startsWith('https')) {
      return NetworkImage(url);
    }
    return const AssetImage('assets/images/logo.png');
  }

  Widget _buildProfileHeader(
    ProfileViewModel vm,
    Color titleColor,
    Color subtitleColor,
    bool isDark,
  ) {
    final Color planColor = switch (vm.planKey) {
      'trial' => Colors.blue,
      'elite' => Colors.purple,
      'royal' => Colors.orange,
      'unlimited' => Colors.green,
      _ => Colors.grey,
    };

    return Column(
      children: [
        Stack(
          children: [
            _buildAvatar(imageUrl: vm.profileImage, name: vm.name),
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                onTap: _isUploading
                    ? null
                    : () => _showImagePickerSheet(isDark),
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
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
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
          style: TextStyle(
            color: titleColor,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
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
                    vm.planKey == 'none'
                        ? Icons.lock_outline
                        : Icons.workspace_premium,
                    color: planColor,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    vm.planName,
                    style: TextStyle(
                      color: planColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            if (vm.timeLeft.isNotEmpty && vm.planKey != 'unlimited') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                ),
                child: Text(
                  vm.timeLeft,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            if (vm.planKey == 'unlimited') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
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
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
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

  void _showEditProfileSheet(
    BuildContext context,
    ProfileViewModel vm,
    bool isDark,
  ) {
    final nameController = TextEditingController(text: vm.name);

    final sheetBG = isDark ? const Color(0xFF0A1633) : Colors.white;
    final inputBG = isDark ? const Color(0xFF1A2550) : const Color(0xFFF5F7FF);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1D23);
    final hintColor = isDark ? Colors.white38 : Colors.black38;
    final labelColor = isDark ? Colors.white60 : Colors.black54;
    final disabledBG = isDark
        ? const Color(0xFF111D3A)
        : const Color(0xFFECEFF8);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        bool isSaving = false;

        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  decoration: BoxDecoration(
                    color: sheetBG,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(28),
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
                            style: TextStyle(
                              color: textColor,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, color: hintColor),
                            onPressed: () => Navigator.pop(sheetCtx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: _buildAvatar(imageUrl: vm.profileImage, name: vm.name, radius: 40),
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Email Address',
                            style: TextStyle(
                              color: labelColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            decoration: BoxDecoration(
                              color: disabledBG,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              controller: TextEditingController(text: vm.email),
                              enabled: false,
                              style: TextStyle(color: hintColor, fontSize: 15),
                              decoration: InputDecoration(
                                prefixIcon: Icon(
                                  Icons.email_outlined,
                                  color: hintColor,
                                  size: 20,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4, left: 4),
                            child: Text(
                              'Email cannot be changed',
                              style: TextStyle(color: hintColor, fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6366F1),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final name = nameController.text.trim();
                                  if (name.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Name cannot be empty'),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                    return;
                                  }
                                  setSheetState(() => isSaving = true);
                                  final success = await _updateProfile(
                                    name: name,
                                  );
                                  if (success && sheetCtx.mounted) {
                                    Navigator.pop(sheetCtx);
                                  } else {
                                    setSheetState(() => isSaving = false);
                                  }
                                },
                          child: isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Save Changes',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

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
        Text(
          label,
          style: TextStyle(
            color: labelColor,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
          ),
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

  Widget _buildUpgradeCard(
    BuildContext context,
    ProfileViewModel vm,
    bool isDark,
  ) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PremiumPage(userEmail: vm.email)),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : const Color(0xFFEEF2FF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF00D2FF), Color(0xFF3A7BD5)],
                ),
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
                    vm.planKey == 'none'
                        ? "Upgrade Your Plan"
                        : "Manage Your Plan",
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF1A1D23),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    vm.planKey == 'none'
                        ? "Unlock premium features"
                        : "View or change your subscription",
                    style: TextStyle(
                      color: isDark ? Colors.white38 : Colors.black38,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: isDark ? Colors.white38 : Colors.black26,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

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
        _menuItem(
          Icons.person_outline,
          "Personal Details",
          Colors.blueAccent,
          textColor,
          trailColor,
          () {
            _showEditProfileSheet(context, vm, isDark);
          },
        ),
        _menuItem(
          Icons.currency_exchange,
          "Currency",
          Colors.tealAccent,
          textColor,
          trailColor,
          () {
            _showCurrencySheet(context, isDark);
          },
        ),
        _menuItem(
          Icons.savings_outlined,
          "Budget Limits",
          Colors.greenAccent,
          textColor,
          trailColor,
          () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BudgetManagementScreen(email: vm.email),
              ),
            );
          },
        ),
        _menuItem(
          Icons.download_outlined,
          "Export Data",
          Colors.purpleAccent,
          textColor,
          trailColor,
          () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ExportScreen(userEmail: vm.email),
              ),
            );
          },
        ),
        Consumer<NotificationViewModel>(
          builder: (_, notifVm, __) => ListTile(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationScreen()),
            ),
            leading: const Icon(
              Icons.notifications_active_outlined,
              color: Colors.orangeAccent,
            ),
            title: Text(
              "Notifications",
              style: TextStyle(color: textColor, fontSize: 16),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (notifVm.unreadCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      notifVm.unreadCount > 9 ? '9+' : '${notifVm.unreadCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_ios, color: trailColor, size: 14),
              ],
            ),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            isDark ? Icons.dark_mode : Icons.light_mode,
            color: Colors.cyan,
          ),
          title: Text(
            "Theme",
            style: TextStyle(color: textColor, fontSize: 16),
          ),
          subtitle: Text(
            isDark ? "Dark mode" : "Light mode",
            style: TextStyle(color: subtitleColor, fontSize: 12),
          ),
          trailing: Switch(
            value: !isDark,
            activeColor: const Color(0xFF6366F1),
            onChanged: (_) => themeManager.toggleTheme(),
            thumbIcon: WidgetStateProperty.resolveWith(
              (states) => Icon(
                isDark ? Icons.dark_mode : Icons.light_mode,
                size: 14,
                color: Colors.white,
              ),
            ),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.light_mode, color: Colors.amber),
          title: Text(
            "Auto Light Mode",
            style: TextStyle(color: textColor, fontSize: 16),
          ),
          subtitle: Text(
            themeManager.autoLight
                ? "Adjusts based on ambient light"
                : "Manual theme control",
            style: TextStyle(color: subtitleColor, fontSize: 12),
          ),
          trailing: Switch(
            value: themeManager.autoLight,
            activeColor: const Color(0xFF6366F1),
            onChanged: (_) => themeManager.toggleAutoLight(),
          ),
        ),
      ],
    );
  }

  Widget _menuItem(
    IconData icon,
    String title,
    Color iconColor,
    Color textColor,
    Color trailColor,
    VoidCallback onTap,
  ) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconColor),
      title: Text(title, style: TextStyle(color: textColor, fontSize: 16)),
      trailing: Icon(Icons.arrow_forward_ios, color: trailColor, size: 14),
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildLogoutButton(
    BuildContext context,
    ProfileViewModel vm,
    Color bgColor,
    Color textColor,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 0,
        ),
        onPressed: () => _confirmLogout(context, vm),
        child: Text(
          "Logout",
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  void _showCurrencySheet(BuildContext context, bool isDark) {
    final currencies = CurrencyProvider.supportedCurrencies;
    final current = context.read<CurrencyProvider>().code;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF161B30) : Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final maxHeight = MediaQuery.of(ctx).size.height * 0.75;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'Select Currency',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: currencies.length,
                    itemBuilder: (_, i) {
                      final c = currencies[i];
                      final isSelected = c['code'] == current;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF6366F1).withOpacity(0.15)
                                : (isDark ? Colors.white10 : Colors.black12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            c['symbol']!,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: isSelected
                                  ? const Color(0xFF6366F1)
                                  : (isDark ? Colors.white : Colors.black),
                            ),
                          ),
                        ),
                        title: Text(
                          c['name']!,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          c['code']!,
                          style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.black38,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: Color(0xFF6366F1),
                              )
                            : null,
                        onTap: () async {
                          await context.read<CurrencyProvider>().setCurrency(c);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmLogout(BuildContext context, ProfileViewModel vm) {
    final isDark = context.read<AppThemeManager>().isDark;
    final notifVm = context.read<NotificationViewModel>();
    final txService = context.read<TransactionService>();
    final txVm = context.read<GetTransactionViewModel>();
    final profileVm = context.read<ProfileViewModel>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF0A1633) : Colors.white,
        title: Text(
          "Logout",
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
        ),
        content: Text(
          "Confirm logout from Spensr?",
          style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              await TokenService.clear();
              profileVm.clearProfile();
              txService.clearData();
              txVm.clearTransactions();
              notifVm.clearNotifications();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                  (r) => false,
                );
              }
            },
            child: const Text(
              "Logout",
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }
}