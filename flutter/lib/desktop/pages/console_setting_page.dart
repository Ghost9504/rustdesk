part of 'desktop_setting_page.dart';

// The "Console" settings tab: sign-in, who may connect to this device, and the look
// of the app, on one page with large rows and switches instead of check-box lists.
//
// This file is a `part` of desktop_setting_page.dart so it shares that file's imports.
// Every class here is prefixed `_Con` to stay clear of the names already used there.

const double _kConMaxWidth = 720;
const Color _kConOk = Color(0xFF3ECF6E);
const Color _kConWarn = Color(0xFFE8B339);

bool _conDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color _conPanel(BuildContext c) =>
    _conDark(c) ? const Color(0xFF151B23) : Colors.white;
Color _conLine(BuildContext c) =>
    _conDark(c) ? const Color(0xFF263140) : const Color(0xFFDFE5EC);
Color _conMute(BuildContext c) =>
    _conDark(c) ? const Color(0xFF8B9AAD) : const Color(0xFF637185);

class _ConSection extends StatelessWidget {
  final String title;
  final List<Widget> rows;
  const _ConSection({Key? key, required this.title, required this.rows})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final line = _conLine(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 8, left: 2),
          child: Text(
            translate(title),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: _conPanel(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: line),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 1, color: line),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: rows[i],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ConRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const _ConRow({Key? key, required this.title, this.subtitle, this.trailing})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                translate(title),
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              if (subtitle != null && subtitle!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    subtitle!,
                    style: TextStyle(fontSize: 12, color: _conMute(context)),
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

class _ConPill extends StatelessWidget {
  final String label;
  final Color color;
  const _ConPill({Key? key, required this.label, required this.color})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}

class _ConButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool danger;
  final bool primary;
  const _ConButton(
      {Key? key,
      required this.label,
      required this.onTap,
      this.danger = false,
      this.primary = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bad = const Color(0xFFFF6B63);
    final fg = primary
        ? Colors.white
        : (danger ? bad : Theme.of(context).textTheme.bodyMedium?.color);
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: primary ? MyTheme.accent : null,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
                color: primary
                    ? MyTheme.accent
                    : (danger ? bad.withOpacity(0.5) : _conLine(context))),
          ),
          child: Text(
            translate(label),
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: fg),
          ),
        ),
      ),
    );
  }
}

class _ConSegmented extends StatelessWidget {
  final List<String> values;
  final List<String> labels;
  final String value;
  final ValueChanged<String>? onChanged;
  const _ConSegmented(
      {Key? key,
      required this.values,
      required this.labels,
      required this.value,
      required this.onChanged})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onChanged == null ? 0.5 : 1,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _conLine(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < values.length; i++)
              InkWell(
                onTap: onChanged == null ? null : () => onChanged!(values[i]),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                  decoration: BoxDecoration(
                    color: values[i] == value ? MyTheme.accent : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    translate(labels[i]),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: values[i] == value
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color:
                          values[i] == value ? Colors.white : _conMute(context),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// One on/off option. `forced` shows a fixed value and locks the switch (used when the
// access level is Full or View only, which overrides the individual switches).
class _ConToggle extends StatefulWidget {
  final String label;
  final String optionKey;
  final bool? forced;
  const _ConToggle(
      {Key? key, required this.label, required this.optionKey, this.forced})
      : super(key: key);

  @override
  State<_ConToggle> createState() => _ConToggleState();
}

class _ConToggleState extends State<_ConToggle> {
  @override
  Widget build(BuildContext context) {
    final locked = widget.forced != null || isOptionFixed(widget.optionKey);
    final value = widget.forced ?? mainGetBoolOptionSync(widget.optionKey);
    return _ConRow(
      title: widget.label,
      trailing: Switch(
        value: value,
        onChanged: locked
            ? null
            : (v) async {
                await mainSetBoolOption(widget.optionKey, v);
                if (mounted) setState(() {});
              },
      ),
    );
  }
}

class _ConsoleSettings extends StatefulWidget {
  const _ConsoleSettings({Key? key}) : super(key: key);

  @override
  State<_ConsoleSettings> createState() => _ConsoleSettingsState();
}

class _ConsoleSettingsState extends State<_ConsoleSettings>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scroll = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String get _apiServer => bind.mainGetOptionSync(key: 'api-server').trim();

  String get _approveMode => bind.mainGetOptionSync(key: kOptionApproveMode);

  String get _accessMode {
    final m = bind.mainGetOptionSync(key: kOptionAccessMode);
    return (m == 'full' || m == 'view') ? m : defaultOptionAccessMode;
  }

  Widget _consoleSection() {
    final api = _apiServer;
    final hasApi = api.isNotEmpty;
    final isWebUrl = api.startsWith('http://') || api.startsWith('https://');
    return _ConSection(title: 'Console', rows: [
      Obx(() {
        final signedIn = gFFI.userModel.userName.value.isNotEmpty;
        return _ConRow(
          title: 'Console server',
          subtitle: hasApi ? api : translate('Not set'),
          trailing: _ConPill(
            label: signedIn ? translate('Signed in') : translate('Not signed in'),
            color: signedIn ? _kConOk : _kConWarn,
          ),
        );
      }),
      Obx(() {
        final signedIn = gFFI.userModel.userName.value.isNotEmpty;
        return _ConRow(
          title: signedIn
              ? '${translate('Signed in as')} ${gFFI.userModel.displayNameOrUserName}'
              : 'Sign in',
          subtitle: signedIn
              ? translate('This account proves who you are when you connect')
              : translate('Sign in so the console knows who is connecting'),
          trailing: signedIn
              ? _ConButton(
                  label: 'Logout',
                  danger: true,
                  onTap: () => logOutConfirmDialog())
              : _ConButton(
                  label: 'Login',
                  primary: true,
                  onTap: hasApi ? () => loginDialog() : null),
        );
      }),
      if (hasApi && isWebUrl)
        _ConRow(
          title: 'Dashboard',
          subtitle: translate('Devices, sessions and activity in your browser'),
          trailing: _ConButton(
              label: 'Open', onTap: () => launchUrlString(api)),
        ),
      if (!hasApi && !bind.isDisableSettings())
        _ConRow(
          title: 'Console server',
          subtitle: translate('Set the address in Network settings'),
          trailing: _ConButton(
              label: 'Network',
              onTap: () =>
                  DesktopSettingPage.switch2page(SettingsTabKey.network)),
        ),
    ]);
  }

  Widget _incomingSection() {
    final mode = _accessMode;
    final bool? forced = mode == 'full' ? true : (mode == 'view' ? false : null);
    final accessFixed = isOptionFixed(kOptionAccessMode);
    final approveFixed = isOptionFixed(kOptionApproveMode);
    return _ConSection(title: 'Incoming sessions', rows: [
      _ConRow(
        title: 'Ask before each session',
        subtitle:
            translate('Show an approval popup for every incoming connection'),
        trailing: _ConSegmented(
          values: const ['click', 'password', ''],
          labels: const ['Ask me', 'Password', 'Both'],
          value: _approveMode == 'click' || _approveMode == 'password'
              ? _approveMode
              : '',
          onChanged: approveFixed
              ? null
              : (v) async {
                  await gFFI.serverModel.setApproveMode(v);
                  if (mounted) setState(() {});
                },
        ),
      ),
      _ConRow(
        title: 'Access level',
        subtitle: translate('Full and Screen Share override the switches below'),
        trailing: _ConSegmented(
          values: [defaultOptionAccessMode, 'full', 'view'],
          labels: const ['Custom', 'Full', 'View only'],
          value: mode,
          onChanged: accessFixed
              ? null
              : (v) async {
                  await bind.mainSetOption(key: kOptionAccessMode, value: v);
                  if (mounted) setState(() {});
                },
        ),
      ),
      _ConToggle(
          key: ValueKey('kb$mode'),
          label: 'Keyboard and mouse',
          optionKey: kOptionEnableKeyboard,
          forced: forced),
      _ConToggle(
          key: ValueKey('cb$mode'),
          label: 'Clipboard',
          optionKey: kOptionEnableClipboard,
          forced: forced),
      _ConToggle(
          key: ValueKey('ft$mode'),
          label: 'File transfer',
          optionKey: kOptionEnableFileTransfer,
          forced: forced),
      _ConToggle(
          key: ValueKey('au$mode'),
          label: 'Audio',
          optionKey: kOptionEnableAudio,
          forced: forced),
    ]);
  }

  Widget _appearanceSection() {
    final current = MyTheme.getThemeModePreference().toShortString();
    final fixed = isOptionFixed(kCommConfKeyTheme);
    final idServer = bind.mainGetOptionSync(key: 'custom-rendezvous-server');
    final relay = bind.mainGetOptionSync(key: 'relay-server');
    final locked = bind.isDisableSettings() ||
        isOptionFixed('custom-rendezvous-server') ||
        bind.mainGetBuildinOption(key: kOptionHideServerSetting) == 'Y';
    final serverText = idServer.isEmpty
        ? translate('Default')
        : (relay.isEmpty || relay == idServer ? idServer : '$idServer · $relay');
    return _ConSection(title: 'Appearance and server', rows: [
      _ConRow(
        title: 'Screen previews',
        subtitle:
            'Keeps the last screen of each device you connect to, on this computer only',
        trailing: Switch(
          value: PeerThumbnails.instance.enabled,
          onChanged: (v) async {
            await bind.mainSetLocalOption(
                key: kOptionPeerThumbnails, value: v ? 'Y' : 'N');
            if (!v) await PeerThumbnails.instance.removeAll();
            PeerThumbnails.instance.version.value++;
            if (mounted) setState(() {});
          },
        ),
      ),
      _ConRow(
        title: 'Theme',
        trailing: _ConSegmented(
          values: const ['light', 'dark', 'system'],
          labels: const ['Light', 'Dark', 'System'],
          value: current,
          onChanged: fixed
              ? null
              : (v) async {
                  await MyTheme.changeDarkMode(MyTheme.themeModeFromString(v));
                  if (mounted) setState(() {});
                },
        ),
      ),
      _ConRow(
        title: 'ID / relay server',
        subtitle: serverText,
        trailing: locked
            ? Text(translate('Locked by your administrator'),
                style: TextStyle(fontSize: 12, color: _conMute(context)))
            : _ConButton(
                label: 'Change',
                onTap: () =>
                    DesktopSettingPage.switch2page(SettingsTabKey.network)),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 28),
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kConMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(translate('Console'),
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  translate(
                      'Sign-in, who may connect to this device, and how it looks.'),
                  style: TextStyle(fontSize: 13, color: _conMute(context)),
                ),
                _consoleSection(),
                _incomingSection(),
                _appearanceSection(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
