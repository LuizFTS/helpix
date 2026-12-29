import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/calculators/competence.dart';
import '../../domain/calculators/money.dart';
import '../../domain/models/models.dart';
import '../theme/theme.dart';

class HCard extends StatelessWidget {
  const HCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: cardShadow),
      child: Material(
        color: HColors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Valor em destaque: símbolo discreto e centavos menores nos tamanhos grandes.
class Money extends StatelessWidget {
  const Money(this.cents, {super.key, this.size = 24, this.color = HColors.ink});

  final int cents;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final parts = formatBRL(cents.abs()).replaceFirst('R\$ ', '').split(',');
    final big = size > 30;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: cents < 0 ? '-R\$ ' : 'R\$ ',
            style: (big ? HText.title : HText.bodySm).copyWith(color: color == HColors.ink ? HColors.muted : color),
          ),
          TextSpan(text: parts[0]),
          TextSpan(
            text: ',${parts[1]}',
            style: big ? TextStyle(fontSize: size * 2 / 3, color: HColors.faint) : null,
          ),
        ],
      ),
      semanticsLabel: formatBRL(cents),
      style: HText.display(size).copyWith(color: color),
      maxLines: 1,
    );
  }
}

class HProgress extends StatelessWidget {
  const HProgress(this.percent, {super.key, required this.label});

  final int percent;
  final String label;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(end: percent / 100),
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 400),
    curve: const Cubic(0.22, 1, 0.36, 1),
    builder: (_, value, _) => LinearProgressIndicator(
      value: value,
      minHeight: 8,
      color: HColors.primary,
      backgroundColor: HColors.track,
      borderRadius: BorderRadius.circular(99),
      semanticsLabel: label,
    ),
  );
}

class PaidRemaining extends StatelessWidget {
  const PaidRemaining({super.key, required this.paid, required this.remaining});

  final int paid;
  final int remaining;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: 8,
    children: [
      Text('Pago: ${formatBRL(paid)}', style: HText.bodySm.copyWith(color: HColors.primaryText)),
      Text(
        'Restante: ${formatBRL(remaining)}',
        style: HText.bodySm.copyWith(color: remaining > 0 ? HColors.remainingText : HColors.muted),
      ),
    ],
  );
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.background = HColors.subtle, this.foreground = HColors.onSubtle});

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: background, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(text, style: HText.labelSm.copyWith(color: foreground)),
    ),
  );
}

class HChip extends StatelessWidget {
  const HChip(this.text, {super.key, required this.selected, required this.onTap});

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(text),
    selected: selected,
    onSelected: (_) => onTap(),
    showCheckmark: false,
    shape: const StadiumBorder(),
    side: BorderSide.none,
    backgroundColor: HColors.subtle,
    selectedColor: HColors.ink,
    labelStyle: HText.labelSm.copyWith(color: selected ? Colors.white : HColors.onSubtle),
  );
}

class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.value, required this.options, required this.onChanged});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Material(
    color: HColors.background,
    shape: const StadiumBorder(),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final (v, text) in options)
            Expanded(
              child: Semantics(
                selected: v == value,
                button: true,
                child: Material(
                  color: v == value ? HColors.ink : Colors.transparent,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onChanged(v),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: HText.label.copyWith(color: v == value ? Colors.white : HColors.muted),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class MonthStepper extends StatelessWidget {
  const MonthStepper({super.key, required this.competence, required this.onMove, this.color = HColors.surface});

  final String competence;
  final ValueChanged<int> onMove;
  final Color color;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: const StadiumBorder(),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(tooltip: 'Mês anterior', onPressed: () => onMove(-1), icon: const Icon(Icons.chevron_left)),
        Text(monthLong(competence).toUpperCase(), style: HText.labelSm.copyWith(letterSpacing: 0.6)),
        IconButton(tooltip: 'Próximo mês', onPressed: () => onMove(1), icon: const Icon(Icons.chevron_right)),
      ],
    ),
  );
}

/// Valor no fim de uma linha: com fonte grande, encolhe em vez de estourar ou espremer o texto ao lado.
class RowMoney extends StatelessWidget {
  const RowMoney(this.cents, {super.key, this.color = HColors.ink});

  final int cents;
  final Color color;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 144),
    child: FittedBox(fit: BoxFit.scaleDown, child: Money(cents, color: color)),
  );
}

class HelpixLogo extends StatelessWidget {
  const HelpixLogo({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.15),
    decoration: BoxDecoration(color: HColors.ink, borderRadius: BorderRadius.circular(size * 0.4)),
    child: SvgPicture.asset('assets/helpix-simbolo.svg', excludeFromSemantics: true),
  );
}

/// Página de uma aba: logo, mês e conteúdo rolável, com carregamento e erro.
class HPage extends ConsumerWidget {
  const HPage({super.key, required this.builder, this.leading});

  final List<Widget> Function(List<Tx> txs, List<Account> accounts, String competence) builder;
  final Widget? leading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txs = ref.watch(transactionsProvider);
    final accounts = ref.watch(accountsProvider);
    final competence = ref.watch(competenceProvider);
    final error = txs.error ?? accounts.error;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              leading ?? const HelpixLogo(),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: MonthStepper(competence: competence, onMove: ref.read(competenceProvider.notifier).move),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          OfflineBanner(fromCache: txs.value?.fromCache ?? false),
          if (txs.value != null && accounts.value != null)
            ...builder(txs.value!.items, accounts.value!, competence)
          else if (error != null)
            Text('Não foi possível carregar os dados.\n$error', style: HText.body)
          else
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

/// Só aparece se os dados continuarem vindo do cache, para não piscar ao abrir o app.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key, required this.fromCache});

  final bool fromCache;

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(OfflineBanner old) {
    super.didUpdateWidget(old);
    if (old.fromCache != widget.fromCache) _sync();
  }

  void _sync() {
    _timer?.cancel();
    if (widget.fromCache) {
      _timer = Timer(const Duration(seconds: 3), () => setState(() => _visible = true));
    } else {
      _visible = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: HColors.remainingContainer, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 20, color: HColors.onRemainingContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sem conexão. Suas alterações ficam salvas aqui e sincronizam depois.',
              style: HText.bodySm.copyWith(color: HColors.onRemainingContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyCard extends StatelessWidget {
  const EmptyCard({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => HCard(
    child: SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          const Icon(Icons.receipt_long_outlined, color: HColors.muted),
          const SizedBox(height: 12),
          Text(title, style: HText.title, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(message, style: HText.bodySm.copyWith(color: HColors.muted), textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
