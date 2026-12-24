import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/nikkoo_spacing.dart';
import '../../../../core/theme/nikkoo_colors.dart';
import '../../../../core/widgets/nikkoo_buttons.dart';
import '../../../../core/widgets/nikkoo_error_state.dart';
import '../../../../core/widgets/nikkoo_loading_state.dart';
import '../../../../core/widgets/nikkoo_section_heading.dart';
import '../../../../shared/services/external_link_service.dart';
import '../models/notification_models.dart';
import '../services/notification_repository.dart';

/// Notifications, Delivery Logs, Template Library & Calendar Feed Hub.
class AdminNotificationsPage extends ConsumerStatefulWidget {
  const AdminNotificationsPage({super.key});

  @override
  ConsumerState<AdminNotificationsPage> createState() =>
      _AdminNotificationsPageState();
}

class _AdminNotificationsPageState extends ConsumerState<AdminNotificationsPage> {
  static const List<String> _channels = <String>['', 'WHATSAPP', 'EMAIL'];
  static const List<String> _audiences = <String>['', 'CUSTOMER', 'INTERNAL'];
  static const List<String> _statuses = <String>[
    '',
    'PENDING',
    'SENT',
    'DELIVERED',
    'READ',
    'FAILED',
    'SKIPPED_OPT_OUT',
  ];

  bool _loading = true;
  bool _busy = false;
  bool _showTemplates = false;
  String? _error;

  String _channelFilter = '';
  String _audienceFilter = '';
  String _statusFilter = '';

  NotificationProviderStatus? _providerStatus;
  List<NotificationTemplateModel> _templates = const <NotificationTemplateModel>[];
  List<NotificationLogModel> _logs = const <NotificationLogModel>[];
  CalendarFeedTokenInfo? _calendarFeed;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(notificationRepositoryProvider);
      final results = await Future.wait<dynamic>([
        repo.getProviderStatus(),
        repo.listTemplates(),
        repo.listNotifications(
          channel: _channelFilter.isEmpty ? null : _channelFilter,
          audience: _audienceFilter.isEmpty ? null : _audienceFilter,
          status: _statusFilter.isEmpty ? null : _statusFilter,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _providerStatus = results[0] as NotificationProviderStatus;
        _templates = results[1] as List<NotificationTemplateModel>;
        final paged = results[2];
        _logs = (paged as dynamic).items as List<NotificationLogModel>;
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _dispatch(String id) async {
    setState(() => _busy = true);
    try {
      final updated = await ref.read(notificationRepositoryProvider).dispatchById(id);
      await _load();
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Notification status: ${updated.status}')),
      );
    } catch (err) {
      await _load();
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dispatch result: $err')),
      );
    }
  }

  Future<void> _sweepReminders() async {
    setState(() => _busy = true);
    try {
      final count = await ref.read(notificationRepositoryProvider).sweepReminders();
      await _load();
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Checked upcoming reminders ($count processed).')),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sweep failed: $err')),
      );
    }
  }

  Future<void> _retryDue() async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(notificationRepositoryProvider).retryDue();
      await _load();
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Retry sweep: ${res.processed} checked, ${res.sent} sent, ${res.failed} failed.',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Retry failed: $err')),
      );
    }
  }

  Future<void> _generateFeed() async {
    setState(() => _busy = true);
    try {
      final info =
          await ref.read(notificationRepositoryProvider).generateCalendarFeedToken();
      if (!mounted) return;
      setState(() {
        _calendarFeed = info;
        _busy = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not generate feed token: $err')),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'DELIVERED':
      case 'READ':
        return NikkooColors.sageGreen;
      case 'SENT':
        return NikkooColors.softSkyBlue;
      case 'FAILED':
      case 'SKIPPED_OPT_OUT':
        return NikkooColors.pastelPink;
      default:
        return NikkooColors.butterYellow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'WhatsApp, Email & Calendar',
          eyebrowColor: NikkooColors.softSkyBlue,
          title: 'Notifications & Integrations',
          subtitle:
              'Track WhatsApp & email template delivery, retries, consent enforcement, operational reminders, and team calendar feeds.',
          trailing: NikkooSecondaryButton(
            label: 'Refresh',
            icon: Icons.refresh_rounded,
            onPressed: _load,
          ),
        ),
        const SizedBox(height: NikkooSpacing.md),
        Wrap(
          spacing: NikkooSpacing.sm,
          runSpacing: NikkooSpacing.sm,
          children: [
            NikkooSecondaryButton(
              label: _showTemplates ? 'View Delivery Logs' : 'View 16 Templates',
              icon: _showTemplates
                  ? Icons.list_alt_rounded
                  : Icons.article_outlined,
              onPressed: () => setState(() => _showTemplates = !_showTemplates),
            ),
            NikkooSecondaryButton(
              label: 'Run Reminders',
              icon: Icons.notifications_active_outlined,
              onPressed: _busy ? null : _sweepReminders,
            ),
            NikkooSecondaryButton(
              label: 'Retry Due',
              icon: Icons.replay_rounded,
              onPressed: _busy ? null : _retryDue,
            ),
          ],
        ),
        const SizedBox(height: NikkooSpacing.lg),
        if (_loading)
          const NikkooLoadingState(message: 'Loading notifications & providers...')
        else if (_error != null)
          NikkooErrorState(message: _error!, onRetry: _load)
        else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(NikkooSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Connected Transports & Authorised Calendar Feed',
                      style: textTheme.titleMedium),
                  const SizedBox(height: NikkooSpacing.sm),
                  Wrap(
                    spacing: NikkooSpacing.sm,
                    runSpacing: NikkooSpacing.sm,
                    children: [
                      Chip(
                        backgroundColor: _providerStatus?.whatsappConfigured == true
                            ? NikkooColors.sageGreen
                            : NikkooColors.butterYellow,
                        label: Text(
                          'WhatsApp (${_providerStatus?.whatsappProvider}): '
                          '${_providerStatus?.whatsappConfigured == true ? 'Configured' : 'Credentials Not Set'}',
                        ),
                      ),
                      Chip(
                        backgroundColor: _providerStatus?.emailConfigured == true
                            ? NikkooColors.sageGreen
                            : NikkooColors.butterYellow,
                        label: Text(
                          'Email (${_providerStatus?.emailProvider}): '
                          '${_providerStatus?.emailConfigured == true ? 'Configured' : 'Credentials Not Set'}',
                        ),
                      ),
                      NikkooSecondaryButton(
                        label: _calendarFeed == null
                            ? 'Generate Calendar .ics Feed'
                            : 'Refresh Feed URL',
                        icon: Icons.calendar_month_outlined,
                        onPressed: _busy ? null : _generateFeed,
                      ),
                    ],
                  ),
                  if (_calendarFeed != null) ...[
                    const SizedBox(height: NikkooSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(NikkooSpacing.sm),
                      decoration: BoxDecoration(
                        color: NikkooColors.softCream,
                        borderRadius: BorderRadius.circular(NikkooRadii.sm),
                        border: Border.all(color: NikkooColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Authorised Team Feed: ${_calendarFeed!.feedUrl}',
                              style: textTheme.bodySmall,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: _calendarFeed!.feedUrl),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Calendar feed URL copied'),
                                ),
                              );
                            },
                            child: const Text('Copy URL'),
                          ),
                          TextButton(
                            onPressed: () => ref
                                .read(externalLinkServiceProvider)
                                .openExternalUrl(_calendarFeed!.feedUrl),
                            child: const Text('Open .ics'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: NikkooSpacing.lg),
          if (_showTemplates) ...[
            Text('Approved Notification Templates (${_templates.length})',
                style: textTheme.titleLarge),
            const SizedBox(height: NikkooSpacing.sm),
            for (final tpl in _templates)
              Padding(
                padding: const EdgeInsets.only(bottom: NikkooSpacing.xs),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(NikkooSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: NikkooSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(tpl.title, style: textTheme.titleMedium),
                            Chip(label: Text(tpl.audience)),
                            Chip(label: Text(tpl.whatsappTemplateName)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Email Subject: ${tpl.emailSubject}',
                            style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
              ),
          ] else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NikkooSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Filter Delivery Logs', style: textTheme.titleMedium),
                    const SizedBox(height: NikkooSpacing.xs),
                    Wrap(
                      spacing: NikkooSpacing.xs,
                      runSpacing: NikkooSpacing.xs,
                      children: [
                        for (final c in _channels)
                          ChoiceChip(
                            label: Text(c.isEmpty ? 'All Channels' : c),
                            selected: _channelFilter == c,
                            onSelected: (_) {
                              setState(() => _channelFilter = c);
                              _load();
                            },
                          ),
                        for (final a in _audiences)
                          ChoiceChip(
                            label: Text(a.isEmpty ? 'All Audiences' : a),
                            selected: _audienceFilter == a,
                            onSelected: (_) {
                              setState(() => _audienceFilter = a);
                              _load();
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: NikkooSpacing.xs),
                    Wrap(
                      spacing: NikkooSpacing.xs,
                      runSpacing: NikkooSpacing.xs,
                      children: [
                        for (final s in _statuses)
                          ChoiceChip(
                            label: Text(s.isEmpty ? 'All Statuses' : s),
                            selected: _statusFilter == s,
                            onSelected: (_) {
                              setState(() => _statusFilter = s);
                              _load();
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: NikkooSpacing.md),
            if (_logs.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(NikkooSpacing.xl),
                  child: Text('No notification records match the current filters.'),
                ),
              )
            else
              for (final log in _logs)
                Padding(
                  padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(NikkooSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: NikkooSpacing.xs,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(log.templateKey, style: textTheme.titleMedium),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _statusColor(log.status),
                                        borderRadius: BorderRadius.circular(
                                          NikkooRadii.pill,
                                        ),
                                      ),
                                      child: Text(log.status,
                                          style: textTheme.labelSmall),
                                    ),
                                    Chip(label: Text('${log.channel} • ${log.audience}')),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Recipient: ${log.recipient} • Attempts: ${log.attempts}',
                                  style: textTheme.bodySmall,
                                ),
                                if (log.renderedBody != null &&
                                    log.renderedBody!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(log.renderedBody!,
                                        style: textTheme.bodySmall),
                                  ),
                                if (log.errorMessage != null &&
                                    log.errorMessage!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      'Last error: ${log.errorMessage}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: NikkooColors.error,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (log.status == 'PENDING' || log.status == 'FAILED')
                            NikkooSecondaryButton(
                              label: 'Dispatch',
                              icon: Icons.send_outlined,
                              onPressed: _busy ? null : () => _dispatch(log.id),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ],
      ],
    );
  }
}
