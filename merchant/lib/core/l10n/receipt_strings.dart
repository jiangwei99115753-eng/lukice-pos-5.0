import '../../domain/entities/sale_entity.dart';
import 'app_locale.dart';

/// Labels printed on front/kitchen tickets (dish names use [MenuLocalizedText]).
class ReceiptStrings {
  final AppLocale locale;

  const ReceiptStrings(this.locale);

  factory ReceiptStrings.of(AppLocale locale) => ReceiptStrings(locale);

  static const en = ReceiptStrings(AppLocale.en);

  String _t(
    String en,
    String zh,
    String lo,
    String fr,
    String vi,
    String ko,
    String th,
  ) =>
      switch (locale) {
        AppLocale.en => en,
        AppLocale.zh => zh,
        AppLocale.lo => lo,
        AppLocale.fr => fr,
        AppLocale.vi => vi,
        AppLocale.ko => ko,
        AppLocale.th => th,
      };

  String get sale => _t('SALE', '销售', 'ຂາຍ', 'VENTE', 'BÁN', '판매', 'ขาย');
  String get refund => _t('REFUND', '退款', 'ຄືນເງິນ', 'REMBOURSEMENT', 'HOÀN', '환불', 'คืนเงิน');
  String get salesReceipt => _t('SALES RECEIPT', '销售小票', 'ໃບບິນຂາຍ', 'TICKET DE VENTE', 'HÓA ĐƠN BÁN', '판매 영수증', 'ใบเสร็จขาย');
  String get refundReceipt => _t('REFUND RECEIPT', '退款小票', 'ໃບຄືນເງິນ', 'TICKET REMBOURSEMENT', 'PHIẾU HOÀN', '환불 영수증', 'ใบคืนเงิน');
  String get order => _t('Order', '单号', 'ເລກບິນ', 'Commande', 'Số đơn', '주문번호', 'เลขออเดอร์');
  String get date => _t('Date', '日期', 'ວັນທີ', 'Date', 'Ngày', '날짜', 'วันที่');
  String get original => _t('Original', '原单', 'ບິນເດີມ', 'Original', 'Đơn gốc', '원전표', 'บิลเดิม');
  String get orig => _t('Orig', '原单', 'ເດີມ', 'Orig', 'Gốc', '원', 'เดิม');
  String get item => _t('Item', '品名', 'ລາຍການ', 'Article', 'Món', '품목', 'รายการ');
  String get qty => _t('Qty', '数量', 'ຈຳນວນ', 'Qté', 'SL', '수량', 'จำนวน');
  String get amount => _t('Amount', '金额', 'ຈຳນວນເງິນ', 'Montant', 'Số tiền', '금액', 'จำนวนเงิน');
  String get subtotal => _t('Subtotal', '小计', 'ລວມຍ່ອຍ', 'Sous-total', 'Tạm tính', '소계', 'ยอดย่อย');
  String get sub => _t('Sub', '小计', 'ຍ່ອຍ', 'Sous-tot.', 'Tạm', '소계', 'ย่อย');
  String get discount => _t('Discount', '折扣', 'ສ່ວນຫຼຸດ', 'Remise', 'Giảm giá', '할인', 'ส่วนลด');
  String get disc => _t('Disc', '折扣', 'ຫຼຸດ', 'Rem.', 'Giảm', '할인', 'ลด');
  String get total => _t('TOTAL', '合计', 'ລວມ', 'TOTAL', 'TỔNG', '합계', 'รวม');
  String get pay => _t('Pay', '付款', 'ຈ່າຍ', 'Paiement', 'Thu tiền', '결제', 'รับเงิน');
  String get payment => _t('Payment', '付款方式', 'ວິທີຈ່າຍ', 'Paiement', 'Thanh toán', '결제', 'การชำระ');
  String get cash => _t('Cash', '现金', 'ເງິນສົດ', 'Espèces', 'Tiền mặt', '현금', 'เงินสด');
  String get card => _t('Card', '刷卡', 'ບັດ', 'Carte', 'Thẻ', '카드', 'บัตร');
  String get transfer => _t('Transfer', '转账', 'ໂອນ', 'Virement', 'Chuyển khoản', '이체', 'โอน');
  String get vip => 'VIP';
  String get reason => _t('Reason', '原因', 'ເຫດຜົນ', 'Motif', 'Lý do', '사유', 'เหตุผล');
  String get note => _t('Note', '备注', 'ໝາຍເຫດ', 'Note', 'Ghi chú', '메모', 'หมายเหตุ');
  String get thankYou => _t('Thank you!', '谢谢光临！', 'ຂອບໃຈ!', 'Merci !', 'Cảm ơn quý khách!', '감사합니다!', 'ขอบคุณค่ะ/ครับ!');
  String get refundDone => _t('Refund done', '退款完成', 'ຄືນເງິນແລ້ວ', 'Remboursé', 'Hoàn tiền xong', '환불 완료', 'คืนเงินแล้ว');
  String get refundCompleted =>
      _t('Refund completed', '退款完成', 'ຄືນເງິນສຳເລັດ', 'Remboursement effectué', 'Hoàn tiền hoàn tất', '환불이 완료되었습니다', 'คืนเงินสำเร็จ');
  String get printerTestOk =>
      _t('Printer test OK', '打印机测试成功', 'ທົດສອບພິມສຳເລັດ', 'Test imprimante OK', 'In thử thành công', '프린터 테스트 성공', 'ทดสอบพิมพ์สำเร็จ');
  String get table => _t('TABLE', '桌号', 'ໂຕະ', 'TABLE', 'BÀN', '테이블', 'โต๊ะ');
  String get kitchen => _t('KITCHEN', '后厨', 'ຄົວ', 'CUISINE', 'BẾP', '주방', 'ครัว');
  String get recharge => _t('RECHARGE', '充值', 'ເຕີມເງິນ', 'RECHARGE', 'NẠP', '충전', 'เติมเงิน');
  String get exchange => _t('EXCHANGE', '兑换', 'ແລກປ່ຽນ', 'CHANGE', 'ĐỔI TIỀN', '환전', 'แลกเงิน');
  String get exchangeRefund => _t('FX REFUND', '兑换退款', 'ຄືນແລກ', 'REMBOURS. CHANGE', 'HOÀN ĐỔI TIỀN', '환전 환불', 'คืนเงินแลก');
  String get received => _t('Received', '收进', 'ຮັບ', 'Reçu', 'Thu vào', '수취', 'รับเข้า');
  String get paidOut => _t('Paid out', '付出', 'ຈ່າຍ', 'Versé', 'Chi ra', '지급', 'จ่ายออก');
  String get rate => _t('Rate', '牌价', 'ອັດຕາ', 'Cours', 'Tỷ giá', '시세', 'เรท');
  String get merchant => _t('Merchant', '商户', 'ຮ້ານຄ້າ', 'Commerçant', 'Cửa hàng', '가맹점', 'ร้านค้า');
  String get tel => _t('Tel', '电话', 'ໂທ', 'Tél', 'ĐT', '전화', 'โทร');
  String get months => _t('Months', '月数', 'ເດືອນ', 'Mois', 'Số tháng', '개월', 'เดือน');
  String get daysPlus => _t('Days+', '天数+', 'ມື້+', 'Jours+', 'Ngày+', '일+', 'วัน+');
  String get until => _t('Until', '到期', 'ຮອດ', 'Jusqu’au', 'Đến', '까지', 'ถึง');
  String get by => _t('By', '操作', 'ໂດຍ', 'Par', 'Bởi', '처리', 'โดย');
  String get no => _t('No', '编号', 'ເລກ', 'N°', 'Số', '번호', 'เลข');
  String get staff => _t('Staff', '员工', 'ພະນັກງານ', 'Personnel', 'Nhân viên', '직원', 'พนักงาน');
  String get device => _t('Device', '设备', 'ອຸປະກອນ', 'Appareil', 'Thiết bị', '기기', 'อุปกรณ์');
  String machineN(int n) => _t(
        'Machine $n',
        '${n}号机',
        'ເຄື່ອງ $n',
        'Caisse $n',
        'Máy $n',
        '${n}호기',
        'เครื่อง $n',
      );

  String paymentLabel(PaymentMethod method) => switch (method) {
        PaymentMethod.cash => cash,
        PaymentMethod.card => card,
        PaymentMethod.transfer => transfer,
      };
}
