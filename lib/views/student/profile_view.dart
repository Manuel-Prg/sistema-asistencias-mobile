import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_scaffold.dart';
import '../../providers/auth_provider.dart';
import '../../providers/progress_bar_style_provider.dart';
import '../../providers/student_provider.dart';
import 'profile/profile_footer.dart';
import 'profile/profile_hero_card.dart';
import 'profile/profile_personal_data_card.dart';
import 'profile/profile_photo_dialog.dart';
import 'profile/profile_progress_card.dart';
import 'profile/profile_sign_out_dialog.dart';
import 'settings_view.dart';

class ProfileView extends ConsumerStatefulWidget {
  const ProfileView({super.key});

  @override
  ConsumerState<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<ProfileView> {
  late TextEditingController _nameController;
  bool _isSavingName = false;
  bool _isUpdatingPhoto = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(authProvider).profile;
    _nameController = TextEditingController(text: profile?.fullName ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleSaveName() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor ingresa un nombre válido.'),
          backgroundColor: AppColors.terracottaRule,
        ),
      );
      return;
    }

    setState(() => _isSavingName = true);
    final success = await ref
        .read(authProvider.notifier)
        .updateProfileName(newName);
    if (!mounted) return;
    setState(() => _isSavingName = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(child: Text('¡Nombre actualizado con éxito!')),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final error =
          ref.read(authProvider).errorMessage ?? 'Error al actualizar nombre.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.terracottaRule,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleDeletePhoto() async {
    setState(() => _isUpdatingPhoto = true);
    final success = await ref
        .read(authProvider.notifier)
        .updateProfileAvatar(null);
    if (!mounted) return;
    setState(() => _isUpdatingPhoto = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Foto de perfil eliminada.'
              : 'No fue posible eliminar la foto.',
        ),
        backgroundColor: success ? AppColors.primary : AppColors.terracottaRule,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authInfo = ref.watch(
      authProvider.select(
        (a) => (
          fullName: a.profile?.fullName ?? 'Estudiante',
          email: a.user?.email ?? '',
          avatarUrl: a.profile?.avatarUrl,
        ),
      ),
    );
    final studentInfo = ref.watch(
      studentProvider.select(
        (s) => (
          studentType: s.student?.studentTypeFormatted ?? 'Servicio Social',
          assignedRoom: s.currentDisplayRoom,
          requiredHours: s.student?.requiredHours ?? 480,
          accumulatedHours: s.student?.accumulatedHours ?? 0.0,
        ),
      ),
    );
    final barStyle = ref.watch(progressBarStyleProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fullName = authInfo.fullName;
    final email = authInfo.email;
    final avatarUrl = authInfo.avatarUrl;
    final studentType = studentInfo.studentType;
    final assignedRoom = studentInfo.assignedRoom;
    final requiredHours = studentInfo.requiredHours;
    final accumulatedHours = studentInfo.accumulatedHours;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return GlassScaffold(
      appBar: GlassAppBar(
        actions: [
          IconButton(
            icon: Icon(
              Icons.settings_outlined,
              color: isDark ? AppColors.darkTextPrimary : primaryColor,
              size: 22,
            ),
            tooltip: 'Configuraciones',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SettingsView())),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 130),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 2),
            child: Text(
              'Mi Perfil',
              style: TextStyle(
                fontSize: 24,
                fontFamily: AppTheme.brandFont,
                fontWeight: FontWeight.w800,
                color: primaryColor,
                letterSpacing: -0.4,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 14),
            child: Text(
              'Información de servicio social y datos de tu cuenta',
              style: TextStyle(
                fontSize: 13,
                fontFamily: AppTheme.brandFont,
                color: isDark ? const Color(0xFFC5D7DF) : AppColors.slateMuted,
              ),
            ),
          ),
          ProfileHeroCard(
            fullName: fullName,
            email: email,
            avatarUrl: avatarUrl,
            studentType: studentType,
            assignedRoom: assignedRoom,
            isUpdatingPhoto: _isUpdatingPhoto,
            onUploadPhoto: () => ProfilePhotoDialog.show(
              context,
              ref,
              currentAvatarUrl: avatarUrl,
              onStartUpdate: () => setState(() => _isUpdatingPhoto = true),
              onFinishUpdate: () {
                if (mounted) setState(() => _isUpdatingPhoto = false);
              },
            ),
            onDeletePhoto: _handleDeletePhoto,
          ),
          const SizedBox(height: 16),
          ProfileProgressCard(
            accumulatedHours: accumulatedHours,
            requiredHours: requiredHours,
            barStyle: barStyle,
          ),
          const SizedBox(height: 16),
          ProfilePersonalDataCard(
            nameController: _nameController,
            isSavingName: _isSavingName,
            onSaveName: _handleSaveName,
          ),
          const SizedBox(height: 24),
          ProfileFooter(
            onSignOut: () => ProfileSignOutDialog.show(context, ref),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
