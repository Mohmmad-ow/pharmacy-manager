import 'package:material_ui/material_ui.dart';

import '../../domain/users/users.dart';
import '../common/common.dart';
import '../l10n/app_localizations.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

String roleText(AppLocalizations l, Role r) =>
    r == Role.owner ? l.roleOwner : l.roleClerk;

/// "Who is working?" with roles on (F12): pick a user, enter their PIN.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onSignedIn});

  final ValueChanged<AppUser> onSignedIn;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  List<AppUser> _users = const [];
  AppUser? _picked;
  final _pin = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final u = await context.services.users.users();
    if (!mounted) return;
    setState(() {
      _users = u;
      if (u.length == 1) _picked = u.single;
    });
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final u = _picked;
    if (u == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await context.services.users.signIn(u.id, _pin.text);
    if (!mounted) return;
    if (ok == null) {
      setState(() {
        _busy = false;
        _error = context.l10n.wrongPin;
        _pin.clear();
      });
      return;
    }
    widget.onSignedIn(ok);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.local_pharmacy,
                    size: 40,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.whoIsWorking,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final u in _users)
                        ChoiceChip(
                          key: Key('user-${u.id}'),
                          avatar: Icon(
                            u.isOwner ? Icons.verified_user : Icons.person,
                            size: 18,
                          ),
                          label: Text(u.name),
                          selected: _picked?.id == u.id,
                          onSelected: (_) => setState(() {
                            _picked = u;
                            _error = null;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_picked != null) ...[
                    Text(
                      l.enterPin(_picked!.name),
                      style: TextStyle(color: t.text2),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('pin-input'),
                      controller: _pin,
                      autofocus: true,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 24, letterSpacing: 8),
                      decoration: InputDecoration(errorText: _error),
                      onSubmitted: (_) => _signIn(),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('sign-in'),
                      onPressed: _busy ? null : _signIn,
                      child: Text(l.signIn),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Users and roles on the settings screen (owner only).
class UsersCard extends StatefulWidget {
  const UsersCard({super.key, required this.onRolesChanged});

  /// Called after roles are switched on or off.
  final VoidCallback onRolesChanged;

  @override
  State<UsersCard> createState() => _UsersCardState();
}

class _UsersCardState extends State<UsersCard> {
  bool? _on;
  List<AppUser> _users = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final u = context.services.users;
    final on = await u.rolesEnabled();
    final list = await u.users(includeInactive: true);
    if (mounted) {
      setState(() {
        _on = on;
        _users = list;
      });
    }
  }

  Future<void> _enable() async {
    final r = await showDialog<({String name, String pin})>(
      context: context,
      builder: (_) => const _UserDialog(owner: true),
    );
    if (r == null || !mounted) return;
    final s = context.services;
    final owner = await s.users.enableRoles(ownerName: r.name, ownerPin: r.pin);
    s.currentUser.value = owner;
    await _load();
    widget.onRolesChanged();
  }

  Future<void> _disable() async {
    final l = context.l10n;
    final ok = await confirm(
      context,
      message: l.disableRolesConfirm,
      confirmLabel: l.disableRoles,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final s = context.services;
    await s.users.disableRoles(userId: s.userId);
    s.currentUser.value = AppUser.soleOwner;
    await _load();
    widget.onRolesChanged();
  }

  Future<void> _add() async {
    final r = await showDialog<({String name, String pin})>(
      context: context,
      builder: (_) => const _UserDialog(owner: false),
    );
    if (r == null || !mounted) return;
    final s = context.services;
    await s.users.addUser(r.name, Role.clerk, r.pin, userId: s.userId);
    await _load();
  }

  Future<void> _changePin(AppUser u) async {
    final r = await showDialog<({String name, String pin})>(
      context: context,
      builder: (_) => _UserDialog(owner: u.isOwner, existing: u),
    );
    if (r == null || !mounted) return;
    final s = context.services;
    await s.users.setPin(u.id, r.pin, userId: s.userId);
    if (mounted) context.toast(context.l10n.saved);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    final on = _on;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: const Icon(Icons.manage_accounts_outlined),
            title: Text(l.usersRoles),
            subtitle: on == false ? Text(l.rolesOffHint) : null,
            trailing: on == null
                ? null
                : on
                ? TextButton(
                    key: const Key('disable-roles'),
                    onPressed: _disable,
                    child: Text(l.disableRoles),
                  )
                : FilledButton.tonal(
                    key: const Key('enable-roles'),
                    onPressed: _enable,
                    child: Text(l.enableRoles),
                  ),
          ),
          if (on == true) ...[
            for (final u in _users)
              ListTile(
                key: Key('user-row-${u.id}'),
                leading: Icon(u.isOwner ? Icons.verified_user : Icons.person),
                title: Text(u.name),
                subtitle: Text(
                  [roleText(l, u.role), if (!u.active) l.inactive].join(' · '),
                  style: TextStyle(color: u.active ? t.text2 : t.text3),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l.changePin,
                      icon: const Icon(Icons.password),
                      onPressed: () => _changePin(u),
                    ),
                    if (!u.isOwner)
                      TextButton(
                        onPressed: () async {
                          final s = context.services;
                          await s.users.setActive(
                            u.id,
                            !u.active,
                            userId: s.userId,
                          );
                          await _load();
                        },
                        child: Text(u.active ? l.deactivate : l.activate),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  key: const Key('add-user'),
                  onPressed: _add,
                  icon: const Icon(Icons.person_add_alt),
                  label: Text(l.addUser),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Name and PIN (twice). With [existing], only the PIN is asked for.
class _UserDialog extends StatefulWidget {
  const _UserDialog({required this.owner, this.existing});

  final bool owner;
  final AppUser? existing;

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  final _name = TextEditingController();
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _pin, _pin2]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final l = context.l10n;
    final name = widget.existing?.name ?? _name.text.trim();
    String? e;
    if (name.isEmpty) {
      e = l.problemName;
    } else if (!validPin(_pin.text)) {
      e = l.pinHint;
    } else if (_pin.text != _pin2.text) {
      e = l.pinMismatch;
    }
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    Navigator.pop(context, (name: name, pin: _pin.text));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    Widget pin(TextEditingController c, String label, Key key) => TextField(
      key: key,
      controller: c,
      obscureText: true,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, helperText: l.pinHint),
    );
    return AlertDialog(
      title: Text(
        widget.existing != null
            ? l.changePin
            : (widget.owner ? l.enableRoles : l.addUser),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.existing == null) ...[
              TextField(
                key: const Key('user-name'),
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: widget.owner ? l.ownerName : l.name,
                ),
              ),
              const SizedBox(height: 12),
            ],
            pin(_pin, l.pin, const Key('user-pin')),
            const SizedBox(height: 12),
            pin(_pin2, l.pinRepeat, const Key('user-pin2')),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: t.danger)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('user-save'),
          onPressed: _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
