import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:unified_esc_pos_printer/unified_esc_pos_printer.dart';

import '../../../domain/entities/fx_exchange_entity.dart';
import '../../../domain/entities/printer_profile_entity.dart';
import '../../../domain/entities/receipt_shop_info.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../l10n/receipt_strings.dart';
import '../sales/lak_amount_input.dart';

class ReceiptBuilderService {
  const ReceiptBuilderService._();

  /// Built-in thermal: V1 58mm, CJK width=2. Match 52200007 (not P9's ~20).
  static const int plainWidth = 24;

  /// Native markers: <<C>> center one line. Merchant/tel stay normal left (no <<EM>>).
  static const String emphasisStart = '<<EM>>';
  static const String emphasisEnd = '<</EM>>';
  static const String centerStart = '<<C>>';

  static String buildSaleReceiptPlainText(
    SaleEntity sale, {
    ReceiptShopInfo shop = const ReceiptShopInfo(),
    ReceiptStrings strings = ReceiptStrings.en,
  }) {
    final isRefund = sale.eventType == LedgerEventType.refund;
    final buffer = StringBuffer();

    _writePlainHeader(buffer, shop);

    final title = isRefund ? strings.refund : strings.sale;
    final when = _formatDateTimeShort(sale.createdAt.toLocal());
    // One line: SALE + order + short time — saves vertical space.
    buffer.writeln('$title ${sale.orderNo} $when');
    if (sale.originalSaleId != null) {
      buffer.writeln('${strings.orig}: ${sale.originalSaleId}');
    }

    for (final item in sale.items) {
      buffer.writeln(item.service);
      buffer.writeln(
        _lr(
          ' x${_formatQuantity(item.quantity)}',
          _formatMoney(item.total),
        ),
      );
      if (item.note != null && item.note!.trim().isNotEmpty) {
        buffer.writeln(' ${item.note!.trim()}');
      }
      if (item.techNo != null && item.techNo!.isNotEmpty) {
        final req = item.serviceType == 'request' ? ' (*)' : '';
        buffer.writeln(' [${strings.staff}: ${item.techNo} ${item.techName ?? ''}$req]');
      }
    }

    if (sale.discountType != DiscountType.none || sale.discountAmount != 0) {
      buffer.writeln(_lr(strings.sub, _formatMoney(sale.subtotal)));
      buffer.writeln(
        _lr(
          '${strings.disc}${_discountSuffix(sale)}',
          '-${_formatMoney(sale.discountAmount.abs())}',
        ),
      );
    }

    buffer.writeln(
      _lr(
        isRefund ? strings.refund : strings.total,
        LakAmountInput.formatReceipt(sale.total),
      ),
    );
    buffer.writeln('${strings.pay}: ${strings.paymentLabel(sale.paymentMethod)}');

    if (shop.hasStaffLabel) {
      buffer.writeln('${strings.staff}: ${shop.staffLabel.trim()}');
    }

    if (sale.vipNumber != null && sale.vipNumber!.trim().isNotEmpty) {
      buffer.writeln('${strings.vip}: ${sale.vipNumber}');
    }
    if (sale.reason != null && sale.reason!.trim().isNotEmpty) {
      buffer.writeln('${strings.reason}: ${sale.reason!.trim()}');
    }
    if (sale.note != null && sale.note!.trim().isNotEmpty) {
      buffer.writeln('${strings.note}: ${sale.note!.trim()}');
    }

    buffer.writeln('$centerStart${isRefund ? strings.refundDone : strings.thankYou}');

    return buffer.toString();
  }

  static String buildFxExchangeReceiptPlainText(
    FxExchangeEntity exchange, {
    ReceiptShopInfo shop = const ReceiptShopInfo(),
    ReceiptStrings strings = ReceiptStrings.en,
  }) {
    final isRefund = exchange.isRefund;
    final buffer = StringBuffer();
    _writePlainHeader(buffer, shop);

    final title = isRefund ? strings.exchangeRefund : strings.exchange;
    final when = _formatDateTimeShort(exchange.createdAt.toLocal());
    buffer.writeln('$title ${exchange.id.substring(0, 8)} $when');
    if (exchange.originalExchangeId != null) {
      final orig = exchange.originalExchangeId!;
      buffer.writeln('${strings.orig}: ${orig.length > 8 ? orig.substring(0, 8) : orig}');
    }

    buffer.writeln(
      _lr(
        '${strings.received} ${exchange.fromCurrency}',
        _formatFxAmount(exchange.fromAmount, exchange.fromCurrency),
      ),
    );
    buffer.writeln(
      _lr(
        '${strings.paidOut} ${exchange.toCurrency}',
        _formatFxAmount(exchange.toAmount, exchange.toCurrency),
      ),
    );

    final rate = exchange.fromCurrency.toUpperCase() == 'LAK'
        ? exchange.toRateToLak
        : exchange.fromRateToLak;
    if (rate != null && rate > 0) {
      final foreign = exchange.fromCurrency.toUpperCase() == 'LAK'
          ? exchange.toCurrency
          : exchange.fromCurrency;
      buffer.writeln('${strings.rate}: 1 $foreign = ${_formatMoney(rate)}');
    }

    if (exchange.reason != null && exchange.reason!.trim().isNotEmpty) {
      buffer.writeln('${strings.reason}: ${exchange.reason!.trim()}');
    }
    if (exchange.note != null && exchange.note!.trim().isNotEmpty) {
      buffer.writeln('${strings.note}: ${exchange.note!.trim()}');
    }

    buffer.writeln('$centerStart${isRefund ? strings.refundDone : strings.thankYou}');
    return buffer.toString();
  }

  static String _formatFxAmount(double amount, String currency) {
    if (currency.toUpperCase() == 'LAK') {
      return LakAmountInput.formatReceipt(amount);
    }
    if (amount >= 100) return amount.toStringAsFixed(0);
    if (amount >= 1) return amount.toStringAsFixed(2);
    return amount.toStringAsFixed(4);
  }

  static String buildTestReceiptPlainText({
    ReceiptShopInfo shop = const ReceiptShopInfo(),
    ReceiptStrings strings = ReceiptStrings.en,
  }) {
    final buffer = StringBuffer();
    _writePlainHeader(buffer, shop);
    buffer.writeln(strings.printerTestOk);
    buffer.writeln(_formatDateTime(DateTime.now()));
    return buffer.toString();
  }

  /// Kitchen ticket plain text — table, time, items; no prices.
  static String buildKitchenTicketPlainText({
    required String tableName,
    required List<({String name, double quantity, String? note})> items,
    DateTime? printedAt,
    ReceiptStrings strings = ReceiptStrings.en,
  }) {
    final when = (printedAt ?? DateTime.now()).toLocal();
    final buffer = StringBuffer();
    buffer.writeln('$centerStart ${strings.table} ${tableName.trim()}');
    buffer.writeln(_formatDateTimeShort(when));
    buffer.writeln('$centerStart${strings.kitchen}');
    buffer.writeln(_separator());

    for (final item in items) {
      buffer.writeln(item.name);
      buffer.writeln(' x${_formatQuantity(item.quantity)}');
      final note = item.note?.trim();
      if (note != null && note.isNotEmpty) {
        buffer.writeln(' $note');
      }
    }

    return buffer.toString();
  }

  static String buildRechargeReceiptPlainText({
    required String merchantName,
    required String merchantPhone,
    required double amount,
    required int months,
    required int daysAdded,
    required String expiresAtAfter,
    String rechargeId = '',
    String operatorPhone = '',
    ReceiptShopInfo shop = const ReceiptShopInfo(),
    ReceiptStrings strings = ReceiptStrings.en,
  }) {
    final buffer = StringBuffer();
    _writePlainHeader(buffer, shop);
    buffer.writeln('$centerStart ${strings.recharge}');
    buffer.writeln(_formatDateTimeShort(DateTime.now()));
    buffer.writeln('${strings.merchant}:');
    buffer.writeln(merchantName.trim().isEmpty ? merchantPhone : merchantName.trim());
    if (merchantPhone.trim().isNotEmpty) {
      buffer.writeln('${strings.tel}: ${merchantPhone.trim()}');
    }
    buffer.writeln(_lr(strings.months, '$months'));
    buffer.writeln(_lr(strings.daysPlus, '$daysAdded'));
    buffer.writeln(_lr(strings.total, LakAmountInput.formatReceipt(amount)));
    if (expiresAtAfter.trim().isNotEmpty) {
      final short = expiresAtAfter.length >= 10 ? expiresAtAfter.substring(0, 10) : expiresAtAfter;
      buffer.writeln('${strings.until}: $short');
    }
    if (operatorPhone.trim().isNotEmpty) {
      buffer.writeln('${strings.by}: ${operatorPhone.trim()}');
    }
    if (rechargeId.trim().isNotEmpty) {
      final id = rechargeId.trim();
      buffer.writeln('${strings.no}: ${id.length > 8 ? id.substring(0, 8) : id}');
    }
    buffer.writeln('$centerStart${strings.thankYou}');
    return buffer.toString();
  }

  /// Merchant management account-type op (fee may be 0; still prints for bookkeeping).
  static String buildMerchantOpsReceiptPlainText({
    required String opLabel,
    required String targetName,
    required String targetPhone,
    required double opsFeeAmount,
    String detail = '',
    String logId = '',
    String machineLabel = '',
    String operatorPhone = '',
    ReceiptShopInfo shop = const ReceiptShopInfo(),
    ReceiptStrings strings = ReceiptStrings.en,
  }) {
    final buffer = StringBuffer();
    _writePlainHeader(buffer, shop);
    buffer.writeln('$centerStart 商户管理');
    buffer.writeln(_formatDateTimeShort(DateTime.now()));
    buffer.writeln(_lr('操作', opLabel));
    if (targetName.trim().isNotEmpty || targetPhone.trim().isNotEmpty) {
      buffer.writeln(_lr('对象', targetName.trim().isNotEmpty ? targetName.trim() : targetPhone.trim()));
    }
    if (targetPhone.trim().isNotEmpty && targetName.trim().isNotEmpty) {
      buffer.writeln(_lr('电话', targetPhone.trim()));
    }
    if (machineLabel.trim().isNotEmpty) {
      buffer.writeln(_lr(strings.device, _localizedMachineLabel(strings, machineLabel.trim())));
    }
    if (detail.trim().isNotEmpty) {
      buffer.writeln(detail.trim());
    }
    buffer.writeln(_lr('操作费', LakAmountInput.formatReceipt(opsFeeAmount)));
    if (operatorPhone.trim().isNotEmpty) {
      buffer.writeln(_lr('操作员', operatorPhone.trim()));
    }
    if (logId.trim().isNotEmpty) {
      final id = logId.trim();
      buffer.writeln(_lr('单号', id.length > 8 ? id.substring(0, 8) : id));
    }
    buffer.writeln('$centerStart${strings.thankYou}');
    return buffer.toString();
  }

  /// External ESC/POS from plain text lines (billing / misc).
  static Future<Ticket> buildPlainTextTicket(
    String plainText, {
    required PrinterPaperWidth paperWidth,
  }) async {
    final ticket = await Ticket.create(_paperSize(paperWidth));
    for (final raw in plainText.split('\n')) {
      var line = raw;
      var align = PrintAlign.left;
      if (line.startsWith(centerStart)) {
        line = line.substring(centerStart.length);
        align = PrintAlign.center;
      }
      await _printEscPosLine(ticket, line, align: align);
    }
    ticket.cut(mode: PrintCutMode.partial, linesBefore: 0);
    return ticket;
  }

  /// External ESC/POS — logo + software brand + merchant, then Flutter-style columns.
  /// Non-ASCII (zh / lo / fr accents) is printed as raster to avoid code-page mojibake.
  static Future<Ticket> buildSaleReceipt(
    SaleEntity sale, {
    required PrinterPaperWidth paperWidth,
    ReceiptShopInfo shop = const ReceiptShopInfo(),
    ReceiptStrings strings = ReceiptStrings.en,
  }) async {
    final ticket = await Ticket.create(_paperSize(paperWidth));
    final isRefund = sale.eventType == LedgerEventType.refund;

    await _writeEscPosHeader(ticket, shop, paperWidth);
    await _printEscPosLine(
      ticket,
      isRefund ? strings.refundReceipt : strings.salesReceipt,
      align: PrintAlign.center,
      bold: true,
      fontSize: 28,
    );
    await _printEscPosLine(ticket, '${strings.order}: ${sale.orderNo}');
    await _printEscPosLine(
      ticket,
      '${strings.date}: ${_formatDateTime(sale.createdAt.toLocal())}',
    );
    if (sale.originalSaleId != null) {
      await _printEscPosLine(ticket, '${strings.original}: ${sale.originalSaleId}');
    }
    ticket.separator();

    await _printEscPosLine(
      ticket,
      '${strings.item} / ${strings.qty} / ${strings.amount}',
      bold: true,
    );
    ticket.separator();

    for (final item in sale.items) {
      await ticket.textRaster(
        item.service,
        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
      );
      ticket.row([
        PrintColumn(text: '', flex: 3),
        PrintColumn(
          text: _formatQuantity(item.quantity),
          flex: 1,
          align: PrintAlign.center,
        ),
        PrintColumn(
          text: _formatMoney(item.total),
          flex: 2,
          align: PrintAlign.right,
        ),
      ]);
      if (item.note != null && item.note!.trim().isNotEmpty) {
        await ticket.textRaster(
          '  ${item.note!.trim()}',
          style: const TextStyle(fontSize: 22),
        );
      }
      if (item.techNo != null && item.techNo!.isNotEmpty) {
        final req = item.serviceType == 'request' ? ' (*)' : '';
        await ticket.textRaster(
          '  [${strings.staff}: ${item.techNo} ${item.techName ?? ''}$req]',
          style: const TextStyle(fontSize: 20),
        );
      }
    }

    ticket.separator();
    await _addAmountRowSmart(ticket, strings.subtotal, sale.subtotal);

    if (sale.discountType != DiscountType.none || sale.discountAmount != 0) {
      final suffix = _discountSuffix(sale);
      final label = '${strings.discount}$suffix';
      final money = '-${LakAmountInput.formatReceipt(sale.discountAmount.abs())}';
      if (_hasNonAscii(label)) {
        await _printEscPosLine(ticket, '$label  $money');
      } else {
        ticket.row([
          PrintColumn(text: label, flex: 1),
          PrintColumn(text: money, flex: 1, align: PrintAlign.right),
        ]);
      }
    }

    await _addAmountRowSmart(
      ticket,
      isRefund ? strings.refund : strings.total,
      sale.total,
      bold: true,
    );
    await _printEscPosLine(
      ticket,
      '${strings.payment}: ${strings.paymentLabel(sale.paymentMethod)}',
    );

    if (shop.hasStaffLabel) {
      await _printEscPosLine(ticket, '${strings.staff}: ${shop.staffLabel.trim()}');
    }

    if (sale.vipNumber != null && sale.vipNumber!.trim().isNotEmpty) {
      await _printEscPosLine(ticket, '${strings.vip}: ${sale.vipNumber}');
    }
    if (sale.reason != null && sale.reason!.trim().isNotEmpty) {
      await _printEscPosLine(ticket, '${strings.reason}: ${sale.reason!.trim()}');
    }
    if (sale.note != null && sale.note!.trim().isNotEmpty) {
      await _printEscPosLine(ticket, '${strings.note}: ${sale.note!.trim()}');
    }

    await _printEscPosLine(
      ticket,
      isRefund ? strings.refundCompleted : strings.thankYou,
      align: PrintAlign.center,
    );
    _finishAndCut(ticket);

    return ticket;
  }

  static Future<Ticket> buildTestReceipt(
    PrinterPaperWidth paperWidth, {
    ReceiptShopInfo shop = const ReceiptShopInfo(),
    ReceiptStrings strings = ReceiptStrings.en,
  }) async {
    final ticket = await Ticket.create(_paperSize(paperWidth));
    await _writeEscPosHeader(ticket, shop, paperWidth);
    await _printEscPosLine(
      ticket,
      strings.printerTestOk,
      align: PrintAlign.center,
      bold: true,
    );
    await _printEscPosLine(
      ticket,
      _formatDateTime(DateTime.now()),
      align: PrintAlign.center,
    );
    _finishAndCut(ticket);
    return ticket;
  }

  /// Kitchen ESC/POS ticket — table, time, items; no prices.
  static Future<Ticket> buildKitchenTicket({
    required PrinterPaperWidth paperWidth,
    required String tableName,
    required List<({String name, double quantity, String? note})> items,
    DateTime? printedAt,
    ReceiptStrings strings = ReceiptStrings.en,
  }) async {
    final when = (printedAt ?? DateTime.now()).toLocal();
    final ticket = await Ticket.create(_paperSize(paperWidth));

    await _printEscPosLine(
      ticket,
      '${strings.table} ${tableName.trim()}',
      align: PrintAlign.center,
      bold: true,
      fontSize: 28,
    );
    await _printEscPosLine(
      ticket,
      _formatDateTime(when),
      align: PrintAlign.center,
    );
    await _printEscPosLine(
      ticket,
      strings.kitchen,
      align: PrintAlign.center,
      bold: true,
    );
    ticket.separator();

    for (final item in items) {
      await ticket.textRaster(
        item.name,
        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
      );
      ticket.text('  x${_formatQuantity(item.quantity)}');
      final note = item.note?.trim();
      if (note != null && note.isNotEmpty) {
        await ticket.textRaster(
          '  $note',
          style: const TextStyle(fontSize: 22),
        );
      }
    }

    _finishAndCut(ticket);
    return ticket;
  }

  /// Match POS-App-3300: several line feeds, then cut.
  /// Cutter sits ahead of the print head — `cut(linesBefore: 1)` cuts through text.
  static void _finishAndCut(Ticket ticket) {
    // ESC d n — reliable advance (LF alone is often not enough after raster/logo).
    ticket.feed(6);
    ticket.emptyLines(2);
    // Partial cut is safer on many 58/72mm Chinese thermals; still tears cleanly.
    ticket.cut(mode: PrintCutMode.partial, linesBefore: 0);
  }

  static void _writePlainHeader(StringBuffer buffer, ReceiptShopInfo shop) {
    // Locked layout: centered brand; merchant/tel normal left (no bold).
    buffer.writeln('$centerStart${ReceiptShopInfo.softwareName}');
    if (shop.hasMerchantName) {
      buffer.writeln(shop.merchantName.trim());
    }
    if (shop.hasMerchantPhone) {
      buffer.writeln('Tel: ${shop.merchantPhone.trim()}');
    }
    buffer.writeln(_separator());
  }

  static String _localizedMachineLabel(ReceiptStrings strings, String label) {
    final parsed = RegExp(r'^(\d+)\s*号机$').firstMatch(label)
        ?? RegExp(r'^(\d+)\s*號機$').firstMatch(label);
    if (parsed != null) {
      return strings.machineN(int.parse(parsed.group(1)!));
    }
    return label;
  }

  static String _separator() => '-' * plainWidth;

  static String _center(String text, [int width = plainWidth]) {
    final trimmed = _clipDisp(text.trim(), width);
    final pad = (width - _dispLen(trimmed)) ~/ 2;
    if (pad <= 0) return trimmed;
    return '${' ' * pad}$trimmed';
  }

  /// Display width: ASCII=1, most CJK/fullwidth=2 (thermal columns).
  static int _dispLen(String s) {
    var w = 0;
    for (final r in s.runes) {
      w += r > 0x7F ? 2 : 1;
    }
    return w;
  }

  static String _clipDisp(String s, int maxW) {
    if (_dispLen(s) <= maxW) return s;
    final buf = StringBuffer();
    var w = 0;
    for (final r in s.runes) {
      final dw = r > 0x7F ? 2 : 1;
      if (w + dw > maxW) break;
      buf.writeCharCode(r);
      w += dw;
    }
    return buf.toString();
  }

  static String _lr(String left, String right, [int width = plainWidth]) {
    final l = _clipDisp(left, width);
    var r = right;
    // Keep right side intact when possible; clip from left of right token.
    while (_dispLen(r) > width) {
      r = r.substring(1);
    }
    final gap = width - _dispLen(l) - _dispLen(r);
    if (gap <= 0) {
      return '$l $r';
    }
    return '$l${' ' * gap}$r';
  }

  static Future<void> _writeEscPosHeader(
    Ticket ticket,
    ReceiptShopInfo shop,
    PrinterPaperWidth paperWidth,
  ) async {
    final logo = await _loadLogoImage(paperWidth);
    if (logo != null) {
      try {
        ticket.imageRaster(
          logo,
          align: PrintAlign.center,
          maxWidth: _logoMaxWidth(paperWidth),
        );
      } catch (_) {
        // unified_esc_pos_printer can throw on some logo widths; skip logo.
      }
    }

    ticket.text(
      ReceiptShopInfo.softwareName,
      align: PrintAlign.center,
      style: const PrintTextStyle(bold: true),
    );

    if (shop.hasMerchantName) {
      await _printEscPosLine(ticket, shop.merchantName.trim());
    }
    if (shop.hasMerchantPhone) {
      await _printEscPosLine(ticket, 'Tel: ${shop.merchantPhone.trim()}');
    }
    ticket.separator();
  }

  /// ASCII → ESC text; otherwise Flutter raster (zh / lo / fr accents).
  static bool _hasNonAscii(String text) => text.runes.any((r) => r > 0x7F);

  static Future<void> _printEscPosLine(
    Ticket ticket,
    String text, {
    PrintAlign align = PrintAlign.left,
    bool bold = false,
    double fontSize = 24,
  }) async {
    final line = text.trimRight();
    if (line.isEmpty) {
      ticket.emptyLines(1);
      return;
    }
    if (!_hasNonAscii(line)) {
      ticket.text(
        line,
        align: align,
        style: PrintTextStyle(bold: bold),
      );
      return;
    }
    await ticket.textRaster(
      line,
      align: align,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }

  static Future<void> _addAmountRowSmart(
    Ticket ticket,
    String label,
    double amount, {
    bool bold = false,
  }) async {
    final money = LakAmountInput.formatReceipt(amount);
    if (!_hasNonAscii(label)) {
      _addAmountRow(ticket, label, amount, bold: bold);
      return;
    }
    await ticket.textRaster(
      '$label  $money',
      style: TextStyle(
        fontSize: bold ? 28 : 24,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }

  static Future<img.Image?> _loadLogoImage(PrinterPaperWidth paperWidth) async {
    try {
      final data = await rootBundle.load(ReceiptShopInfo.logoAsset);
      final bytes = data.buffer.asUint8List();
      var image = img.decodeImage(bytes);
      if (image == null) {
        return null;
      }

      // Cap width first (package will also constrain, but we need width % 8 == 0).
      final maxW = _logoMaxWidth(paperWidth);
      if (image.width > maxW) {
        image = img.copyResize(image, width: maxW);
      }

      // Bug workaround: unified_esc_pos_printer `_toRasterFormat` does
      // `List.filled(...)` then `insertAll` when width % 8 != 0, which throws
      // "Cannot add to a fixed-length list".
      final padded = (image.width + 7) ~/ 8 * 8;
      if (padded != image.width) {
        image = img.copyResize(image, width: padded);
      }
      // Same as built-in thermal: dark-background logos need invert so the glyph burns black.
      return _toThermalMono(image);
    } catch (_) {
      return null;
    }
  }

  /// Match Android MainActivity.toMonoBitmap — invert dark tiles (brand mark).
  static img.Image _toThermalMono(img.Image src) {
    final out = img.Image(width: src.width, height: src.height, numChannels: 4);
    var lumSum = 0;
    var lumCount = 0;
    for (final p in src) {
      if (p.a < 32) continue;
      lumSum += (p.r * 30 + p.g * 59 + p.b * 11) ~/ 100;
      lumCount++;
    }
    final invert = lumCount > 0 && (lumSum / lumCount) < 140;
    for (var y = 0; y < src.height; y++) {
      for (var x = 0; x < src.width; x++) {
        final p = src.getPixel(x, y);
        if (p.a < 32) {
          out.setPixelRgba(x, y, 255, 255, 255, 255);
          continue;
        }
        final lum = (p.r * 30 + p.g * 59 + p.b * 11) ~/ 100;
        final burnBlack = invert ? lum >= 90 : lum < 160;
        if (burnBlack) {
          out.setPixelRgba(x, y, 0, 0, 0, 255);
        } else {
          out.setPixelRgba(x, y, 255, 255, 255, 255);
        }
      }
    }
    return out;
  }

  static int _logoMaxWidth(PrinterPaperWidth paperWidth) {
    // Keep multiples of 8 for raster packing.
    return switch (paperWidth) {
      PrinterPaperWidth.mm58 => 152,
      PrinterPaperWidth.mm72 => 184,
      PrinterPaperWidth.mm80 => 216,
    };
  }

  static String _discountSuffix(SaleEntity sale) {
    return switch (sale.discountType) {
      DiscountType.percentage =>
        ' (${_formatPercent(sale.discountValue)}%)',
      DiscountType.vip =>
        ' (VIP ${_formatPercent(sale.discountValue)}%)',
      DiscountType.fixedAmount => ' (fixed)',
      DiscountType.finalAmount => ' (final pay)',
      DiscountType.none => '',
    };
  }

  static String _formatPercent(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  static void _addAmountRow(
    Ticket ticket,
    String label,
    double amount, {
    bool bold = false,
  }) {
    final style = PrintTextStyle(bold: bold);

    ticket.row([
      PrintColumn(text: label, flex: 1, style: style),
      PrintColumn(
        text: LakAmountInput.formatReceipt(amount),
        flex: 1,
        align: PrintAlign.right,
        style: style,
      ),
    ]);
  }

  static PaperSize _paperSize(PrinterPaperWidth paperWidth) {
    return switch (paperWidth) {
      PrinterPaperWidth.mm58 => PaperSize.mm58,
      PrinterPaperWidth.mm72 => PaperSize.mm72,
      PrinterPaperWidth.mm80 => PaperSize.mm80,
    };
  }

  static String _formatQuantity(double value) {
    return value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(2);
  }

  static String _formatMoney(double value) {
    final rounded = value.round();
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();

    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        buffer.write(',');
      }

      buffer.write(digits[index]);
    }

    return '${rounded < 0 ? '-' : ''}$buffer';
  }

  static String _formatDateTime(DateTime value) {
    String twoDigits(int number) => number.toString().padLeft(2, '0');

    return '${value.year}-${twoDigits(value.month)}-${twoDigits(value.day)} '
        '${twoDigits(value.hour)}:${twoDigits(value.minute)}';
  }

  static String _formatDateTimeShort(DateTime value) {
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${twoDigits(value.month)}-${twoDigits(value.day)} '
        '${twoDigits(value.hour)}:${twoDigits(value.minute)}';
  }
}
