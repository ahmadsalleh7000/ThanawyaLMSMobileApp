import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/external_link.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/certificate.dart';

final certificateRepositoryProvider = Provider<CertificateRepository>(
  (ref) =>
      throw StateError('CertificateRepository must be supplied by bootstrap.'),
);

final certificatesProvider = FutureProvider<List<Certificate>>((ref) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(certificateRepositoryProvider).mine();
});

/// The certificate for [courseId], once loaded (null otherwise).
final courseCertificateProvider = Provider.family<Certificate?, String>((
  ref,
  courseId,
) {
  final list = ref.watch(certificatesProvider).value ?? const [];
  return list.where((c) => c.courseId == courseId).firstOrNull;
});

class CertificatesScreen extends ConsumerWidget {
  const CertificatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.certificatesTitle)),
      body: AsyncBody(
        value: ref.watch(certificatesProvider),
        onRetry: () => ref.invalidate(certificatesProvider),
        loading: const SkeletonList(itemHeight: 140, count: 2),
        data: (items) => RefreshIndicator(
          onRefresh: () => ref.refresh(certificatesProvider.future),
          child: items.isEmpty
              ? ListView(
                  children: [
                    const SizedBox(height: AppSpacing.xl),
                    AppStatusView(
                      title: l10n.noCertificatesTitle,
                      message: l10n.noCertificatesMessage,
                      icon: Icons.workspace_premium_outlined,
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) => Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppDimensions.readingMaxWidth,
                      ),
                      child: CertificateCard(certificate: items[index]),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class CertificateCard extends StatelessWidget {
  const CertificateCard({super.key, required this.certificate});
  final Certificate certificate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final date = DateFormat.yMMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(certificate.issuedAt);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: BorderSide(color: palette.streak, width: 6),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.workspace_premium_rounded,
                      color: palette.streak,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.pick(certificate.course, certificate.courseEn),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(l10n.certificateIssued(date)),
              const SizedBox(height: AppSpacing.xs),
              // Certificate ids are Latin codes; keep them LTR in Arabic.
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  Text(l10n.certificateId, style: theme.textTheme.bodySmall),
                  Text(
                    certificate.id,
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.copyCertificateId,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await Clipboard.setData(
                        ClipboardData(text: certificate.id),
                      );
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(content: Text(l10n.copied)));
                    },
                  ),
                ],
              ),
              if (certificate.verificationUrl != null) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () =>
                      openExternal(context, certificate.verificationUrl),
                  icon: const Icon(Icons.verified_outlined),
                  label: Text(l10n.verifyCertificate),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
