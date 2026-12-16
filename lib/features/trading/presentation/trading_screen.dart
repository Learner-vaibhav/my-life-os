import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class TradingScreen extends ConsumerStatefulWidget {
  const TradingScreen({super.key});

  @override
  ConsumerState<TradingScreen> createState() => _TradingScreenState();
}

class _TradingScreenState extends ConsumerState<TradingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);

    return StreamBuilder<List<TradingChallenge>>(
      stream: db.watchTradingChallenges(),
      builder: (context, chSnap) {
        final challenges = chSnap.data ?? [];
        return StreamBuilder<List<Trade>>(
          stream: db.watchTrades(),
          builder: (context, trSnap) {
            final tradesList = trSnap.data ?? [];
            return StreamBuilder<List<ChartAnalysisChecklist>>(
              stream: db.watchChartChecklists(),
              builder: (context, clSnap) {
                final checklists = clSnap.data ?? [];
                final analytics =
                    db.computeTradingAnalytics(tradesList, checklists);

                return Column(
                  children: [
                    Material(
                      color: Theme.of(context).colorScheme.surface,
                      child: TabBar(
                        controller: _tabController,
                        isScrollable: true,
                        tabs: const [
                          Tab(text: 'Trading Dashboard & Analytics'),
                          Tab(text: '100 Trades Challenge'),
                          Tab(text: 'Trade Journal'),
                          Tab(text: 'Chart Analysis Checklist'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _TradingDashboardTab(analytics: analytics),
                          _HundredTradesChallengeTab(
                            challenges: challenges,
                            trades: tradesList,
                          ),
                          _TradeJournalTab(
                            challenges: challenges,
                            trades: tradesList,
                          ),
                          _ChartAnalysisTab(checklists: checklists),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _TradingDashboardTab extends StatelessWidget {
  const _TradingDashboardTab({required this.analytics});

  final TradingAnalyticsSummary analytics;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _MetricBox(label: 'Total Trades', value: '${analytics.totalTrades}'),
            _MetricBox(label: 'Completed', value: '${analytics.completedTrades}'),
            _MetricBox(
              label: 'Win / Loss / BE',
              value: '${analytics.wins}W / ${analytics.losses}L / ${analytics.breakevens}BE',
            ),
            _MetricBox(
              label: 'Win Rate',
              value: '${analytics.winRate.toStringAsFixed(1)}%',
            ),
            _MetricBox(
              label: 'Average R:R',
              value: '1:${analytics.averageRr.toStringAsFixed(2)}',
            ),
            _MetricBox(
              label: 'Total Net R',
              value: '${analytics.netR >= 0 ? '+' : ''}${analytics.netR.toStringAsFixed(2)}R',
              valueColor: analytics.netR >= 0
                  ? AppColors.tradingProfit
                  : AppColors.tradingLoss,
            ),
            _MetricBox(
              label: 'Valid Analysis Days',
              value: '${analytics.validAnalysisDays}',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cumulative R-Multiple Equity Curve (Backtest & Research)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 220,
                  child: analytics.cumulativeRSeries.isEmpty
                      ? const Center(
                          child: Text(
                            'Record completed trades to plot your cumulative R curve.',
                          ),
                        )
                      : LineChart(
                          LineChartData(
                            borderData: FlBorderData(show: true),
                            lineBarsData: [
                              LineChartBarData(
                                spots: analytics.cumulativeRSeries
                                    .asMap()
                                    .entries
                                    .map((e) => FlSpot(
                                        (e.key + 1).toDouble(), e.value))
                                    .toList(),
                                isCurved: false,
                                color: AppColors.tradingProfit,
                                barWidth: 2.5,
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _BreakdownCard(title: 'Strategy-Wise Performance', map: analytics.byStrategy),
        const SizedBox(height: 12),
        _BreakdownCard(title: 'Instrument-Wise Performance', map: analytics.byInstrument),
        const SizedBox(height: 12),
        _BreakdownCard(title: 'Session-Wise Performance', map: analytics.bySession),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly R Performance',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (analytics.byMonth.isEmpty)
                  const Text('No monthly performance data yet.')
                else
                  ...analytics.byMonth.entries.map(
                    (e) => ListTile(
                      dense: true,
                      title: Text(e.key),
                      trailing: Text(
                        '${e.value >= 0 ? '+' : ''}${e.value.toStringAsFixed(2)}R',
                        style: AppTypography.tabularMetric.copyWith(
                          color: e.value >= 0
                              ? AppColors.tradingProfit
                              : AppColors.tradingLoss,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (analytics.recordedMistakes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mistake Analysis Log',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...analytics.recordedMistakes.map(
                    (m) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('• $m'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 175,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.merge(
                      AppTypography.tabularMetric.copyWith(color: valueColor),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({required this.title, required this.map});

  final String title;
  final Map<String, ({int count, int wins, double netR})> map;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (map.isEmpty)
              const Text('No trades recorded yet.')
            else
              ...map.entries.map((e) {
                final wr = e.value.count == 0
                    ? 0.0
                    : (e.value.wins / e.value.count) * 100.0;
                return ListTile(
                  dense: true,
                  title: Text(e.key),
                  subtitle: Text(
                    '${e.value.count} trades • Win rate ${wr.toStringAsFixed(0)}%',
                  ),
                  trailing: Text(
                    '${e.value.netR >= 0 ? '+' : ''}${e.value.netR.toStringAsFixed(2)}R',
                    style: AppTypography.tabularMetric.copyWith(
                      color: e.value.netR >= 0
                          ? AppColors.tradingProfit
                          : AppColors.tradingLoss,
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _HundredTradesChallengeTab extends ConsumerWidget {
  const _HundredTradesChallengeTab({
    required this.challenges,
    required this.trades,
  });

  final List<TradingChallenge> challenges;
  final List<Trade> trades;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '100-Trade Strategy Backtesting Challenges',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            FilledButton.icon(
              onPressed: () => _showCreateChallengeDialog(context, db),
              icon: const Icon(Icons.add),
              label: const Text('New 100-Trade Challenge'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (challenges.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No 100-Trade Challenge created yet. Start one for a single strategy (e.g. SMC Liquidity Sweep + MSS on XAUUSD 15m/5m) to track 0 to 100 backtested trades cleanly.',
              ),
            ),
          )
        else
          ...challenges.map((ch) {
            final chTrades = trades
                .where((t) => t.challengeId == ch.id && t.outcome != 'open')
                .toList();
            final wins = chTrades.where((t) => t.outcome == 'win').length;
            final netR = chTrades.fold<double>(0.0, (s, t) => s + t.realizedR);
            final progress = (chTrades.length / ch.targetTradeCount).clamp(0.0, 1.0);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              ch.title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${chTrades.length} / ${ch.targetTradeCount}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Strategy: ${ch.strategyName} • Instrument: ${ch.instrument} • TF: ${ch.timeframe} • Start: ${DateFormat('dd MMM yyyy').format(ch.startDate)}',
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        color: AppColors.tradingProfit,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Win Rate: ${chTrades.isEmpty ? 0 : ((wins / chTrades.length) * 100).toStringAsFixed(1)}% • Net: ${netR >= 0 ? '+' : ''}${netR.toStringAsFixed(2)}R',
                            style: AppTypography.tabularMetric,
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _showRecordTradeDialog(
                              context,
                              db,
                              challenges,
                              preselectedChallenge: ch,
                            ),
                            icon: const Icon(Icons.add_chart, size: 18),
                            label: const Text('Log Trade #'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showCreateChallengeDialog(
    BuildContext context,
    AppDatabase db,
  ) async {
    final titleCtrl = TextEditingController();
    final stratCtrl = TextEditingController();
    final instCtrl = TextEditingController(text: 'XAUUSD');
    final tfCtrl = TextEditingController(text: '4H/1H POI -> 15m/5m MSS');
    var allowMixed = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create 100-Trade Challenge'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Challenge Name (e.g. XAUUSD SMC Sample #1)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: stratCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Strategy Name (Locked to this challenge)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: instCtrl,
                  decoration: const InputDecoration(labelText: 'Instrument'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: tfCtrl,
                  decoration: const InputDecoration(labelText: 'Timeframe'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow mixed strategies (off by default)'),
                  value: allowMixed,
                  onChanged: (v) => setDialogState(() => allowMixed = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty ||
                    stratCtrl.text.trim().isEmpty) {
                  return;
                }
                await db.createTradingChallenge(
                  title: titleCtrl.text.trim(),
                  strategyName: stratCtrl.text.trim(),
                  instrument: instCtrl.text.trim(),
                  timeframe: tfCtrl.text.trim(),
                  startDate: DateTime.now(),
                  allowMixedStrategies: allowMixed,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TradeJournalTab extends ConsumerWidget {
  const _TradeJournalTab({
    required this.challenges,
    required this.trades,
  });

  final List<TradingChallenge> challenges;
  final List<Trade> trades;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRecordTradeDialog(context, db, challenges),
        icon: const Icon(Icons.add),
        label: const Text('Record Trade'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (trades.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No trades recorded yet. Click "Record Trade" to log backtest or journal entries.',
                ),
              ),
            )
          else
            ...trades.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    title: Text(
                      '#${t.tradeNumber} • ${t.instrument} (${t.session}) — ${t.strategy}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${DateFormat('dd MMM yyyy').format(t.tradeDate)} • Bias: ${t.higherTimeframeBias} • POI: ${t.higherTimeframePoi}\nEntry: ${t.entryPrice} | SL: ${t.stopLoss} | TP: ${t.takeProfit} | RR: 1:${t.plannedRr.toStringAsFixed(1)}',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${t.outcome.toUpperCase()} (${t.realizedR >= 0 ? '+' : ''}${t.realizedR.toStringAsFixed(2)}R)',
                          style: AppTypography.tabularMetric.copyWith(
                            color: t.outcome == 'win'
                                ? AppColors.tradingProfit
                                : (t.outcome == 'loss'
                                    ? AppColors.tradingLoss
                                    : AppColors.tradingNeutral),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => db.deleteTrade(t.id),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 72),
        ],
      ),
    );
  }
}

Future<void> _showRecordTradeDialog(
  BuildContext context,
  AppDatabase db,
  List<TradingChallenge> challenges, {
  TradingChallenge? preselectedChallenge,
}) async {
  TradingChallenge? selectedChallenge = preselectedChallenge;
  final instrumentCtrl =
      TextEditingController(text: preselectedChallenge?.instrument ?? 'XAUUSD');
  var session = 'London';
  final strategyCtrl =
      TextEditingController(text: preselectedChallenge?.strategyName ?? '');
  var htfBias = 'Bullish';
  final poiCtrl = TextEditingController(text: '4H Order Block / Liquidity Sweep');
  final entryCtrl = TextEditingController();
  final slCtrl = TextEditingController();
  final tpCtrl = TextEditingController();
  var outcome = 'win';
  final realizedRCtrl = TextEditingController(text: '4.0');
  final entryNotesCtrl = TextEditingController();
  final exitNotesCtrl = TextEditingController();
  final mistakesCtrl = TextEditingController();
  final lessonsCtrl = TextEditingController();
  final screenshots = <String>[];

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        final entry = double.tryParse(entryCtrl.text) ?? 0;
        final sl = double.tryParse(slCtrl.text) ?? 0;
        final tp = double.tryParse(tpCtrl.text) ?? 0;
        final risk = (entry - sl).abs();
        final reward = (tp - entry).abs();
        final calcRr = risk > 0 ? reward / risk : 0.0;

        return AlertDialog(
          title: const Text('Record Backtest / Journal Trade'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (challenges.isNotEmpty)
                    DropdownButtonFormField<TradingChallenge?>(
                      value: selectedChallenge,
                      decoration: const InputDecoration(
                        labelText: 'Link to 100-Trade Challenge (Optional)',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Standalone Journal Trade'),
                        ),
                        ...challenges.map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text('${c.title} (${c.strategyName})'),
                          ),
                        ),
                      ],
                      onChanged: (c) => setDialogState(() {
                        selectedChallenge = c;
                        if (c != null) {
                          strategyCtrl.text = c.strategyName;
                          instrumentCtrl.text = c.instrument;
                        }
                      }),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: instrumentCtrl,
                          decoration: const InputDecoration(labelText: 'Instrument'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: session,
                          decoration: const InputDecoration(labelText: 'Session'),
                          items: AppConstants.defaultTradingSessions
                              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) => setDialogState(() => session = v ?? 'London'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: strategyCtrl,
                    decoration: const InputDecoration(labelText: 'Strategy Name'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: htfBias,
                          decoration: const InputDecoration(labelText: 'HTF Bias'),
                          items: const [
                            DropdownMenuItem(value: 'Bullish', child: Text('Bullish')),
                            DropdownMenuItem(value: 'Bearish', child: Text('Bearish')),
                            DropdownMenuItem(value: 'Range', child: Text('Range')),
                          ],
                          onChanged: (v) => setDialogState(() => htfBias = v ?? 'Bullish'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: poiCtrl,
                          decoration: const InputDecoration(labelText: 'HTF POI'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: entryCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Entry Price'),
                          onChanged: (_) => setDialogState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: slCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stop Loss'),
                          onChanged: (_) => setDialogState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: tpCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Take Profit'),
                          onChanged: (_) => setDialogState(() {}),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('Calculated Planned R:R = 1:${calcRr.toStringAsFixed(2)}'),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: outcome,
                          decoration: const InputDecoration(labelText: 'Trade Outcome'),
                          items: const [
                            DropdownMenuItem(value: 'win', child: Text('Win')),
                            DropdownMenuItem(value: 'loss', child: Text('Loss')),
                            DropdownMenuItem(value: 'breakeven', child: Text('Breakeven')),
                            DropdownMenuItem(value: 'open', child: Text('Open / Running')),
                          ],
                          onChanged: (v) => setDialogState(() {
                            outcome = v ?? 'win';
                            if (outcome == 'loss') realizedRCtrl.text = '-1.0';
                            if (outcome == 'breakeven') realizedRCtrl.text = '0.0';
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: realizedRCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Profit/Loss in R'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: entryNotesCtrl,
                    decoration: const InputDecoration(labelText: 'Entry & Exit Notes'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: mistakesCtrl,
                    decoration: const InputDecoration(labelText: 'Mistakes (if any)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: lessonsCtrl,
                    decoration: const InputDecoration(labelText: 'Key Lesson'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final res = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            allowMultiple: true,
                          );
                          if (res != null) {
                            setDialogState(() {
                              screenshots.addAll(
                                res.paths.whereType<String>(),
                              );
                            });
                          }
                        },
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: Text('Attach Screenshots (${screenshots.length})'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await db.recordTrade(
                    challengeId: selectedChallenge?.id,
                    tradeDate: DateTime.now(),
                    instrument: instrumentCtrl.text.trim(),
                    session: session,
                    strategy: strategyCtrl.text.trim().isEmpty
                        ? 'SMC Price Action'
                        : strategyCtrl.text.trim(),
                    higherTimeframeBias: htfBias,
                    higherTimeframePoi: poiCtrl.text.trim(),
                    entryPrice: entry,
                    stopLoss: sl,
                    takeProfit: tp,
                    plannedRr: calcRr,
                    outcome: outcome,
                    realizedR: double.tryParse(realizedRCtrl.text) ?? 0.0,
                    entryNotes: entryNotesCtrl.text.trim(),
                    exitNotes: exitNotesCtrl.text.trim(),
                    mistakes: mistakesCtrl.text.trim(),
                    lessons: lessonsCtrl.text.trim(),
                    screenshotPaths: screenshots,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                }
              },
              child: const Text('Save Trade'),
            ),
          ],
        );
      },
    ),
  );
}

class _ChartAnalysisTab extends ConsumerStatefulWidget {
  const _ChartAnalysisTab({required this.checklists});

  final List<ChartAnalysisChecklist> checklists;

  @override
  ConsumerState<_ChartAnalysisTab> createState() => _ChartAnalysisTabState();
}

class _ChartAnalysisTabState extends ConsumerState<_ChartAnalysisTab> {
  final _instrumentCtrl = TextEditingController(text: 'XAUUSD');
  final _notesCtrl = TextEditingController();
  String _session = 'London';
  String _bias = 'Bullish';
  String _decision = 'no_trade';
  late List<bool> _checked;

  @override
  void initState() {
    super.initState();
    _checked = List<bool>.filled(AppConstants.defaultSmcChecklistSteps.length, false);
  }

  @override
  void dispose() {
    _instrumentCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily SMC / ICT Chart Analysis Checklist',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Selecting "No Trade (Valid Discipline)" counts as a completed analysis day, never a failed trading day.',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: 140,
                      child: TextField(
                        controller: _instrumentCtrl,
                        decoration: const InputDecoration(labelText: 'Instrument'),
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: DropdownButtonFormField<String>(
                        value: _session,
                        decoration: const InputDecoration(labelText: 'Session'),
                        items: AppConstants.defaultTradingSessions
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) => setState(() => _session = v ?? 'London'),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        value: _bias,
                        decoration: const InputDecoration(labelText: 'HTF Bias'),
                        items: const [
                          DropdownMenuItem(value: 'Bullish', child: Text('Bullish')),
                          DropdownMenuItem(value: 'Bearish', child: Text('Bearish')),
                          DropdownMenuItem(value: 'Range', child: Text('Range')),
                        ],
                        onChanged: (v) => setState(() => _bias = v ?? 'Bullish'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...List.generate(AppConstants.defaultSmcChecklistSteps.length, (i) {
                  return CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _checked[i],
                    title: Text(AppConstants.defaultSmcChecklistSteps[i]),
                    onChanged: (v) => setState(() => _checked[i] = v ?? false),
                  );
                }),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _decision,
                  decoration: const InputDecoration(labelText: 'Session Trade Decision'),
                  items: const [
                    DropdownMenuItem(
                      value: 'no_trade',
                      child: Text('No Trade — Valid Analysis Discipline'),
                    ),
                    DropdownMenuItem(
                      value: 'execute_trade',
                      child: Text('Execute Setup (A+ Alignment)'),
                    ),
                    DropdownMenuItem(
                      value: 'wait_confirmation',
                      child: Text('Wait for LTF MSS / Displacement'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _decision = v ?? 'no_trade'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Session POI & Liquidity Notes',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final items = List.generate(
                      AppConstants.defaultSmcChecklistSteps.length,
                      (i) => {
                        'step': AppConstants.defaultSmcChecklistSteps[i],
                        'checked': _checked[i],
                      },
                    );
                    await db.saveChartAnalysisChecklist(
                      analysisDate: AppDatabase.dateKey(DateTime.now()),
                      instrument: _instrumentCtrl.text.trim(),
                      session: _session,
                      higherTimeframeBias: _bias,
                      items: items,
                      decision: _decision,
                      summaryNotes: _notesCtrl.text.trim(),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Chart analysis logged (counts as valid analysis activity).',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Save Analysis Session'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Recorded Analysis Sessions (${widget.checklists.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...widget.checklists.map(
          (c) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                title: Text('${c.analysisDate} • ${c.instrument} (${c.session})'),
                subtitle: Text('Decision: ${c.decision.toUpperCase()} • ${c.summaryNotes}'),
                trailing: const Chip(label: Text('Valid Analysis')),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
