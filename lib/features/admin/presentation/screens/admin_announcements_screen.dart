import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/admin_entities.dart';
import '../../domain/admin_repository.dart';
import '../../providers/admin_providers.dart';
import '../widgets/admin_widgets.dart';

/// Send a notification to customers, agents or both: it lands in their
/// notifications and, on Android, as a push. Lists what was sent lately.
class AdminAnnouncementsScreen extends ConsumerWidget {
  const AdminAnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sent = ref.watch(adminAnnouncementsProvider);
    final history = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Recently sent', style: context.text.titleMedium),
        const SizedBox(height: AppSpacing.md),
        AdminAsync<List<Announcement>>(
          value: sent,
          onRetry: () => ref.invalidate(adminAnnouncementsProvider),
          isEmpty: (list) => list.isEmpty,
          emptyIcon: Icons.notifications_none_rounded,
          emptyTitle: 'Nothing sent yet',
          emptyMessage: 'Announcements you send appear here.',
          builder: (list) => Column(
            children: [
              for (final a in list) ...[
                _SentAnnouncement(a),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        ),
      ],
    );

    return AdminPage(
      title: 'Announcements',
      subtitle:
          'Send a notification to customers and agents. It appears in their '
          'notifications in the app, and as a push on Android phones.',
      child: context.isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(flex: 3, child: _AnnouncementForm()),
                const SizedBox(width: AppSpacing.xl),
                Expanded(flex: 2, child: history),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _AnnouncementForm(),
                const SizedBox(height: AppSpacing.xxl),
                history,
              ],
            ),
    );
  }
}

class _AnnouncementForm extends ConsumerStatefulWidget {
  const _AnnouncementForm();

  @override
  ConsumerState<_AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends ConsumerState<_AnnouncementForm> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  var _audience = AnnouncementAudience.everyone;
  var _link = AnnouncementLink.none;
  var _sending = false;

  /// Bumped when the link is reset from code, so the dropdown shows it.
  var _linkReset = 0;

  void _resetLink() {
    _link = AnnouncementLink.none;
    _linkReset++;
  }

  @override
  void initState() {
    super.initState();
    // Keeps the preview in step with what's typed.
    _title.addListener(_refresh);
    _body.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _setAudience(AnnouncementAudience a) => setState(() {
    _audience = a;
    // Agent screens make no sense for customers.
    if (_link.agentsOnly && a != AnnouncementAudience.agents) _resetLink();
  });

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final who = switch (_audience) {
      AnnouncementAudience.everyone => 'all customers and agents',
      AnnouncementAudience.customers => 'all customers',
      AnnouncementAudience.agents => 'all agents',
    };
    final ok = await confirmAdmin(
      context,
      title: 'Send to $who?',
      message:
          '“${_title.text.trim()}” will appear in their notifications, and '
          'Android users get it as a push. You can’t take it back.',
      confirm: 'Send',
    );
    if (!ok || !mounted) return;

    setState(() => _sending = true);
    try {
      final result = await ref
          .read(adminRepositoryProvider)
          .sendAnnouncement(
            audience: _audience,
            title: _title.text,
            body: _body.text,
            link: _link,
          );
      ref.invalidate(adminAnnouncementsProvider);
      _title.clear();
      _body.clear();
      setState(_resetLink);
      if (mounted) context.showSnack(_sentMessage(result));
    } catch (e) {
      if (mounted) context.showSnack(describeError(e), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Send to', style: context.text.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<AnnouncementAudience>(
              key: const Key('announcement-audience'),
              showSelectedIcon: false,
              segments: [
                for (final a in AnnouncementAudience.values)
                  ButtonSegment(value: a, label: Text(a.label)),
              ],
              selected: {_audience},
              onSelectionChanged: _sending
                  ? null
                  : (s) => _setAudience(s.single),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              key: const Key('announcement-title'),
              controller: _title,
              enabled: !_sending,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'e.g. New listings in Lekki this week',
              ),
              validator: AdminValidator.announcementTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: const Key('announcement-body'),
              controller: _body,
              enabled: !_sending,
              maxLength: 300,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Message',
                alignLabelWithHint: true,
              ),
              validator: AdminValidator.announcementBody,
            ),
            const SizedBox(height: AppSpacing.sm),
            KeyedSubtree(
              key: ValueKey(_linkReset),
              child: DropdownButtonFormField<AnnouncementLink>(
                key: const Key('announcement-link'),
                initialValue: _link,
                decoration: const InputDecoration(
                  labelText: 'When tapped, open',
                ),
                items: [
                  for (final l in AnnouncementLink.forAudience(_audience))
                    DropdownMenuItem(value: l, child: Text(l.label)),
                ],
                onChanged: _sending
                    ? null
                    : (l) => setState(() => _link = l ?? AnnouncementLink.none),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Preview', style: context.text.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            _PushPreview(title: _title.text, body: _body.text),
            const SizedBox(height: AppSpacing.xl),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: const Key('send-announcement'),
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(_sending ? 'Sending…' : 'Send'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _sentMessage(AnnouncementResult r) {
  String people(int n) =>
      n == 1 ? '1 person' : '${Formatters.number(n)} people';
  if (r.recipients == 0) return 'Sent, but nobody is in that group yet.';
  return 'Sent to ${people(r.recipients)} · '
      '${r.phones == 0 ? 'none' : Formatters.number(r.phones)} with the Android app';
}

/// Roughly how the push looks on an Android phone.
class _PushPreview extends StatelessWidget {
  const _PushPreview({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = title.trim();
    final b = body.trim();
    return Container(
      key: const Key('announcement-preview'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface,
        borderRadius: AppRadius.brMd,
        border: Border.all(color: context.tokens.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: context.colors.primary,
            child: Icon(
              Icons.home_rounded,
              size: 16,
              color: context.colors.onPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Landora · now',
                  style: context.text.labelSmall?.copyWith(
                    color: context.tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.isEmpty ? 'Your title' : t,
                  style: context.text.titleSmall?.copyWith(
                    color: t.isEmpty ? context.tokens.textSecondary : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  b.isEmpty ? 'Your message' : b,
                  style: context.text.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SentAnnouncement extends StatelessWidget {
  const _SentAnnouncement(this.announcement);
  final Announcement announcement;

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    final link = AnnouncementLink.fromRoute(a.route);
    return AdminCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: AdminRow(
        title: a.title,
        subtitle: a.body,
        meta: [
          StatusPill(a.audience.label, color: context.colors.primary),
          Text(Formatters.dateTime(a.sentAt), style: context.text.bodySmall),
          Text(
            '${Formatters.number(a.result.recipients)} reached · '
            '${Formatters.number(a.result.phones)} on Android',
            style: context.text.bodySmall,
          ),
          if (link != AnnouncementLink.none)
            Text('Opens ${link.label}', style: context.text.bodySmall),
        ],
      ),
    );
  }
}
