import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_background.dart';
import '../common/onix/onix_buttons.dart';
import '../common/onix/onix_icons.dart';
import '../common/onix/row_card.dart';
import '../common/onix/segmented_selector.dart';
import '../common/touch_feedback.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'account_field.dart';
import 'account_rosette.dart';

/// Account screen: sign in, create account, or manage the active session
/// (FR-11, FR-12, NFR-06, NFR-07, mockups 20 and 21).
///
/// All validation and API interaction lives in [AccountViewModel] (layer 3) so
/// this widget stays purely presentational.
class AccountScreen extends StatefulWidget {
  /// Creates the screen backed by [viewModel].
  const AccountScreen({required this.viewModel, this.onSignedIn, super.key});

  /// The layer-3 view model driving account actions.
  final AccountViewModel viewModel;

  /// Optional callback invoked after sign-in, registration, or sign-out so
  /// calling screens can refresh their data.
  final VoidCallback? onSignedIn;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_redraw);
    unawaited(widget.viewModel.load());
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_redraw);
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _submit() async {
    final vm = widget.viewModel;
    final ok = vm.isCreatingAccount
        ? await vm.submitRegister(
            _emailController.text,
            _usernameController.text,
            _passwordController.text,
          )
        : await vm.submitSignIn(
            _emailController.text,
            _passwordController.text,
          );
    if (ok && mounted) {
      _passwordController.clear();
      widget.onSignedIn?.call();
      Navigator.of(context).pop();
    }
  }

  Future<void> _signOut() async {
    await widget.viewModel.submitSignOut();
    widget.onSignedIn?.call();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final vm = widget.viewModel;

    return OnixScaffold(
      key: ScreenKeys.account,
      appBar: AppBar(
        leading: IconButton(
          tooltip: strings.text('actionClose'),
          onPressed: context.tapped(() => Navigator.of(context).pop()),
          icon: const Icon(Icons.close),
        ),
        title: Text(strings.text('accountTitle')),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 20,
              ),
              child: vm.account.isSignedIn
                  ? _buildSignedInBody(strings, vm)
                  : _buildGuestForm(strings, vm),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSignedInBody(AppStrings strings, AccountViewModel vm) {
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    final syncLabel = vm.isBusy
        ? strings.text('syncSyncing')
        : switch (vm.syncStatus) {
            SyncStatus.synced => strings.text('syncUpToDate'),
            SyncStatus.pending => strings.text('syncFailed'),
            SyncStatus.offline => strings.text('syncOffline'),
          };
    final saved = vm.syncStatus == SyncStatus.synced;
    final name = vm.account.username;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        const SizedBox.shrink(),
        Column(
          children: [
            AccountRosette(
              radius: 44,
              initial: name.isEmpty ? '' : name.characters.first.toUpperCase(),
              full: true,
              dim: !saved,
              chasing: vm.isBusy,
            ),
            const SizedBox(height: 10),
            Text(
              strings.text('accountSignedInAs', {'username': ''}).trim(),
              textAlign: TextAlign.center,
              style: OnixType.body.copyWith(color: muted),
            ),
            Text(
              name,
              textAlign: TextAlign.center,
              style: OnixType.brand.copyWith(color: colors.color('text')),
            ),
            const SizedBox(height: 6),
            Text(
              strings.text('settingsAccountBody'),
              textAlign: TextAlign.center,
              style: OnixType.body.copyWith(color: muted),
            ),
          ],
        ),
        Column(
          spacing: 8,
          children: [
            Semantics(
              liveRegion: true,
              child: OnixRowCard([
                OnixRow(
                  title: syncLabel,
                  leading: StrokeIcon(
                    vm.isBusy
                        ? OnixIcons.syncing
                        : saved
                        ? OnixIcons.syncOk
                        : OnixIcons.syncOff,
                    size: 20,
                    color: muted,
                  ),
                ),
              ]),
            ),
            const SizedBox.shrink(),
            OnixButton(
              key: ScreenKeys.accountSyncNowButton,
              label: strings.text('accountSyncNow'),
              onPressed: vm.isBusy ? null : () => unawaited(vm.syncNow()),
            ),
            OnixButton(
              key: ScreenKeys.accountSignOutButton,
              label: strings.text('accountSignOut'),
              kind: OnixButtonKind.secondary,
              onPressed: vm.isBusy ? null : () => unawaited(_signOut()),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGuestForm(AppStrings strings, AccountViewModel vm) {
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    final danger = colors.color('danger');
    final passwordCount = _passwordController.text.length;
    final creating = vm.isCreatingAccount;
    String error(String? key, [Map<String, Object>? args]) =>
        key == null ? '' : strings.text(key, args ?? const {});

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Center(child: AccountRosette(radius: creating ? 22 : 30)),
        Text(
          strings.text('accountWhy'),
          textAlign: TextAlign.center,
          style: OnixType.body.copyWith(color: muted),
        ),
        SegmentedSelector<bool>(
          selected: creating,
          onSelected: (create) => vm.selectMode(createAccount: create),
          segments: [
            (
              value: false,
              label: strings.text('accountSignIn'),
              icon: const [],
              key: ScreenKeys.accountSignInTab,
            ),
            (
              value: true,
              label: strings.text('accountCreate'),
              icon: const [],
              key: ScreenKeys.accountCreateTab,
            ),
          ],
        ),
        if (vm.generalErrorKey case final key?)
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: danger.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: danger),
              ),
              child: Row(
                spacing: 12,
                children: [
                  StrokeIcon(OnixIcons.warn, size: 20, color: danger),
                  Expanded(
                    child: Text(
                      strings.text(key),
                      style: OnixType.body.copyWith(
                        color: colors.color('text'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (creating)
          AccountField(
            fieldKey: ScreenKeys.accountUsernameField,
            label: strings.text('accountDisplayName'),
            icon: OnixIcons.account,
            controller: _usernameController,
            enabled: !vm.isBusy,
            textInputAction: TextInputAction.next,
            hint: strings.text('accountUsernameInvalid'),
            error: error(vm.usernameErrorKey),
          ),
        AccountField(
          fieldKey: ScreenKeys.accountEmailField,
          label: strings.text('accountEmail'),
          icon: OnixIcons.mail,
          controller: _emailController,
          enabled: !vm.isBusy,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          error: error(vm.emailErrorKey),
        ),
        AccountField(
          fieldKey: ScreenKeys.accountPasswordField,
          label: strings.text('accountPassword'),
          icon: OnixIcons.lock,
          controller: _passwordController,
          enabled: !vm.isBusy,
          obscured: _obscurePassword,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => unawaited(_submit()),
          hint: creating
              ? strings.text('accountPasswordLength', {'count': passwordCount})
              : '',
          error: error(vm.passwordErrorKey, {'count': passwordCount}),
          suffix: IconButton(
            key: ScreenKeys.accountShowPassword,
            tooltip: strings.text('accountShowPassword'),
            onPressed: context.tapped(
              () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            icon: StrokeIcon(
              _obscurePassword ? OnixIcons.eye : OnixIcons.eyeOff,
              size: 20,
              color: muted,
            ),
          ),
        ),
        OnixButton(
          key: ScreenKeys.accountSubmitButton,
          label: strings.text(creating ? 'accountCreate' : 'accountSignIn'),
          busy: vm.isBusy,
          onPressed: () => unawaited(_submit()),
        ),
        OnixButton(
          key: ScreenKeys.accountGuestButton,
          label: strings.text('accountContinueGuest'),
          kind: OnixButtonKind.secondary,
          onPressed: vm.isBusy ? null : () => Navigator.of(context).pop(),
        ),
        Text(
          strings.text('accountMergeNote'),
          textAlign: TextAlign.center,
          style: OnixType.rowDetail.copyWith(color: muted),
        ),
      ],
    );
  }
}
