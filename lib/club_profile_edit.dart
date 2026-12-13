import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'athletic_theme.dart';
import 'club_api.dart';

class ClubProfileEdit extends StatefulWidget {
  const ClubProfileEdit({
    required this.api,
    required this.account,
    required this.avatar,
    required this.onSaved,
    this.showPassword = false,
    super.key,
  });

  final ClubApi api;
  final Map<String, dynamic> account;
  final Uint8List? avatar;
  final void Function(Map<String, dynamic>, Uint8List?) onSaved;
  final bool showPassword;

  @override
  State<ClubProfileEdit> createState() => _ClubProfileEditState();
}

class _ClubProfileEditState extends State<ClubProfileEdit> {
  final _form = GlobalKey<FormState>();
  final _cancel = CancelToken();
  final _picker = ImagePicker();
  late final _name = TextEditingController(text: _account['name'] as String);
  late final _bio = TextEditingController(text: _account['bio'] as String?);
  late var _account = widget.account;
  late var _avatar = widget.avatar;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.showPassword) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openPassword();
      });
    }
  }

  @override
  void dispose() {
    _cancel.cancel();
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on DioException catch (error) {
      if (!mounted || CancelToken.isCancel(error)) return;
      if (error.response?.statusCode == 401) {
        Navigator.pop(context, 'Сессийн хугацаа дууслаа. Дахин нэвтэрнэ үү.');
        return;
      }
      setState(() => _error = profileRequestError(error));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Хүсэлтийг гүйцэтгэхэд алдаа гарлаа.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    final bio = _bio.text.trim();
    await _run(() async {
      final result = await widget.api.request(
        'PATCH',
        '/profile',
        _cancel,
        data: {'name': name, 'bio': bio.isEmpty ? null : bio},
      );
      if (!mounted) return;
      widget.onSaved(Map<String, dynamic>.from(result as Map), _avatar);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Профайл хадгалагдлаа.')));
      Navigator.pop(context);
    });
  }

  Future<void> _pickPhoto() => _run(() async {
    final Uint8List bytes;
    final String filename;
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 5 * 1024 * 1024) {
        if (mounted) {
          setState(() => _error = 'Зураг 5 МБ-аас хэтрэхгүй байх ёстой.');
        }
        return;
      }
      bytes = await file.readAsBytes();
      filename = file.name;
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _error =
              error.code == 'photo_access_denied' ||
                  error.code == 'photo_access_restricted'
              ? 'Зургийн санд хандах эрхийг төхөөрөмжийн тохиргооноос шалгана уу.'
              : 'Зураг сонгогчийг нээж чадсангүй. Дахин оролдоно уу.';
        });
      }
      return;
    } on MissingPluginException {
      if (mounted) {
        setState(
          () => _error = 'Зураг сонгохын тулд аппын шинэ хувилбарыг нээнэ үү.',
        );
      }
      return;
    } on Exception {
      if (mounted) {
        setState(() => _error = 'Зургийн файлыг уншиж чадсангүй.');
      }
      return;
    }
    if (!mounted) return;
    final saved = await widget.api.request(
      'POST',
      '/profile/avatar',
      _cancel,
      data: FormData.fromMap({
        'avatar': MultipartFile.fromBytes(bytes, filename: filename),
      }),
    );
    _applyPhoto(saved, bytes);
  });

  Future<void> _removePhoto() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Профайлын зургийг арилгах уу?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Арилгах'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _run(() async {
      final saved = await widget.api.request(
        'DELETE',
        '/profile/avatar',
        _cancel,
      );
      _applyPhoto(saved, null);
    });
  }

  void _applyPhoto(Object? saved, Uint8List? bytes) {
    if (!mounted) return;
    setState(() {
      _account = Map<String, dynamic>.from(saved as Map);
      _avatar = bytes;
    });
    widget.onSaved(_account, _avatar);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          bytes == null
              ? 'Профайлын зураг ариллаа.'
              : 'Профайлын зураг шинэчлэгдлээ.',
        ),
      ),
    );
  }

  Future<void> _openPassword() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => ChangePasswordPage(api: widget.api)),
    );
    if (mounted && result != null) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = _account['name'] as String;
    final photo = _avatar;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Профайл засах')),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(ClubSpace.md),
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 528),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _save,
                  child: const Text('Хадгалах'),
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(ClubSpace.lg),
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AthleticTheme.nightGradient,
                      borderRadius: BorderRadius.circular(ClubRadius.xl),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(ClubSpace.xl),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: AthleticTheme.gold,
                            child: CircleAvatar(
                              radius: 42,
                              backgroundColor: const Color(0xff244766),
                              foregroundImage: photo == null
                                  ? null
                                  : MemoryImage(photo),
                              child: Text(
                                name
                                        .trim()
                                        .characters
                                        .firstOrNull
                                        ?.toUpperCase() ??
                                    '?',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: ClubSpace.md),
                          Text(
                            'Профайлын зураг',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: ClubSpace.sm),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: ClubSpace.sm,
                            children: [
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AthleticTheme.ice,
                                  foregroundColor: AthleticTheme.navy,
                                ),
                                onPressed: _busy ? null : _pickPhoto,
                                icon: const Icon(Icons.add_a_photo_outlined),
                                label: const Text('Зураг сонгох'),
                              ),
                              if (_account['avatar_version'] != null)
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: _busy ? null : _removePhoto,
                                  child: const Text('Зураг арилгах'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_busy) ...[
                    const SizedBox(height: ClubSpace.sm),
                    const LinearProgressIndicator(
                      semanticsLabel: 'Түр хүлээнэ үү',
                    ),
                  ],
                  if (_error case final error?) ...[
                    const SizedBox(height: ClubSpace.md),
                    Semantics(
                      liveRegion: true,
                      child: Text(error, style: TextStyle(color: colors.error)),
                    ),
                  ],
                  const SizedBox(height: ClubSpace.lg),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(ClubSpace.lg),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Хувийн мэдээлэл',
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: ClubSpace.lg),
                            TextFormField(
                              controller: _name,
                              enabled: !_busy,
                              maxLength: 120,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Нэр',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: (value) => (value ?? '').trim().isEmpty
                                  ? 'Нэрээ оруулна уу.'
                                  : null,
                            ),
                            const SizedBox(height: ClubSpace.sm),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.mail_outline,
                                color: colors.onSurfaceVariant,
                              ),
                              title: const Text('И-мэйл'),
                              subtitle: Text(_account['email'] as String),
                            ),
                            const SizedBox(height: ClubSpace.sm),
                            TextFormField(
                              controller: _bio,
                              enabled: !_busy,
                              maxLength: 240,
                              minLines: 2,
                              maxLines: 4,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: const InputDecoration(
                                labelText: 'Товч танилцуулга',
                                alignLabelWithHint: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: ClubSpace.md),
                  ClubAction(
                    label: 'Нууц үг солих',
                    icon: Icons.lock_outline,
                    onTap: _busy ? null : _openPassword,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String profileRequestError(DioException error) {
  final body = error.response?.data;
  final errors = body is Map ? body['errors'] : null;
  final photoErrors = errors is Map ? errors['avatar'] : null;
  if (photoErrors is List && photoErrors.firstOrNull is String) {
    return photoErrors.first as String;
  }
  final message = body is Map ? body['message'] : null;
  return message is String ? message : 'Сервертэй холбогдож чадсангүй.';
}

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({required this.api, super.key});

  final ClubApi api;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _cancel = CancelToken();
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmation = TextEditingController();
  bool _visible = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _cancel.cancel();
    _current.dispose();
    _newPassword.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.request(
        'POST',
        '/auth/change-password',
        _cancel,
        data: {
          'current_password': _current.text,
          'password': _newPassword.text,
          'password_confirmation': _confirmation.text,
        },
      );
      if (mounted) {
        Navigator.pop(context, 'Нууц үг шинэчлэгдлээ. Дахин нэвтэрнэ үү.');
      }
    } on DioException catch (error) {
      if (!mounted || CancelToken.isCancel(error)) return;
      if (error.response?.statusCode == 401) {
        Navigator.pop(context, 'Сессийн хугацаа дууслаа. Дахин нэвтэрнэ үү.');
      } else {
        setState(() => _error = profileRequestError(error));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Хүсэлтийг гүйцэтгэхэд алдаа гарлаа.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Нууц үг солих')),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(ClubSpace.lg),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(ClubSpace.lg),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: ClubActionIcon(icon: Icons.lock_outline),
                            ),
                            const SizedBox(height: ClubSpace.md),
                            Text(
                              'Шинэ нууц үг',
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: ClubSpace.sm),
                            const Text(
                              'Шинэ нууц үгээ хадгалсны дараа дахин нэвтэрнэ.',
                            ),
                            const SizedBox(height: ClubSpace.lg),
                            _field(
                              'Одоогийн нууц үг',
                              _current,
                              (value) => (value ?? '').isEmpty
                                  ? 'Одоогийн нууц үгээ оруулна уу.'
                                  : null,
                            ),
                            const SizedBox(height: ClubSpace.md),
                            _field(
                              'Шинэ нууц үг',
                              _newPassword,
                              (value) => (value ?? '').characters.length < 10
                                  ? 'Дор хаяж 10 тэмдэгт оруулна уу.'
                                  : null,
                            ),
                            const SizedBox(height: ClubSpace.md),
                            _field(
                              'Шинэ нууц үгээ давтах',
                              _confirmation,
                              (value) => value != _newPassword.text
                                  ? 'Нууц үг таарахгүй байна.'
                                  : null,
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _visible,
                              onChanged: _busy
                                  ? null
                                  : (value) => setState(() => _visible = value),
                              title: const Text('Нууц үг харуулах'),
                            ),
                            if (_error case final error?)
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  error,
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                            if (_busy)
                              const LinearProgressIndicator(
                                semanticsLabel: 'Түр хүлээнэ үү',
                              ),
                            const SizedBox(height: ClubSpace.sm),
                            FilledButton(
                              onPressed: _busy ? null : _save,
                              child: const Text('Нууц үг шинэчлэх'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    FormFieldValidator<String> validator,
  ) => TextFormField(
    controller: controller,
    enabled: !_busy,
    obscureText: !_visible,
    enableSuggestions: false,
    autocorrect: false,
    decoration: InputDecoration(labelText: label),
    validator: validator,
  );
}
