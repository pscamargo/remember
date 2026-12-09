import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:remember/app_state.dart';
import 'package:remember/models.dart';
import 'package:remember/shopping.dart';
import 'package:remember/updater.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('addDuration', () {
    test('dias mantêm o horário', () {
      expect(
        addDuration(DateTime(2026, 12, 4, 9, 30), 7, DurationUnit.days),
        DateTime(2026, 12, 11, 9, 30),
      );
    });
    test('semanas atravessam o ano', () {
      expect(
        addDuration(DateTime(2026, 12, 25), 2, DurationUnit.weeks),
        DateTime(2027, 1, 8),
      );
    });
    test('31/01 + 1 mês ajusta para o fim de fevereiro', () {
      expect(
        addDuration(DateTime(2027, 1, 31), 1, DurationUnit.months),
        DateTime(2027, 2, 28),
      );
      expect(
        addDuration(DateTime(2028, 1, 31), 1, DurationUnit.months),
        DateTime(2028, 2, 29),
      );
    });
    test('1 ano', () {
      expect(
        addDuration(DateTime(2026, 12, 4), 1, DurationUnit.years),
        DateTime(2027, 12, 4),
      );
    });
  });

  test('duração do leite: comprado em 04/12, dura 7 dias', () {
    final l = LastingPeriod(
      start: DateTime(2026, 12, 4),
      amount: 7,
      unit: DurationUnit.days,
    );
    expect(l.end, DateTime(2026, 12, 11));
  });

  group('soma', () {
    test('km atual + km do óleo', () {
      final s = SumCalc(
        label: 'Próxima troca',
        base: 58200,
        amount: 8000,
        unit: 'km',
      );
      expect(s.result, 66200);
      expect(describeSum(s), 'Próxima troca: 58.200 + 8.000 = 66.200 km');
    });
    test('valor gasto comparado com o anterior', () {
      final s = SumCalc(
        base: 66200,
        amount: 8000,
        unit: 'km',
        cost: 280,
        previousCost: 250,
      );
      expect(s.costChangePercent, closeTo(12, 0.01));
      expect(
        describeCost(s).replaceAll(' ', ' '),
        r'R$ 280,00 · anterior R$ 250,00 (+12%)',
      );
      final back = SumCalc.fromJson(s.toJson());
      expect(back.cost, 280);
      expect(back.previousCost, 250);
    });
    test('parseNum com centavos', () {
      expect(parseNum('250,50'), 250.5);
      expect(parseNum('1.250,00'), 1250);
    });
    test('parseNum no formato brasileiro', () {
      expect(parseNum('58.200'), 58200);
      expect(parseNum('58200'), 58200);
      expect(parseNum('1,5'), 1.5);
      expect(parseNum(''), isNull);
      expect(parseNum('abc'), isNull);
    });
  });

  group('lembrete', () {
    final r = Reminder(
      id: 'r1',
      notifId: 1,
      title: 'Leite',
      when: DateTime(2026, 12, 11, 9),
    );
    test('daysUntil e isPast', () {
      expect(r.daysUntil(DateTime(2026, 12, 10, 23)), 1);
      expect(r.daysUntil(DateTime(2026, 12, 11, 8)), 0);
      expect(r.isPast(DateTime(2026, 12, 11, 8, 59)), isFalse);
      expect(r.isPast(DateTime(2026, 12, 11, 9)), isTrue);
    });
    test('encerrar e reabrir', () {
      final closed = r.withClosedAt(DateTime(2026, 12, 4, 12));
      expect(closed.isClosed, isTrue);
      expect(closed.title, r.title);
      expect(
        Reminder.fromJson(closed.toJson()).closedAt,
        DateTime(2026, 12, 4, 12),
      );
      expect(closed.withClosedAt(null).isClosed, isFalse);
    });
    test('encerrar com datas calcula quanto durou', () {
      final leite = Reminder(
        id: 'r5',
        notifId: 5,
        title: 'Leite',
        when: DateTime(2026, 12, 20, 9),
        createdAt: DateTime(2026, 12, 4, 18, 30),
      );
      // início sugerido = dia em que foi criado
      expect(leite.defaultStart(DateTime(2026, 12, 14)), DateTime(2026, 12, 4));
      // nunca depois do fim
      expect(leite.defaultStart(DateTime(2026, 12, 1)), DateTime(2026, 12, 1));
      final closed = leite.withClosedAt(
        DateTime(2026, 12, 14, 8),
        startedAt: DateTime(2026, 12, 4),
      );
      expect(closed.lastedDays, 10);
      final back = Reminder.fromJson(closed.toJson());
      expect(back.lastedDays, 10);
      expect(back.createdAt, DateTime(2026, 12, 4, 18, 30));
      final reopened = back.withClosedAt(null);
      expect(reopened.startedAt, isNull);
      expect(reopened.lastedDays, isNull);
      expect(daysText(0), 'menos de 1 dia');
      expect(daysText(1), '1 dia');
      expect(daysText(10), '10 dias');
    });
    test('serialização ida e volta', () {
      final full = Reminder(
        id: 'r2',
        notifId: 2,
        title: 'Óleo',
        description: '5W30',
        when: DateTime(2027, 12, 4, 9),
        notify: false,
        lasting: LastingPeriod(
          start: DateTime(2026, 12, 4),
          amount: 1,
          unit: DurationUnit.years,
        ),
        sum: SumCalc(base: 58200, amount: 8000, unit: 'km'),
      );
      final back = Reminder.fromJson(full.toJson());
      expect(back.when, full.when);
      expect(back.notify, isFalse);
      expect(back.lasting!.end, DateTime(2027, 12, 4));
      expect(back.sum!.result, 66200);
      expect(back.description, '5W30');
    });
  });

  group('repetir', () {
    final r = Reminder(
      id: 'r3',
      notifId: 3,
      title: 'Remédio',
      when: DateTime(2026, 12, 6, 8),
      repeat: const RepeatEvery(amount: 8, unit: RepeatUnit.hours),
    );
    test('próximo aviso de 8 em 8 horas', () {
      expect(r.nextAt(DateTime(2026, 12, 6, 7)), DateTime(2026, 12, 6, 8));
      expect(r.nextAt(DateTime(2026, 12, 6, 8)), DateTime(2026, 12, 6, 16));
      expect(r.nextAt(DateTime(2026, 12, 6, 20)), DateTime(2026, 12, 7, 0));
      expect(r.nextAt(DateTime(2026, 12, 9, 1)), DateTime(2026, 12, 9, 8));
      expect(r.isPast(DateTime(2027, 1, 1)), isFalse);
    });
    test('10 em 10 horas não fica preso ao dia', () {
      final ten = Reminder(
        id: 'r4',
        notifId: 4,
        title: 'x',
        when: DateTime(2026, 12, 6, 8),
        repeat: const RepeatEvery(amount: 10, unit: RepeatUnit.hours),
      );
      expect(ten.nextOccurrences(DateTime(2026, 12, 6, 9), 3), [
        DateTime(2026, 12, 6, 18),
        DateTime(2026, 12, 7, 4),
        DateTime(2026, 12, 7, 14),
      ]);
    });
    test('texto e serialização', () {
      expect(r.repeat!.text, 'a cada 8 horas');
      expect(
        const RepeatEvery(amount: 1, unit: RepeatUnit.days).text,
        'a cada dia',
      );
      final back = Reminder.fromJson(r.toJson());
      expect(back.repeat!.amount, 8);
      expect(back.repeat!.unit, RepeatUnit.hours);
      expect(
        Reminder.fromJson(
          Reminder(
            id: 'a',
            notifId: 1,
            title: 'a',
            when: DateTime(2026),
          ).toJson(),
        ).repeat,
        isNull,
      );
    });
  });

  group('lista de compras', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('adicionar, marcar, ordenar e remover comprados', () async {
      final s = ShoppingState();
      final l = await s.createList(' Mercado ');
      expect(l.title, 'Mercado');
      await s.add(l, ' Leite ', '12');
      await s.add(l, 'Arroz', '5 kg');
      await s.toggle(l, l.items.first);
      expect(l.boughtCount, 1);
      expect(l.sortedItems.map((i) => i.name), ['Arroz', 'Leite']);
      expect(l.items.first.name, 'Leite');
      final removed = await s.removeBought(l);
      expect(removed.single.name, 'Leite');
      expect(l.items.single.quantity, '5 kg');
    });

    test('várias listas com títulos, renomear e apagar', () async {
      final s = ShoppingState();
      final mercado = await s.createList('Mercado');
      final farmacia = await s.createList('Farmácia');
      await s.add(mercado, 'Leite', '');
      await s.add(farmacia, 'Dipirona', '1 caixa');
      expect(s.lists.map((l) => l.title), ['Farmácia', 'Mercado']);
      expect(s.pendingCount, 2);
      expect(mercado.items.single.name, 'Leite');

      await s.renameList(farmacia, 'Remédios');
      final at = await s.deleteList(mercado);
      expect(s.lists.single.title, 'Remédios');
      await s.restoreList(mercado, at);
      expect(s.byId(mercado.id)?.items.single.name, 'Leite');

      final again = ShoppingState();
      await again.load();
      expect(again.lists.map((l) => l.title), ['Remédios', 'Mercado']);
      expect(again.lists.first.items.single.quantity, '1 caixa');
    });

    test('guardar e criar outra lista igual no mês seguinte', () async {
      final s = ShoppingState();
      final l = await s.createList('Mercado');
      await s.add(l, 'Leite', '12');
      await s.add(l, 'Café', '2');
      await s.toggle(l, l.items.first);
      await s.saveAs(l, 'Compras do mês');
      expect(s.saved.single.items.every((i) => !i.bought), isTrue);

      // guardar de novo com o mesmo nome atualiza em vez de duplicar
      await s.removeBought(l);
      await s.saveAs(l, 'compras do mês');
      expect(s.saved.length, 1);
      expect(s.saved.single.items.single.name, 'Café');

      final novo = await s.useSaved(s.saved.single);
      expect(novo.title, 'compras do mês');
      expect(s.lists.length, 2);
      expect(novo.items.single.id, isNot(l.items.single.id));

      final again = ShoppingState();
      await again.load();
      expect(again.lists.length, 2);
      expect(again.saved.single.name, 'compras do mês');
    });

    test('migra a lista única do formato antigo', () async {
      SharedPreferences.setMockInitialValues({
        'shopping_v1':
            '{"items":[{"id":"a","name":"Leite","quantity":"","bought":true}],'
            '"saved":[],"currentName":null}',
      });
      final s = ShoppingState();
      await s.load();
      expect(s.lists.single.title, 'Mercado');
      expect(s.lists.single.items.single.bought, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('shopping_v1'), isNull);
      expect(prefs.getString('shopping_v2'), isNotNull);
    });
  });

  group('atualização', () {
    Map<String, dynamic> release(String tag) => {
      'tag_name': tag,
      'body': 'Várias listas',
      'assets': [
        {'name': 'remember.apk', 'browser_download_url': 'https://x/r.apk'},
      ],
    };

    test('tag com número da build', () {
      expect(buildFromTag('v2.0.0-b1005'), 1005);
      expect(buildFromTag('v2.0.0'), isNull);
    });
    test('só oferece se for mais nova', () {
      final u = parseLatestRelease(release('v2.0.0-b1005'), 2);
      expect(u!.version, '2.0.0');
      expect(u.build, 1005);
      expect(u.apkUrl, 'https://x/r.apk');
      expect(parseLatestRelease(release('v2.0.0-b1005'), 1005), isNull);
      expect(parseLatestRelease({'tag_name': 'v2.0.0-b9'}, 2), isNull);
    });
  });
}
