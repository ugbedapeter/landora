import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/inspection_status.dart';
import '../../../../shared/models/inspection.dart';
import '../../../agent/presentation/agent_shell.dart';
import '../../providers/inspection_providers.dart';
import '../widgets/inspection_card.dart';

enum InspectionFilter {
  action('Needs action'),
  upcoming('Upcoming'),
  closed('Past & closed'),
  all('All');

  const InspectionFilter(this.label);
  final String label;

  bool matches(InspectionRequest r, InspectionActor actor, DateTime now) =>
      switch (this) {
        action =>
          actor == InspectionActor.agent
              ? r.status == InspectionStatus.pending ||
                    (r.status == InspectionStatus.accepted &&
                        !r.scheduledFor.isAfter(now))
              : r.status == InspectionStatus.rescheduled,
        upcoming => r.status.isActive && r.displayTime.isAfter(now),
        closed => r.status.isClosed || !r.displayTime.isAfter(now),
        all => true,
      };
}

class _InspectionList extends StatefulWidget {
  const _InspectionList({
    required this.items,
    required this.actor,
    required this.emptyMessage,
  });

  final List<InspectionRequest> items;
  final InspectionActor actor;
  final String emptyMessage;

  @override
  State<_InspectionList> createState() => _InspectionListState();
}

class _InspectionListState extends State<_InspectionList> {
  late InspectionFilter _filter = InspectionFilter.values.firstWhere(
    (f) =>
        f != InspectionFilter.all &&
        widget.items.any((r) => f.matches(r, widget.actor, DateTime.now())),
    orElse: () => InspectionFilter.all,
  );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final shown = widget.items
        .where((r) => _filter.matches(r, widget.actor, now))
        .toList();
    if (_filter == InspectionFilter.closed) {
      shown.sort((a, b) => b.displayTime.compareTo(a.displayTime));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final f in InspectionFilter.values)
              ChoiceChip(
                label: Text(
                  '${f.label} (${widget.items.where((r) => f.matches(r, widget.actor, now)).length})',
                ),
                selected: f == _filter,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SwitchFade(
          trigger: _filter,
          child: shown.isEmpty
              ? EmptyState(
                  icon: Icons.event_available_outlined,
                  title: 'Nothing here',
                  message: widget.emptyMessage,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, r) in shown.indexed)
                      Reveal(
                        key: ValueKey(r.id),
                        delay: Duration(milliseconds: 60 * (i % 6)),
                        child: InspectionCard(request: r, actor: widget.actor),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Agent: inspection requests for their listings.
class AgentInspectionsScreen extends ConsumerWidget {
  const AgentInspectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspections = ref.watch(agentInspectionsProvider);
    return AgentPage(
      title: 'Inspections',
      subtitle: 'Accept, decline or suggest another time. Customers are notified of every change.',
      child: inspections.when(
        loading: () => const SkeletonBox(height: 200),
        error: (e, _) => InlineRetry(
          message: describeError(e),
          onRetry: () => ref.invalidate(agentInspectionsProvider),
        ),
        data: (items) => items.isEmpty
            ? const EmptyState(
                icon: Icons.event_available_outlined,
                title: 'No inspection requests',
                message: 'Requests to view your properties will appear here.',
              )
            : _InspectionList(
                items: items,
                actor: InspectionActor.agent,
                emptyMessage: 'No inspections match this filter.',
              ),
      ),
    );
  }
}

/// Customer: their inspection requests.
class MyInspectionsScreen extends ConsumerWidget {
  const MyInspectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspections = ref.watch(myInspectionsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My inspections'),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(RouteNames.account),
        ),
      ),
      body: RefreshIndicator.adaptive(
        onRefresh: () async => ref.invalidate(myInspectionsProvider),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ContentContainer(
            maxWidth: 760,
            verticalPadding: AppSpacing.xl,
            child: inspections.when(
              loading: () => const SkeletonBox(height: 200),
              error: (e, _) => InlineRetry(
                message: describeError(e),
                onRetry: () => ref.invalidate(myInspectionsProvider),
              ),
              data: (items) => items.isEmpty
                  ? EmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'No inspections yet',
                      message: 'Book a viewing from any property page.',
                      actionLabel: 'Find a property',
                      onAction: () => context.goNamed(RouteNames.properties),
                    )
                  : _InspectionList(
                      items: items,
                      actor: InspectionActor.customer,
                      emptyMessage: 'No inspections match this filter.',
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
