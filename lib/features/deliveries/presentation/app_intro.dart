import 'package:flutter/material.dart';

import '../../../app/theme.dart';

const _brandDeep = Color(0xFFD94A14);

/// Orange gradient banner with a faint van in the corner. Used for the
/// welcome message and for the active batch.
class BrandBanner extends StatelessWidget {
  const BrandBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [brandOrange, _brandDeep],
      ),
      boxShadow: [
        BoxShadow(
          color: brandOrange.withValues(alpha: 0.18),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -18,
          bottom: -22,
          child: Icon(
            Icons.local_shipping,
            size: 128,
            color: Colors.white.withValues(alpha: 0.14),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: IconTheme.merge(
              data: const IconThemeData(color: Colors.white),
              child: child,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Welcome banner: what the app is for, in one glance.
class WelcomeBanner extends StatelessWidget {
  const WelcomeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BrandBanner(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BEM-VINDO',
            style: text.labelMedium?.copyWith(
              color: Colors.white70,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'As entregas do dia, organizadas por prédio e piso.',
            style: text.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Digitalize cada encomenda e a app agrupa-as para fazer a rota '
            'sem voltar atrás.',
            style: text.bodyMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 14),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(icon: Icons.wifi_off, label: 'Funciona sem Internet'),
              _Pill(icon: Icons.lock_outline, label: 'Dados só no telemóvel'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

/// The four steps of the workflow, as a collapsible card.
class HowItWorks extends StatelessWidget {
  const HowItWorks({super.key, this.initiallyExpanded = false});

  final bool initiallyExpanded;

  static const _steps = [
    (
      Icons.qr_code_scanner,
      'Ler o código de barras',
      'Aponte a câmara à etiqueta. O número de seguimento é lido '
          'automaticamente, ou pode escrevê-lo.',
    ),
    (
      Icons.photo_camera_outlined,
      'Fotografar a etiqueta',
      'O texto é lido no próprio telemóvel: destinatário, morada, código '
          'postal, andar e porta. A fotografia é apagada logo a seguir.',
    ),
    (
      Icons.edit_note,
      'Confirmar e corrigir',
      'Reveja os campos assinalados e corrija o que for preciso antes de '
          'guardar.',
    ),
    (
      Icons.apartment,
      'Entregar por prédio e piso',
      'As encomendas ficam agrupadas por prédio e piso. Marque cada uma como '
          'entregue ou falhada.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Theme(
        // No divider lines around the expanded tile.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          shape: const Border(),
          leading: Icon(Icons.lightbulb_outline, color: scheme.primary),
          title: Text(
            'Como funciona',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: const Text('Quatro passos, do camião à porta'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            for (final (i, (icon, title, body)) in _steps.indexed)
              _Step(
                number: i + 1,
                icon: icon,
                title: title,
                body: body,
                last: i == _steps.length - 1,
              ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.icon,
    required this.title,
    required this.body,
    required this.last,
  });

  final int number;
  final IconData icon;
  final String title;
  final String body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Numbered dot with a line down to the next step.
          Column(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                child: Text(
                  '$number',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: scheme.primary.withValues(alpha: 0.25),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 5, bottom: last ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 20, color: scheme.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
