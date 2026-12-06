import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/money.dart';
import '../domain/order_entities.dart';

/// "2026-10-22T04:46:39+06:00" is already branch-local: read the wall clock
/// without converting to the device time zone.
String receiptTime(String iso) {
  if (iso.length < 16) return iso;
  final dt = DateTime.tryParse(iso.substring(0, 16));
  return dt == null ? iso : DateFormat('dd MMM yyyy, hh:mm a').format(dt);
}

String _pad(String l, String r, {int width = 38}) {
  final gap = width - l.length - r.length;
  return gap > 0 ? '$l${' ' * gap}$r' : '$l $r';
}

/// Plain-text receipt for chat/SMS sharing.
String receiptText(Receipt r) {
  final b = StringBuffer()
    ..writeln(r.businessName)
    ..writeln(r.branchName)
    ..writeln(r.branchAddress.isEmpty ? r.businessAddress : r.branchAddress);
  if (r.businessPhone.isNotEmpty) b.writeln(r.businessPhone);
  b
    ..writeln('-' * 38)
    ..writeln('Receipt ${r.number}')
    ..writeln(receiptTime(r.orderedAt))
    ..writeln(
      r.orderTypeLabel +
          (r.tables.isEmpty ? '' : ' · Table ${r.tables.join(', ')}'),
    );
  if (r.customerName != null) b.writeln('Customer: ${r.customerName}');
  b.writeln('-' * 38);
  for (final i in r.items) {
    b.writeln(_pad('${i.quantity}x ${i.name}', r.fmt(i.totalPrice)));
    for (final e in [...i.modifiers, ...i.addons]) {
      b.writeln('   + $e');
    }
    if ((i.note ?? '').isNotEmpty) b.writeln('   "${i.note}"');
  }
  b
    ..writeln('-' * 38)
    ..writeln(_pad('Subtotal', r.fmt(r.subtotal)));
  if (r.discount.isPositive) {
    b.writeln(
      _pad(
        'Discount${r.offerCode == null ? '' : ' (${r.offerCode})'}',
        '-${r.fmt(r.discount)}',
      ),
    );
  }
  if (r.tax.isPositive) b.writeln(_pad('VAT ${r.vatPercent}%', r.fmt(r.tax)));
  if (r.serviceCharge.isPositive) {
    b.writeln(_pad('Service charge', r.fmt(r.serviceCharge)));
  }
  if (r.deliveryCharge.isPositive) {
    b.writeln(_pad('Delivery charge', r.fmt(r.deliveryCharge)));
  }
  b
    ..writeln(_pad('TOTAL', r.fmt(r.total)))
    ..writeln(_pad('Paid', r.fmt(r.paid)))
    ..writeln(_pad('Due', r.fmt(r.due)));
  for (final p in r.payments) {
    b.writeln(_pad('  ${p.method}', r.fmt(p.amount)));
  }
  if (r.pointsEarned != null) {
    b.writeln(
      'Points earned ${r.pointsEarned} · used ${r.pointsRedeemed} · balance ${r.pointsBalance}',
    );
  }
  b.writeln('\nThank you!');
  return b.toString();
}

/// 80 mm receipt PDF written to a temp file. The built-in PDF font has no
/// currency symbols, so the ISO code is used instead (e.g. "BDT 85.00").
Future<File> receiptPdf(Receipt r) async {
  String m(Money v) =>
      '${r.currencyCode.isEmpty ? '' : '${r.currencyCode} '}${v.api}';
  final doc = pw.Document();
  const w = 9.0;
  pw.Widget row(String l, String v, {bool bold = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Expanded(
          child: pw.Text(
            l,
            style: pw.TextStyle(
              fontSize: w,
              fontWeight: bold ? pw.FontWeight.bold : null,
            ),
          ),
        ),
        pw.Text(
          v,
          style: pw.TextStyle(
            fontSize: w,
            fontWeight: bold ? pw.FontWeight.bold : null,
          ),
        ),
      ],
    ),
  );
  pw.Widget rule() => pw.Divider(thickness: 0.5, height: 8);

  doc.addPage(
    pw.Page(
      pageFormat: const PdfPageFormat(
        80 * PdfPageFormat.mm,
        double.infinity,
        marginAll: 6 * PdfPageFormat.mm,
      ),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Center(
            child: pw.Text(
              r.businessName,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Center(
            child: pw.Text(
              r.branchName,
              style: const pw.TextStyle(fontSize: w),
            ),
          ),
          if (r.branchAddress.isNotEmpty)
            pw.Center(
              child: pw.Text(
                r.branchAddress,
                style: const pw.TextStyle(fontSize: 8),
              ),
            ),
          if (r.businessPhone.isNotEmpty)
            pw.Center(
              child: pw.Text(
                r.businessPhone,
                style: const pw.TextStyle(fontSize: 8),
              ),
            ),
          rule(),
          row('Receipt', r.number, bold: true),
          row('Date', receiptTime(r.orderedAt)),
          row(
            'Type',
            r.orderTypeLabel +
                (r.tables.isEmpty ? '' : ' · ${r.tables.join(', ')}'),
          ),
          if (r.customerName != null) row('Customer', r.customerName!),
          rule(),
          for (final i in r.items) ...[
            row('${i.quantity}x ${i.name}', m(i.totalPrice)),
            for (final e in [...i.modifiers, ...i.addons])
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 8),
                child: pw.Text('+ $e', style: const pw.TextStyle(fontSize: 8)),
              ),
            if ((i.note ?? '').isNotEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 8),
                child: pw.Text(
                  '"${i.note}"',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
          ],
          rule(),
          row('Subtotal', m(r.subtotal)),
          if (r.discount.isPositive)
            row(
              'Discount${r.offerCode == null ? '' : ' (${r.offerCode})'}',
              '-${m(r.discount)}',
            ),
          if (r.tax.isPositive) row('VAT ${r.vatPercent}%', m(r.tax)),
          if (r.serviceCharge.isPositive)
            row('Service charge', m(r.serviceCharge)),
          if (r.deliveryCharge.isPositive)
            row('Delivery charge', m(r.deliveryCharge)),
          rule(),
          row('TOTAL', m(r.total), bold: true),
          row('Paid', m(r.paid)),
          row('Due', m(r.due)),
          if (r.payments.isNotEmpty) rule(),
          for (final p in r.payments) row(p.method, m(p.amount)),
          if (r.pointsEarned != null) ...[
            rule(),
            pw.Text(
              'Points earned ${r.pointsEarned} · used ${r.pointsRedeemed} · balance ${r.pointsBalance}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ],
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'Thank you!',
              style: const pw.TextStyle(fontSize: w),
            ),
          ),
        ],
      ),
    ),
  );

  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/receipt_${r.number}.pdf');
  return file.writeAsBytes(await doc.save());
}
