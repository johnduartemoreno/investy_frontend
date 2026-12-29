import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/presentation/widgets/custom_card.dart';
import '../../../../core/presentation/widgets/responsive_center.dart';
import '../../../../l10n/app_localizations.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../broker/presentation/providers/broker_provider.dart';
import '../../dashboard/presentation/screens/dashboard_screen.dart'
    show displayCurrencyProvider;
import '../../kyc/presentation/providers/kyc_provider.dart';
import '../../risk_profile/presentation/providers/risk_provider.dart';
import 'providers/avatar_upload_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
      ),
      body: SingleChildScrollView(
        child: ResponsiveCenter(
          padding: const EdgeInsets.all(AppDimens.spacingL),
          child: Column(
            children: [
              _buildProfileSection(context, ref, l10n),
              const SizedBox(height: AppDimens.spacingXL),
              _buildSettingsSection(context, ref, l10n),
              const SizedBox(height: AppDimens.spacingXL),
              _buildAboutSection(context, l10n),
              const SizedBox(height: AppDimens.spacingXL),
              _buildLogoutButton(context, ref, l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileSection(
      BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.value;
    final avatarUrl = ref.watch(displayAvatarUrlProvider);
    final uploadState = ref.watch(avatarUploadProvider);

    return CustomCard(
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _pickAndUploadAvatar(context, ref),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                      ? NetworkImage(avatarUrl)
                      : null,
                  child: uploadState.status == AvatarUploadStatus.loading
                      ? const CircularProgressIndicator.adaptive()
                      : (avatarUrl == null || avatarUrl.isEmpty)
                          ? Text(
                              user?.name.isNotEmpty == true
                                  ? user!.name[0].toUpperCase()
                                  : 'U',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimary,
                                      fontWeight: FontWeight.bold),
                            )
                          : null,
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.camera_alt,
                      size: 12, color: Theme.of(context).colorScheme.onPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDimens.spacingL),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? 'User',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  user?.email ?? 'email@example.com',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
                if (uploadState.status == AvatarUploadStatus.error)
                  Text(
                    l10n.commonError,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadAvatar(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null) return;
    await ref.read(avatarUploadProvider.notifier).upload(File(picked.path));
  }

  Widget _buildSettingsSection(
      BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final displayCurrency = ref.watch(displayCurrencyProvider);
    final kycAsync = ref.watch(kycStatusProvider);
    final kycStatus = kycAsync.valueOrNull;
    final kycTrailing = kycStatus == null
        ? ''
        : kycStatus.isApproved
            ? l10n.kycApprovedTitle
            : kycStatus.isSubmitted
                ? l10n.kycPendingTitle
                // Without this arm a user who needs to retry sees a blank
                // status here — the one place in the app they would look to
                // find out what happened.
                : kycStatus.isRetry
                    ? l10n.kycRetryTitle
                    : kycStatus.isRejected
                        ? l10n.kycRejectedTitle
                        : '';
    final brokerAsync = ref.watch(brokerAccountProvider);
    final brokerStatus = brokerAsync.valueOrNull;
    final brokerTrailing = brokerStatus == null
        ? ''
        : brokerStatus.isActive
            ? l10n.brokerStatusActive
            : brokerStatus.isPending
                ? l10n.brokerStatusPending
                : l10n.brokerStatusRejected;

    final riskAsync = ref.watch(riskProfileProvider);
    final riskProfile = riskAsync.valueOrNull;
    final riskTrailing = riskProfile == null
        ? l10n.riskProfileNotCompleted
        : riskProfile.isConservative
            ? l10n.riskProfileConservative
            : riskProfile.isModerate
                ? l10n.riskProfileModerate
                : l10n.riskProfileAggressive;

    return CustomCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _buildListTile(context, Icons.currency_exchange,
              l10n.settingsCurrency, displayCurrency,
              onTap: () {}),
          const Divider(height: 1),
          _buildListTile(
              context, Icons.badge_outlined, l10n.kycSettingsLabel, kycTrailing,
              onTap: () => context.push('/settings/kyc')),
          const Divider(height: 1),
          _buildListTile(context, Icons.account_balance_outlined,
              l10n.brokerSettingsLabel, brokerTrailing, onTap: () {
            final msg = brokerStatus == null
                ? l10n.brokerBannerNotActive
                : brokerStatus.isActive
                    ? l10n.brokerStatusActive
                    : brokerStatus.isPending
                        ? l10n.brokerBannerPending
                        : l10n.brokerStatusRejected;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(msg),
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusCard),
                ),
              ),
            );
          }),
          const Divider(height: 1),
          _buildListTile(context, Icons.psychology_outlined,
              l10n.riskProfileSettingsLabel, riskTrailing,
              onTap: () => context.push(riskProfile != null
                  ? '/settings/risk-profile/result'
                  : '/settings/risk-profile')),
          const Divider(height: 1),
          _buildListTile(context, Icons.notifications_outlined,
              l10n.settingsNotifications, '',
              onTap: () => context.push('/settings/notifications')),
          const Divider(height: 1),
          _buildListTile(context, Icons.notifications_active_outlined,
              l10n.alertsSettingsLabel, '',
              onTap: () => context.push('/settings/price-alerts')),
          const Divider(height: 1),
          _buildListTile(
              context, Icons.security, l10n.settingsPrivacySecurity, '',
              onTap: () => context.push('/settings/security')),
          const Divider(height: 1),
          _buildListTile(
              context, Icons.palette_outlined, l10n.settingsAppearance, '',
              onTap: () => context.push('/settings/appearance')),
        ],
      ),
    );
  }

  Widget _buildAboutSection(BuildContext context, AppLocalizations l10n) {
    return CustomCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _buildListTile(
              context, Icons.info_outline, l10n.settingsAbout, 'v1.0.0',
              onTap: () => context.push('/settings/about')),
          const Divider(height: 1),
          _buildListTile(context, Icons.help_outline, l10n.settingsHelp, '',
              onTap: () => context.push('/settings/help')),
        ],
      ),
    );
  }

  Widget _buildListTile(
      BuildContext context, IconData icon, String title, String trailing,
      {required VoidCallback onTap}) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      leading: Icon(icon, color: cs.primary, size: 22),
      title: Text(title,
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing.isNotEmpty)
            Text(trailing,
                style:
                    textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, size: 18, color: cs.onSurfaceVariant),
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildLogoutButton(
      BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          ref.read(authNotifierProvider.notifier).logout();
          context.go('/login');
        },
        icon: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
        label: Text(l10n.commonLogOut,
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(AppDimens.spacingL),
          side: BorderSide(color: Theme.of(context).colorScheme.error),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.radius)),
        ),
      ),
    );
  }
}
