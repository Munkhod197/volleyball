import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart' show MobileScannerPlatform;
import 'package:url_launcher/url_launcher.dart';

import 'attendance_qr.dart';
import 'athletic_schedule.dart';
import 'athletic_theme.dart';
import 'club_api.dart';
import 'club_browser_location.dart'
    if (dart.library.js_interop) 'club_browser_location_web.dart';
import 'club_conversation.dart';
import 'club_details.dart';
import 'club_profile_edit.dart';
import 'club_program.dart';
import 'club_showcase.dart';
import 'club_splash.dart';
import 'club_welcome.dart';
import 'player_overview.dart';

void main() {
  if (kIsWeb) {
    MobileScannerPlatform.instance.setBarcodeLibraryScriptUrl(
      'vendor/zxing/0.21.3.min.js',
    );
  }
  final webLoginCode = consumeWebLoginCode();
  runApp(MyApp(api: ClubApi(), webLoginCode: webLoginCode));
}

class MyApp extends StatefulWidget {
  const MyApp({required this.api, this.webLoginCode, super.key});
  final ClubApi api;
  final String? webLoginCode;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'UB Volleyball Club',
    debugShowCheckedModeBanner: false,
    theme: AthleticTheme.build(Brightness.light),
    darkTheme: AthleticTheme.build(Brightness.dark),
    themeMode: _themeMode,
    themeAnimationDuration:
        WidgetsBinding
            .instance
            .platformDispatcher
            .accessibilityFeatures
            .disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180),
    home: ClubHome(
      api: widget.api,
      webLoginCode: widget.webLoginCode,
      changeTheme: (brightness) => setState(() {
        _themeMode = brightness == Brightness.dark
            ? ThemeMode.light
            : ThemeMode.dark;
      }),
    ),
  );
}

class ClubHome extends StatefulWidget {
  const ClubHome({
    required this.api,
    this.changeTheme,
    this.webLoginCode,
    super.key,
  });
  final ClubApi api;
  final ValueChanged<Brightness>? changeTheme;
  final String? webLoginCode;

  @override
  State<ClubHome> createState() => _ClubHomeState();
}

class _ClubHomeState extends State<ClubHome> {
  final _cancel = CancelToken();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _conversationSearch = TextEditingController();
  final _scroll = ScrollController();
  Map<String, dynamic>? _account;
  Map<String, dynamic>? _lastCheckIn;
  Uint8List? _avatar;
  PlayerOverview? _overview;
  List<dynamic> _items = [];
  List<Map<String, dynamic>> _progressMonths = const [];
  String? _error;
  String? _listing;
  String? _listingTitle;
  bool _busy = true;
  bool _restoringSession = true;
  bool _splashComplete = false;
  bool _register = false;
  bool _welcomeStarted = false;
  String _registrationRole = 'player';
  bool _showPassword = false;
  bool _showConfirmation = false;
  bool _profileOpen = false;
  String _conversationQuery = '';
  String? _groupFilter;
  String? _coachFilter;
  DateTime? _scheduleDay;
  final _scheduleGroups = <String>{};
  final _scheduleCoaches = <String>{};
  int _tab = 0;
  int _page = 1;
  int _lastPage = 1;
  int _unreadNotifications = 0;
  VoidCallback? _detailBack;
  int? _detailTab;

  @override
  void initState() {
    super.initState();
    _register = kIsWeb && Uri.base.queryParameters['register'] == '1';
    _welcomeStarted = _register;
    _restoreSession(webCode: widget.webLoginCode);
  }

  Future<void> _restoreSession({String? webCode}) async {
    await _run(() async {
      _account = await _restoreAccount(webCode);
      if (_account == null && !_welcomeStarted) {
        _welcomeStarted = await widget.api.hasSeenWelcome();
      }
      await _restoreAvatar();
      if (_account?['role'] == 'player') await _fetchOverview();
    });
    if (mounted) setState(() => _restoringSession = false);
  }

  void _startWelcome() {
    setState(() => _welcomeStarted = true);
    unawaited(widget.api.markWelcomeSeen());
  }

  Future<Map<String, dynamic>?> _restoreAccount(String? webCode) async {
    if (webCode == null) return widget.api.restore(_cancel);

    try {
      return await widget.api.redeemWebLogin(webCode, _cancel);
    } on DioException catch (error) {
      if (error.response?.statusCode != 422) rethrow;
      final savedAccount = await widget.api.restore(_cancel);
      if (savedAccount == null) rethrow;
      return savedAccount;
    }
  }

  @override
  void dispose() {
    _cancel.cancel();
    _scroll.dispose();
    for (final controller in [
      _email,
      _password,
      _confirmation,
      _name,
      _code,
      _conversationSearch,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) return;
      if (error.response?.statusCode == 401) {
        _clearSession();
      }
      final body = error.response?.data;
      _error = body is Map && body['message'] is String
          ? body['message'] as String
          : 'Сервертэй холбогдож чадсангүй.';
    } on StateError catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Хүсэлтийг гүйцэтгэхэд алдаа гарлаа.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load(
    String endpoint,
    int page, {
    String? title,
    int? tab,
    bool detail = false,
  }) => _run(() async {
    final changed = _listing != endpoint;
    final previous = detail ? _captureBack() : null;
    await _fetchPage(endpoint, page, title: title);
    if (detail || tab != null) {
      _detailBack = previous;
      _detailTab = detail && _account != null ? _tab : null;
    }
    if (changed) {
      _scheduleDay = null;
      _groupFilter = null;
      _coachFilter = null;
      _scheduleGroups.clear();
      _scheduleCoaches.clear();
      _conversationQuery = '';
      if (mounted) _conversationSearch.clear();
    }
    if (_isSchedule) _collectScheduleOptions();
    _profileOpen = false;
    if (tab != null) _tab = tab;
  });

  Future<void> _fetchOverview() async {
    final result =
        await widget.api.request('GET', '/dashboard', _cancel)
            as Map<String, dynamic>;
    _overview = PlayerOverview.fromJson(result);
    _unreadNotifications = result['unread_notifications'] as int? ?? 0;
  }

  Future<void> _fetchPage(
    String endpoint,
    int page, {
    String? title,
    Map<String, String>? filters,
  }) async {
    final query =
        filters ??
        (_listing == endpoint && _isSchedule
            ? _scheduleFilters(_scheduleDay, _groupFilter, _coachFilter)
            : const <String, String>{});
    final address = query.isEmpty
        ? endpoint
        : Uri(path: endpoint, queryParameters: query).toString();
    final result =
        await widget.api.request('GET', address, _cancel, page: page)
            as Map<String, dynamic>;
    _items = result['data'] as List;
    if (endpoint == '/player-progress') {
      _progressMonths = (result['monthly'] as List? ?? const [])
          .cast<Map<String, dynamic>>();
    }
    if (endpoint == '/notifications') {
      _unreadNotifications = result['unread_count'] as int? ?? 0;
    }
    _listing = endpoint;
    _listingTitle = title ?? _listingTitle;
    _page = result['current_page'] as int;
    _lastPage = result['last_page'] as int;
    if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    if (_restoringSession ||
        (!_splashComplete && !MediaQuery.disableAnimationsOf(context))) {
      return ClubSplash(
        onRevealFinished: () => setState(() => _splashComplete = true),
      );
    }
    final account = _account;
    final colors = Theme.of(context).colorScheme;
    if (account == null && _listing == null) {
      return Scaffold(
        backgroundColor: AthleticTheme.courtNavy,
        body: ClubWelcome(
          controller: _scroll,
          form: _authenticationForm(context),
          registering: _register,
          showIntro:
              !_busy &&
              !_welcomeStarted &&
              widget.api.configured &&
              !widget.api.hasSession &&
              _error == null,
          onStart: _startWelcome,
          links: [
            _publicLink('Мэдээ', '/announcements', Icons.newspaper_outlined),
            _publicLink(
              'Салбар',
              '/branches',
              Icons.place_outlined,
              title: 'Салбарууд',
            ),
            _publicLink(
              'Багш нар',
              '/coaches',
              Icons.groups_outlined,
              title: 'Дасгалжуулагчид',
            ),
          ],
          onThemeChange: widget.changeTheme == null
              ? null
              : () => widget.changeTheme!(colors.brightness),
        ),
      );
    }
    final wide =
        account != null &&
        MediaQuery.sizeOf(context).width >= AthleticTheme.desktop;
    final title = _listingTitleForView;
    final canGoBack =
        _tab == 5 || (_listing != null && (!_isSectionRoot || !wide));
    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: ListView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            wide ? ClubSpace.xl : ClubSpace.lg,
            ClubSpace.lg,
            wide ? ClubSpace.xl : ClubSpace.lg,
            ClubSpace.xl,
          ),
          children: [
            if (_busy && _listing == null && !_profileOpen && _tab != 5)
              const ClubSkeleton(rows: 1),
            if (_busy && _listing != null && _items.isNotEmpty)
              const ClubSkeleton(rows: 1),
            if (_error != null) ...[
              _statusMessage(context, _error!),
              const SizedBox(height: ClubSpace.md),
            ],
            if (_listing != null)
              ..._listingContent(context)
            else if (account != null && _profileOpen)
              ..._profileContent(context, account)
            else if (_tab == 5)
              ..._attendanceContent(context)
            else if (_tab == 2)
              ..._clubContent(context)
            else if (account != null)
              ..._homeContent(context, account, wide: wide),
          ],
        ),
      ),
    );

    return PopScope<void>(
      canPop: _listing == null && _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_busy) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: canGoBack
              ? IconButton(
                  tooltip: _detailBack == null ? 'Нүүр хуудас' : 'Буцах',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _busy ? null : _back,
                )
              : null,
          title: wide || title == null
              ? const Row(
                  children: [
                    ClubMark(),
                    SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'UB Volleyball Club',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                )
              : Text(title, overflow: TextOverflow.ellipsis),
          actions: [
            if (_listing != null)
              IconButton(
                tooltip: 'Шинэчлэх',
                icon: const Icon(Icons.refresh),
                onPressed: _busy ? null : () => _load(_listing!, _page),
              ),
            if (widget.changeTheme != null && (wide || account == null))
              ClubThemeButton(
                onPressed: () => widget.changeTheme!(colors.brightness),
              ),

            if (account != null && title == null)
              IconButton(
                tooltip: 'Миний профайл',
                onPressed: _busy ? null : _openProfile,
                icon: CircleAvatar(
                  radius: 14,
                  backgroundColor: const Color(0xff244766),
                  foregroundColor: Colors.white,
                  foregroundImage: _avatarImage,
                  child: Text(_initial(account['name'] as String)),
                ),
              ),
            const SizedBox(width: 6),
          ],
        ),
        bottomNavigationBar: account == null || wide
            ? null
            : AthleticNav(
                index: _navIndex,
                onSelect: _navigate,
                unreadCount: _unreadNotifications,
                enabled: !_busy,
              ),
        body: SafeArea(
          top: false,
          bottom: account == null || wide,
          child: wide
              ? Row(
                  children: [
                    AthleticNav(
                      index: _navIndex,
                      onSelect: _navigate,
                      unreadCount: _unreadNotifications,
                      enabled: !_busy,
                      rail: true,
                    ),
                    Expanded(child: content),
                  ],
                )
              : content,
        ),
      ),
    );
  }

  String? get _listingTitleForView => _listing != null
      ? _listingTitle
      : _profileOpen
      ? 'Профайл'
      : switch (_tab) {
          2 => 'Клуб',
          5 => 'Ирц',
          _ => null,
        };

  bool get _isSectionRoot => switch (_tab) {
    1 =>
      _listing == '/coach/sessions' ||
          _listing == '/training-sessions' ||
          _listing == '/parent/players',
    3 => _listing == '/notifications',
    _ => false,
  };

  int? get _navIndex {
    final index = _listing == null || _isSectionRoot ? _tab : _detailTab;
    return index == 5 ? 0 : index;
  }

  Widget _statusMessage(BuildContext context, String message) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.all(ClubSpace.md),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 20,
                color: theme.colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _authenticationForm(BuildContext context) {
    final theme = AthleticTheme.build(Brightness.dark);
    final colors = theme.colorScheme;
    final message =
        _error ??
        (widget.api.configured ? null : 'Серверийн хаяг тохируулаагүй байна.');

    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          fillColor: const Color(0xff142e46),
          prefixIconColor: colors.onSurfaceVariant,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _register ? 'Клубт бүртгүүлэх' : 'Тавтай морил',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: ClubSpace.sm),
            Text(
              _register
                  ? 'Тамирчин эсвэл эцэг эхийн бүртгэл үүсгэнэ үү.'
                  : 'Клубын бүртгэлээрээ нэвтэрнэ үү.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AthleticTheme.heroText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: ClubSpace.xl),
            if (message != null) ...[
              _statusMessage(context, message),
              const SizedBox(height: ClubSpace.md),
            ],
            if (widget.api.hasSession && _account == null) ...[
              FilledButton.icon(
                onPressed: _busy ? null : _restoreSession,
                icon: const Icon(Icons.refresh),
                label: const Text('Дахин шалгах'),
              ),
              TextButton(
                onPressed: _busy ? null : _signOut,
                child: const Text('Гарах'),
              ),
            ] else ...[
              if (_register) ...[
                Text('Бүртгэлийн төрөл', style: theme.textTheme.labelMedium),
                const SizedBox(height: ClubSpace.xs),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'player', label: Text('Тамирчин')),
                    ButtonSegment(value: 'parent', label: Text('Эцэг эх')),
                  ],
                  selected: {_registrationRole},
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size(0, ClubSpace.touch),
                    padding: const EdgeInsets.symmetric(
                      horizontal: ClubSpace.sm,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ClubRadius.md),
                    ),
                    side: BorderSide(color: colors.outline),
                    selectedBackgroundColor: colors.primaryContainer,
                    selectedForegroundColor: colors.onPrimaryContainer,
                  ),
                  onSelectionChanged: _busy
                      ? null
                      : (roles) =>
                            setState(() => _registrationRole = roles.single),
                ),
                const SizedBox(height: ClubSpace.md),
                _field(_name, 'Нэр', icon: Icons.person_outline),
              ],
              _field(
                _email,
                'И-мэйл',
                icon: Icons.mail_outline,
                type: TextInputType.emailAddress,
              ),
              _field(
                _password,
                'Нууц үг',
                icon: Icons.lock_outline,
                secret: true,
              ),
              if (_register)
                _field(
                  _confirmation,
                  'Нууц үгээ давтана уу',
                  icon: Icons.lock_outline,
                  secret: true,
                ),
              StadiumButton(
                onPressed: _busy || !widget.api.configured
                    ? null
                    : _authenticate,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Түр хүлээнэ үү',
                        ),
                      )
                    : Text(_register ? 'Бүртгүүлэх' : 'Нэвтрэх'),
              ),
              const SizedBox(height: 6),
              if (!_register)
                TextButton(
                  onPressed: _busy ? null : _forgotPassword,
                  child: const Text('Нууц үг мартсан'),
                ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () {
                        FocusScope.of(context).unfocus();
                        setState(() {
                          _register = !_register;
                          _error = null;
                        });
                        _scrollTop();
                      },
                child: Text(_register ? 'Нэвтрэх' : 'Шинээр бүртгүүлэх'),
              ),

              if (kIsWeb && !_register)
                TextButton(
                  onPressed: _busy || !widget.api.configured
                      ? null
                      : _openStaffLogin,
                  child: const Text('Админ хэсэг'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openStaffLogin() async {
    if (!await launchUrl(widget.api.webLoginUrl, webOnlyWindowName: '_self') &&
        mounted) {
      setState(() => _error = 'Нэвтрэх хуудсыг нээж чадсангүй.');
    }
  }

  Future<void> _authenticate() => _run(() async {
    _account = await widget.api.authenticate(
      {
        'email': _email.text.trim(),
        'password': _password.text,
        if (_register) 'password_confirmation': _confirmation.text,
        if (_register) 'name': _name.text.trim(),
        if (_register) 'role': _registrationRole,
      },
      _cancel,
      register: _register,
    );
    unawaited(widget.api.markWelcomeSeen());
    _password.clear();
    _confirmation.clear();
    _listing = null;
    _tab = 0;
    _scrollTop();
    await _restoreAvatar();
    if (_account?['role'] == 'player') {
      await _fetchOverview();
      if (_register) {
        final previous = _captureBack();
        await _fetchPage('/group-enrollments', 1, title: 'Бүлэг сонгох');
        _detailBack = previous;
        _detailTab = 0;
      }
    }
  });

  Future<void> _restoreAvatar() async {
    _avatar = _account?['avatar_version'] == null
        ? null
        : await widget.api.loadAvatar(_cancel);
  }

  ImageProvider<Object>? get _avatarImage {
    final avatar = _avatar;
    return avatar == null ? null : MemoryImage(avatar);
  }

  Future<void> _forgotPassword() async {
    final form = GlobalKey<FormState>();
    var address = _email.text.trim();
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Нууц үг сэргээх'),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: address,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'И-мэйл'),
            onChanged: (value) => address = value.trim(),
            validator: (value) =>
                (value ?? '').contains('@') ? null : 'И-мэйлээ оруулна уу.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, address);
              }
            },
            child: const Text('Холбоос илгээх'),
          ),
        ],
      ),
    );
    if (!mounted || email == null) return;
    await _run(() async {
      await widget.api.request(
        'POST',
        '/auth/forgot-password',
        _cancel,
        data: {'email': email},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Сэргээх холбоосыг и-мэйлээр шалгана уу.'),
          ),
        );
      }
    });
  }

  String _initial(String name) =>
      name.trim().isEmpty ? '•' : name.trim().characters.first.toUpperCase();

  List<Widget> _homeContent(
    BuildContext context,
    Map<String, dynamic> account, {
    required bool wide,
  }) {
    final player = account['role'] == 'player';
    final shortcuts = _quickActions(account);
    final news = ClubAction(
      label: 'Клубын мэдээ',
      icon: Icons.newspaper_outlined,
      onTap: _busy
          ? null
          : () =>
                _load('/announcements', 1, title: 'Клубын мэдээ', detail: true),
    );
    final tournaments = ClubAction(
      label: 'Тэмцээн',
      icon: Icons.emoji_events_outlined,
      onTap: _busy
          ? null
          : () => _load('/tournaments', 1, title: 'Тэмцээн', detail: true),
    );
    final nextTraining = _overview?.next;
    final enrollment = ClubAction(
      label: 'Бүлэгт элсэх',
      icon: Icons.group_add_outlined,
      onTap: _busy ? null : _openGroupEnrollment,
    );
    final overview = PlayerOverviewCard(
      overview: _overview,
      onBooking: _busy || nextTraining == null
          ? null
          : () => _openTraining(nextTraining),
      onSchedule: _busy ? null : _openSchedule,
      onMemberships: _busy ? null : _openMembership,
      onInvoices: _busy
          ? null
          : () => _load('/invoices', 1, title: 'Нэхэмжлэл', detail: true),
      onRefresh: _busy ? null : () => _run(_fetchOverview),
    );
    return [
      _identity(account),
      const SizedBox(height: ClubSpace.md),
      if (player) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: _busy ? null : _openAttendance,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('QR бүртгэл'),
          ),
        ),
        const SizedBox(height: ClubSpace.lg),
      ],
      if (player && wide)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: overview),
            const SizedBox(width: ClubSpace.xl),
            Expanded(
              flex: 5,
              child: Column(
                children: [
                  if (_overview?.groups.isEmpty == true) ...[
                    enrollment,
                    const SizedBox(height: ClubSpace.sm),
                  ],
                  shortcuts,
                  const SizedBox(height: ClubSpace.sm),
                  news,
                  const SizedBox(height: ClubSpace.sm),
                  tournaments,
                ],
              ),
            ),
          ],
        )
      else ...[
        if (player) ...[
          overview,
          const SizedBox(height: ClubSpace.md),
          if (_overview?.groups.isEmpty == true) ...[
            enrollment,
            const SizedBox(height: ClubSpace.md),
          ],
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(ClubRadius.xl),
          ),
          child: Padding(
            padding: const EdgeInsets.all(ClubSpace.sm),
            child: shortcuts,
          ),
        ),
        const SizedBox(height: ClubSpace.md),
        news,
        const SizedBox(height: ClubSpace.sm),
        tournaments,
      ],
      const SizedBox(height: ClubSpace.lg),
      ClubReveal(
        child: ClubHomeBanner(
          wide: wide,
          onOpen: _busy ? null : () => _navigate(2),
        ),
      ),
    ];
  }

  Widget _identity(Map<String, dynamic> account, {bool profile = false}) {
    final name = account['name'] as String;
    final role = switch (account['role']) {
      'player' => 'Тамирчин',
      'parent' => 'Эцэг эх',
      'coach' => 'Дасгалжуулагч',
      _ => 'Клубын ажилтан',
    };
    final theme = Theme.of(context);
    if (profile) {
      return ClubProfileHeader(
        name: name,
        initials: _initial(name),
        subtitle: '$role · ${account['email']}',
        attendance: _overview?.attendanceRate,
        sessions: _overview?.completedSessions,
        groups: account['role'] == 'player' ? _overview?.groups.length : null,
        avatar: _avatarImage,
        bio: account['bio'] as String?,
        onEdit: _busy ? null : _editProfile,
      );
    }
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Сайн байна уу, $name',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: ClubSpace.xs),
              ClubStatus(role),
            ],
          ),
        ),
        IconButton.outlined(
          tooltip: 'Профайл засах',
          onPressed: _busy ? null : _editProfile,
          icon: const Icon(Icons.edit_outlined, size: 19),
        ),
      ],
    );
  }

  Widget _quickActions(Map<String, dynamic> account) {
    final player = account['role'] == 'player';
    final actions = <(String, IconData, VoidCallback)>[
      if (player && _overview?.groups.isNotEmpty == true)
        ('Бүлэгт элсэх', Icons.group_add_outlined, _openGroupEnrollment),
      if (player)
        (
          'Миний ахиц',
          Icons.insights_outlined,
          () => _load('/player-progress', 1, title: 'Миний ахиц', detail: true),
        ),
      if (player || account['role'] == 'coach')
        ('Бэлтгэл', Icons.calendar_month_outlined, _openSchedule),
      if (player) ...[
        (
          'Ирцийн түүх',
          Icons.fact_check_outlined,
          () => _load('/attendance', 1, title: 'Ирцийн түүх', detail: true),
        ),
        ('Төлбөр', Icons.receipt_long_outlined, _openMembership),
      ],
      if (account['role'] == 'parent')
        ('Холбоотой тамирчид', Icons.groups_outlined, _openSchedule),
      (
        'Багш нар',
        Icons.sports_outlined,
        () => _load('/coaches', 1, title: 'Дасгалжуулагчид', detail: true),
      ),
      if (account['role'] == 'coach' || account['role'] == 'administrator')
        (
          'Бэлтгэлийн бүлгүүд',
          Icons.groups_outlined,
          () => _load(
            '/coach/groups',
            1,
            title: 'Бэлтгэлийн бүлгүүд',
            detail: true,
          ),
        ),

      if (!player)
        (
          'Салбарууд',
          Icons.place_outlined,
          () => _load('/branches', 1, title: 'Салбарууд', detail: true),
        ),
    ];
    return LayoutBuilder(
      builder: (context, bounds) {
        final columns =
            bounds.maxWidth >= 265 &&
                MediaQuery.textScalerOf(context).scale(11) <= 17
            ? 3
            : 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, icon, tap) in actions)
              SizedBox(
                width: (bounds.maxWidth - 8 * (columns - 1)) / columns,
                child: HomeShortcut(
                  label: label,
                  icon: icon,
                  onTap: _busy ? null : tap,
                  primary: icon == Icons.qr_code_scanner,
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _profileContent(
    BuildContext context,
    Map<String, dynamic> account,
  ) {
    final theme = Theme.of(context);
    final role = account['role'];
    return [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (MediaQuery.sizeOf(context).width >=
                  AthleticTheme.desktop) ...[
                Text('Профайл', style: theme.textTheme.headlineMedium),
                const SizedBox(height: ClubSpace.lg),
              ],
              _identity(account, profile: true),
              const SizedBox(height: 14),
              if (role == 'player') ...[
                AthleteProfileSummary(overview: _overview),
                const SizedBox(height: 20),
                Text('Миний бүртгэл', style: theme.textTheme.titleLarge),
                const SizedBox(height: 10),
                _profileLink(
                  'Бэлтгэлийн бүлэг',
                  '/training-groups',
                  Icons.groups_outlined,
                ),
                _profileLink(
                  'Бэлтгэлийн түүх',
                  '/training-sessions',
                  Icons.calendar_month_outlined,
                ),
                _profileLink(
                  'Ирцийн түүх',
                  '/attendance',
                  Icons.fact_check_outlined,
                ),
                _profileLink(
                  'Амжилт',
                  '/achievements',
                  Icons.emoji_events_outlined,
                ),
                _profileLink(
                  'Гишүүнчлэл',
                  '/memberships',
                  Icons.card_membership_outlined,
                ),
                _profileLink(
                  'Төлбөрийн түүх',
                  '/payments',
                  Icons.receipt_long_outlined,
                ),
                _profileLink('Салбарууд', '/branches', Icons.place_outlined),
              ],
              if (role == 'parent')
                _profileLink(
                  'Холбоотой тамирчид',
                  '/parent/players',
                  Icons.groups_outlined,
                ),
              const SizedBox(height: ClubSpace.md),
              Text('Тохиргоо', style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              if (widget.changeTheme != null) ...[
                ClubAction(
                  icon: Icons.contrast_outlined,
                  onTap: () => widget.changeTheme!(theme.brightness),
                  label: 'Өнгөний горим солих',
                ),
                const SizedBox(height: ClubSpace.sm),
              ],
              ClubAction(
                label: 'Нууц үг солих',
                icon: Icons.lock_outline,
                onTap: _busy ? null : () => _editProfile(showPassword: true),
              ),
              const SizedBox(height: ClubSpace.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  icon: const Icon(Icons.logout, size: 20),
                  onPressed: _busy ? null : _signOut,
                  label: const Text('Гарах'),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _profileLink(String label, String endpoint, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: ClubSpace.sm),
    child: ClubAction(
      label: label,
      icon: icon,
      onTap: _busy
          ? null
          : () => _load(endpoint, 1, title: label, detail: true),
    ),
  );

  List<Widget> _listingContent(BuildContext context) {
    final schedule = _isSchedule;
    final conversations = _listing == '/conversations';
    final screenItems = _items.cast<Map<String, dynamic>>().where((item) {
      if (conversations) {
        return (item['title'] as String? ?? '').toLowerCase().contains(
          _conversationQuery,
        );
      }
      return true;
    }).toList();
    return [
      if (MediaQuery.sizeOf(context).width >= AthleticTheme.desktop &&
          _account != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            _listingTitle ?? 'Мэдээлэл',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
      if (schedule) ...[
        ScheduleControls(
          day: _scheduleDay,
          onDay: (value) => _applySchedule(value, _groupFilter, _coachFilter),
          group: _groupFilter,
          coach: _coachFilter,
          groups: _scheduleGroups.toList()..sort(),
          coaches: _scheduleCoaches.toList()..sort(),
          onGroup: (value) => _applySchedule(_scheduleDay, value, _coachFilter),
          onCoach: (value) => _applySchedule(_scheduleDay, _groupFilter, value),
          eventDays: {
            for (final item in _items.cast<Map<String, dynamic>>())
              if (item['cancelled_at'] == null)
                if (clubDate(item['starts_at']) case final DateTime date)
                  DateUtils.dateOnly(date),
          },
        ),
        const SizedBox(height: ClubSpace.md),
      ],
      if (conversations) ...[
        TextField(
          controller: _conversationSearch,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Харилцан яриа хайх',
          ),
          onChanged: (value) =>
              setState(() => _conversationQuery = value.trim().toLowerCase()),
        ),
        const SizedBox(height: ClubSpace.md),
      ],
      if (_listing == '/memberships' && _account?['role'] == 'player') ...[
        MembershipPanel(
          overview: _overview,
          onInvoices: _busy
              ? null
              : () => _load('/invoices', 1, title: 'Нэхэмжлэл', detail: true),
          onHistory: _busy
              ? null
              : () => _load(
                  '/payments',
                  1,
                  title: 'Төлбөрийн түүх',
                  detail: true,
                ),
        ),
        const SizedBox(height: 14),
        Text(
          'Гишүүнчлэлийн түүх',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: ClubSpace.sm),
      ],
      if (_listing == '/player-progress' && _progressMonths.isNotEmpty) ...[
        PlayerProgressChart(months: _progressMonths),
        const SizedBox(height: ClubSpace.md),
      ],
      if (_listing == '/notifications')
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _editReminderPreferences,
            icon: const Icon(Icons.tune),
            label: const Text('Сануулгын тохиргоо'),
          ),
        ),
      if (_listing == '/notifications' && _items.isNotEmpty)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _busy ? null : () => _markNotificationsRead(),
            child: const Text('Бүгдийг уншсанаар тэмдэглэх'),
          ),
        ),
      if (_busy && screenItems.isEmpty) const ClubSkeleton(),
      if (screenItems.isEmpty && !_busy)
        ClubEmpty(
          icon: schedule
              ? Icons.event_busy_outlined
              : conversations
              ? Icons.forum_outlined
              : Icons.inbox_outlined,
          message: schedule
              ? 'Энэ хуваарьт бэлтгэл алга.'
              : conversations
              ? (_conversationQuery.isEmpty
                    ? 'Одоогоор харилцан яриа алга.'
                    : 'Хайлтад тохирох харилцан яриа алга.')
              : _listing == '/group-enrollments'
              ? 'Элсэлт авч буй бэлтгэлийн бүлэг одоогоор алга.'
              : 'Одоогоор мэдээлэл алга.',
        ),
      for (final item in screenItems) ...[
        if (schedule)
          ClubReveal(
            key: ValueKey(item['id']),
            child: TrainingTile(
              session: item,
              onQr:
                  _listing == '/coach/sessions' &&
                      !_busy &&
                      item['cancelled_at'] == null
                  ? () => _issueQr(item['id'] as int)
                  : null,
              onTap: _busy ? null : () => _openTraining(item),
            ),
          )
        else
          ClubReveal(
            key: ValueKey((item['id'], item['player_id'], item['key'])),
            child: _record(item),
          ),
        const SizedBox(height: ClubSpace.sm),
      ],
      if (_lastPage > 1)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Өмнөх',
              icon: const Icon(Icons.chevron_left),
              onPressed: _busy || _page <= 1
                  ? null
                  : () => _load(_listing!, _page - 1),
            ),
            Text('$_page / $_lastPage'),
            IconButton(
              tooltip: 'Дараах',
              icon: const Icon(Icons.chevron_right),
              onPressed: _busy || _page >= _lastPage
                  ? null
                  : () => _load(_listing!, _page + 1),
            ),
          ],
        ),
    ];
  }

  void _collectScheduleOptions() {
    final sessions = _items.cast<Map<String, dynamic>>();
    _scheduleGroups.addAll(
      sessions.map((session) => session['group_name']).whereType<String>(),
    );
    _scheduleCoaches.addAll(
      sessions.map((session) => session['coach_name']).whereType<String>(),
    );
  }

  Map<String, String> _scheduleFilters(
    DateTime? day,
    String? group,
    String? coach,
  ) => {
    if (day != null) 'day': day.toIso8601String().substring(0, 10),
    if (group != null) 'group': group,
    if (coach != null) 'coach': coach,
  };

  Future<void> _applySchedule(
    DateTime? day,
    String? group,
    String? coach,
  ) async {
    if (_busy || !_isSchedule) return;
    await _run(() async {
      await _fetchPage(
        _listing!,
        1,
        filters: _scheduleFilters(day, group, coach),
      );
      _scheduleDay = day;
      _groupFilter = group;
      _coachFilter = coach;
      _collectScheduleOptions();
    });
  }

  bool get _isSchedule =>
      _listing == '/training-sessions' ||
      _listing == '/coach/sessions' ||
      (_listing?.endsWith('/schedule') ?? false);

  void _scrollTop() {
    if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
  }

  VoidCallback _captureBack() {
    final listing = _listing;
    final title = _listingTitle;
    final items = _items;
    final page = _page;
    final lastPage = _lastPage;
    final profileOpen = _profileOpen;
    final scheduleDay = _scheduleDay;
    final group = _groupFilter;
    final coach = _coachFilter;
    final groups = _scheduleGroups.toList();
    final coaches = _scheduleCoaches.toList();
    final query = _conversationQuery;
    final search = _conversationSearch.text;
    final previous = _detailBack;
    final previousTab = _detailTab;
    final tab = _tab;
    final offset = _scroll.hasClients ? _scroll.offset : 0.0;
    return () {
      setState(() {
        _listing = listing;
        _listingTitle = title;
        _items = items;
        _page = page;
        _lastPage = lastPage;
        _profileOpen = profileOpen;
        _scheduleDay = scheduleDay;
        _groupFilter = group;
        _coachFilter = coach;
        _scheduleGroups
          ..clear()
          ..addAll(groups);
        _scheduleCoaches
          ..clear()
          ..addAll(coaches);
        _conversationQuery = query;
        _conversationSearch.text = search;
        _detailBack = previous;
        _detailTab = previousTab;
        _tab = tab;
        _error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(offset.clamp(0.0, _scroll.position.maxScrollExtent));
        }
      });
    };
  }

  void _back() => (_detailBack ?? _openHome)();

  void _openNotifications() {
    if (_listing != '/notifications' || _tab != 3) {
      _load('/notifications', 1, title: 'Мэдэгдэл', tab: 3);
    }
  }

  void _openAttendance() {
    final previous = _captureBack();
    setState(() {
      _listing = null;
      _profileOpen = false;
      _error = null;
      _detailBack = previous;
      _detailTab = null;
      _tab = 5;
      _scrollTop();
    });
  }

  List<Widget> _clubContent(BuildContext context) => [
    if (MediaQuery.sizeOf(context).width >= AthleticTheme.desktop)
      Text('Клуб', style: Theme.of(context).textTheme.headlineMedium),
    ClubHomeBanner(
      wide: MediaQuery.sizeOf(context).width >= AthleticTheme.desktop,
      onOpen: _busy
          ? null
          : () => _load('/club', 1, title: 'Клубын мэдээлэл', detail: true),
    ),
    const SizedBox(height: ClubSpace.md),
    for (final (path, title, icon) in [
      ('/announcements', 'Клубын мэдээ', Icons.newspaper_outlined),
      ('/tournaments', 'Тэмцээн', Icons.emoji_events_outlined),
      ('/branches', 'Салбарууд', Icons.place_outlined),
      ('/coaches', 'Дасгалжуулагчид', Icons.sports_outlined),
      ('/conversations', 'Зурвас', Icons.forum_outlined),
    ]) ...[
      ClubAction(
        label: title,
        icon: icon,
        onTap: _busy ? null : () => _load(path, 1, title: title, detail: true),
      ),
      const SizedBox(height: ClubSpace.sm),
    ],
    ClubAction(
      label: 'Тусламж',
      icon: Icons.help_outline,
      onTap: _busy ? null : _openHelp,
    ),
  ];

  Future<void> _openHelp() async {
    final openClubInfo = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => const ClubHelpDialog(),
    );
    if (mounted && openClubInfo == true) {
      await _load('/club', 1, title: 'Клубын мэдээлэл', detail: true);
    }
  }

  void _openMembership() =>
      _load('/memberships', 1, title: 'Гишүүнчлэл', detail: true);

  void _openHome() => setState(() {
    _listing = null;
    _tab = 0;
    _detailBack = null;
    _detailTab = null;
    _profileOpen = false;
    _error = null;
    _scrollTop();
  });

  void _openProfile() => setState(() {
    _listing = null;
    _tab = 4;
    _detailBack = null;
    _detailTab = null;
    _profileOpen = true;
    _error = null;
    _scrollTop();
  });

  void _openSchedule() {
    switch (_account?['role']) {
      case 'coach':
      case 'administrator':
        _load('/coach/sessions', 1, title: 'Миний хуваарь', tab: 1);
      case 'parent':
        _load('/parent/players', 1, title: 'Холбоотой тамирчид', tab: 1);
      default:
        _load('/training-sessions', 1, title: 'Хуваарь', tab: 1);
    }
  }

  void _navigate(int index) {
    if (_busy) return;
    switch (index) {
      case 0:
        _openHome();
      case 1:
        _openSchedule();
      case 2:
        setState(() {
          _listing = null;
          _profileOpen = false;
          _error = null;
          _detailBack = null;
          _detailTab = null;
          _tab = 2;
          _scrollTop();
        });
      case 3:
        _openNotifications();
      case 4:
        _openProfile();
    }
  }

  Future<void> _signOut() => _run(() async {
    try {
      await widget.api.request('POST', '/auth/logout', _cancel);
    } finally {
      await widget.api.clear();
      _clearSession();
      _welcomeStarted = true;
    }
  });

  void _clearSession() {
    _account = null;
    _lastCheckIn = null;
    _avatar = null;
    _overview = null;
    _unreadNotifications = 0;
    _listing = null;
    _listingTitle = null;
    _items = [];
    _profileOpen = false;
    _tab = 0;
    _detailBack = null;
    _detailTab = null;
    if (mounted) _code.clear();
  }

  List<Widget> _attendanceContent(BuildContext context) {
    final theme = Theme.of(context);
    final scannerAvailable = AttendanceScanner.supported;
    final lastCheckIn = _lastCheckIn;
    return [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(ClubRadius.lg),
                  gradient: AthleticTheme.nightGradient,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.center,
                        child: SizedBox.square(
                          dimension: 85,
                          child: CustomPaint(
                            painter: ScanFramePainter(),
                            child: Icon(
                              Icons.qr_code_scanner,
                              color: AthleticTheme.ice,
                              size: 42,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Бэлтгэлийн ирц',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        scannerAvailable
                            ? 'Дасгалжуулагчийн QR кодыг уншуулах эсвэл кодыг гараар оруулна уу.'
                            : 'Дасгалжуулагчийн өгсөн ирцийн кодыг оруулна уу.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AthleticTheme.heroText),
                      ),
                      const SizedBox(height: 20),
                      if (scannerAvailable) ...[
                        FilledButton.icon(
                          onPressed: _busy ? null : _scan,
                          style: FilledButton.styleFrom(
                            backgroundColor: AthleticTheme.action,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.qr_code_scanner),
                          label: const Text('QR уншуулах'),
                        ),
                        const SizedBox(height: ClubSpace.sm),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _enterAttendanceCode,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                          ),
                          icon: const Icon(Icons.keyboard_outlined),
                          label: const Text('Код оруулах'),
                        ),
                      ] else
                        FilledButton.icon(
                          onPressed: _busy ? null : _enterAttendanceCode,
                          style: FilledButton.styleFrom(
                            backgroundColor: AthleticTheme.gold,
                            foregroundColor: AthleticTheme.navy,
                          ),
                          icon: const Icon(Icons.keyboard_outlined),
                          label: const Text('Код оруулах'),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ClubSpace.md),
              if (lastCheckIn != null) ...[
                _attendanceResult(lastCheckIn, heading: 'Сүүлийн QR бүртгэл'),
                const SizedBox(height: ClubSpace.md),
              ],
              ClubAction(
                label: 'Ирцийн түүх',
                icon: Icons.history,
                onTap: _busy
                    ? null
                    : () => _load(
                        '/attendance',
                        1,
                        title: 'Ирцийн түүх',
                        detail: true,
                      ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Future<void> _enterAttendanceCode() async {
    final form = GlobalKey<FormState>();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ирцийн код оруулах'),
        content: Form(
          key: form,
          child: TextFormField(
            controller: _code,
            autofocus: true,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Ирцийн код'),
            validator: (value) =>
                RegExp(r'^[a-f0-9]{64}$').hasMatch(value?.trim() ?? '')
                ? null
                : 'Дасгалжуулагчийн өгсөн бүтэн кодыг оруулна уу.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, _code.text.trim());
              }
            },
            child: const Text('Ирц бүртгүүлэх'),
          ),
        ],
      ),
    );
    if (mounted && code != null) await _checkIn(code);
  }

  Future<void> _checkIn(String code) => _run(() async {
    final result = await widget.api.request(
      'POST',
      '/attendance/check-in',
      _cancel,
      data: {'token': code},
    );
    if (!mounted) return;
    _code.clear();
    final attendance = Map<String, dynamic>.from(result as Map);
    setState(() => _lastCheckIn = attendance);
    final status = attendanceStatuses[attendance['status']];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          status == null ? 'Ирц бүртгэгдлээ.' : 'Ирцийн төлөв · $status',
        ),
      ),
    );
  });

  Widget _attendanceResult(Map<String, dynamic> item, {String? heading}) {
    final status = attendanceStatuses[item['status']];
    final colors = Theme.of(context).colorScheme;
    final (icon, tone) = switch (item['status']) {
      'present' => (Icons.check_circle_outline, colors.primary),
      'late' => (Icons.schedule, colors.tertiary),
      'absent' => (Icons.cancel_outlined, colors.error),
      _ => (Icons.event_available_outlined, colors.secondary),
    };
    final location = item['location'] as String?;
    final sessionTime = _localDateTime(item['starts_at']);
    final checkInTime = _localDateTime(item['checked_in_at']);
    final detail = heading == null
        ? (sessionTime ?? checkInTime ?? '')
        : [
            location,
            checkInTime ?? sessionTime,
          ].whereType<String>().join(' · ');
    return Card(
      child: ListTile(
        leading: Icon(icon, color: tone),
        title: Text(heading ?? location ?? 'Бэлтгэлийн ирц'),
        subtitle: detail.isEmpty ? null : Text(detail),
        trailing: status == null ? null : ClubStatus(status, tone: tone),
      ),
    );
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const AttendanceScanner()),
    );
    if (!mounted || code == null) return;
    if (code == AttendanceScanner.history) {
      await _load('/attendance', 1, title: 'Ирцийн түүх', detail: true);
    } else if (code == AttendanceScanner.manual) {
      await _enterAttendanceCode();
    } else {
      await _checkIn(code);
    }
  }

  Future<void> _issueQr(int id) => _run(() async {
    final data =
        await widget.api.request(
              'POST',
              '/coach/sessions/$id/attendance-token',
              _cancel,
            )
            as Map<String, dynamic>;
    if (mounted) await showAttendanceQr(context, data['token'] as String);
  });

  Future<void> _openTraining(Map<String, dynamic> session) async {
    final id = session['id'] as int;
    if (_listing == '/coach/sessions') {
      await _load(
        '/coach/sessions/$id/attendance',
        1,
        title: 'Бэлтгэлийн ирц',
        detail: true,
      );
      return;
    }
    if (_account?['role'] == 'parent') {
      await showSessionDetails(context, session);
      return;
    }
    await _run(() async {
      final details =
          await widget.api.request('GET', '/training-sessions/$id', _cancel)
              as Map<String, dynamic>;
      if (!mounted) return;
      await showSessionDetails(
        context,
        details,
        changeRegistration: _account?['role'] == 'player'
            ? (register) async =>
                  await widget.api.request(
                        register ? 'PUT' : 'DELETE',
                        '/training-sessions/$id/registration',
                        _cancel,
                      )
                      as Map<String, dynamic>
            : null,
      );
    });
  }

  Future<void> _openTournament(int id) async {
    Map<String, dynamic>? tournament;
    await _run(() async {
      tournament =
          await widget.api.request('GET', '/tournaments/$id', _cancel)
              as Map<String, dynamic>;
    });
    if (mounted && tournament != null) {
      await showTournamentDetails(context, tournament!);
    }
  }

  Future<void> _openInvoice(int id) async {
    Map<String, dynamic>? invoice;
    await _run(() async {
      invoice =
          await widget.api.request('GET', '/payments/$id/status', _cancel)
              as Map<String, dynamic>;
    });
    if (!mounted || invoice == null) return;
    await showInvoiceDetails(
      context,
      invoice!,
      load: (create) async {
        try {
          final result =
              await widget.api.request(
                    create ? 'POST' : 'GET',
                    create
                        ? '/payments/create-invoice'
                        : '/payments/$id/status',
                    _cancel,
                    data: create ? {'invoice_id': id} : null,
                  )
                  as Map<String, dynamic>;
          _items = [
            for (final item in _items)
              if (item['id'] == id)
                {...item as Map<String, dynamic>, 'status': result['status']}
              else
                item,
          ];
          return result;
        } on DioException catch (error) {
          if (error.response?.statusCode == 401 && mounted) {
            _clearSession();
            Navigator.of(context).pop();
          }
          rethrow;
        }
      },
    );
    if (mounted && _account != null) {
      await _run(() async {
        await _fetchPage('/invoices', _page);
        await _fetchOverview();
      });
    }
  }

  Future<void> _recordCoachAttendance(Map<String, dynamic> row) async {
    final path = _listing!;
    final status = await selectAttendanceStatus(context, row);
    if (!mounted || status == null || status == row['status']) return;
    await _run(() async {
      final saved =
          await widget.api.request(
                'PUT',
                "$path/${row['player_id']}",
                _cancel,
                data: {'status': status},
              )
              as Map<String, dynamic>;
      _items = [
        for (final item in _items)
          if (item['player_id'] == row['player_id'])
            {
              ...row,
              'attendance_id': saved['id'],
              'status': saved['status'],
              'checked_in_at': saved['checked_in_at'],
            }
          else
            item,
      ];
    });
  }

  Future<void> _editProfile({bool showPassword = false}) async {
    final account = _account;
    if (account == null) return;
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ClubProfileEdit(
          api: widget.api,
          account: account,
          avatar: _avatar,
          showPassword: showPassword,
          onSaved: (updated, photo) {
            if (!mounted) return;
            setState(() {
              _account = updated;
              _avatar = photo;
            });
          },
        ),
      ),
    );
    if (!mounted || result == null) return;
    await widget.api.clear();
    if (!mounted) return;
    setState(() {
      _clearSession();
      _register = false;
      _welcomeStarted = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
  }

  Future<void> _openLinkedPlayer(Map<String, dynamic> player) async {
    const sections = {
      'schedule': 'Бэлтгэлийн хуваарь',
      'attendance': 'Ирцийн түүх',
      'membership': 'Гишүүнчлэл',
    };
    final section = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(player['name'] as String),
        children: [
          for (final section in sections.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, section.key),
              child: Text(section.value),
            ),
        ],
      ),
    );
    if (!mounted || section == null) return;
    await _load(
      '/parent/players/${player['id']}/$section',
      1,
      title: '${player['name']} · ${sections[section]}',
      detail: true,
    );
  }

  Future<void> _editReminderPreferences() async {
    Map<String, dynamic>? preferences;
    await _run(() async {
      preferences =
          await widget.api.request('GET', '/notification-preferences', _cancel)
              as Map<String, dynamic>;
    });
    final saved = preferences;
    if (!mounted || saved == null) return;
    var training = saved['training_reminders'] as bool;
    var payments = saved['payment_reminders'] as bool;
    final updated = await showDialog<Map<String, bool>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Сануулгын тохиргоо'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                value: training,
                title: const Text('Бэлтгэлийн сануулга'),
                onChanged: (value) => setDialogState(() => training = value),
              ),
              if (_account?['role'] == 'player')
                SwitchListTile(
                  value: payments,
                  title: const Text('Төлбөрийн сануулга'),
                  onChanged: (value) => setDialogState(() => payments = value),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Болих'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'training_reminders': training,
                'payment_reminders': payments,
              }),
              child: const Text('Хадгалах'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || updated == null) return;
    await _run(() async {
      await widget.api.request(
        'PUT',
        '/notification-preferences',
        _cancel,
        data: updated,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сануулгын тохиргоог хадгаллаа.')),
      );
    });
  }

  Future<void> _markNotificationsRead([String? id]) => _run(() async {
    if (id == null) {
      await widget.api.request('POST', '/notifications/read-all', _cancel);
    } else {
      await widget.api.request('PATCH', '/notifications/$id/read', _cancel);
    }
    await _fetchPage('/notifications', _page);
  });

  String? _localDateTime(Object? timestamp) {
    final date = clubDate(timestamp);
    if (date == null) return timestamp is String ? timestamp : null;
    return '${clubDay(date)} · ${clubTime(date)}';
  }

  Future<void> _openGroupEnrollment() =>
      _load('/group-enrollments', 1, title: 'Бүлэгт элсэх', detail: true);

  Future<void> _requestEnrollment(Map<String, dynamic> item) => _run(() async {
    final result =
        await widget.api.request(
              'PUT',
              '/group-enrollments/${item['id']}',
              _cancel,
            )
            as Map<String, dynamic>;
    item['status'] = result['status'];
  });

  Widget _record(Map<String, dynamic> item) {
    if (_listing == '/group-enrollments') {
      return GroupEnrollmentCard(
        group: item,
        onApply: _busy ? null : () => _requestEnrollment(item),
      );
    }
    if (_listing == '/player-progress') return PlayerAssessmentCard(item: item);
    if (_listing == '/attendance' ||
        (_listing?.startsWith('/parent/players/') == true &&
            _listing!.endsWith('/attendance'))) {
      return _attendanceResult(item);
    }
    final id = item['id'];
    final rawStatus = item['status'] as String?;
    final status =
        attendanceStatuses[rawStatus] ??
        switch (rawStatus) {
          'open' => 'Төлөгдөөгүй',
          'paid' => 'Төлсөн',
          _ =>
            rawStatus ??
                (item.containsKey('attendance_id')
                    ? 'Ирц бүртгэгдээгүй'
                    : null),
        };
    final notification = _listing == '/notifications';
    final unread = notification && item['read_at'] == null;
    final metadata = item['data'];
    final payload = notification && metadata is Map ? metadata : const {};
    final title =
        payload['title'] ??
        item['plan_name'] ??
        item['key'] ??
        item['title'] ??
        item['name'] ??
        item['location'] ??
        (_listing == '/invoices' ? 'Нэхэмжлэл №$id' : null) ??
        status ??
        (notification ? 'Клубын мэдэгдэл' : null) ??
        (item['membership_plan_id'] != null ? 'Гишүүнчлэл' : null) ??
        (item['invoice_id'] != null ? 'Төлбөр' : null) ??
        'Бүртгэл №$id';
    final details =
        payload['body'] ??
        payload['message'] ??
        item['body'] ??
        item['description'] ??
        item['bio'] ??
        item['value'] ??
        _localDateTime(item['starts_at']) ??
        _localDateTime(item['checked_in_at']) ??
        _localDateTime(item['paid_at']) ??
        item['location'] ??
        (item['starts_on'] != null
            ? '${item['starts_on']} – ${item['ends_on']}'
            : null);
    final amount = item['amount_minor'];
    final money = amount is int ? clubMoney(amount) : null;
    final subtitle = [
      if (item['cancelled_at'] != null) 'Цуцалсан',
      if (details != null && details != title) details.toString(),
      if (status != null && status != title) status,
      if (money != null) money,
      if (item['due_on'] != null) 'Төлөх огноо ${item['due_on']}',
    ];

    final news = _listing == '/announcements';
    final coach = _listing == '/coaches';
    final roster =
        _listing?.startsWith('/coach/sessions/') == true &&
        _listing!.endsWith('/attendance');
    final open = _busy
        ? null
        : switch (_listing) {
            '/parent/players' => () => _openLinkedPlayer(item),
            '/notifications' when unread => () => _markNotificationsRead(
              id as String,
            ),
            '/conversations' => () => _openConversation(item),
            '/coaches' => () => _showArticle(item, coach: true),
            '/invoices' when id is int => () => _openInvoice(id),
            '/tournaments' when id is int => () => _openTournament(id),
            _ when roster => () => _recordCoachAttendance(item),
            _ => null,
          };
    if (news) {
      final theme = Theme.of(context);
      return Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _busy ? null : () => _showArticle(item),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(ClubSpace.sm),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ClubRadius.md),
                  child: SizedBox(
                    height: 98,
                    width: 98,
                    child: Image.asset(
                      AthleticTheme.photo,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.newspaper_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: ClubSpace.xs),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: ClubSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ClubStatus('Клубын мэдээ'),
                      const SizedBox(height: ClubSpace.xs),
                      Text(
                        title.toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (item['published_at'] != null)
                        Text(
                          _localDateTime(item['published_at']) ?? '',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontFeatures: AthleticTheme.numbers,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: ClubSpace.sm),
                child: Icon(Icons.chevron_right, size: 18),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      child: ListTile(
        leading: notification
            ? Icon(
                unread
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none,
              )
            : coach
            ? CircleAvatar(child: Text(_initial(title.toString())))
            : _listing == '/conversations'
            ? const Icon(Icons.forum_outlined)
            : null,
        title: Text(
          title.toString(),
          style: unread ? const TextStyle(fontWeight: FontWeight.w700) : null,
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle.join('\n')),
        trailing: roster
            ? const Icon(Icons.edit_outlined, size: 20)
            : open != null
            ? const Icon(Icons.chevron_right, size: 20)
            : null,
        onTap: open,
      ),
    );
  }

  void _openConversation(Map<String, dynamic> item) {
    final sender = _account?['id'];
    if (sender is! int) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ClubConversation(
          api: widget.api,
          conversationId: item['id'] as int,
          title: item['title'] as String,
          userId: sender,
          onUnauthorized: () {
            if (mounted) setState(_clearSession);
          },
        ),
      ),
    );
  }

  Future<void> _showArticle(Map<String, dynamic> item, {bool coach = false}) =>
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text((item['title'] ?? item['name']) as String),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (coach) const ClubStatus('Дасгалжуулагч'),
              if (coach) const SizedBox(height: ClubSpace.sm),
              Text(
                (item['body'] ?? item['bio'] ?? 'Танилцуулга бүртгэгдээгүй.')
                    as String,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Хаах'),
            ),
          ],
        ),
      );

  Widget _publicLink(
    String label,
    String endpoint,
    IconData icon, {
    String? title,
  }) => TextButton.icon(
    onPressed: _busy ? null : () => _load(endpoint, 1, title: title ?? label),
    icon: Icon(icon, size: 17),
    label: Text(label),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    required IconData icon,
    bool secret = false,
    TextInputType? type,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: ClubSpace.md),
    child: TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19),
        suffixIcon: secret
            ? IconButton(
                tooltip:
                    (controller == _confirmation
                        ? _showConfirmation
                        : _showPassword)
                    ? 'Нууц үг нуух'
                    : 'Нууц үг харуулах',
                icon: Icon(
                  (controller == _confirmation
                          ? _showConfirmation
                          : _showPassword)
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() {
                  if (controller == _confirmation) {
                    _showConfirmation = !_showConfirmation;
                  } else {
                    _showPassword = !_showPassword;
                  }
                }),
              )
            : null,
      ),
      obscureText:
          secret &&
          !(controller == _confirmation ? _showConfirmation : _showPassword),
      autofillHints: secret
          ? [_register ? AutofillHints.newPassword : AutofillHints.password]
          : type == TextInputType.emailAddress
          ? const [AutofillHints.email]
          : null,
      keyboardType: type,
    ),
  );
}
