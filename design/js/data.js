/* Made-up demo data. Prices are whole IQD; quantities are in base units. */
window.PM = window.PM || {};
(() => {
  const TODAY = new Date('2026-12-19T10:42:00+03:00');
  const day = (n) => { const d = new Date(TODAY); d.setDate(d.getDate() + n); return d.toISOString().slice(0, 10); };

  const suppliers = [
    { id: 's1', ar: 'مذخر الشفاء', en: 'Al-Shifa Drug Store', kind: 'wholesaler', phone: '0770 123 4567', balance: 1845000, lastPay: day(-6) },
    { id: 's2', ar: 'مذخر الرافدين', en: 'Al-Rafidain Drug Store', kind: 'wholesaler', phone: '0780 555 1200', balance: 920000, lastPay: day(-12) },
    { id: 's3', ar: 'مذخر دجلة', en: 'Dijla Drug Store', kind: 'wholesaler', phone: '0750 220 9090', balance: 0, lastPay: day(-3) },
    { id: 's4', ar: 'شركة الحياة للأدوية', en: 'Al-Hayat Pharma Co.', kind: 'company', phone: '0771 908 4411', balance: 2310000, lastPay: day(-21) },
    { id: 's5', ar: 'مذخر الفرات', en: 'Al-Furat Drug Store', kind: 'wholesaler', phone: '0781 400 7788', balance: 365000, lastPay: day(-9) },
  ];

  const customers = [
    { id: 'c1', ar: 'حيدر كاظم', en: 'Haider Kadhim', phone: '0770 311 2244', balance: 87500, limit: 150000, last: day(-2), chronic: true },
    { id: 'c2', ar: 'أم زينب', en: 'Umm Zainab', phone: '0780 902 1133', balance: 42000, limit: 100000, last: day(-5), chronic: true },
    { id: 'c3', ar: 'علي حسين', en: 'Ali Hussein', phone: '0750 778 6600', balance: 0, limit: 75000, last: day(-14), chronic: false },
    { id: 'c4', ar: 'سارة محمود', en: 'Sara Mahmoud', phone: '0771 112 9080', balance: 158000, limit: 150000, last: day(-31), chronic: true },
    { id: 'c5', ar: 'أبو مصطفى', en: 'Abu Mustafa', phone: '0782 640 5151', balance: 23500, limit: 50000, last: day(-1), chronic: false },
    { id: 'c6', ar: 'نور الهدى جاسم', en: 'Noor Al-Huda Jasim', phone: '0773 289 4040', balance: 0, limit: 100000, last: day(-40), chronic: false },
  ];

  // u: [name, base per unit, price per unit (IQD)]
  const M = (id, en, ar, sci, strength, form, cat, units, official, min, batches, extra = {}) =>
    ({ id, en, ar, sci, strength, form, cat, units: units.map(([n, per, price]) => ({ n, per, price })), official, min, batches, barcode: '62' + String(10000000000 + parseInt(id.slice(1)) * 7919).slice(0, 11), ...extra });
  const B = (no, exp, qty, cost, sup) => ({ no, exp, qty, cost, sup });

  const medicines = [
    M('m1', 'Panadol', 'بنادول', 'Paracetamol', '500 mg', 'tablet', 'pain', [['box', 24, 3000], ['strip', 12, 1500], ['unit', 1, 250]], 3250, 96,
      [B('PN2318', day(54), 72, 95, 's1'), B('PN2411', day(420), 240, 92, 's1')], { instr: 'i2' }),
    M('m2', 'Adol', 'أدول', 'Paracetamol', '500 mg', 'tablet', 'pain', [['box', 24, 2500], ['strip', 12, 1250], ['unit', 1, 250]], 2750, 48,
      [B('AD9012', day(300), 144, 78, 's3')]),
    M('m3', 'Panadol Extra', 'بنادول إكسترا', 'Paracetamol + Caffeine', '500/65 mg', 'tablet', 'pain', [['box', 24, 4000], ['strip', 12, 2000], ['unit', 1, 250]], null, 48,
      [B('PX1102', day(210), 36, 130, 's1')]),
    M('m4', 'Augmentin', 'أوغمنتين', 'Amoxicillin + Clavulanic acid', '1 g', 'tablet', 'antibiotic', [['box', 14, 14000], ['strip', 7, 7000], ['unit', 1, 1000]], 14500, 28,
      [], { rx: true, instr: 'i3' }),
    M('m5', 'Curam', 'كيورام', 'Amoxicillin + Clavulanic acid', '1 g', 'tablet', 'antibiotic', [['box', 14, 11000], ['strip', 7, 5500], ['unit', 1, 800]], 11500, 28,
      [B('CU5530', day(170), 56, 610, 's2')], { rx: true, instr: 'i3' }),
    M('m6', 'Megamox', 'ميغاموكس', 'Amoxicillin + Clavulanic acid', '1 g', 'tablet', 'antibiotic', [['box', 14, 9000], ['strip', 7, 4500], ['unit', 1, 650]], null, 14,
      [B('MG0041', day(25), 14, 480, 's5')], { rx: true }),
    M('m7', 'Amoxil', 'أموكسيل', 'Amoxicillin', '500 mg', 'capsule', 'antibiotic', [['box', 16, 6000], ['strip', 8, 3000], ['unit', 1, 400]], 6250, 32,
      [B('AX7781', day(80), 48, 290, 's2')], { rx: true, instr: 'i3' }),
    M('m8', 'Brufen', 'بروفين', 'Ibuprofen', '400 mg', 'tablet', 'pain', [['box', 30, 4500], ['strip', 10, 1500], ['unit', 1, 250]], 4250, 60,
      [B('BR3009', day(500), 150, 105, 's1')], { instr: 'i4' }),
    M('m9', 'Voltaren', 'فولتارين', 'Diclofenac sodium', '50 mg', 'tablet', 'pain', [['box', 20, 5000], ['strip', 10, 2500], ['unit', 1, 300]], null, 40,
      [B('VT8820', day(18), 20, 170, 's4'), B('VT9100', day(390), 80, 175, 's4')]),
    M('m10', 'Glucophage', 'غلوكوفاج', 'Metformin', '850 mg', 'tablet', 'diabetes', [['box', 30, 5500], ['strip', 10, 2000], ['unit', 1, 250]], 5750, 90,
      [B('GL4410', day(260), 210, 140, 's4')], { chronic: true, instr: 'i5' }),
    M('m11', 'Amaryl', 'أماريل', 'Glimepiride', '2 mg', 'tablet', 'diabetes', [['box', 30, 9000], ['strip', 15, 4500], ['unit', 1, 350]], 9250, 60,
      [B('AM0712', day(140), 45, 230, 's4')], { chronic: true }),
    M('m12', 'Diamicron MR', 'دياميكرون', 'Gliclazide', '60 mg', 'tablet', 'diabetes', [['box', 30, 12000], ['strip', 15, 6000], ['unit', 1, 450]], null, 30,
      [B('DM5521', day(330), 90, 310, 's2')], { chronic: true }),
    M('m13', 'Mixtard 30', 'ميكستارد ٣٠', 'Insulin human (biphasic)', '100 IU/ml', 'pen', 'diabetes', [['box', 5, 42000], ['unit', 1, 9000]], 43000, 10,
      [B('MX2290', day(75), 15, 7200, 's4')], { chronic: true, cold: true }),
    M('m14', 'Concor', 'كونكور', 'Bisoprolol', '5 mg', 'tablet', 'heart', [['box', 30, 7500], ['strip', 10, 2500], ['unit', 1, 300]], 7750, 60,
      [B('CC1188', day(45), 30, 190, 's1'), B('CC2201', day(610), 90, 195, 's1')], { chronic: true }),
    M('m15', 'Norvasc', 'نورفاسك', 'Amlodipine', '5 mg', 'tablet', 'heart', [['box', 30, 9500], ['strip', 10, 3250], ['unit', 1, 350]], 9750, 60,
      [], { chronic: true }),
    M('m16', 'Amlor', 'أملور', 'Amlodipine', '5 mg', 'tablet', 'heart', [['box', 30, 7000], ['strip', 10, 2500], ['unit', 1, 250]], null, 60,
      [B('AL6611', day(280), 120, 175, 's3')], { chronic: true }),
    M('m17', 'Lipitor', 'ليبيتور', 'Atorvastatin', '20 mg', 'tablet', 'heart', [['box', 30, 15000], ['strip', 10, 5000], ['unit', 1, 550]], 15500, 30,
      [B('LP7302', day(190), 60, 400, 's4')], { chronic: true }),
    M('m18', 'Crestor', 'كريستور', 'Rosuvastatin', '10 mg', 'tablet', 'heart', [['box', 28, 18000], ['strip', 14, 9000], ['unit', 1, 700]], null, 28,
      [B('CR8803', day(88), 28, 520, 's4')], { chronic: true }),
    M('m19', 'Plavix', 'بلافيكس', 'Clopidogrel', '75 mg', 'tablet', 'heart', [['box', 28, 22000], ['strip', 14, 11000], ['unit', 1, 850]], 22500, 28,
      [B('PL1904', day(410), 56, 640, 's4')], { chronic: true, rx: true }),
    M('m20', 'Aspirin Protect', 'أسبرين بروتكت', 'Acetylsalicylic acid', '100 mg', 'tablet', 'heart', [['box', 30, 4000], ['strip', 10, 1500], ['unit', 1, 150]], null, 60,
      [B('AS0099', day(9), 10, 95, 's1'), B('AS0210', day(540), 150, 96, 's1')], { chronic: true }),
    M('m21', 'Lasix', 'لازكس', 'Furosemide', '40 mg', 'tablet', 'heart', [['box', 20, 3500], ['strip', 10, 1750], ['unit', 1, 200]], 3750, 40,
      [B('LS4471', day(230), 30, 125, 's2')], { chronic: true }),
    M('m22', 'Nexium', 'نيكسيوم', 'Esomeprazole', '40 mg', 'tablet', 'stomach', [['box', 14, 16000], ['strip', 7, 8000], ['unit', 1, 1250]], 16500, 28,
      [B('NX3321', day(360), 42, 880, 's4')], { instr: 'i1' }),
    M('m23', 'Losec', 'لوسيك', 'Omeprazole', '20 mg', 'capsule', 'stomach', [['box', 14, 9000], ['strip', 7, 4500], ['unit', 1, 700]], 9250, 28,
      [B('LO2280', day(62), 14, 520, 's1')], { instr: 'i1' }),
    M('m24', 'Omeprazole SDI', 'أوميبرازول', 'Omeprazole', '20 mg', 'capsule', 'stomach', [['box', 14, 3500], ['strip', 7, 1750], ['unit', 1, 250]], 3750, 28,
      [B('OM9055', day(480), 98, 160, 's3')], { instr: 'i1' }),
    M('m25', 'Flagyl', 'فلاجيل', 'Metronidazole', '500 mg', 'tablet', 'antibiotic', [['box', 20, 4000], ['strip', 10, 2000], ['unit', 1, 250]], null, 40,
      [B('FL0912', day(-4), 10, 130, 's2'), B('FL1500', day(270), 60, 135, 's2')], { rx: true }),
    M('m26', 'Ciprobay', 'سيبروباي', 'Ciprofloxacin', '500 mg', 'tablet', 'antibiotic', [['box', 10, 12000], ['unit', 1, 1250]], 12500, 20,
      [B('CP7770', day(150), 20, 820, 's4')], { rx: true }),
    M('m27', 'Zithromax', 'زيثروماكس', 'Azithromycin', '500 mg', 'tablet', 'antibiotic', [['box', 3, 15000], ['unit', 1, 5000]], 15500, 9,
      [B('ZT4402', day(33), 6, 3900, 's4')], { rx: true }),
    M('m28', 'Ventolin', 'فنتولين', 'Salbutamol', '100 mcg', 'inhaler', 'resp', [['unit', 1, 6500]], 6750, 6,
      [B('VN6650', day(310), 8, 4800, 's1')]),
    M('m29', 'Claritine', 'كلاريتين', 'Loratadine', '10 mg', 'tablet', 'allergy', [['box', 10, 5000], ['unit', 1, 500]], null, 20,
      [B('CL3344', day(600), 40, 330, 's5')]),
    M('m30', 'Zyrtec', 'زيرتك', 'Cetirizine', '10 mg', 'tablet', 'allergy', [['box', 20, 7000], ['strip', 10, 3500], ['unit', 1, 400]], null, 20,
      [B('ZY1210', day(95), 12, 260, 's5')]),
    M('m31', 'Otrivin', 'أوتريفين', 'Xylometazoline', '0.1%', 'spray', 'resp', [['unit', 1, 4000]], null, 5,
      [B('OT5050', day(400), 12, 2700, 's5')]),
    M('m32', 'Fucidin', 'فيوسيدين', 'Fusidic acid', '2%', 'cream', 'skin', [['unit', 1, 6000]], 6250, 6,
      [B('FU8181', day(140), 4, 4300, 's2')]),
    M('m33', 'Vitamin D3 50000', 'فيتامين د٣', 'Cholecalciferol', '50,000 IU', 'capsule', 'vitamins', [['box', 4, 8000], ['unit', 1, 2000]], null, 12,
      [B('VD5000', day(700), 40, 1300, 's3')]),
    M('m34', 'Strepsils', 'ستربسلز', 'Amylmetacresol + Dichlorobenzyl alcohol', '—', 'lozenge', 'resp', [['box', 24, 5000], ['strip', 8, 2000], ['unit', 1, 250]], null, 48,
      [B('ST2424', day(250), 96, 150, 's5')]),
  ];

  // Stock helpers
  medicines.forEach((m) => {
    m.stock = m.batches.reduce((s, b) => s + (b.exp >= day(0) ? b.qty : 0), 0);
    m.base = m.units[m.units.length - 1].n === 'unit' ? m.form : m.form;
  });

  const instructions = [
    { id: 'i1', en: 'Once a day before breakfast', ar: 'مرة يومياً قبل الفطور', dose: { en: '1 capsule', ar: 'كبسولة واحدة' }, times: [1, 0, 0, 0], food: 'before', days: 14 },
    { id: 'i2', en: 'When needed, up to 4 times a day', ar: 'عند الحاجة، حتى ٤ مرات يومياً', dose: { en: '1–2 tablets', ar: 'حبة إلى حبتين' }, times: [1, 1, 1, 1], food: 'after', days: 0 },
    { id: 'i3', en: 'Twice a day after food', ar: 'مرتين يومياً بعد الأكل', dose: { en: '1 tablet', ar: 'حبة واحدة' }, times: [1, 0, 1, 0], food: 'after', days: 7 },
    { id: 'i4', en: 'Three times a day after food', ar: 'ثلاث مرات يومياً بعد الأكل', dose: { en: '1 tablet', ar: 'حبة واحدة' }, times: [1, 1, 0, 1], food: 'after', days: 5 },
    { id: 'i5', en: 'Twice a day with food', ar: 'مرتين يومياً مع الأكل', dose: { en: '1 tablet', ar: 'حبة واحدة' }, times: [1, 0, 1, 0], food: 'with', days: 30 },
  ];

  const users = [
    { id: 'u1', ar: 'د. محمد', en: 'Dr. Mohammed', role: 'owner', active: true, initials: 'م', initialsEn: 'M', last: 'now' },
    { id: 'u2', ar: 'زهراء', en: 'Zahraa', role: 'clerk', active: true, initials: 'ز', initialsEn: 'Z', last: day(0) },
    { id: 'u3', ar: 'مرتضى', en: 'Murtadha', role: 'clerk', active: false, initials: 'ر', initialsEn: 'Mu', last: day(-20) },
  ];

  const sales = [
    { no: 'A-001284', time: '10:38', user: 'u2', items: 3, total: 21500, pay: 'cash', status: 'completed', lines: [['m1', 'box', 2, 3000], ['m22', 'strip', 1, 8000], ['m34', 'box', 1, 5000]] },
    { no: 'A-001283', time: '10:21', user: 'u2', items: 1, total: 14000, pay: 'account', cust: 'c1', status: 'completed', lines: [['m10', 'box', 2, 5500], ['m20', 'strip', 2, 1500]] },
    { no: 'A-001282', time: '10:05', user: 'u1', items: 2, total: 22000, pay: 'card', status: 'completed', lines: [['m5', 'box', 2, 11000]] },
    { no: 'A-001281', time: '09:47', user: 'u2', items: 4, total: 18750, pay: 'cash', status: 'returned', lines: [['m8', 'strip', 3, 1500], ['m29', 'box', 1, 5000], ['m33', 'box', 1, 8000], ['m1', 'unit', 5, 250]] },
    { no: 'A-001280', time: '09:30', user: 'u1', items: 1, total: 42000, pay: 'cash', status: 'completed', lines: [['m13', 'box', 1, 42000]] },
    { no: 'A-001279', time: '09:12', user: 'u2', items: 2, total: 11500, pay: 'cash', status: 'voided', lines: [['m24', 'box', 2, 3500], ['m21', 'box', 1, 3500], ['m20', 'unit', 5, 150]] },
    { no: 'A-001278', time: '08:55', user: 'u2', items: 2, total: 9500, pay: 'cash', status: 'completed', lines: [['m16', 'box', 1, 7000], ['m21', 'strip', 1, 1750]] },
    { no: 'A-001277', time: '08:41', user: 'u1', items: 1, total: 6500, pay: 'account', cust: 'c5', status: 'completed', lines: [['m28', 'unit', 1, 6500]] },
  ];

  const hourly = [[8, 61500], [9, 148000], [10, 96500], [11, 0], [12, 0], [13, 0], [14, 0], [15, 0], [16, 0], [17, 0], [18, 0], [19, 0], [20, 0], [21, 0]];
  const yesterdayHourly = [55000, 172000, 210500, 188000, 132000, 96000, 84500, 120000, 166000, 201500, 240000, 198000, 110000, 42000];
  const week = [1840500, 2105000, 1688000, 2390500, 2012000, 2620000, 306000];

  const audit = [
    { t: day(0) + ' 10:22', user: 'u1', type: 'price', en: 'Changed price of Panadol 500 mg box', ar: 'تغيير سعر علبة بنادول ٥٠٠ ملغ', from: 2750, to: 3000 },
    { t: day(0) + ' 09:13', user: 'u1', type: 'void', en: 'Voided sale A-001279', ar: 'إلغاء البيع A-001279', note: { en: 'Entered twice by mistake', ar: 'أُدخل مرتين بالخطأ' } },
    { t: day(0) + ' 09:50', user: 'u2', type: 'return', en: 'Returned sale A-001281', ar: 'إرجاع البيع A-001281', note: { en: 'Customer brought it back unopened', ar: 'أعاده الزبون دون فتح' } },
    { t: day(-1) + ' 22:05', user: 'u1', type: 'backup', en: 'Daily close and automatic backup', ar: 'إغلاق اليوم ونسخة احتياطية تلقائية' },
    { t: day(-1) + ' 14:40', user: 'u1', type: 'rate', en: 'Exchange rate set to 1,465.00', ar: 'تحديد سعر الصرف ١٬٤٦٥٫٠٠', from: 1460, to: 1465 },
    { t: day(-2) + ' 11:02', user: 'u1', type: 'library', en: 'Library update 2026-12 merged (312 items)', ar: 'دمج تحديث المكتبة ٢٠٢٦-١٢ (٣١٢ صنف)' },
    { t: day(-3) + ' 16:20', user: 'u1', type: 'user', en: 'Deactivated user Murtadha', ar: 'إيقاف المستخدم مرتضى' },
    { t: day(-5) + ' 09:00', user: 'u1', type: 'role', en: 'Turned on owner and clerk roles', ar: 'تفعيل أدوار المالك والموظف' },
    { t: day(-8) + ' 13:15', user: 'u1', type: 'restore', en: 'Restored backup pharmacy-2026-12-10-2204.phbk', ar: 'استعادة النسخة pharmacy-2026-12-10-2204.phbk' },
  ];

  const backups = [
    { name: 'pharmacy-2026-12-18-2205.phbk', at: day(-1) + ' 22:05', size: '4.8 MB', kind: 'auto', off: false },
    { name: 'pharmacy-2026-12-17-2158.phbk', at: day(-2) + ' 21:58', size: '4.8 MB', kind: 'auto', off: false },
    { name: 'pharmacy-2026-12-16-1402.phbk', at: day(-3) + ' 14:02', size: '4.7 MB', kind: 'manual', off: true },
    { name: 'pharmacy-2026-12-16-2210.phbk', at: day(-3) + ' 22:10', size: '4.7 MB', kind: 'auto', off: false },
    { name: 'pharmacy-2026-12-15-2201.phbk', at: day(-4) + ' 22:01', size: '4.6 MB', kind: 'auto', off: false },
  ];

  const libraryDiffs = [
    { med: 'm1', field: 'price', mine: 3000, lib: 3250, note: 'edited' },
    { med: 'm17', field: 'price', mine: 15000, lib: 14500, note: 'edited' },
    { med: 'm23', field: 'official', mine: 9250, lib: 9500, note: 'edited' },
    { med: 'm9', field: 'strength', mine: '50 mg', lib: '50 mg (EC)', note: 'edited' },
  ];

  const expenses = [
    { id: 'e1', kind: 'generator', amount: 35000, note: { en: 'Generator subscription (amps)', ar: 'اشتراك المولدة (أمبيرات)' } },
    { id: 'e2', kind: 'other', amount: 6000, note: { en: 'Cleaning supplies', ar: 'مواد تنظيف' } },
  ];

  PM.data = { TODAY, day, suppliers, customers, medicines, instructions, users, sales, hourly, yesterdayHourly, week, audit, backups, libraryDiffs, expenses,
    rate: 146500, prevRate: 146000, receiptSeq: 1285 };
})();
