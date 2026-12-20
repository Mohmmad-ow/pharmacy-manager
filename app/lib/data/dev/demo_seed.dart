/// Demo data for development and manual testing. Never runs in release
/// builds: `main.dart` calls it only in debug mode with
/// `--dart-define=SEED_DEMO=true`.
///
/// The data covers every state the M1 screens show: healthy, low and
/// out-of-stock medicines, batches expiring within 30, 60 and 90 days, expired
/// batches, bonus units, several suppliers and a dollar invoice. Expiry and
/// invoice dates are relative to [today] so the lists stay meaningful.
library;

import '../../domain/catalogue/catalogue.dart';
import '../../domain/money/money.dart';
import '../../domain/purchasing/purchase.dart';
import '../../domain/repositories.dart';

/// What [seedDemoData] added.
class DemoSeedResult {
  const DemoSeedResult({
    required this.medicines,
    required this.suppliers,
    required this.invoices,
  });

  final int medicines;
  final int suppliers;
  final int invoices;

  bool get skipped => medicines == 0 && suppliers == 0 && invoices == 0;

  @override
  String toString() =>
      'DemoSeedResult(medicines: $medicines, suppliers: $suppliers, '
      'invoices: $invoices)';
}

/// Adds the demo catalogue, suppliers and invoices. Does nothing if the
/// database already has medicines or suppliers, so it is safe to run on every
/// start.
Future<DemoSeedResult> seedDemoData({
  required CatalogueRepository catalogue,
  required PurchaseRepository purchases,
  required SettingsRepository settings,
  required DateTime today,
  required String userId,
}) async {
  final existing = await catalogue.watchMedicines(today: today).first;
  if (existing.isNotEmpty || (await catalogue.suppliers()).isNotEmpty) {
    return const DemoSeedResult(medicines: 0, suppliers: 0, invoices: 0);
  }

  if (await settings.read('pharmacy_name') == null) {
    await settings.write('pharmacy_name', 'صيدلية الشفاء (تجريبية)');
  }

  // Medicines, with their unit IDs keyed by kind.
  final ids = <String, String>{};
  final units = <String, Map<UnitKind, StoredUnit>>{};
  for (final m in _medicines) {
    final id = await catalogue.saveMedicine(m.draft, userId: userId);
    ids[m.key] = id;
    units[m.key] = {for (final u in await catalogue.units(id)) u.draft.kind: u};
  }

  final suppliers = <SupplierRef>[
    for (final s in _suppliers) await catalogue.addSupplier(s.$1, phone: s.$2),
  ];

  var invoices = 0;
  for (final inv in _invoices) {
    final lines = <PurchaseLineDraft>[];
    for (final b in inv.lines) {
      final med = _medicines.firstWhere((m) => m.key == b.med);
      final byKind = units[b.med]!;
      final unit = byKind[b.kind] ?? byKind.values.first;
      final basePerUnit = unit.draft.basePerUnit;
      // Suppliers sell at about 70% of the shelf price.
      final costIqd = (med.price * basePerUnit * 70 + 50) ~/ 100;
      final cost = inv.rate == null
          ? costIqd
          : inv.rate!.toUsd(Iqd(costIqd)).value;
      lines.add(
        PurchaseLineDraft(
          medicineId: ids[b.med]!,
          unitId: unit.id,
          unit: unit.draft.saleUnit,
          qty: b.qty,
          bonusQty: b.bonus,
          unitCost: cost,
          batchNo: b.batch,
          expiry: today.add(Duration(days: b.expiryDays)),
        ),
      );
    }
    await purchases.receive(
      PurchaseDraft(
        supplierId: suppliers[inv.supplier].id,
        invoiceNo: inv.no,
        invoiceDate: today.subtract(Duration(days: inv.daysAgo)),
        currency: inv.rate == null ? Currency.iqd : Currency.usd,
        rate: inv.rate,
        lines: lines,
      ),
      userId: userId,
    );
    invoices++;
  }

  return DemoSeedResult(
    medicines: _medicines.length,
    suppliers: suppliers.length,
    invoices: invoices,
  );
}

class _Med {
  const _Med(
    this.key, {
    required this.ar,
    required this.en,
    required this.sci,
    required this.strength,
    required this.form,
    required this.base,
    required this.category,
    required this.price,
    required this.min,
    required this.units,
    this.defaultSale,
    this.rx = false,
    this.chronic = false,
    this.cold = false,
  });

  final String key;
  final String ar;
  final String en;
  final String sci;
  final String strength;
  final String form;
  final String base;
  final String category;

  /// Shelf price per base unit, in dinars.
  final int price;
  final int min;
  final List<(UnitKind, int)> units;
  final UnitKind? defaultSale;
  final bool rx;
  final bool chronic;
  final bool cold;

  MedicineDraft get draft => MedicineDraft(
    tradeNameAr: ar,
    tradeNameEn: en,
    scientificName: sci,
    strength: strength,
    form: form,
    baseUnit: base,
    category: category,
    priceIqd: Iqd(price),
    minStockBase: min,
    prescriptionOnly: rx,
    chronic: chronic,
    keepCold: cold,
    units: [
      for (final (kind, n) in units)
        UnitDraft(
          kind: kind,
          basePerUnit: n,
          isDefaultSale: kind == defaultSale,
        ),
    ],
  );
}

class _Line {
  const _Line(
    this.med,
    this.qty, {
    this.bonus = 0,
    required this.expiryDays,
    required this.batch,
    this.kind = UnitKind.box,
  });

  final String med;
  final int qty;
  final int bonus;

  /// Days from today; negative means already expired.
  final int expiryDays;
  final String batch;
  final UnitKind kind;
}

class _Invoice {
  const _Invoice(
    this.supplier,
    this.no, {
    required this.daysAgo,
    required this.lines,
    this.rate,
  });

  final int supplier;
  final String no;
  final int daysAgo;
  final ExchangeRate? rate;
  final List<_Line> lines;
}

const _box = UnitKind.box;
const _strip = UnitKind.strip;
const _unit = UnitKind.unit;

const _medicines = <_Med>[
  _Med(
    'panadol',
    ar: 'بنادول',
    en: 'Panadol',
    sci: 'Paracetamol',
    strength: '500 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'مسكنات',
    price: 250,
    min: 48,
    units: [(_box, 24), (_strip, 12), (_unit, 1)],
    defaultSale: _strip,
  ),
  _Med(
    'brufen',
    ar: 'بروفين',
    en: 'Brufen',
    sci: 'Ibuprofen',
    strength: '400 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'مسكنات',
    price: 200,
    min: 60,
    units: [(_box, 30), (_strip, 10), (_unit, 1)],
    defaultSale: _strip,
  ),
  _Med(
    'voltaren',
    ar: 'فولتارين جل',
    en: 'Voltaren Gel',
    sci: 'Diclofenac',
    strength: '1%',
    form: 'gel',
    base: 'أنبوب',
    category: 'مسكنات',
    price: 6500,
    min: 3,
    units: [(_unit, 1)],
  ),
  _Med(
    'augmentin',
    ar: 'أوگمنتين',
    en: 'Augmentin',
    sci: 'Amoxicillin + Clavulanic acid',
    strength: '1 g',
    form: 'tablet',
    base: 'حبة',
    category: 'مضادات حيوية',
    price: 1000,
    min: 28,
    units: [(_box, 14), (_strip, 7), (_unit, 1)],
    defaultSale: _box,
    rx: true,
  ),
  _Med(
    'amoxil',
    ar: 'أموكسيل',
    en: 'Amoxil',
    sci: 'Amoxicillin',
    strength: '500 mg',
    form: 'capsule',
    base: 'كبسولة',
    category: 'مضادات حيوية',
    price: 400,
    min: 40,
    units: [(_box, 20), (_strip, 10), (_unit, 1)],
    defaultSale: _box,
    rx: true,
  ),
  _Med(
    'zithromax',
    ar: 'زيثروماكس',
    en: 'Zithromax',
    sci: 'Azithromycin',
    strength: '500 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'مضادات حيوية',
    price: 3000,
    min: 6,
    units: [(_box, 3), (_unit, 1)],
    defaultSale: _box,
    rx: true,
  ),
  _Med(
    'glucophage',
    ar: 'گلوكوفاج',
    en: 'Glucophage',
    sci: 'Metformin',
    strength: '850 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'السكري',
    price: 150,
    min: 90,
    units: [(_box, 30), (_strip, 10), (_unit, 1)],
    defaultSale: _box,
    chronic: true,
  ),
  _Med(
    'amaryl',
    ar: 'أماريل',
    en: 'Amaryl',
    sci: 'Glimepiride',
    strength: '2 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'السكري',
    price: 300,
    min: 90,
    units: [(_box, 30), (_strip, 10), (_unit, 1)],
    defaultSale: _box,
    chronic: true,
    rx: true,
  ),
  _Med(
    'lantus',
    ar: 'لانتوس سوليستار',
    en: 'Lantus SoloStar',
    sci: 'Insulin glargine',
    strength: '100 IU/ml',
    form: 'pen',
    base: 'قلم',
    category: 'السكري',
    price: 18000,
    min: 5,
    units: [(_box, 5), (_unit, 1)],
    defaultSale: _unit,
    chronic: true,
    rx: true,
    cold: true,
  ),
  _Med(
    'concor',
    ar: 'كونكور',
    en: 'Concor',
    sci: 'Bisoprolol',
    strength: '5 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'القلب والضغط',
    price: 350,
    min: 60,
    units: [(_box, 30), (_strip, 10), (_unit, 1)],
    defaultSale: _box,
    chronic: true,
    rx: true,
  ),
  _Med(
    'norvasc',
    ar: 'نورفاسك',
    en: 'Norvasc',
    sci: 'Amlodipine',
    strength: '5 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'القلب والضغط',
    price: 400,
    min: 30,
    units: [(_box, 30), (_strip, 10), (_unit, 1)],
    defaultSale: _box,
    chronic: true,
    rx: true,
  ),
  _Med(
    'lipitor',
    ar: 'ليبيتور',
    en: 'Lipitor',
    sci: 'Atorvastatin',
    strength: '20 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'القلب والضغط',
    price: 600,
    min: 30,
    units: [(_box, 30), (_strip, 10), (_unit, 1)],
    defaultSale: _box,
    chronic: true,
    rx: true,
  ),
  _Med(
    'nexium',
    ar: 'نيكسيوم',
    en: 'Nexium',
    sci: 'Esomeprazole',
    strength: '40 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'المعدة',
    price: 700,
    min: 28,
    units: [(_box, 14), (_strip, 7), (_unit, 1)],
    defaultSale: _box,
  ),
  _Med(
    'losec',
    ar: 'لوسيك',
    en: 'Losec',
    sci: 'Omeprazole',
    strength: '20 mg',
    form: 'capsule',
    base: 'كبسولة',
    category: 'المعدة',
    price: 300,
    min: 28,
    units: [(_box, 14), (_strip, 7), (_unit, 1)],
    defaultSale: _box,
  ),
  _Med(
    'gaviscon',
    ar: 'گافيسكون شراب',
    en: 'Gaviscon Liquid',
    sci: 'Sodium alginate + Sodium bicarbonate',
    strength: '200 ml',
    form: 'syrup',
    base: 'قنينة',
    category: 'المعدة',
    price: 6000,
    min: 5,
    units: [(_box, 12), (_unit, 1)],
    defaultSale: _unit,
  ),
  _Med(
    'ventolin',
    ar: 'فنتولين بخاخ',
    en: 'Ventolin Inhaler',
    sci: 'Salbutamol',
    strength: '100 mcg',
    form: 'inhaler',
    base: 'بخاخ',
    category: 'الجهاز التنفسي',
    price: 7500,
    min: 4,
    units: [(_unit, 1)],
    rx: true,
  ),
  _Med(
    'otrivin',
    ar: 'أوتريفين بخاخ',
    en: 'Otrivin Spray',
    sci: 'Xylometazoline',
    strength: '0.1%',
    form: 'nasal spray',
    base: 'قنينة',
    category: 'البرد والزكام',
    price: 4000,
    min: 4,
    units: [(_box, 10), (_unit, 1)],
    defaultSale: _unit,
  ),
  _Med(
    'zyrtec',
    ar: 'زيرتك',
    en: 'Zyrtec',
    sci: 'Cetirizine',
    strength: '10 mg',
    form: 'tablet',
    base: 'حبة',
    category: 'الحساسية',
    price: 250,
    min: 40,
    units: [(_box, 20), (_strip, 10), (_unit, 1)],
    defaultSale: _strip,
  ),
  _Med(
    'fucidin',
    ar: 'فيوسيدين كريم',
    en: 'Fucidin Cream',
    sci: 'Fusidic acid',
    strength: '2% · 15 g',
    form: 'cream',
    base: 'أنبوب',
    category: 'الجلدية',
    price: 5500,
    min: 3,
    units: [(_unit, 1)],
  ),
  _Med(
    'vitc',
    ar: 'فيتامين سي فوّار',
    en: 'Vitamin C Effervescent',
    sci: 'Ascorbic acid',
    strength: '1000 mg',
    form: 'effervescent tablet',
    base: 'حبة',
    category: 'فيتامينات',
    price: 150,
    min: 40,
    units: [(_box, 20), (_unit, 1)],
    defaultSale: _box,
  ),
];

/// (name, phone). Phone numbers are placeholders.
const _suppliers = <(String, String)>[
  ('مذخر الرافدين للأدوية', '07700000001'),
  ('مذخر دجلة', '07800000002'),
  ('شركة النهرين للتجهيزات الطبية', '07500000003'),
];

const _invoices = <_Invoice>[
  // An old invoice: some of its batches have since expired.
  _Invoice(
    1,
    'DJ-2041',
    daysAgo: 300,
    lines: [
      _Line('concor', 1, expiryDays: -15, batch: 'CN-2311'),
      _Line('vitc', 3, expiryDays: -40, batch: 'VC-0923'),
      _Line('otrivin', 3, kind: _unit, expiryDays: -5, batch: 'OT-1123'),
    ],
  ),
  _Invoice(
    0,
    'RF-10422',
    daysAgo: 45,
    lines: [
      _Line('panadol', 10, bonus: 1, expiryDays: 420, batch: 'PN-2405'),
      _Line('brufen', 1, expiryDays: 380, batch: 'BR-2402'),
      _Line('glucophage', 12, bonus: 2, expiryDays: 520, batch: 'GL-2406'),
      _Line('amaryl', 2, expiryDays: 300, batch: 'AM-2403'),
      _Line('concor', 8, bonus: 1, expiryDays: 310, batch: 'CN-2404'),
    ],
  ),
  _Invoice(
    2,
    'NH-0587',
    daysAgo: 20,
    lines: [
      _Line('augmentin', 6, expiryDays: 75, batch: 'AU-2311'),
      _Line('amoxil', 3, expiryDays: 20, batch: 'AX-2310'),
      _Line('lantus', 2, expiryDays: 80, batch: 'LT-2402'),
      _Line('fucidin', 6, kind: _unit, expiryDays: 55, batch: 'FU-2312'),
      _Line('voltaren', 3, kind: _unit, expiryDays: 240, batch: 'VO-2405'),
    ],
  ),
  _Invoice(
    0,
    'RF-10519',
    daysAgo: 7,
    lines: [
      _Line('norvasc', 5, expiryDays: 45, batch: 'NV-2312'),
      _Line('nexium', 4, bonus: 1, expiryDays: 200, batch: 'NX-2404'),
      _Line('losec', 10, bonus: 2, expiryDays: 700, batch: 'LS-2501'),
      _Line('gaviscon', 1, expiryDays: 150, batch: 'GV-2403'),
      _Line('ventolin', 2, kind: _unit, expiryDays: 400, batch: 'VT-2406'),
      _Line('otrivin', 1, expiryDays: 25, batch: 'OT-2402'),
      _Line('vitc', 4, expiryDays: 260, batch: 'VC-2405'),
    ],
  ),
  // A dollar invoice at 1,310 IQD per USD.
  _Invoice(
    1,
    'DJ-2207',
    daysAgo: 2,
    rate: ExchangeRate(131000),
    lines: [_Line('lipitor', 6, bonus: 1, expiryDays: 600, batch: 'LP-2502')],
  ),
];
