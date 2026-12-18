import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/local_store.dart';
import '../data/models.dart';
import 'brand.dart';
import 'start_screen.dart';

/// نافذة الحساب الدائم: حفظ المسيرة الحالية ببريد وكلمة مرور، أو الدخول بحساب محفوظ.
/// تعيد 'saved' أو 'signedIn' عند النجاح، و null عند الإلغاء.
Future<String?> showAccountSheet(BuildContext context, GameApi api, {bool signIn = false}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _AccountSheet(api: api, signIn: signIn, canSave: api.accountEmail == null),
);

/// يعيد التطبيق إلى البداية ليقرأ اللاعب من الحساب الجديد.
void restartGame(BuildContext context, GameApi api) {
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => StartScreen(api: api)), (_) => false);
}

class _AccountSheet extends StatefulWidget {
  const _AccountSheet({required this.api, required this.signIn, required this.canSave});
  final GameApi api;
  final bool signIn;
  final bool canSave;

  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  late bool _signIn = widget.signIn || !widget.canSave;
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final invalid = validateAccount(_email.text, _password.text);
    if (invalid != null) return setState(() => _error = invalid);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signIn) {
        await widget.api.signInWithEmail(_email.text, _password.text);
      } else {
        await widget.api.saveAccount(_email.text, _password.text);
      }
      if (mounted) Navigator.of(context).pop(_signIn ? 'signedIn' : 'saved');
    } on GameException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_signIn ? 'الدخول بحساب محفوظ' : 'احفظ مسيرتك', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            if (widget.canSave) ...[
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('حساب جديد'), icon: Icon(Icons.cloud_upload_outlined)),
                  ButtonSegment(value: true, label: Text('لدي حساب'), icon: Icon(Icons.login)),
                ],
                selected: {_signIn},
                onSelectionChanged: _busy
                    ? null
                    : (v) => setState(() {
                        _signIn = v.first;
                        _error = null;
                      }),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              _signIn
                  ? 'ادخل بالبريد وكلمة المرور اللذين حفظت بهما مسيرتك. التقدّم غير المحفوظ على هذا الجهاز يُستبدل بمسيرة حسابك.'
                  : 'تُحفظ نقاطك ومستواك وشاراتك ودفتر فوائدك في حساب دائم تفتحه من أي جهاز. احتفظ بكلمة المرور في مكان آمن.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            LabeledField(
              label: 'البريد الإلكتروني',
              field: TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.alternate_email)),
              ),
            ),
            const SizedBox(height: 10),
            LabeledField(
              label: 'كلمة المرور (8 أحرف على الأقل)',
              field: TextField(
                controller: _password,
                obscureText: _hide,
                textDirection: TextDirection.ltr,
                autofillHints: [_signIn ? AutofillHints.password : AutofillHints.newPassword],
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _hide ? 'إظهار' : 'إخفاء',
                    icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: TextStyle(color: theme.colorScheme.error))],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_signIn ? 'دخول' : 'احفظ مسيرتي'),
            ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة في «ملفي»: حال الحفظ، وزر الحفظ أو الدخول أو الخروج.
class AccountCard extends StatefulWidget {
  const AccountCard({super.key, required this.api});
  final GameApi api;

  @override
  State<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<AccountCard> {
  Future<void> _open({bool signIn = false}) async {
    final r = await showAccountSheet(context, widget.api, signIn: signIn);
    if (!mounted || r == null) return;
    if (r == 'signedIn') return restartGame(context, widget.api);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حُفظت مسيرتك، وتستطيع فتحها من أي جهاز ببريدك.')));
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل الخروج؟'),
        content: const Text('تبقى مسيرتك محفوظة في حسابك، وتعود إليها متى دخلت ببريدك وكلمة المرور.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('خروج')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await widget.api.signOut();
    if (mounted) restartGame(context, widget.api);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = widget.api.accountEmail;
    final saved = email != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(saved ? Icons.cloud_done_outlined : Icons.cloud_off_outlined, color: saved ? BrandColors.deepGreen : BrandColors.gold),
                const SizedBox(width: 10),
                Expanded(child: Text(saved ? 'مسيرتك محفوظة' : 'مسيرتك على هذا الجهاز فقط', style: theme.textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 6),
            if (saved)
              Text(email, style: theme.textTheme.bodyMedium, textDirection: TextDirection.ltr, textAlign: TextAlign.end)
            else
              Text('احفظها ببريدك لتفتحها من أي جهاز، ولا تضيع إن حذفت التطبيق أو غيّرت جوالك.', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 10),
            if (saved)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(onPressed: _signOut, icon: const Icon(Icons.logout), label: const Text('تسجيل الخروج')),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton.icon(
                    onPressed: () => _open(),
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: const Text('احفظ مسيرتي'),
                  ),
                  TextButton(onPressed: () => _open(signIn: true), child: const Text('لدي حساب محفوظ')),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// «احذف بياناتي» في آخر «ملفي»: يحذف حساب اللاعب نهائيًّا بعد التأكيد، ويعيد التطبيق إلى البداية.
class DeleteMyDataButton extends StatefulWidget {
  const DeleteMyDataButton({super.key, required this.api});
  final GameApi api;

  @override
  State<DeleteMyDataButton> createState() => _DeleteMyDataButtonState();
}

class _DeleteMyDataButtonState extends State<DeleteMyDataButton> {
  bool _deleting = false;

  Future<void> _deleteData() async {
    final saved = widget.api.accountEmail != null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف بياناتك نهائيًّا؟'),
        content: Text(
          'يُحذف من الخادم اسمك ومستواك ونقاطك وجولاتك وإجاباتك وشاراتك ودفتر فوائدك وبلاغاتك وصورتك'
          '${saved ? '، وحسابك المحفوظ ببريدك' : ''}، وتختفي من لوحات المتصدرين. لا يمكن التراجع عن هذا.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('احذف'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.api.deleteMyData();
    } on GameException catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    await (await LocalStore.open()).clearPlayerData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حُذفت بياناتك.')));
    restartGame(context, widget.api);
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: _deleting ? null : _deleteData,
        style: TextButton.styleFrom(foregroundColor: error),
        icon: _deleting
            ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.delete_forever_outlined),
        label: const Text('احذف بياناتي'),
      ),
    );
  }
}
