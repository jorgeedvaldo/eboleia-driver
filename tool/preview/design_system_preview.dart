// Visual preview of the eBoleia Motorista design system (splash + components).
//
// Development tool only: it is not part of the app bundle. Build it with
//   flutter build web -t tool/preview/design_system_preview.dart -o build/preview
// and open build/preview/index.html (`#splash`, `#components`, `#dark`).
// Texts are illustrative labels for the components, not app data.
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/animations/splash_animation.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_availability_switch.dart';
import 'package:ride_sharing_user_app/core/widgets/app_bottom_navigation.dart';
import 'package:ride_sharing_user_app/core/widgets/app_button.dart';
import 'package:ride_sharing_user_app/core/widgets/app_card.dart';
import 'package:ride_sharing_user_app/core/widgets/app_empty_state.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';
import 'package:ride_sharing_user_app/core/widgets/app_loading.dart';
import 'package:ride_sharing_user_app/core/widgets/app_status_badge.dart';
import 'package:ride_sharing_user_app/core/widgets/app_text_field.dart';

void main() => runApp(const _PreviewApp());

class _PreviewApp extends StatelessWidget {
  const _PreviewApp();

  @override
  Widget build(BuildContext context) {
    final String fragment = Uri.base.fragment;
    final bool dark = fragment == 'dark';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: fragment == 'splash' ? const SplashAnimation() : const _Gallery(),
    );
  }
}

class _Gallery extends StatefulWidget {
  const _Gallery();

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  bool _online = true;
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    Widget title(String text) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
          child: Text(text, style: AppTypography.heading3.copyWith(color: theme.textTheme.bodyMedium?.color)),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Design System')),
      body: Stack(children: [
        ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 120), children: [
          Center(child: Image.asset(AppAssets.logo, height: 96)),
          title('Disponibilidade'),
          AppAvailabilitySwitch(
            isOnline: _online,
            onChanged: (v) => setState(() => _online = v),
            onlineTitle: 'Está online',
            offlineTitle: 'Está offline',
            onlineSubtitle: 'Está disponível para receber pedidos de viagem.',
            offlineSubtitle: 'Active para começar a receber pedidos de viagem.',
          ),
          title('Cards'),
          const AppBalanceCard(icon: AppIcons.wallet, title: 'Saldo da carteira', amount: '0,00 Kz'),
          const SizedBox(height: AppSpacing.xs),
          const IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: AppStatCard(icon: AppIcons.earnings, label: 'Ganhos totais', value: '0,00 Kz')),
            SizedBox(width: AppSpacing.xs),
            Expanded(
                child: AppStatCard(icon: AppIcons.review, accent: AppColors.warning, label: 'Avaliação', value: '0.0')),
          ])),
          const SizedBox(height: AppSpacing.xs),
          const AppCard(
              child: Column(children: [
            AppInfoRow(icon: AppIcons.car, label: 'Veículo', value: '—'),
            AppInfoRow(icon: AppIcons.card, label: 'Método de pagamento', value: '—'),
          ])),
          title('Botões'),
          AppButton(label: 'Botão primário', onPressed: () {}),
          const SizedBox(height: AppSpacing.xs),
          AppButton.secondary(label: 'Botão secundário', onPressed: () {}),
          const SizedBox(height: AppSpacing.xs),
          AppButton.outline(label: 'Contorno', onPressed: () {}),
          const SizedBox(height: AppSpacing.xs),
          Row(children: [
            Expanded(child: AppButton.destructive(label: 'Recusar', iconData: Icons.close_rounded, onPressed: () {})),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: AppButton.success(label: 'Aceitar', iconData: Icons.check_rounded, onPressed: () {})),
          ]),
          const SizedBox(height: AppSpacing.xs),
          Row(children: const [
            Expanded(child: AppButton(label: 'Desactivado', onPressed: null)),
            SizedBox(width: AppSpacing.xs),
            Expanded(child: AppButton(label: 'A carregar', onPressed: null, isLoading: true)),
          ]),
          title('Campos'),
          const AppTextField(label: 'Telemóvel', prefixIcon: AppIcons.call),
          const SizedBox(height: AppSpacing.sm),
          const AppTextField(label: 'Palavra-passe', prefixIcon: AppIcons.lock, obscure: true),
          const SizedBox(height: AppSpacing.sm),
          const AppTextField(label: 'Correio electrónico', prefixIcon: AppIcons.email, isValid: true),
          const SizedBox(height: AppSpacing.sm),
          const AppTextField(label: 'Matrícula', prefixIcon: AppIcons.car, errorText: 'Campo obrigatório'),
          const SizedBox(height: AppSpacing.sm),
          const AppTextField.money(label: 'Valor a levantar'),
          title('Estados'),
          const Wrap(spacing: 8, runSpacing: 8, children: [
            AppStatusBadge(label: 'Online', status: AppStatus.success),
            AppStatusBadge(label: 'Pendente', status: AppStatus.warning),
            AppStatusBadge(label: 'Cancelada', status: AppStatus.error),
            AppStatusBadge(label: 'Agendada', status: AppStatus.info),
            AppStatusBadge(label: 'Offline', status: AppStatus.neutral),
          ]),
          const SizedBox(height: AppSpacing.md),
          const Row(children: [
            Expanded(child: AppSkeleton.card()),
            SizedBox(width: AppSpacing.xs),
            Expanded(child: AppLoading(message: 'A carregar…')),
          ]),
          const AppEmptyState(illustration: AppAssets.emptyTrip, title: 'Nenhuma viagem encontrada'),
          title('Ícones'),
          Wrap(spacing: 16, runSpacing: 16, children: [
            for (final String icon in const [
              AppIcons.home,
              AppIcons.activity,
              AppIcons.earnings,
              AppIcons.wallet,
              AppIcons.payout,
              AppIcons.online,
              AppIcons.offline,
              AppIcons.steeringWheel,
              AppIcons.car,
              AppIcons.parcel,
              AppIcons.route,
              AppIcons.destination,
              AppIcons.driverLicense,
              AppIcons.shieldCheck,
              AppIcons.review,
              AppIcons.notification,
              AppIcons.message,
              AppIcons.support,
              AppIcons.profile,
              AppIcons.settings,
              AppIcons.acceptRide,
              AppIcons.rejectRide,
            ])
              AppIcon(icon, variant: AppIconVariant.orange),
          ]),
        ]),
        Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: AppBottomNavigation(
              currentIndex: _tab,
              onTap: (i) => setState(() => _tab = i),
              items: const [
                AppBottomNavigationItem(label: 'Início', icon: AppIcons.home),
                AppBottomNavigationItem(label: 'Actividade', icon: AppIcons.activity),
                AppBottomNavigationItem(label: 'Notificações', icon: AppIcons.notification, badgeCount: 3),
                AppBottomNavigationItem(label: 'Carteira', icon: AppIcons.wallet),
              ],
            )),
      ]),
    );
  }
}
