import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_background.dart';
import '../common/touch_feedback.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';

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
    final theme = Theme.of(context);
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (vm.account.isSignedIn)
              _buildSignedInBody(context, strings, theme, vm)
            else
              _buildGuestForm(context, strings, theme, vm),
          ],
        ),
      ),
    );
  }

  Widget _buildSignedInBody(
    BuildContext context,
    AppStrings strings,
    ThemeData theme,
    AccountViewModel vm,
  ) {
    final syncLabel = switch (vm.syncStatus) {
      SyncStatus.synced => strings.text('syncUpToDate'),
      SyncStatus.pending => strings.text('syncFailed'),
      SyncStatus.offline => strings.text('syncOffline'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.text('accountSignedInAs', {
                    'username': vm.account.username,
                  }),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  strings.text('settingsAccountBody'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Chip(label: Text(syncLabel)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            key: ScreenKeys.accountSyncNowButton,
            onPressed: context.tapped(
              vm.isBusy ? null : () => unawaited(vm.syncNow()),
            ),
            icon: const Icon(Icons.sync),
            label: Text(strings.text('accountSyncNow')),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: OutlinedButton(
            key: ScreenKeys.accountSignOutButton,
            onPressed: context.tapped(
              vm.isBusy ? null : () => unawaited(_signOut()),
            ),
            child: Text(strings.text('accountSignOut')),
          ),
        ),
      ],
    );
  }

  Widget _buildGuestForm(
    BuildContext context,
    AppStrings strings,
    ThemeData theme,
    AccountViewModel vm,
  ) {
    final colors = theme.colorScheme;
    final passwordCount = _passwordController.text.length;
    final showPasswordHint =
        vm.isCreatingAccount || vm.passwordErrorKey != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.text('accountWhy'),
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: false,
              label: Text(
                strings.text('accountSignIn'),
                key: ScreenKeys.accountSignInTab,
              ),
            ),
            ButtonSegment(
              value: true,
              label: Text(
                strings.text('accountCreate'),
                key: ScreenKeys.accountCreateTab,
              ),
            ),
          ],
          selected: {vm.isCreatingAccount},
          onSelectionChanged: context.chosen(
            (picked) => vm.selectMode(createAccount: picked.first),
          ),
        ),
        const SizedBox(height: 20),
        if (vm.generalErrorKey case final key?) ...[
          Card(
            color: colors.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.warning_amber, color: colors.onErrorContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.text(key),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (vm.isCreatingAccount) ...[
          TextField(
            key: ScreenKeys.accountUsernameField,
            controller: _usernameController,
            enabled: !vm.isBusy,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: strings.text('accountDisplayName'),
              prefixIcon: const Icon(Icons.person_outline),
              border: const OutlineInputBorder(),
              helperText: strings.text('accountUsernameInvalid'),
              errorText: vm.usernameErrorKey == null
                  ? null
                  : strings.text(vm.usernameErrorKey!),
            ),
          ),
          const SizedBox(height: 16),
        ],
        TextField(
          key: ScreenKeys.accountEmailField,
          controller: _emailController,
          enabled: !vm.isBusy,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: strings.text('accountEmail'),
            prefixIcon: const Icon(Icons.mail_outline),
            border: const OutlineInputBorder(),
            errorText: vm.emailErrorKey == null
                ? null
                : strings.text(vm.emailErrorKey!),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: ScreenKeys.accountPasswordField,
          controller: _passwordController,
          enabled: !vm.isBusy,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => unawaited(_submit()),
          decoration: InputDecoration(
            labelText: strings.text('accountPassword'),
            prefixIcon: const Icon(Icons.key_outlined),
            suffixIcon: IconButton(
              tooltip: strings.text('accountShowPassword'),
              onPressed: context.tapped(
                () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              icon: Icon(
                _obscurePassword ? Icons.visibility : Icons.visibility_off,
              ),
            ),
            border: const OutlineInputBorder(),
            helperText: showPasswordHint
                ? strings.text('accountPasswordLength', {
                    'count': passwordCount,
                  })
                : null,
            helperMaxLines: 2,
            errorText: vm.passwordErrorKey == null
                ? null
                : strings.text(vm.passwordErrorKey!, {'count': passwordCount}),
            errorMaxLines: 2,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: FilledButton(
            key: ScreenKeys.accountSubmitButton,
            onPressed: context.tapped(
              vm.isBusy ? null : () => unawaited(_submit()),
            ),
            child: vm.isBusy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    strings.text(
                      vm.isCreatingAccount ? 'accountCreate' : 'accountSignIn',
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: OutlinedButton(
            key: ScreenKeys.accountGuestButton,
            onPressed: context.tapped(
              vm.isBusy ? null : () => Navigator.of(context).pop(),
            ),
            child: Text(strings.text('accountContinueGuest')),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          strings.text('accountMergeNote'),
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
