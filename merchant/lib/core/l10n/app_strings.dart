import '../app_brand.dart';
import 'app_locale.dart';

/// UI copy for supported languages.
/// Menu product names use [MenuLocalizedText] from Sheet cells (not this class).
class AppStrings {
  final AppLocale locale;

  const AppStrings._(this.locale);

  factory AppStrings.of(AppLocale locale) => AppStrings._(locale);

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

  // —— Nav ——
  String get navPos => _t('POS', '收银', 'POS', 'Caisse', 'POS', 'POS', 'POS');
  String get navMenu => _t('Menu', '菜单', 'ເມນູ', 'Menu', 'Thực đơn', '메뉴', 'เมนู');
  String get navTransactions => _t('Transactions', '交易', 'ທຸລະກຳ', 'Transactions', 'Giao dịch', '거래', 'รายการ');
  String get navExpenses => _t('Expenses', '支出', 'ລາຍຈ່າຍ', 'Dépenses', 'Chi phí', '지출', 'รายจ่าย');
  String get navSettings => _t('Settings', '设置', 'ຕັ້ງຄ່າ', 'Réglages', 'Cài đặt', '설정', 'ตั้งค่า');
  String get navExchange => _t('Exchange', '换汇', 'ແລກປ່ຽນ', 'Change', 'Đổi tiền', '환전', 'แลกเงิน');

  // —— Common ——
  String get sync => _t('Sync', '同步', 'ຊິງຄ໌', 'Sync', 'Đồng bộ', '동기화', 'ซิงค์');
  String get cancel => _t('Cancel', '取消', 'ຍົກເລີກ', 'Annuler', 'Hủy', '취소', 'ยกเลิก');
  String get save => _t('Save', '保存', 'ບັນທຶກ', 'Enregistrer', 'Lưu', '저장', 'บันทึก');
  String get clear => _t('Clear', '清空', 'ລຶບ', 'Effacer', 'Xóa', '지우기', 'ล้าง');
  String get confirm => _t('Confirm', '确认', 'ຢືນຢັນ', 'Confirmer', 'Xác nhận', '확인', 'ยืนยัน');
  String get ok => _t('OK', '确定', 'ຕົກລົງ', 'OK', 'OK', '확인', 'ตกลง');
  String get retry => _t('Retry', '重试', 'ລອງໃໝ່', 'Réessayer', 'Thử lại', '다시 시도', 'ลองอีกครั้ง');
  String get all => _t('All', '全部', 'ທັງໝົດ', 'Tout', 'Tất cả', '전체', 'ทั้งหมด');
  String get keep => _t('Keep', '保留', 'ເກັບໄວ້', 'Garder', 'Giữ', '유지', 'เก็บไว้');
  String get openMenu => _t('Open menu', '打开菜单', 'ເປີດເມນູ', 'Ouvrir le menu', 'Mở menu', '메뉴 열기', 'เปิดเมนู');
  String get hideMenu => _t('Hide menu', '隐藏菜单', 'ເຊື່ອງເມນູ', 'Masquer le menu', 'Ẩn menu', '메뉴 숨기기', 'ซ่อนเมนู');
  String get next => _t('Next', '下一步', 'ຕໍ່ໄປ', 'Suivant', 'Tiếp', '다음', 'ถัดไป');
  String get more => _t('More', '更多', 'ເພີ່ມເຕີມ', 'Plus', 'Thêm', '더보기', 'เพิ่มเติม');
  String contactAdmin(String contact) => _t(
        'Please contact admin\n$contact',
        '请联系管理员\n$contact',
        'ກະລຸນາຕິດຕໍ່ຜູ້ດູແລ\n$contact',
        'Contactez l’admin\n$contact', 'Vui lòng liên hệ quản trị\n$contact', '관리자에게 문의하세요\n$contact', 'กรุณาติดต่อผู้ดูแล\n$contact');
  String get contactLabel => _t('Contact', '联系', 'ຕິດຕໍ່', 'Contact', 'Liên hệ', '연락처', 'ติดต่อ');
  String get loadingVersion => _t('Loading version…', '加载版本…', 'ກຳລັງໂຫຼດເວີຊັນ…', 'Chargement…', 'Đang tải phiên bản…', '버전 불러오는 중…', 'กำลังโหลดเวอร์ชัน…');
  String versionLabel(String version, String build) =>
      _t('Version $version+$build', '版本 $version+$build', 'ເວີຊັນ $version+$build', 'Version $version+$build', 'Phiên bản $version+$build', '버전 $version+$build', 'เวอร์ชัน $version+$build');

  // —— Settings ——
  String get settingsTitle => navSettings;
  String get languageManagement =>
      _t('Language settings', '语言管理', 'ຈັດການພາສາ', 'Gestion des langues', 'Cài đặt ngôn ngữ', '언어 설정', 'ตั้งค่าภาษา');
  String get language => _t('Language', '界面语言', 'ພາສາໜ້າຈໍ', 'Langue', 'Ngôn ngữ giao diện', 'UI 언어', 'ภาษาหน้าจอ');
  String get languageSubtitle =>
      _t('UI language', '切换应用界面语言', 'ປ່ຽນພາສາໜ້າຈໍ', 'Langue de l’interface', 'Đổi ngôn ngữ giao diện', '앱 화면 언어', 'เปลี่ยนภาษาหน้าจอ');
  String get receiptLanguage =>
      _t('Receipt language', '小票语言', 'ພາສາໃບບິນ', 'Langue du ticket', 'Ngôn ngữ hóa đơn', '영수증 언어', 'ภาษาใบเสร็จ');
  String get receiptLanguageFollowUi =>
      _t('Follow UI', '跟随界面', 'ຕາມໜ້າຈໍ', 'Suivre l’interface', 'Theo giao diện', '화면 언어 따름', 'ตามหน้าจอ');
  String get receiptLanguageSubtitle => _t(
        'Default follows UI language',
        '默认跟随界面语言；可单独指定打印语言',
        'ຄ່າເລີ່ມຕົ້ນຕາມໜ້າຈໍ',
        'Par défaut = langue de l’interface', 'Mặc định theo giao diện; có thể chọn riêng ngôn ngữ in', '기본은 화면 언어, 인쇄 언어는 따로 지정 가능', 'ค่าเริ่มตามหน้าจอ กำหนดภาษาพิมพ์แยกได้');
  String get menuLanguage =>
      _t('Menu language', '菜单显示语言', 'ພາສາເມນູ', 'Langue du menu', 'Ngôn ngữ thực đơn', '메뉴 표시 언어', 'ภาษาเมนู');
  String get menuLanguageFollowUi =>
      _t('Follow app language', '跟随界面语言', 'ຕາມໜ້າຈໍ', 'Suivre l’interface', 'Theo ngôn ngữ ứng dụng', '앱 언어 따름', 'ตามภาษาแอป');
  String get menuLanguageSubtitle => _t(
        'Default follows UI; Sheet cells use zh:|en:|lo:|th:',
        '默认跟随界面；表格可用 zh:中文|en:English|lo:…|th:…',
        'ຄ່າເລີ່ມຕົ້ນຕາມໜ້າຈໍ',
        'Par défaut = interface ; cellules zh:|en:|lo:|th:', 'Mặc định theo giao diện; ô Sheet dùng zh:|en:|lo:|th:', '기본은 화면 언어; 시트 칸은 zh:|en:|lo:|th:', 'ค่าเริ่มตามหน้าจอ ช่องชีตใช้ zh:|en:|lo:|th:');
  String get currentUser => _t('Current user', '当前用户', 'ຜູ້ໃຊ້ປັດຈຸບັນ', 'Utilisateur', 'Người dùng hiện tại', '현재 사용자', 'ผู้ใช้ปัจจุบัน');
  String get notSignedIn => _t('Not signed in', '未登录', 'ຍັງບໍ່ໄດ້ເຂົ້າສູ່ລະບົບ', 'Non connecté', 'Chưa đăng nhập', '로그인되지 않음', 'ยังไม่เข้าสู่ระบบ');
  String get appMenu => _t('App menu', '应用模式', 'ໂໝດແອັບ', 'Mode appli', 'Chế độ ứng dụng', '앱 모드', 'โหมดแอป');
  String get appMenuRestaurant =>
      _t('Restaurant tables — tap for Retail', '餐厅开台 — 点按切到零售', 'ໂໝດຮ້ານອາຫານ', 'Restaurant — toucher pour Retail', 'Bàn nhà hàng — chạm để sang bán lẻ', '식당 테이블 — 탭하면 소매', 'โต๊ะร้านอาหาร — แตะเพื่อโหมดขายปลีก');
  String get appMenuRetail =>
      _t('Retail checkout — tap for Restaurant', '零售秒结 — 点按切到餐厅', 'ໂໝດຂາຍໜ້າຮ້ານ', 'Retail — toucher pour Restaurant', 'Thu ngân bán lẻ — chạm để sang nhà hàng', '소매 결제 — 탭하면 식당', 'คิดเงินปลีก — แตะเพื่อโหมดร้านอาหาร');
  String get changePassword => _t('Change password', '修改密码', 'ປ່ຽນລະຫັດ', 'Mot de passe', 'Đổi mật khẩu', '비밀번호 변경', 'เปลี่ยนรหัสผ่าน');
  String get printer => _t('Printer', '打印机', 'ເຄື່ອງພິມ', 'Imprimante', 'Máy in', '프린터', 'เครื่องพิมพ์');
  String get printerSubtitle =>
      _t('Built-in, network, Bluetooth, USB', '内置 / 网络 / 蓝牙 / USB', 'ພິມໃນເຄື່ອງ / ເຄືອຂ່າຍ', 'Intégrée, réseau, BT, USB', 'Trong máy / mạng / Bluetooth / USB', '내장 / 네트워크 / 블루투스 / USB', 'ในเครื่อง / เครือข่าย / บลูทูธ / USB');
  String get kioskMode => _t('Kiosk / fullscreen', '全屏无边框', 'ເຕັມຈໍ', 'Plein écran', 'Toàn màn hình', '키오스크 / 전체화면', 'เต็มจอไม่มีขอบ');
  String get kioskModeSubtitle => _t(
        'Borderless fullscreen on this PC. Turn off to restore the window frame.',
        '本机无边框全屏。关闭后恢复窗口边框。',
        'ເຕັມຈໍບໍ່ມີຂອບ. ປິດເພື່ອກູ້ຄືນຂອບໜ້າຕ່າງ.',
        'Plein écran sans bordure. Désactiver pour restaurer le cadre.', 'Toàn màn hình không viền trên máy này. Tắt để khôi phục khung cửa sổ.', '이 PC에서 테두리 없는 전체화면. 끄면 창 테두리가 돌아옵니다.', 'เต็มจอไม่มีขอบบนเครื่องนี้ ปิดเพื่อคืนกรอบหน้าต่าง');
  String get checkUpdates => _t('Check for updates', '检查更新', 'ກວດອັບເດດ', 'Mises à jour', 'Kiểm tra cập nhật', '업데이트 확인', 'ตรวจสอบอัปเดต');
  String get signOut => _t('Sign out', '退出登录', 'ອອກຈາກລະບົບ', 'Déconnexion', 'Đăng xuất', '로그아웃', 'ออกจากระบบ');
  String get billing => _t('Billing', '计费', 'ບິນ', 'Facturation', 'Thanh toán gói', '과금', 'บิล/สมัครใช้');
  String get billingSubtitle =>
      _t('Recharge merchant subscriptions', '为商户充值订阅', 'ເຕີມເງິນສະໝັກໃຊ້', 'Recharger les abonnements', 'Nạp thuê bao cho cửa hàng', '가맹점 구독 충전', 'เติมเงินสมัครใช้ร้านค้า');
  String get vipManagement => _t('VIP management', 'VIP 管理', 'ຈັດການ VIP', 'Gestion VIP', 'Quản lý VIP', 'VIP 관리', 'จัดการ VIP');
  String get vipManagementSubtitle => _t(
        'View and edit VIP discounts and status',
        '查看并编辑 VIP 折扣与状态',
        'ເບິ່ງ ແລະ ແກ້ໄຂສ່ວນຫຼຸດ VIP',
        'Voir et modifier remises VIP', 'Xem và sửa giảm giá / trạng thái VIP', 'VIP 할인 및 상태 보기·수정', 'ดูและแก้ส่วนลด/สถานะ VIP');
  String get receiptSample => _t('Receipt sample', '小票样例', 'ຕົວຢ່າງໃບບິນ', 'Aperçu ticket', 'Mẫu hóa đơn', '영수증 샘플', 'ตัวอย่างใบเสร็จ');
  String get receiptSampleSubtitle => _t(
        'Preview logo and receipt layout on screen',
        '在屏幕上预览 Logo 与小票版式',
        'ເບິ່ງໂລໂກ້ ແລະ ຮູບແບບໃບບິນ',
        'Aperçu logo et mise en page', 'Xem trước logo và bố cục hóa đơn trên màn hình', '화면에서 로고·영수증 레이아웃 미리보기', 'ดูโลโก้และเลย์เอาต์ใบเสร็จบนจอ');
  String get errorCodes => _t('Error codes', '错误码', 'ລະຫັດຜິດພາດ', 'Codes d’erreur', 'Mã lỗi', '오류 코드', 'รหัสข้อผิดพลาด');
  String get errorCodesSubtitle =>
      _t('Warning codes and meanings', '警告码与含义', 'ລະຫັດເຕືອນ ແລະ ຄວາມໝາຍ', 'Codes d’alerte et sens', 'Mã cảnh báo và ý nghĩa', '경고 코드와 의미', 'รหัสเตือนและความหมาย');

  String get exchangeRates => _t('Exchange', '换汇', 'ແລກປ່ຽນເງິນ', 'Change', 'Đổi tiền', '환전', 'แลกเงิน');
  String get exchangeRatesSubtitle => _t(
        'Buy & sell foreign cash',
        '买入 / 卖出外币',
        'ຊື້ & ຂາຍເງິນຕ່າງປະເທດ',
        'Acheter & vendre devises', 'Mua / bán ngoại tệ mặt', '외화 현금 매입·매도', 'ซื้อ/ขายเงินสดต่างประเทศ');
  /// Legacy; no longer shown on the exchange screen.
  String get exchangeRatesTestHint => '';
  String get cannotUseExchangeRates => _t(
        'This account cannot use Exchange.',
        '此账号无法使用换汇。',
        'ບັນຊີນີ້ໃຊ້ແລກປ່ຽນບໍ່ໄດ້.',
        'Ce compte ne peut pas utiliser le change.', 'Tài khoản này không dùng được đổi tiền.', '이 계정은 환전을 사용할 수 없습니다.', 'บัญชีนี้ใช้แลกเงินไม่ได้');
  String get fxRefreshGoogle => _t(
        'Update rates',
        '更新牌价',
        'ອັບເດດອັດຕາ',
        'Mettre à jour les cours', 'Cập nhật tỷ giá', '시세 업데이트', 'อัปเดตเรท');
  String get fxBusinessDate => _t('Business date', '营业日', 'ວັນທຸລະກິດ', 'Date métier', 'Ngày kinh doanh', '영업일', 'วันทำการ');
  String get fxBoardTitle =>
      _t('Today’s rates', '今日牌价', 'ອັດຕາມື້ນີ້', 'Cours du jour', 'Tỷ giá hôm nay', '오늘 시세', 'เรทวันนี้');
  String get fxCalculatorTitle => _t('Deal', '成交', 'ທຸລະກຳ', 'Opération', 'Giao dịch', '체결', 'ทำรายการ');
  String get fxAmount => _t('Amount', '金额', 'ຈຳນວນ', 'Montant', 'Số tiền', '금액', 'จำนวนเงิน');
  String get fxFrom => _t('From', '从', 'ຈາກ', 'De', 'Từ', '출발', 'จาก');
  String get fxTo => _t('To', '到', 'ເຖິງ', 'Vers', 'Đến', '도착', 'ถึง');
  String get fxBuy => _t('Buy', '买入', 'ຊື້', 'Acheter', 'Mua vào', '매입', 'ซื้อ');
  String get fxSell => _t('Sell', '卖出', 'ຂາຍ', 'Vendre', 'Bán ra', '매도', 'ขาย');
  String get fxReceived => _t('Received', '收进', 'ຮັບ', 'Reçu', 'Thu vào', '수취', 'รับเข้า');
  String get fxPaid => _t('Paid out', '付出', 'ຈ່າຍ', 'Versé', 'Chi ra', '지급', 'จ่ายออก');
  String get fxAmountInForeign => _t('In foreign', '按外币', 'ເປັນເງິນຕ່າງປະເທດ', 'En devise', 'Theo ngoại tệ', '외화 기준', 'ตามเงินต่างประเทศ');
  String get fxAmountInLak => _t('In LAK', '按基普', 'ເປັນ ₭', 'En LAK', 'Theo LAK', 'LAK 기준', 'ตาม LAK');
  String get fxConfirmExchange => _t('Confirm exchange', '确认兑换', 'ຢືນຢັນການແລກ', 'Confirmer le change', 'Xác nhận đổi tiền', '환전 확인', 'ยืนยันการแลก');
  String get fxConfirmExchangeBody => _t(
        'Record this exchange?',
        '确认记录这笔兑换？',
        'ບັນທຶກການແລກນີ້ບໍ?',
        'Enregistrer ce change ?', 'Ghi nhận giao dịch đổi này?', '이 환전을 기록할까요?', 'บันทึกรายการแลกนี้?');
  String get fxAppliedRate => _t('Rate', '牌价', 'ອັດຕາ', 'Cours', 'Tỷ giá', '시세', 'เรท');
  String get fxNoRate => '0.00';
  /// Legacy; converter shows `0.00` instead of this copy.
  String get fxNeedRates => '';
  String get fxEditManual => _t('Edit rate', '修改牌价', 'ແກ້ອັດຕາ', 'Modifier le cours', 'Sửa tỷ giá', '시세 수정', 'แก้เรท');
  String get fxGoogleRate => _t('Google', 'Google', 'Google', 'Google', 'Google', 'Google', 'Google');
  String get fxUseGoogle => _t('Use Google', '用 Google 价', 'ໃຊ້ Google', 'Utiliser Google', 'Dùng giá Google', 'Google 시세 사용', 'ใช้เรท Google');
  String get fxSourceDeal => _t('Last deal', '最近成交', 'ທຸລະກຳຫຼ້າສຸດ', 'Dernière op.', 'GD gần nhất', '최근 체결', 'ดีลล่าสุด');
  String get fxSourceApplied => _t('Applied', '参考价', 'ອັດຕາອ້າງອິງ', 'Appliqué', 'Áp dụng', '적용', 'ใช้จริง');
  String get fxRateToLak => _t('Rate to LAK (1 = ? ₭)', '兑老币（1 外币 = ? ₭）', 'ອັດຕາເປັນ ₭', 'Cours vers LAK', 'Tỷ giá ra LAK (1 = ? ₭)', 'LAK 환산 (1 = ? ₭)', 'เรทเป็น LAK (1 = ? ₭)');
  String get fxBuyRateToLak =>
      _t('Buy (shop buys foreign)', '买入价（店收外币）', 'ລາຄາຊື້ (ຮ້ານຮັບເງິນຕ່າງປະເທດ)', 'Achat (magasin)', 'Mua vào (cửa hàng nhận ngoại tệ)', '매입 (가게가 외화 수취)', 'ราคาซื้อ (ร้านรับเงินต่างประเทศ)');
  String get fxSellRateToLak =>
      _t('Sell (shop sells foreign)', '卖出价（店出外币）', 'ລາຄາຂາຍ (ຮ້ານຈ່າຍເງິນຕ່າງປະເທດ)', 'Vente (magasin)', 'Bán ra (cửa hàng đưa ngoại tệ)', '매도 (가게가 외화 지급)', 'ราคาขาย (ร้านจ่ายเงินต่างประเทศ)');
  String get fxBuyShort => _t('Buy', '买', 'ຊື້', 'Achat', 'Mua vào', '매입', 'ซื้อ');
  String get fxSellShort => _t('Sell', '卖', 'ຂາຍ', 'Vente', 'Bán ra', '매도', 'ขาย');
  String get fxInvalidRate => _t(
        'Enter a valid positive rate',
        '请输入有效正数汇率',
        'ໃສ່ອັດຕາທີ່ຖືກຕ້ອງ',
        'Saisissez un taux positif valide', 'Nhập tỷ giá dương hợp lệ', '유효한 양수 시세를 입력하세요', 'ใส่เรทที่เป็นจำนวนบวก');
  String get fxInvalidBuySell => _t(
        'Enter both buy and sell rates (positive)',
        '请同时填写买入价与卖出价（正数）',
        'ໃສ່ລາຄາຊື້ ແລະ ຂາຍ (ເປັນບວກ)',
        'Saisissez achat et vente (positifs)', 'Nhập cả tỷ giá mua và bán (số dương)', '매입·매도 시세를 모두 입력하세요 (양수)', 'ใส่เรทซื้อและขายทั้งคู่ (จำนวนบวก)');
  String get fxSourceManual => _t('Manual', '手工', 'ມື', 'Manuel', 'Thủ công', '수동', 'มือ');
  String get fxSourceGoogle => _t('Online', '在线', 'ອອນລາຍ', 'En ligne', 'Trực tuyến', '온라인', 'ออนไลน์');
  String get fxRecordExchange => _t('Confirm exchange', '确认兑换', 'ຢືນຢັນການແລກ', 'Confirmer le change', 'Xác nhận đổi tiền', '환전 확인', 'ยืนยันการแลก');
  String get fxRecentTitle => _t('Recent exchanges', '最近兑换', 'ແລກປ່ຽນຫຼ້າສຸດ', 'Changes récents', 'Đổi tiền gần đây', '최근 환전', 'รายการแลกล่าสุด');
  /// Legacy; empty state no longer shows this copy.
  String get fxNoRecent => '';

  String get clearLocalSales => _t('Clear local sales data', '清除本机销售数据', 'ລຶບຂໍ້ມູນຂາຍໃນເຄື່ອງ', 'Effacer ventes locales', 'Xóa dữ liệu bán hàng trên máy', '이 기기의 판매 데이터 삭제', 'ล้างข้อมูลขายในเครื่อง');
  String get clearLocalSalesSubtitle => _t(
        'Test only: wipe this account’s sales, expenses, FX exchanges, open tables, settlements on this device.',
        '仅测试用：清除本机本账号的销售、支出、换汇、开台、结算。',
        'ສຳລັບທົດສອບ: ລຶບການຂາຍ/ລາຍຈ່າຍ/ແລກປ່ຽນ/ໂຕະ/ຊຳລະໃນເຄື່ອງ.',
        'Test : efface ventes, dépenses, changes, tables, règlements sur cet appareil.', 'Chỉ để thử: xóa bán hàng, chi phí, đổi tiền, bàn mở, quyết toán của tài khoản này trên máy.', '테스트용: 이 기기에서 이 계정의 판매·지출·환전·오픈 테이블·정산을 지웁니다.', 'สำหรับทดสอบ: ล้างขาย/รายจ่าย/แลกเงิน/โต๊ะเปิด/เคลียร์บิลของบัญชีนี้บนเครื่อง');
  String get aboutTitle => _t(
        'About $kAppDisplayName',
        '关于 $kAppDisplayName',
        'ກ່ຽວກັບ $kAppDisplayName',
        'À propos de $kAppDisplayName',
        'Giới thiệu $kAppDisplayName',
        '$kAppDisplayName 정보',
        'เกี่ยวกับ $kAppDisplayName',
      );
  String whatsappCopied(String number) => _t(
        'WhatsApp number copied: $number',
        '已复制 WhatsApp 号码：$number',
        'ສຳເນົາເບີ WhatsApp ແລ້ວ: $number',
        'Numéro WhatsApp copié : $number', 'Đã sao chép số WhatsApp: $number', 'WhatsApp 번호 복사됨: $number', 'คัดลอกเบอร์ WhatsApp แล้ว: $number');
  String get clearLocalSalesConfirmTitle =>
      _t('Clear local sales?', '清除本机销售？', 'ລຶບຂໍ້ມູນຂາຍໃນເຄື່ອງ?', 'Effacer les ventes locales ?', 'Xóa bán hàng trên máy?', '이 기기 판매 데이터를 지울까요?', 'ล้างข้อมูลขายในเครื่อง?');
  String get clearLocalSalesConfirmBody => _t(
        'Deletes sales, expenses, FX exchanges, open restaurant tables, settlements, and upload queue '
            'for this account on this device only.\n\n'
            'Login, menu, and printers are not changed.\n'
            'This cannot be undone.',
        '将删除本机本账号的销售、支出、换汇、餐厅开台、结算与上传队列。\n\n'
            '登录、菜单与打印机不受影响。\n'
            '此操作不可撤销。',
        'ຈະລຶບການຂາຍ, ລາຍຈ່າຍ, ແລກປ່ຽນ, ໂຕະເປີດ, ການຊຳລະ ແລະ ຄິວອັບໂຫຼດໃນເຄື່ອງນີ້ເທົ່ານັ້ນ.\n\n'
            'ການເຂົ້າສູ່ລະບົບ, ເມນູ, ເຄື່ອງພິມ ບໍ່ປ່ຽນ.\n'
            'ເຮັດແລ້ວເອົາກັບບໍ່ໄດ້.',
        'Supprime ventes, dépenses, changes, tables ouvertes, règlements et file d’envoi '
            'pour ce compte sur cet appareil uniquement.\n\n'
            'Connexion, menu et imprimantes inchangés.\n'
            'Irréversible.', 'Xóa bán hàng, chi phí, đổi tiền, bàn nhà hàng đang mở, quyết toán và hàng đợi tải lên của tài khoản này chỉ trên máy này.\n\nĐăng nhập, thực đơn và máy in không đổi.\nKhông hoàn tác được.', '이 기기에서만 이 계정의 판매·지출·환전·오픈 테이블·정산·업로드 대기열을 삭제합니다.\n\n로그인·메뉴·프린터는 바뀌지 않습니다.\n되돌릴 수 없습니다.', 'จะลบขาย รายจ่าย แลกเงิน โต๊ะเปิด เคลียร์บิล และคิวอัปโหลดของบัญชีนี้บนเครื่องนี้เท่านั้น\n\nการเข้าสู่ระบบ เมนู และเครื่องพิมพ์ไม่เปลี่ยน\nทำแล้วย้อนกลับไม่ได้');
  String get clearFailed => _t('Clear failed', '清除失败', 'ລຶບບໍ່ສຳເລັດ', 'Échec de l’effacement', 'Xóa thất bại', '삭제 실패', 'ล้างไม่สำเร็จ');
  String get localSalesCleared => _t(
        'Local sales / expenses / FX / tables / settlements cleared.',
        '已清除本机销售 / 支出 / 换汇 / 桌台 / 结算。',
        'ລຶບຂໍ້ມູນຂາຍ / ລາຍຈ່າຍ / ແລກປ່ຽນ / ໂຕະ / ຊຳລະໃນເຄື່ອງແລ້ວ.',
        'Ventes / dépenses / changes / tables / règlements locaux effacés.', 'Đã xóa bán hàng / chi phí / đổi tiền / bàn / quyết toán trên máy.', '이 기기 판매 / 지출 / 환전 / 테이블 / 정산을 지웠습니다.', 'ล้างขาย / รายจ่าย / แลกเงิน / โต๊ะ / เคลียร์บิลในเครื่องแล้ว');

  // —— Restaurant ——
  String get restTabMenu => _t('Menu', '菜单', 'ເມນູ', 'Menu', 'Thực đơn', '메뉴', 'เมนู');
  String get restTabIdle => _t('Available', '空台', 'ໂຕະຫວ່າງ', 'Disponibles', 'Bàn trống', '빈 테이블', 'โต๊ะว่าง');
  String get restTabBusy => _t('Open tables', '已开台', 'ໂຕະເປີດແລ້ວ', 'Ouvertes', 'Bàn đang mở', '오픈된 테이블', 'โต๊ะที่เปิดแล้ว');
  String get restTabCheckout => _t('Settle', '结算', 'ຊຳລະ', 'Encaisser', 'Quyết toán', '정산', 'เคลียร์บิล');
  String get addTable => _t('Add table', '添加桌', 'ເພີ່ມໂຕະ', 'Ajouter une table', 'Thêm bàn', '테이블 추가', 'เพิ่มโต๊ะ');
  String get renameTable => _t('Rename table', '改名', 'ປ່ຽນຊື່ໂຕະ', 'Renommer', 'Đổi tên bàn', '테이블 이름 변경', 'เปลี่ยนชื่อโต๊ะ');
  String get tableNameHint =>
      _t('e.g. 12 / VIP包间', '例如 12 / VIP包间', 'ຕົວຢ່າງ 12 / VIP', 'ex. 12 / Salon VIP', 'vd. 12 / phòng VIP', '예: 12 / VIP룸', 'เช่น 12 / ห้อง VIP');
  String get dishes => _t('Dishes', '菜品', 'ອາຫານ', 'Plats', 'Món ăn', '요리', 'อาหาร');
  String get dishKindDish => _t('Dishes', '菜品', 'ອາຫານ', 'Plats', 'Món ăn', '요리', 'อาหาร');
  String get dishKindSoup => _t('Soup', '汤', 'ແກງ', 'Soupe', 'Súp', '수프', 'ซุป');
  String get dishKindStaple => _t('Staple', '主食', 'ອາຫານຫຼັກ', 'Féculents', 'Món chính / cơm', '주식', 'อาหารหลัก');
  String get dishKindDessert => _t('Dessert', '甜品', 'ຂອງຫວານ', 'Dessert', 'Tráng miệng', '디저트', 'ของหวาน');
  String get dishKindFruitJuice => _t('Fruit / Juice', '水果果汁', 'ໝາກໄມ້/ນ້ຳໝາກ', 'Fruit / jus', 'Trái cây / nước ép', '과일 / 주스', 'ผลไม้/น้ำผลไม้');
  String get dishKindDrink => _t('Drinks', '饮品', 'ເຄື່ອງດື່ມ', 'Boissons', 'Đồ uống', '음료', 'เครื่องดื่ม');
  String get drinks => _t('Drinks', '饮品', 'ເຄື່ອງດື່ມ', 'Boissons', 'Đồ uống', '음료', 'เครื่องดื่ม');
  String get stagingCart => _t('Staging cart', '暂存车', 'ກະຕ່າຊົ່ວຄາວ', 'Panier provisoire', 'Giỏ tạm', '임시 카트', 'ตะกร้าชั่วคราว');
  String get stagingHint => _t(
        'Tap dishes first, then open a table',
        '先点菜，再选空台开台',
        'ເລືອກອາຫານກ່ອນ ແລ້ວເປີດໂຕະ',
        'Choisir les plats, puis une table libre', 'Chọn món trước, rồi mở bàn trống', '먼저 메뉴를 고른 뒤 빈 테이블을 여세요', 'เลือกอาหารก่อน แล้วเปิดโต๊ะว่าง');
  String get openIdleTable => _t('Open table', '选空台开台', 'ເປີດໂຕະ', 'Ouvrir une table', 'Mở bàn', '테이블 열기', 'เปิดโต๊ะ');
  String get sendKitchen => _t('Kitchen', '送厨', 'ສົ່ງຄົວ', 'Cuisine', 'Gửi bếp', '주방 전송', 'ส่งครัว');
  String get pendingKitchen => _t('Not sent', '未送厨', 'ຍັງບໍ່ສົ່ງ', 'Non envoyé', 'Chưa gửi bếp', '미전송', 'ยังไม่ส่งครัว');
  String get sentKitchen => _t('Sent', '已送厨', 'ສົ່ງແລ້ວ', 'Envoyé', 'Đã gửi bếp', '전송됨', 'ส่งครัวแล้ว');
  String get pay => _t('Pay', '收款', 'ຈ່າຍ', 'Payer', 'Thu tiền', '결제', 'รับเงิน');
  String get cancelTable => _t('Cancel table', '取消开台', 'ຍົກເລີກໂຕະ', 'Annuler table', 'Hủy mở bàn', '테이블 취소', 'ยกเลิกเปิดโต๊ะ');
  String get currentTable => _t('Current', '当前桌', 'ໂຕະປັດຈຸບັນ', 'Table', 'Bàn hiện tại', '현재 테이블', 'โต๊ะปัจจุบัน');
  String get staging => _t('Staging', '暂存', 'ຊົ່ວຄາວ', 'Provisoire', 'Tạm', '임시', 'ชั่วคราว');
  String get pickIdleToOpen =>
      _t('pick an available table', '选空台开台', 'ເລືອກໂຕະຫວ່າງ', 'choisir une table libre', 'chọn bàn trống', '빈 테이블 선택', 'เลือกโต๊ะว่าง');
  String get noIdleTables => _t('No available tables', '暂无空台', 'ບໍ່ມີໂຕະຫວ່າງ', 'Aucune table libre', 'Không còn bàn trống', '빈 테이블 없음', 'ไม่มีโต๊ะว่าง');
  String get noBusyTables => _t('No open tables', '暂无已开台', 'ບໍ່ມີໂຕະເປີດ', 'Aucune table ouverte', 'Không có bàn đang mở', '오픈된 테이블 없음', 'ไม่มีโต๊ะที่เปิด');
  String get pickOccupiedToSettle =>
      _t('Pick an open table to settle', '请先选择已开台桌台结算', 'ເລືອກໂຕະເປີດແລ້ວ', 'Choisir une table ouverte', 'Chọn bàn đang mở để thanh toán', '정산할 오픈 테이블을 선택하세요', 'เลือกโต๊ะที่เปิดเพื่อเคลียร์บิล');
  String get noItemsYet => _t('No items yet', '还没有菜', 'ຍັງບໍ່ມີລາຍການ', 'Aucun article', 'Chưa có món', '아직 항목 없음', 'ยังไม่มีรายการ');
  String get syncMenuHint => _t(
        'No dishes / drinks yet.\nPlease contact admin',
        '还没有菜品/饮品。\n请联系管理员',
        'ຍັງບໍ່ມີອາຫານ/ເຄື່ອງດື່ມ.\nກະລຸນາຕິດຕໍ່ຜູ້ດູແລ',
        'Aucun plat / boisson.\nContactez l’admin', 'Chưa có món / đồ uống.\nVui lòng liên hệ quản trị', '요리/음료가 없습니다.\n관리자에게 문의하세요', 'ยังไม่มีอาหาร/เครื่องดื่ม\nกรุณาติดต่อผู้ดูแล');
  String get transferTable => _t('Transfer table', '换桌', 'ຍ້າຍໂຕະ', 'Changer de table', 'Chuyển bàn', '테이블 이동', 'ย้ายโต๊ะ');
  String get noIdleTableToTransfer =>
      _t('No available table to transfer to', '没有可换的空台', 'ບໍ່ມີໂຕະຫວ່າງໃຫ້ຍ້າຍ', 'Aucune table libre pour transférer', 'Không có bàn trống để chuyển', '옮길 빈 테이블이 없습니다', 'ไม่มีโต๊ะว่างให้ย้าย');
  String transferTableTitle(String name) =>
      _t('Transfer Table $name →', '换桌 $name →', 'ຍ້າຍໂຕະ $name →', 'Transférer table $name →', 'Chuyển bàn $name →', '테이블 $name 이동 →', 'ย้ายโต๊ะ $name →');
  String movedToTable(String name) =>
      _t('Moved to Table $name', '已换到桌 $name', 'ຍ້າຍໄປໂຕະ $name', 'Déplacé vers table $name', 'Đã chuyển sang bàn $name', '테이블 $name(으)로 이동됨', 'ย้ายไปโต๊ะ $name แล้ว');
  String get cancelTableConfirmTitle =>
      _t('Cancel table?', '取消开台？', 'ຍົກເລີກໂຕະ?', 'Annuler la table ?', 'Hủy mở bàn?', '테이블을 취소할까요?', 'ยกเลิกเปิดโต๊ะ?');
  String get cancelTableConfirmBody => _t(
        'All items on this table will be discarded. No sale is created.',
        '该桌所有菜品将被丢弃，不会生成销售单。',
        'ລາຍການທັງໝົດໃນໂຕະຈະຖືກລຶບ. ບໍ່ສ້າງການຂາຍ.',
        'Tous les articles seront abandonnés. Aucune vente créée.', 'Mọi món trên bàn này sẽ bị hủy. Không tạo đơn bán.', '이 테이블의 모든 항목이 버려집니다. 판매 전표는 만들지 않습니다.', 'รายการทั้งหมดบนโต๊ะนี้จะถูกทิ้ง จะไม่สร้างบิลขาย');
  String get closedRefundHint => '';

  String tableLabel(String name) => _t('Table $name', '桌 $name', 'ໂຕະ $name', 'Table $name', 'Bàn $name', '테이블 $name', 'โต๊ะ $name');
  String get pleaseSignIn =>
      _t('Please sign in', '请先登录', 'ກະລຸນາເຂົ້າສູ່ລະບົບ', 'Veuillez vous connecter', 'Vui lòng đăng nhập', '먼저 로그인하세요', 'กรุณาเข้าสู่ระบบ');
  String get noActiveTable =>
      _t('No active table', '没有当前桌台', 'ບໍ່ມີໂຕະປັດຈຸບັນ', 'Aucune table active', 'Không có bàn hiện tại', '활성 테이블 없음', 'ไม่มีโต๊ะปัจจุบัน');
  String kitchenPrintFailed(String detail) => _t(
        'Kitchen print failed (can retry 送厨): $detail',
        '送厨打印失败（可重试 送厨）：$detail',
        'ພິມສົ່ງຄົວບໍ່ສຳເລັດ (ລອງ 送厨 ໃໝ່): $detail',
        'Échec impression cuisine (réessayer 送厨) : $detail', 'In gửi bếp thất bại (có thể thử lại): $detail', '주방 인쇄 실패 (다시 전송 가능): $detail', 'พิมพ์ส่งครัวไม่สำเร็จ (ลองส่งใหม่ได้): $detail');
  String get kitchenPrinterRequired => _t(
        'Set a kitchen printer in Settings first',
        '请先在设置中配置后厨打印机',
        'ກະລຸນາຕັ້ງເຄື່ອງພິມຄົວໃນການຕັ້ງຄ່າກ່ອນ',
        'Configurez d’abord une imprimante cuisine', 'Hãy cấu hình máy in bếp trong Cài đặt trước', '먼저 설정에서 주방 프린터를 지정하세요', 'ตั้งเครื่องพิมพ์ครัวในการตั้งค่าก่อน');
  String get noItemsOnTable =>
      _t('No items on this table', '该桌还没有菜品', 'ບໍ່ມີລາຍການໃນໂຕະນີ້', 'Aucun article sur cette table', 'Bàn này chưa có món', '이 테이블에 항목이 없습니다', 'โต๊ะนี้ยังไม่มีรายการ');
  String get idle => _t('Available', '空台', 'ຫວ່າງ', 'Libre', 'Bàn trống', '빈 테이블', 'โต๊ะว่าง');
  String itemsCount(int n) => _t('$n items', '$n 项', '$n ລາຍການ', '$n articles', '$n món', '$n개', '$n รายการ');
  String soldLabel(double q) =>
      _t('sold ${q.toStringAsFixed(0)}', '售 ${q.toStringAsFixed(0)}', 'ຂາຍ ${q.toStringAsFixed(0)}', 'vendu ${q.toStringAsFixed(0)}', 'đã bán ${q.toStringAsFixed(0)}', '판매 ${q.toStringAsFixed(0)}', 'ขาย ${q.toStringAsFixed(0)}');

  // —— Menu page ——
  String get menuTitle => navMenu;
  String get menuTitleRestaurant =>
      _t('Menu (restaurant)', '菜单（餐厅）', 'ເມນູ (ຮ້ານອາຫານ)', 'Menu (restaurant)', 'Thực đơn (nhà hàng)', '메뉴 (식당)', 'เมนู (ร้านอาหาร)');
  String get editLocalPrice =>
      _t('Edit local price', '编辑本机价格', 'ແກ້ໄຂລາຄາໃນເຄື່ອງ', 'Prix local', 'Sửa giá trên máy', '이 기기 가격 수정', 'แก้ราคาในเครื่อง');
  String get selectGroupsTooltip =>
      _t('Select groups to show', '选择要显示的分组', 'ເລືອກກຸ່ມທີ່ຈະສະແດງ', 'Choisir les groupes à afficher', 'Chọn nhóm để hiện', '표시할 그룹 선택', 'เลือกกลุ่มที่จะแสดง');
  String get selectGroups => _t('Select groups', '选择分组', 'ເລືອກກຸ່ມ', 'Choisir les groupes', 'Chọn nhóm', '그룹 선택', 'เลือกกลุ่ม');
  String get menuNotSynced => _t('Menu unavailable', '菜单不可用', 'ເມນູບໍ່ພ້ອມ', 'Menu indisponible', 'Thực đơn không khả dụng', '메뉴를 사용할 수 없음', 'เมนูยังไม่พร้อม');
  String get connectAndSync => _t(
        'Please contact admin',
        '请联系管理员',
        'ກະລຸນາຕິດຕໍ່ຜູ້ດູແລ',
        'Contactez l’admin', 'Vui lòng liên hệ quản trị', '관리자에게 문의하세요', 'กรุณาติดต่อผู้ดูแล');
  String menuVersionRetail({
    required int version,
    required int groups,
    required int products,
  }) =>
      _t(
        'Version $version · $groups groups · $products products',
        '版本 $version · $groups 组 · $products 商品',
        'ເວີຊັນ $version · $groups ກຸ່ມ · $products ສິນຄ້າ',
        'Version $version · $groups groupes · $products produits', 'Phiên bản $version · $groups nhóm · $products món', '버전 $version · 그룹 $groups · 상품 $products', 'เวอร์ชัน $version · $groups กลุ่ม · $products สินค้า');
  String menuVersionRestaurant({
    required int version,
    required int groups,
    required int products,
  }) =>
      _t(
        'Version $version · Sichuan + drinks only · $groups groups · $products products',
        '版本 $version · 仅川菜+饮品 · $groups 组 · $products 商品',
        'ເວີຊັນ $version · ສະເພາະ Sichuan + ເຄື່ອງດື່ມ · $groups ກຸ່ມ · $products ສິນຄ້າ',
        'Version $version · Sichuan + boissons · $groups groupes · $products produits', 'Phiên bản $version · chỉ Sichuan + đồ uống · $groups nhóm · $products món', '버전 $version · 사천요리+음료만 · 그룹 $groups · 상품 $products', 'เวอร์ชัน $version · เฉพาะเสฉวน+เครื่องดื่ม · $groups กลุ่ม · $products สินค้า');
  String get noRestaurantMenu =>
      _t('No restaurant menu', '无餐厅菜单', 'ບໍ່ມີເມນູຮ້ານອາຫານ', 'Pas de menu restaurant', 'Không có thực đơn nhà hàng', '식당 메뉴 없음', 'ไม่มีเมนูร้านอาหาร');
  String get noGroupsSelected =>
      _t('No groups selected', '未选择分组', 'ຍັງບໍ່ເລືອກກຸ່ມ', 'Aucun groupe sélectionné', 'Chưa chọn nhóm', '선택된 그룹 없음', 'ยังไม่ได้เลือกกลุ่ม');
  String get syncSichuanHint => _t(
        'Restaurant menu is empty.\nPlease contact admin',
        '餐厅菜单为空。\n请联系管理员',
        'ເມນູຮ້ານຫວ່າງ.\nກະລຸນາຕິດຕໍ່ຜູ້ດູແລ',
        'Menu restaurant vide.\nContactez l’admin', 'Thực đơn nhà hàng trống.\nVui lòng liên hệ quản trị', '식당 메뉴가 비어 있습니다.\n관리자에게 문의하세요', 'เมนูร้านอาหารว่าง\nกรุณาติดต่อผู้ดูแล');
  String get tapFilterHint => _t(
        'Tap the filter button to choose menu groups to display.',
        '点筛选按钮选择要显示的菜单分组。',
        'ກົດປຸ່ມກັ່ນຕອງເພື່ອເລືອກກຸ່ມເມນູ.',
        'Appuyez sur le filtre pour choisir les groupes.', 'Chạm nút lọc để chọn nhóm thực đơn hiển thị.', '필터 버튼으로 표시할 메뉴 그룹을 고르세요.', 'แตะปุ่มกรองเพื่อเลือกกลุ่มเมนูที่จะแสดง');
  String totalSold(double q) =>
      _t('Total sold: ${q.toStringAsFixed(1)}', '累计售出：${q.toStringAsFixed(1)}', 'ຂາຍລວມ: ${q.toStringAsFixed(1)}', 'Total vendu : ${q.toStringAsFixed(1)}', 'Tổng đã bán: ${q.toStringAsFixed(1)}', '누적 판매: ${q.toStringAsFixed(1)}', 'ขายรวม: ${q.toStringAsFixed(1)}');
  String googleBasePrice(String price) =>
      _t('Base price $price', '原价 $price', 'ລາຄາພື້ນຖານ $price', 'Prix de base $price', 'Giá gốc $price', '기본가 $price', 'ราคาฐาน $price');

  // —— POS ——
  String get syncMenu => _t('Sync menu', '同步菜单', 'ຊິງຄ໌ເມນູ', 'Sync menu', 'Đồng bộ thực đơn', '메뉴 동기화', 'ซิงค์เมนู');
  String get startSelling => _t('Start selling', '开始售卖', 'ເລີ່ມຂາຍ', 'Commencer à vendre', 'Bắt đầu bán', '판매 시작', 'เริ่มขาย');
  String get tourMenuLoaded => _t(
        'Tour product menu loaded — ready offline',
        '旅游商品菜单已加载 — 可离线使用',
        'ໂຫຼດເມນູສິນຄ້າທ່ອງທ່ຽວແລ້ວ — ພ້ອມອອບລາຍ',
        'Menu tour chargé — prêt hors ligne', 'Đã tải thực đơn tour — dùng offline được', '투어 상품 메뉴 로드됨 — 오프라인 가능', 'โหลดเมนูทัวร์แล้ว — ใช้ออฟไลน์ได้');
  String get loadingTourMenu =>
      _t('Loading tour product menu', '正在加载旅游商品菜单', 'ກຳລັງໂຫຼດເມນູທ່ອງທ່ຽວ', 'Chargement du menu tour', 'Đang tải thực đơn tour', '투어 상품 메뉴 불러오는 중', 'กำลังโหลดเมนูทัวร์');
  String get syncing => _t('Syncing', '同步中', 'ກຳລັງຊິງຄ໌', 'Sync…', 'Đang đồng bộ', '동기화 중', 'กำลังซิงค์');
  String get menuReady => _t('Menu ready', '菜单就绪', 'ເມນູພ້ອມ', 'Menu prêt', 'Thực đơn sẵn sàng', '메뉴 준비됨', 'เมนูพร้อม');
  String get waitingForMenu => _t('Waiting for menu', '等待菜单', 'ລໍຖ້າເມນູ', 'En attente du menu', 'Đang chờ thực đơn', '메뉴 대기 중', 'รอเมนู');
  String get cameraScanSoon => _t(
        'Camera scan coming soon. Enter SKU in the search box for now.',
        '扫码即将推出。请先在搜索框输入 SKU。',
        'ສະແກນກ້ອງໄວໆນີ້. ປ້ອນ SKU ໃນຊ່ອງຄົ້ນຫາກ່ອນ.',
        'Scan caméra bientôt. Saisissez le SKU pour l’instant.', 'Quét camera sắp có. Tạm nhập SKU vào ô tìm kiếm.', '카메라 스캔은 곧 제공. 지금은 검색창에 SKU를 입력하세요.', 'สแกนกล้องเร็วๆ นี้ ตอนนี้พิมพ์ SKU ในช่องค้นหาก่อน');
  String get searchNameSku => _t('Name / SKU', '名称 / SKU', 'ຊື່ / SKU', 'Nom / SKU', 'Tên / SKU', '이름 / SKU', 'ชื่อ / SKU');
  String get scanSkuSoon =>
      _t('Scan SKU (coming soon)', '扫码 SKU（即将推出）', 'ສະແກນ SKU (ໄວໆນີ້)', 'Scanner SKU (bientôt)', 'Quét SKU (sắp có)', 'SKU 스캔 (곧)', 'สแกน SKU (เร็วๆ นี้)');
  String get syncAgain => _t('Sync again', '重新同步', 'ຊິງຄ໌ອີກ', 'Resynchroniser', 'Đồng bộ lại', '다시 동기화', 'ซิงค์อีกครั้ง');
  String get allCategories => _t('All categories', '全部分类', 'ທຸກໝວດ', 'Toutes catégories', 'Tất cả danh mục', '모든 분류', 'ทุกหมวด');
  String get noProductsInCategory =>
      _t('No products in this category', '该分类暂无商品', 'ບໍ່ມີສິນຄ້າໃນໝວດນີ້', 'Aucun produit dans cette catégorie', 'Danh mục này chưa có món', '이 분류에 상품이 없습니다', 'หมวดนี้ยังไม่มีสินค้า');
  String get cartEmpty => _t('Cart is empty', '购物车为空', 'ກະຕ່າວ່າງ', 'Panier vide', 'Giỏ hàng trống', '장바구니가 비었습니다', 'ตะกร้าว่าง');
  String get tapProductsToAdd =>
      _t('Tap products to add', '点商品加入', 'ແຕະສິນຄ້າເພື່ອເພີ່ມ', 'Touchez un produit', 'Chạm món để thêm', '상품을 탭하여 추가', 'แตะสินค้าเพื่อเพิ่ม');
  String get tapToCollapse => _t('Tap to collapse', '点按收起', 'ແຕະເພື່ອຫຍໍ້', 'Toucher pour réduire', 'Chạm để thu gọn', '탭하여 접기', 'แตะเพื่อย่อ');
  String itemsPullUp(int count) =>
      _t('$count items · Pull up', '$count 项 · 上拉', '$count ລາຍການ · ລາກເທິງ', '$count articles · Glisser', '$count món · Kéo lên', '$count개 · 위로 당기기', '$count รายการ · ลากขึ้น');
  String get pullUp => _t('Pull up', '上拉', 'ລາກເທິງ', 'Glisser', 'Kéo lên', '위로 당기기', 'ลากขึ้น');
  String get checkout => _t('Checkout', '结账', 'ຊຳລະເງິນ', 'Encaisser', 'Thanh toán', '결제', 'คิดเงิน');
  String get tapTourProduct =>
      _t('Tap a tour product to add', '点旅游商品加入', 'ແຕະສິນຄ້າທ່ອງທ່ຽວເພື່ອເພີ່ມ', 'Touchez un produit tour', 'Chạm món tour để thêm', '투어 상품을 탭하여 추가', 'แตะสินค้าทัวร์เพื่อเพิ่ม');
  String get currentOrder => _t('Current order', '当前订单', 'ອໍເດີປັດຈຸບັນ', 'Commande en cours', 'Đơn hiện tại', '현재 주문', 'ออเดอร์ปัจจุบัน');
  String get subtotal => _t('Subtotal', '小计', 'ຍອດຍ່ອຍ', 'Sous-total', 'Tạm tính', '소계', 'ยอดย่อย');
  String get total => _t('Total', '合计', 'ລວມ', 'Total', 'Tổng', '합계', 'รวม');
  String lastOrder(String no) =>
      _t('Last order: $no', '上一单：$no', 'ອໍເດີລ່າສຸດ: $no', 'Dernière commande : $no', 'Đơn trước: $no', '이전 주문: $no', 'ออเดอร์ล่าสุด: $no');

  // —— Transactions ——
  String get transactionsTitle => navTransactions;
  String get salesDailyReport =>
      _t('Today’s sales report', '今日销售日报', 'ລາຍງານຂາຍມື້ນີ້', 'Rapport ventes du jour', 'Báo cáo bán hôm nay', '오늘 판매 일보', 'รายงานขายวันนี้');
  String get salesMonthlyReport =>
      _t('This month’s sales report', '本月销售月报', 'ລາຍງານຂາຍເດືອນນີ້', 'Rapport ventes du mois', 'Báo cáo bán tháng này', '이번 달 판매 월보', 'รายงานขายเดือนนี้');
  String get printReport => _t('Print report', '打印报表', 'ພິມລາຍງານ', 'Imprimer le rapport', 'In báo cáo', '보고서 인쇄', 'พิมพ์รายงาน');
  String get reportPrinted =>
      _t('Report sent to printer.', '报表已发送到打印机。', 'ສົ່ງລາຍງານໄປເຄື່ອງພິມແລ້ວ.', 'Rapport envoyé à l’imprimante.', 'Đã gửi báo cáo tới máy in.', '보고서를 프린터로 보냈습니다.', 'ส่งรายงานไปเครื่องพิมพ์แล้ว');
  String get noFrontPrinterForReport => _t(
        'No front printer assigned. Assign one in Settings to print.',
        '未配置前台打印机。请到设置中绑定后再打印。',
        'ຍັງບໍ່ກຳນົດເຄື່ອງພິມໜ້າຮ້ານ. ຕັ້ງໃນການຕັ້ງຄ່າກ່ອນພິມ.',
        'Aucune imprimante caisse. Configurez-en une dans Réglages.', 'Chưa gán máy in quầy. Hãy gán trong Cài đặt rồi in.', '프론트 프린터가 없습니다. 설정에서 지정한 뒤 인쇄하세요.', 'ยังไม่ตั้งเครื่องพิมพ์หน้าร้าน ไปตั้งค่าก่อนแล้วค่อยพิมพ์');
  String get salesReportLocalHint => _t(
        'From this device only. Current month is kept; previous month is cleared on the 2nd.',
        '仅本机数据。保留当月；上月已同步数据在每月 2 号清理。',
        'ຂໍ້ມູນໃນເຄື່ອງເທົ່ານັ້ນ. ເກັບເດືອນນີ້; ເດືອນກ່ອນ (ຊິງຄ໌ແລ້ວ) ລຶບວັນທີ 2.',
        'Données locales uniquement. Mois en cours conservé ; mois précédent effacé le 2.', 'Chỉ dữ liệu máy này. Giữ tháng hiện tại; tháng trước (đã đồng bộ) xóa ngày 2.', '이 기기 데이터만. 이번 달은 유지, 이전 달(동기화됨)은 2일에 삭제.', 'เฉพาะข้อมูลในเครื่อง เก็บเดือนนี้ เดือนก่อน (ซิงค์แล้ว) ลบวันที่ 2');
  String get companyFullDailyReport =>
      _t('Company full daily report', '公司完整日报', 'ລາຍງານວັນບໍລິສັດ', 'Rapport journalier entreprise', 'Báo cáo ngày toàn công ty', '회사 전체 일보', 'รายงานวันทั้งบริษัท');
  String get companyFullMonthlyReport =>
      _t('Company full monthly report', '公司完整月报', 'ລາຍງານເດືອນບໍລິສັດ', 'Rapport mensuel entreprise', 'Báo cáo tháng toàn công ty', '회사 전체 월보', 'รายงานเดือนทั้งบริษัท');
  String get companyFullReportNoAccess => _t(
        'Full company report requires admin/accountant on the primary device.',
        '完整公司报表仅管理员或会计在主设备上可下载。',
        'ລາຍງານບໍລິສັດສະເພາະ admin/ບັນຊີ ໃນເຄື່ອງຫຼັກ.',
        'Rapport entreprise : admin/comptable sur l’appareil principal uniquement.', 'Báo cáo công ty đầy đủ chỉ admin/kế toán trên máy chính.', '전체 회사 보고서는 주 기기의 관리자/회계만 가능.', 'รายงานบริษัทเต็ม เฉพาะ admin/บัญชีบนเครื่องหลัก');
  String get companyFullReportServerHint => _t(
        'Downloaded from server (uploaded ledgers only).',
        '已从服务器下载（仅含已上传账本）。',
        'ດາວໂຫຼດຈາກເຊີບເວີ (ບັນຊີອັບໂຫຼດແລ້ວເທົ່ານັ້ນ).',
        'Téléchargé du serveur (écritures déjà envoyées uniquement).', 'Đã tải từ máy chủ (chỉ sổ đã tải lên).', '서버에서 다운로드(업로드된 장부만).', 'ดาวน์โหลดจากเซิร์ฟเวอร์ (เฉพาะบัญชีที่อัปแล้ว)');
  String get companyFullReportCachedHint => _t(
        'Showing cached full report. Tap cloud to refresh from server.',
        '显示已缓存的完整报表。点云图标可从服务器刷新。',
        'ສະແດງລາຍງານຄາສ. ກົດໄອຄອນຄລາວເພື່ອຟື້ນຈາກເຊີບເວີ.',
        'Cache local. Appuyez sur le nuage pour actualiser.', 'Đang hiện báo cáo đầy đủ đã lưu. Chạm mây để làm mới từ máy chủ.', '캐시된 전체 보고서. 구름을 눌러 서버에서 새로고침.', 'แสดงรายงานเต็มจากแคช แตะก้อนเมฆเพื่อรีเฟรชจากเซิร์ฟเวอร์');
  String get companyFullReportNeedPrimaryHint => _t(
        'Full company report is available, but only on the primary device of an admin/accountant. Ask admin to set primary, or switch to that machine.',
        '公司有完整报表，但仅管理员/会计的主设备可下载。请让管理端设主设备，或换到主设备登录。',
        'ມີລາຍງານບໍລິສັດ ແຕ່ສະເພາະເຄື່ອງຫຼັກ admin/ບັນຊີ. ໃຫ້ຜູ້ດູແລຕັ້ງເຄື່ອງຫຼັກ ຫຼື ປ່ຽນເຄື່ອງ.',
        'Rapport entreprise dispo seulement sur l’appareil principal admin/comptable. Demandez à l’admin de définir le principal.', 'Công ty có báo cáo đầy đủ, nhưng chỉ trên máy chính của admin/kế toán. Nhờ quản trị đặt máy chính, hoặc đăng nhập máy đó.', '전체 회사 보고서는 관리자/회계 주기기에서만. 관리자에게 주기기 설정을 요청하거나 그 기기로 전환하세요.', 'มีรายงานบริษัทเต็ม แต่เฉพาะเครื่องหลักของ admin/บัญชี ให้ผู้ดูแลตั้งเครื่องหลัก หรือไปเข้าเครื่องนั้น');
  String get receiptSent =>
      _t('Receipt sent to printer.', '小票已发送到打印机。', 'ສົ່ງໃບບິນໄປເຄື່ອງພິມແລ້ວ.', 'Ticket envoyé à l’imprimante.', 'Đã gửi hóa đơn tới máy in.', '영수증을 프린터로 보냈습니다.', 'ส่งใบเสร็จไปเครื่องพิมพ์แล้ว');
  String get noTransactions => _t('No transactions', '暂无交易', 'ບໍ່ມີທຸລະກຳ', 'Aucune transaction', 'Chưa có giao dịch', '거래 없음', 'ยังไม่มีรายการ');
  String get noTransactionsFilter =>
      _t('No transactions for this filter.', '该筛选条件下无交易。', 'ບໍ່ມີທຸລະກຳສຳລັບຕົວກອງນີ້.', 'Aucune transaction pour ce filtre.', 'Không có giao dịch với bộ lọc này.', '이 필터에 해당하는 거래가 없습니다.', 'ตัวกรองนี้ไม่มีรายการ');
  String get refunded => _t('Refunded', '已退款', 'ຄືນເງິນແລ້ວ', 'Remboursé', 'Đã hoàn tiền', '환불됨', 'คืนเงินแล้ว');
  String get sale => _t('Sale', '销售', 'ຂາຍ', 'Vente', 'Bán hàng', '판매', 'ขาย');
  String get discount => _t('Discount', '折扣', 'ສ່ວນຫຼຸດ', 'Remise', 'Giảm giá', '할인', 'ส่วนลด');
  String get payment => _t('Payment', '支付', 'ການຈ່າຍ', 'Paiement', 'Thanh toán', '결제', 'การชำระ');
  String get full => _t('Full', '完整单号', 'ເລກອໍເດີເຕັມ', 'Complet', 'Số đơn đầy đủ', '전체 주문번호', 'เลขออเดอร์เต็ม');
  String get refundReason => _t('Refund reason', '退款原因', 'ເຫດຜົນຄືນເງິນ', 'Motif du remboursement', 'Lý do hoàn tiền', '환불 사유', 'เหตุผลคืนเงิน');
  String get refundNo => _t('Refund No.', '退款单号', 'ເລກຄືນເງິນ', 'N° remboursement', 'Số phiếu hoàn', '환불 번호', 'เลขคืนเงิน');
  String get printing => _t('Printing…', '打印中…', 'ກຳລັງພິມ…', 'Impression…', 'Đang in…', '인쇄 중…', 'กำลังพิมพ์…');
  String get reprintRefund => _t('Reprint refund', '重打退款单', 'ພິມໃບຄືນເງິນອີກ', 'Réimprimer remboursement', 'In lại phiếu hoàn', '환불 전표 재인쇄', 'พิมพ์ใบคืนเงินอีกครั้ง');
  String get reprintReceipt => _t('Reprint receipt', '重打小票', 'ພິມໃບບິນອີກ', 'Réimprimer le ticket', 'In lại hóa đơn', '영수증 재인쇄', 'พิมพ์ใบเสร็จอีกครั้ง');
  String get refundOrder => _t('Refund order', '退款', 'ຄືນເງິນ', 'Rembourser', 'Hoàn đơn', '주문 환불', 'คืนเงินออเดอร์');
  String get refund => _t('Refund', '退款', 'ຄືນເງິນ', 'Remboursement', 'Hoàn tiền', '환불', 'คืนเงิน');
  String get pending => _t('Pending', '待批准', 'ລໍຖ້າ', 'En attente', 'Chờ duyệt', '대기', 'รอดำเนินการ');
  /// Sales / expenses local status (do not say upload / backend).
  String get saleSavedLocal => _t('Saved', '已保存', 'ບັນທຶກແລ້ວ', 'Enregistré', 'Đã lưu', '저장됨', 'บันทึกแล้ว');
  String get syncedStatus => _t('Done', '完成', 'ສຳເລັດ', 'Terminé', 'Xong', '완료', 'สำเร็จ');
  String get uploadFailed => _t('Needs attention', '需处理', 'ຕ້ອງກວດ', 'À traiter', 'Cần xử lý', '확인 필요', 'ต้องตรวจ');
  String get cash => _t('Cash', '现金', 'ເງິນສົດ', 'Espèces', 'Tiền mặt', '현금', 'เงินสด');
  String get card => _t('Card', '刷卡', 'ບັດ', 'Carte', 'Thẻ', '카드', 'บัตร');
  String get transfer => _t('Transfer', '转账', 'ໂອນ', 'Virement', 'Chuyển khoản', '이체', 'โอน');
  String get refundOrderBody => _t(
        'Refunds this order only. Other orders are unaffected.',
        '仅退此单，不影响其他订单。',
        'ຄືນເງິນສະເພາະອໍເດີນີ້. ອໍເດີອື່ນບໍ່ຖືກແຕະ.',
        'Rembourse uniquement cette commande.', 'Chỉ hoàn đơn này, không ảnh hưởng đơn khác.', '이 주문만 환불합니다. 다른 주문은 영향 없습니다.', 'คืนเฉพาะออเดอร์นี้ ออเดอร์อื่นไม่กระทบ');
  String orderNoLabel(String label) =>
      _t('Order No.: $label', '单号：$label', 'ເລກອໍເດີ: $label', 'N° commande : $label', 'Số đơn: $label', '주문번호: $label', 'เลขออเดอร์: $label');
  String fullOrderNo(String no) => _t('Full: $no', '完整：$no', 'ເຕັມ: $no', 'Complet : $no', 'Đầy đủ: $no', '전체: $no', 'เต็ม: $no');
  String amountLabel(String amount) =>
      _t('Amount: $amount', '金额：$amount', 'ຈຳນວນ: $amount', 'Montant : $amount', 'Số tiền: $amount', '금액: $amount', 'จำนวน: $amount');
  String get enterRefundReason =>
      _t('Enter a refund reason', '请填写退款原因', 'ປ້ອນເຫດຜົນຄືນເງິນ', 'Saisir un motif', 'Nhập lý do hoàn tiền', '환불 사유를 입력하세요', 'ใส่เหตุผลคืนเงิน');
  String get confirmRefund => _t('Confirm refund', '确认退款', 'ຢືນຢັນຄືນເງິນ', 'Confirmer le remboursement', 'Xác nhận hoàn tiền', '환불 확인', 'ยืนยันคืนเงิน');

  // —— Expenses ——
  String get expensesTitle => navExpenses;
  String get settlementTitle => _t('Settlement', '结算', 'ຊຳລະ', 'Règlement', 'Quyết toán NCC', '정산', 'เคลียร์บิล');
  String get addExpense => _t('Add expense', '添加支出', 'ເພີ່ມລາຍຈ່າຍ', 'Ajouter une dépense', 'Thêm chi phí', '지출 추가', 'เพิ่มรายจ่าย');
  String get noExpenses => _t('No expenses', '暂无支出', 'ບໍ່ມີລາຍຈ່າຍ', 'Aucune dépense', 'Chưa có chi phí', '지출 없음', 'ยังไม่มีรายจ่าย');
  String get noExpensesFilter =>
      _t('No expenses for this filter.', '该筛选条件下无支出。', 'ບໍ່ມີລາຍຈ່າຍສຳລັບຕົວກອງນີ້.', 'Aucune dépense pour ce filtre.', 'Không có chi phí với bộ lọc này.', '이 필터에 해당하는 지출이 없습니다.', 'ตัวกรองนี้ไม่มีรายจ่าย');
  String localExpensesCount(int count) =>
      _t('$count local expenses', '$count 条本机支出', '$count ລາຍຈ່າຍໃນເຄື່ອງ', '$count dépenses locales', '$count chi phí trên máy', '이 기기 지출 $count건', '$count รายจ่ายในเครื่อง');
  String get uncategorized => _t('Uncategorized', '未分类', 'ບໍ່ມີໝວດ', 'Sans catégorie', 'Chưa phân loại', '미분류', 'ไม่มีหมวด');
  String get retryPending => _t('Retry pending', '待重试', 'ລໍຖ້າລອງໃໝ່', 'Nouvelle tentative', 'Chờ thử lại', '재시도 대기', 'รอลองใหม่');
  String get expenseItem => _t('Expense item', '支出项目', 'ລາຍການລາຍຈ່າຍ', 'Poste de dépense', 'Khoản chi', '지출 항목', 'รายการรายจ่าย');
  String get expenseItemHint =>
      _t('e.g. paper, wages', '例如 纸张、工资', 'ຕົວຢ່າງ ເຈ້ຍ, ເງິນເດືອນ', 'ex. papier, salaires', 'vd. giấy, lương', '예: 용지, 급여', 'เช่น กระดาษ, ค่าแรง');
  String get enterExpenseItem =>
      _t('Enter an expense item', '请填写支出项目', 'ປ້ອນລາຍການລາຍຈ່າຍ', 'Saisir un poste', 'Nhập khoản chi', '지출 항목을 입력하세요', 'ใส่รายการรายจ่าย');
  String get category => _t('Category', '分类', 'ໝວດ', 'Catégorie', 'Danh mục', '분류', 'หมวด');
  String get amount => _t('Amount', '金额', 'ຈຳນວນ', 'Montant', 'Số tiền', '금액', 'จำนวนเงิน');
  String get enterAmountGt0 =>
      _t('Enter an amount greater than 0', '请输入大于 0 的金额', 'ປ້ອນຈຳນວນຫຼາຍກວ່າ 0', 'Montant supérieur à 0', 'Nhập số tiền lớn hơn 0', '0보다 큰 금액을 입력하세요', 'ใส่จำนวนมากกว่า 0');
  String get paymentMethod => _t('Payment method', '支付方式', 'ວິທີຈ່າຍ', 'Mode de paiement', 'Cách thanh toán', '결제 수단', 'วิธีชำระ');
  String get noteOptional => _t('Note (optional)', '备注（可选）', 'ໝາຍເຫດ (ບໍ່ບັງຄັບ)', 'Note (optionnel)', 'Ghi chú (không bắt buộc)', '메모 (선택)', 'หมายเหตุ (ไม่บังคับ)');
  String get saveExpense => _t('Save expense', '保存支出', 'ບັນທຶກລາຍຈ່າຍ', 'Enregistrer', 'Lưu chi phí', '지출 저장', 'บันทึกรายจ่าย');

  // —— Settlement ——
  String get supplierProducts =>
      _t('Supplier products', '供应商商品', 'ສິນຄ້າຈາກຜູ້ສະໜອງ', 'Produits fournisseurs', 'Hàng nhà cung cấp', '공급사 상품', 'สินค้าซัพพลายเออร์');
  String get noOpenSettlements =>
      _t('No open settlements', '暂无待结算', 'ບໍ່ມີລາຍການລໍຖ້າຊຳລະ', 'Aucun règlement ouvert', 'Không có khoản chờ quyết toán', '미정산 없음', 'ไม่มีรายการรอเคลียร์');
  String get noOpenSettlementsHint => _t(
        'Showing this device’s sales cache. Mark supplier products, sell them, then settle here. Tap cloud to pull other devices from server (rate-limited).',
        '先显示本机销售缓存。先标记供应商商品再销售，未结算会出现在这里。没有时点云图标从服务器刷新（有频率限制）。',
        'ສະແດງຂໍ້ມູນຂາຍໃນເຄື່ອງ. ໝາຍສິນຄ້າຜູ້ສະໜອງກ່ອນ ແລ້ວຂາຍ. ກົດໄອຄອນຄລາວເພື່ອຟື້ນຈາກເຊີບເວີ (ຈຳກັດຄວາມຖີ່).',
        'Cache local de cet appareil. Marquez les produits fournisseurs, vendez, puis réglez. Nuage = serveur (limité).', 'Hiện cache bán của máy này. Đánh dấu hàng NCC rồi bán. Chạm mây để kéo từ máy chủ (có giới hạn tần suất).', '이 기기 판매 캐시. 공급사 상품 표시 후 판매. 구름으로 서버 새로고침(빈도 제한).', 'แสดงแคชขายในเครื่องนี้ ทำเครื่องหมายสินค้าซัพพลายเออร์แล้วขาย แตะก้อนเมฆเพื่อดึงจากเซิร์ฟเวอร์ (จำกัดความถี่)');
  String settlementRefreshWait(int seconds) => _t(
        'Wait ${seconds}s before refreshing from server again.',
        '请 $seconds 秒后再从服务器刷新。',
        'ລໍຖ້າ $seconds ວິນາທີກ່ອນຟື້ນຈາກເຊີບເວີອີກ.',
        'Attendez ${seconds}s avant un nouvel appel serveur.', 'Đợi ${seconds}s rồi mới làm mới từ máy chủ.', '서버 새로고침은 ${seconds}초 후 가능합니다.', 'รอ $seconds วินาทีก่อนรีเฟรชจากเซิร์ฟเวอร์อีกครั้ง');
  String get settlementFromServerHint => _t(
        'Merged with server (uploaded sales). Tap cloud again after the wait to re-pull.',
        '已与服务器合并（仅已上传销售）。限频过后可再点云刷新。',
        'ລວມກັບເຊີບເວີແລ້ວ (ການຂາຍອັບໂຫຼດແລ້ວ). ຫຼັງຈຳກັດແລ້ວກົດຄລາວໄດ້ອີກ.',
        'Fusionné avec le serveur (ventes envoyées). Nouveau tirage après l’attente.', 'Đã gộp với máy chủ (chỉ đơn đã tải lên). Chạm mây lại sau khi hết chờ.', '서버와 병합됨(업로드된 판매만). 대기 후 구름으로 다시 받을 수 있습니다.', 'รวมกับเซิร์ฟเวอร์แล้ว (เฉพาะยอดที่อัปแล้ว) แตะก้อนเมฆอีกได้หลังครบเวลารอ');
  String get editCost => _t('Edit cost', '编辑成本', 'ແກ້ໄຂຕົ້ນທຶນ', 'Modifier le coût', 'Sửa giá vốn', '원가 수정', 'แก้ต้นทุน');
  String get doesNotNeedSettlement =>
      _t('Does not need settlement', '无需结算', 'ບໍ່ຕ້ອງຊຳລະ', 'Pas de règlement', 'Không cần quyết toán', '정산 불필요', 'ไม่ต้องเคลียร์บิล');
  String selectedSummary(int count, String amount) =>
      _t('Selected $count · $amount', '已选 $count · $amount', 'ເລືອກ $count · $amount', 'Sélection $count · $amount', 'Đã chọn $count · $amount', '선택 $count · $amount', 'เลือกแล้ว $count · $amount');
  String get settle => _t('Settle', '结算', 'ຊຳລະ', 'Régler', 'Quyết toán', '정산', 'เคลียร์บิล');
  String get settlementUnitCost =>
      _t('Settlement unit cost', '结算单价', 'ຕົ້ນທຶນຕໍ່ໜ່ວຍ', 'Coût unitaire de règlement', 'Đơn giá quyết toán', '정산 단가', 'ต้นทุนต่อหน่วยเคลียร์');
  String get costLak => _t('Cost (LAK)', '成本 (LAK)', 'ຕົ້ນທຶນ (LAK)', 'Coût (LAK)', 'Giá vốn (LAK)', '원가 (LAK)', 'ต้นทุน (LAK)');
  String get noSettlementRequiredTitle =>
      _t('No settlement required?', '无需结算？', 'ບໍ່ຕ້ອງຊຳລະ?', 'Pas de règlement ?', 'Không cần quyết toán?', '정산이 필요 없나요?', 'ไม่ต้องเคลียร์บิล?');
  String noSettlementRequiredBody(String name) => _t(
        'Mark "$name" as not requiring settlement. '
            'Its current and future sales will stop appearing here. You can '
            'restore it individually from Supplier products.',
        '将「$name」标记为无需结算。其当前与未来销售将不再出现在此。可在供应商商品中单独恢复。',
        'ໝາຍ "$name" ວ່າບໍ່ຕ້ອງຊຳລະ. ການຂາຍປັດຈຸບັນ ແລະ ອະນາຄົດຈະບໍ່ສະແດງທີ່ນີ້. ກູ້ຄືນໄດ້ຈາກສິນຄ້າຜູ້ສະໜອງ.',
        'Marquer « $name » comme sans règlement. Ses ventes n’apparaîtront plus ici. Restaurable dans Produits fournisseurs.', 'Đánh dấu "$name" là không cần quyết toán. Doanh số hiện tại và sau này sẽ không hiện ở đây. Có thể khôi phục từng món trong Hàng NCC.', '"$name"을 정산 불필요로 표시합니다. 현재·이후 판매는 여기에 더 이상 나타나지 않습니다. 공급사 상품에서 개별 복원 가능.', 'ทำเครื่องหมาย "$name" ว่าไม่ต้องเคลียร์ ยอดขายปัจจุบันและต่อไปจะไม่ขึ้นที่นี่ กู้คืนทีละรายการได้จากสินค้าซัพพลายเออร์');
  String get noSettlement => _t('No settlement', '无需结算', 'ບໍ່ຊຳລະ', 'Sans règlement', 'Không quyết toán', '정산 없음', 'ไม่เคลียร์');
  String get confirmSettlementPrices =>
      _t('Confirm settlement prices', '确认结算价格', 'ຢືນຢັນລາຄາຊຳລະ', 'Confirmer les prix', 'Xác nhận giá quyết toán', '정산 가격 확인', 'ยืนยันราคาเคลียร์');
  String get confirmSettlementPricesBody => _t(
        'Check the supplier price for each item. If a default price is 0, '
            'the price entered here will be saved as its default for future sales.',
        '请核对每项供应商价格。若默认价为 0，此处输入的价格将保存为今后默认。',
        'ກວດລາຄາຜູ້ສະໜອງແຕ່ລະລາຍການ. ຖ້າລາຄາເລີ່ມຕົ້ນເປັນ 0, ລາຄາທີ່ປ້ອນຈະຖືກບັນທຶກເປັນຄ່າເລີ່ມຕົ້ນ.',
        'Vérifiez le prix fournisseur. Si le défaut est 0, le prix saisi devient le défaut futur.', 'Kiểm tra giá NCC từng món. Nếu giá mặc định là 0, giá nhập ở đây sẽ lưu làm mặc định cho lần sau.', '항목별 공급사 가격을 확인하세요. 기본가가 0이면 여기 입력한 값이 이후 기본가가 됩니다.', 'ตรวจราคาซัพพลายเออร์ทีละรายการ ถ้าค่าเริ่มเป็น 0 ราคาที่ใส่ที่นี่จะถูกบันทึกเป็นค่าเริ่มครั้งหน้า');
  String qtyLabel(num q) => _t('qty $q', '数量 $q', 'ຈຳນວນ $q', 'qté $q', 'SL $q', '수량 $q', 'จำนวน $q');
  String qtyTimesPrice(num q, String price) =>
      _t('qty $q × $price', '数量 $q × $price', 'ຈຳນວນ $q × $price', 'qté $q × $price', 'SL $q × $price', '수량 $q × $price', 'จำนวน $q × $price');
  String get noDefaultCostRequired =>
      _t('No default cost — required', '无默认成本 — 必填', 'ບໍ່ມີຕົ້ນທຶນເລີ່ມຕົ້ນ — ຈຳເປັນ', 'Pas de coût défaut — requis', 'Chưa có giá vốn mặc định — bắt buộc', '기본 원가 없음 — 필수', 'ยังไม่มีต้นทุนเริ่ม — ต้องใส่');
  String get settlementUnitPrice =>
      _t('Settlement unit price (LAK)', '结算单价 (LAK)', 'ລາຄາຊຳລະຕໍ່ໜ່ວຍ (LAK)', 'Prix unitaire (LAK)', 'Đơn giá quyết toán (LAK)', '정산 단가 (LAK)', 'ราคาเคลียร์ต่อหน่วย (LAK)');
  String totalAmount(String amount) =>
      _t('Total: $amount', '合计：$amount', 'ລວມ: $amount', 'Total : $amount', 'Tổng: $amount', '합계: $amount', 'รวม: $amount');
  String get confirmSettlement =>
      _t('Confirm settlement', '确认结算', 'ຢືນຢັນຊຳລະ', 'Confirmer le règlement', 'Xác nhận quyết toán', '정산 확인', 'ยืนยันเคลียร์บิล');
  String enterPriceGt0(String name) => _t(
        'Enter a price greater than 0 for $name.',
        '请为 $name 输入大于 0 的价格。',
        'ປ້ອນລາຄາຫຼາຍກວ່າ 0 ສຳລັບ $name.',
        'Saisir un prix > 0 pour $name.', 'Nhập giá lớn hơn 0 cho $name.', '$name의 가격을 0보다 크게 입력하세요.', 'ใส่ราคามากกว่า 0 สำหรับ $name');
  String get loadFailed => _t('Load failed', '加载失败', 'ໂຫຼດບໍ່ສຳເລັດ', 'Échec du chargement', 'Tải thất bại', '불러오기 실패', 'โหลดไม่สำเร็จ');
  String get couldNotMarkProductNotRequired => _t(
        'Could not mark product as not required',
        '无法标记商品为无需结算',
        'ໝາຍສິນຄ້າວ່າບໍ່ຕ້ອງຊຳລະບໍ່ໄດ້',
        'Impossible de marquer le produit comme sans règlement', 'Không đánh dấu được món là không cần quyết toán', '정산 불필요로 표시할 수 없습니다', 'ทำเครื่องหมายว่าไม่ต้องเคลียร์ไม่ได้');
  String get selectAtLeastOneItem =>
      _t('Select at least one item', '请至少选择一项', 'ເລືອກຢ່າງໜ້ອຍ 1 ລາຍການ', 'Sélectionnez au moins un article', 'Chọn ít nhất một món', '항목을 하나 이상 선택하세요', 'เลือกอย่างน้อย 1 รายการ');
  String get settleFailed =>
      _t('Settle failed', '结算失败', 'ຊຳລະບໍ່ສຳເລັດ', 'Échec du règlement', 'Quyết toán thất bại', '정산 실패', 'เคลียร์บิลไม่สำเร็จ');
  String get noLocalMenuSyncFirst => _t(
        'No local menu yet. Sync the menu first.',
        '尚无本地菜单。请先同步菜单。',
        'ຍັງບໍ່ມີເມນູໃນເຄື່ອງ. ຊິງຄ໌ເມນູກ່ອນ.',
        'Pas de menu local. Synchronisez le menu d’abord.', 'Chưa có thực đơn trên máy. Hãy đồng bộ thực đơn trước.', '로컬 메뉴가 없습니다. 먼저 메뉴를 동기화하세요.', 'ยังไม่มีเมนูในเครื่อง ซิงค์เมนูก่อน');

  // —— Printer ——
  String get receiptPreview => _t('Receipt preview', '小票预览', 'ເບິ່ງໃບບິນ', 'Aperçu ticket', 'Xem trước hóa đơn', '영수증 미리보기', 'ดูตัวอย่างใบเสร็จ');
  String get addIpManually => _t(
        'Add IP manually (if scan finds nothing)',
        '手动添加 IP（扫描不到时）',
        'ເພີ່ມ IP ດ້ວຍຕົນເອງ (ຖ້າສະແກນບໍ່ພົບ)',
        'Ajouter IP manuellement (si scan vide)', 'Thêm IP thủ công (nếu quét không thấy)', 'IP 수동 추가 (스캔이 없으면)', 'เพิ่ม IP เอง (ถ้าสแกนไม่เจอ)');
  String get scanning => _t('Scanning…', '扫描中…', 'ກຳລັງສະແກນ…', 'Scan…', 'Đang quét…', '스캔 중…', 'กำลังสแกน…');
  String get autoScan => _t('Auto scan', '自动扫描', 'ສະແກນອັດຕະໂນມັດ', 'Scan auto', 'Quét tự động', '자동 스캔', 'สแกนอัตโนมัติ');
  String get frontKitchenHintTitle =>
      _t('Front = receipt · Kitchen = 送厨', '前台=小票 · 后厨=送厨', 'ໜ້າຮ້ານ=ໃບບິນ · ຄົວ=ສົ່ງຄົວ', 'Caisse = ticket · Cuisine = envoi', 'Quầy = hóa đơn · Bếp = gửi bếp', '프론트 = 영수증 · 주방 = 전송', 'หน้าร้าน = ใบเสร็จ · ครัว = ส่งครัว');
  String get frontKitchenHintBody => _t(
        'Assign one printer per station. Front prints sales receipts; '
            'kitchen prints 送厨 tickets (no prices). '
            'Tap a scanned printer and choose Front or Kitchen + paper width. '
            'Network printers use TCP 9100.',
        '每个工位指定一台打印机。前台打销售小票；后厨打送厨单（无价格）。'
            '点扫描到的打印机，选择前台或后厨及纸宽。网络打印机使用 TCP 9100。',
        'ກຳນົດເຄື່ອງພິມຕໍ່ສະຖານີ. ໜ້າຮ້ານພິມໃບບິນ; ຄົວພິມໃບສົ່ງຄົວ (ບໍ່ມີລາຄາ). '
            'ແຕະເຄື່ອງທີ່ສະແກນໄດ້ ແລ້ວເລືອກໜ້າຮ້ານ/ຄົວ + ຄວາມກວ້າງເຈ້ຍ. ເຄືອຂ່າຍໃຊ້ TCP 9100.',
        'Une imprimante par poste. Caisse = tickets de vente ; cuisine = tickets sans prix. '
            'Touchez une imprimante scannée, choisissez Caisse/Cuisine + largeur. Réseau = TCP 9100.', 'Mỗi vị trí một máy in. Quầy in hóa đơn bán; bếp in phiếu gửi bếp (không giá). Chạm máy đã quét, chọn Quầy hoặc Bếp + khổ giấy. Máy mạng dùng TCP 9100.', '스테이션마다 프린터 1대. 프론트는 판매 영수증, 주방은 가격 없는 전송표. 스캔된 프린터를 눌러 프론트/주방+용지폭을 고르세요. 네트워크는 TCP 9100.', 'กำหนดเครื่องพิมพ์ต่อจุด หน้าร้านพิมพ์ใบเสร็จ ครัวพิมพ์ใบส่งครัว (ไม่มีราคา) แตะเครื่องที่สแกนได้แล้วเลือกหน้าร้าน/ครัว + ความกว้างกระดาษ เครือข่ายใช้ TCP 9100');
  String get frontPrinter => _t('Front printer', '前台打印机', 'ເຄື່ອງພິມໜ້າຮ້ານ', 'Imprimante caisse', 'Máy in quầy', '프론트 프린터', 'เครื่องพิมพ์หน้าร้าน');
  String get frontPrinterSubtitle =>
      _t('Sales receipts / 结账单', '销售小票 / 结账单', 'ໃບບິນຂາຍ / ໃບຊຳລະ', 'Tickets de vente', 'Hóa đơn bán / phiếu thanh toán', '판매 영수증 / 정산서', 'ใบเสร็จขาย / ใบคิดเงิน');
  String get kitchenPrinter => _t('Kitchen printer', '后厨打印机', 'ເຄື່ອງພິມຄົວ', 'Imprimante cuisine', 'Máy in bếp', '주방 프린터', 'เครื่องพิมพ์ครัว');
  String get kitchenPrinterSubtitle =>
      _t('送厨 tickets (no prices)', '送厨单（无价格）', 'ໃບສົ່ງຄົວ (ບໍ່ມີລາຄາ)', 'Tickets cuisine (sans prix)', 'Phiếu gửi bếp (không giá)', '주방 전송표 (가격 없음)', 'ใบส่งครัว (ไม่มีราคา)');
  String get frontTestSent =>
      _t('Front test receipt sent.', '前台测试小票已发送。', 'ສົ່ງໃບທົດສອບໜ້າຮ້ານແລ້ວ.', 'Ticket test caisse envoyé.', 'Đã gửi hóa đơn thử quầy.', '프론트 테스트 영수증을 보냈습니다.', 'ส่งใบทดสอบหน้าร้านแล้ว');
  String get kitchenTestSent =>
      _t('Kitchen test ticket sent.', '后厨测试单已发送。', 'ສົ່ງໃບທົດສອບຄົວແລ້ວ.', 'Ticket test cuisine envoyé.', 'Đã gửi phiếu thử bếp.', '주방 테스트표를 보냈습니다.', 'ส่งใบทดสอบครัวแล้ว');
  String get scanResults =>
      _t('Scan results (tap to assign)', '扫描结果（点按分配）', 'ຜົນສະແກນ (ແຕະເພື່ອກຳນົດ)', 'Résultats (toucher pour assigner)', 'Kết quả quét (chạm để gán)', '스캔 결과 (탭하여 지정)', 'ผลสแกน (แตะเพื่อกำหนด)');
  String assignedAs(String role) =>
      _t('Assigned as $role.', '已分配为$role。', 'ກຳນົດເປັນ $role ແລ້ວ.', 'Assigné comme $role.', 'Đã gán làm $role.', '$role(으)로 지정됨.', 'กำหนดเป็น $role แล้ว');
  String assignedPrinterDetail(String name, String role, String width) => _t(
        'Assigned "$name" as $role · $width.',
        '已将「$name」分配为$role · $width。',
        'ກຳນົດ "$name" ເປັນ $role · $width ແລ້ວ.',
        '« $name » assigné comme $role · $width.', 'Đã gán "$name" làm $role · $width.', '"$name"을 $role · $width(으)로 지정.', 'กำหนด "$name" เป็น $role · $width แล้ว');
  String get noneAssigned =>
      _t('None assigned (tap a printer below)', '未分配（点下方打印机）', 'ຍັງບໍ່ກຳນົດ (ແຕະເຄື່ອງລຸ່ມ)', 'Aucune (toucher une imprimante)', 'Chưa gán (chạm máy in bên dưới)', '미지정 (아래 프린터를 탭)', 'ยังไม่กำหนด (แตะเครื่องด้านล่าง)');
  String get preview => _t('Preview', '预览', 'ເບິ່ງຕົວຢ່າງ', 'Aperçu', 'Xem trước', '미리보기', 'ดูตัวอย่าง');
  String get testPrint => _t('Test print', '测试打印', 'ພິມທົດສອບ', 'Impression test', 'In thử', '테스트 인쇄', 'พิมพ์ทดสอบ');
  String get front => _t('Front', '前台', 'ໜ້າຮ້ານ', 'Caisse', 'Quầy', '프론트', 'หน้าร้าน');
  String get kitchen => _t('Kitchen', '后厨', 'ຄົວ', 'Cuisine', 'Gửi bếp', '주방 전송', 'ส่งครัว');
  String get tapToAssign => _t('Tap to assign', '点按分配', 'ແຕະເພື່ອກຳນົດ', 'Toucher pour assigner', 'Chạm để gán', '탭하여 지정', 'แตะเพื่อกำหนด');
  String get doubleTapToClear =>
      _t('Double-tap to clear', '双击取消分配', 'ແຕະສອງເທື່ອເພື່ອຍົກເລີກ', 'Double-clic pour retirer', 'Chạm đúp để bỏ gán', '두 번 탭하여 해제', 'แตะสองครั้งเพื่อยกเลิก');
  String get printerCleared =>
      _t('Printer assignment cleared.', '已取消打印机分配。', 'ຍົກເລີກການກຳນົດເຄື່ອງພິມແລ້ວ.', 'Affectation imprimante annulée.', 'Đã bỏ gán máy in.', '프린터 지정을 해제했습니다.', 'ยกเลิกการกำหนดเครื่องพิมพ์แล้ว');
  String get assignPrinter => _t('Assign printer', '分配打印机', 'ກຳນົດເຄື່ອງພິມ', 'Assigner l’imprimante', 'Gán máy in', '프린터 지정', 'กำหนดเครื่องพิมพ์');
  String get station => _t('Station', '工位', 'ສະຖານີ', 'Poste', 'Vị trí', '스테이션', 'จุดทำงาน');
  String get receiptsSettle =>
      _t('Receipts / 结账单', '小票 / 结账单', 'ໃບບິນ / ໃບຊຳລະ', 'Tickets / addition', 'Hóa đơn / phiếu thanh toán', '영수증 / 정산서', 'ใบเสร็จ / ใบคิดเงิน');
  String get kitchenTicketsNoPrices =>
      _t('送厨 tickets (no prices)', '送厨单（无价格）', 'ໃບສົ່ງຄົວ (ບໍ່ມີລາຄາ)', 'Tickets cuisine (sans prix)', 'Phiếu gửi bếp (không giá)', '주방 전송표 (가격 없음)', 'ใบส่งครัว (ไม่มีราคา)');
  String get confirmPaperWidth => _t(
        'Confirm paper width (check the printer self-test page, e.g. 72 mm).',
        '确认纸宽（对照打印机自检页，如 72 mm）。',
        'ຢືນຢັນຄວາມກວ້າງເຈ້ຍ (ເບິ່ງໜ້າທົດສອບເຄື່ອງພິມ ເຊັ່ນ 72 mm).',
        'Confirmer la largeur (page d’autotest, ex. 72 mm).', 'Xác nhận khổ giấy (xem trang tự kiểm máy in, vd. 72 mm).', '용지폭을 확인하세요 (프린터 자가테스트, 예: 72 mm).', 'ยืนยันความกว้างกระดาษ (ดูหน้าทดสอบเครื่อง เช่น 72 mm)');
  String get paperWidth => _t('Paper width', '纸宽', 'ຄວາມກວ້າງເຈ້ຍ', 'Largeur papier', 'Khổ giấy', '용지폭', 'ความกว้างกระดาษ');
  String get addNetworkPrinter =>
      _t('Add network printer', '添加网络打印机', 'ເພີ່ມເຄື່ອງພິມເຄືອຂ່າຍ', 'Ajouter imprimante réseau', 'Thêm máy in mạng', '네트워크 프린터 추가', 'เพิ่มเครื่องพิมพ์เครือข่าย');
  String get nameOptional => _t('Name (optional)', '名称（可选）', 'ຊື່ (ບໍ່ບັງຄັບ)', 'Nom (optionnel)', 'Tên (không bắt buộc)', '이름 (선택)', 'ชื่อ (ไม่บังคับ)');
  String get ipAddress => _t('IP address', 'IP 地址', 'ທີ່ຢູ່ IP', 'Adresse IP', 'Địa chỉ IP', 'IP 주소', 'ที่อยู่ IP');
  String get enterIp => _t('Enter an IP address', '请输入 IP 地址', 'ປ້ອນທີ່ຢູ່ IP', 'Saisir une adresse IP', 'Nhập địa chỉ IP', 'IP 주소를 입력하세요', 'ใส่ที่อยู่ IP');
  String get port => _t('Port', '端口', 'ພອດ', 'Port', 'Cổng', '포트', 'พอร์ต');
  String get enterValidPort =>
      _t('Enter a valid port', '请输入有效端口', 'ປ້ອນພອດທີ່ຖືກຕ້ອງ', 'Saisir un port valide', 'Nhập cổng hợp lệ', '유효한 포트를 입력하세요', 'ใส่พอร์ตที่ถูกต้อง');
  String get builtInConnection =>
      _t('Built-in', '内置', 'ພິມໃນເຄື່ອງ', 'Intégrée', 'Trong máy', '내장', 'ในเครื่อง');
  String get builtInPrinterName => _t(
        'Built-in printer',
        '内置打印机',
        'ເຄື່ອງພິມໃນເຄື່ອງ',
        'Imprimante intégrée',
        'Máy in trong máy',
        '내장 프린터',
        'เครื่องพิมพ์ในเครื่อง',
      );
  String get network => _t('Network', '网络', 'ເຄືອຂ່າຍ', 'Réseau', 'Mạng', '네트워크', 'เครือข่าย');
  String get bluetooth => _t('Bluetooth', '蓝牙', 'ບລູທູດ', 'Bluetooth', 'Bluetooth', '블루투스', 'บลูทูธ');
  String get ble => _t('BLE', 'BLE', 'BLE', 'BLE', 'BLE', 'BLE', 'BLE');
  String get usb => _t('USB', 'USB', 'USB', 'USB', 'USB', 'USB', 'USB');

  // —— Sign-in ——
  String get accountPhone => _t('Account / phone', '账号 / 手机', 'ບັນຊີ / ເບີໂທ', 'Compte / téléphone', 'Tài khoản / điện thoại', '계정 / 전화', 'บัญชี / เบอร์โทร');
  String get enterValidAccount => _t(
        'Enter a valid account or phone number',
        '请输入有效账号或手机号',
        'ປ້ອນບັນຊີ ຫຼື ເບີໂທທີ່ຖືກຕ້ອງ',
        'Saisir un compte ou téléphone valide', 'Nhập tài khoản hoặc SĐT hợp lệ', '유효한 계정 또는 전화번호를 입력하세요', 'ใส่บัญชีหรือเบอร์โทรที่ถูกต้อง');
  String get appMenuSuperAdmin =>
      _t('App menu (super admin)', '应用模式（超管）', 'ໂໝດແອັບ (super admin)', 'Mode appli (super admin)', 'Chế độ ứng dụng (siêu quản trị)', '앱 모드 (슈퍼 관리자)', 'โหมดแอป (ซูเปอร์แอดมิน)');
  String get retail => _t('Retail', '零售', 'ຂາຍໜ້າຮ້ານ', 'Retail', 'Bán lẻ', '소매', 'ขายปลีก');
  String get restaurant => _t('Restaurant', '餐厅', 'ຮ້ານອາຫານ', 'Restaurant', 'Nhà hàng', '식당', 'ร้านอาหาร');
  String get onlySuperAdminHint => _t(
        'Only applied for super admin. Other accounts use Users.posMode.',
        '仅对超管生效。其他账号使用 Users.posMode。',
        'ໃຊ້ສະເພາະ super admin. ບັນຊີອື່ນໃຊ້ Users.posMode.',
        'Uniquement super admin. Les autres utilisent Users.posMode.', 'Chỉ áp dụng siêu quản trị. Tài khoản khác dùng Users.posMode.', '슈퍼 관리자에게만 적용. 다른 계정은 Users.posMode 사용.', 'ใช้เฉพาะซูเปอร์แอดมิน บัญชีอื่นใช้ Users.posMode');
  String get signIn => _t('Sign in', '登录', 'ເຂົ້າສູ່ລະບົບ', 'Connexion', 'Đăng nhập', '로그인', 'เข้าสู่ระบบ');
  String get deviceUnlockedCanSignIn => _t(
        'Device unlocked. You can sign in again.',
        '设备已解锁，可以重新登录。',
        'ປົດລັອກອຸປະກອນແລ້ວ. ສາມາດເຂົ້າສູ່ລະບົບໃໝ່ໄດ້.',
        'Appareil déverrouillé. Vous pouvez vous reconnecter.', 'Thiết bị đã mở khóa. Có thể đăng nhập lại.', '기기가 잠금 해제되었습니다. 다시 로그인할 수 있습니다.', 'ปลดล็อกอุปกรณ์แล้ว เข้าสู่ระบบใหม่ได้');
  String get signInDisabled => _t(
        'Sign-in is disabled on this device until an admin unlocks it (*** in _DeviceAuthLocks).',
        '本机登录已禁用，需管理员解锁（_DeviceAuthLocks 中 ***）。',
        'ການເຂົ້າສູ່ລະບົບຖືກປິດຈົນຜູ້ດູແລປົດລັອກ (*** ໃນ _DeviceAuthLocks).',
        'Connexion désactivée jusqu’au déverrouillage admin (*** dans _DeviceAuthLocks).', 'Đăng nhập trên máy này bị tắt đến khi quản trị mở khóa (*** trong _DeviceAuthLocks).', '관리자가 잠금 해제(*** in _DeviceAuthLocks)할 때까지 이 기기 로그인이 비활성화됩니다.', 'การเข้าสู่ระบบบนเครื่องนี้ถูกปิด จนกว่าผู้ดูแลจะปลดล็อก (*** ใน _DeviceAuthLocks)');
  String get resubmitUnlock =>
      _t('Resubmit device unlock request', '重新提交设备解锁申请', 'ສົ່ງຄຳຂໍປົດລັອກອຸປະກອນອີກ', 'Renvoyer la demande', 'Gửi lại yêu cầu mở khóa thiết bị', '기기 잠금 해제 요청 다시 보내기', 'ส่งคำขอปลดล็อกอุปกรณ์อีกครั้ง');
  String get requestUnlock =>
      _t('Request device unlock', '申请设备解锁', 'ຂໍປົດລັອກອຸປະກອນ', 'Demander le déverrouillage', 'Xin mở khóa thiết bị', '기기 잠금 해제 요청', 'ขอปลดล็อกอุปกรณ์');
  String get checkUnlockStatus =>
      _t('Check unlock status', '检查解锁状态', 'ກວດສະຖານະປົດລັອກ', 'Vérifier le déverrouillage', 'Kiểm tra trạng thái mở khóa', '잠금 해제 상태 확인', 'ตรวจสถานะปลดล็อก');
  String get unlockHint => _t(
        'Same as device approval: admin enters *** in _DeviceAuthLocks.unlockMarker, then tap Check unlock status. This unlocks the device only — not your password.',
        '与设备审批相同：管理员在 _DeviceAuthLocks.unlockMarker 填 ***，再点检查解锁状态。仅解锁设备，不是改密码。',
        'ເຊັ່ນດຽວກັບການອະນຸມັດອຸປະກອນ: ຜູ້ດູແລໃສ່ *** ໃນ _DeviceAuthLocks.unlockMarker ແລ້ວກົດກວດສະຖານະ. ປົດລັອກອຸປະກອນເທົ່ານັ້ນ — ບໍ່ແມ່ນລະຫັດຜ່ານ.',
        'Comme l’approbation appareil : l’admin met *** dans unlockMarker, puis Vérifier. Déverrouille l’appareil seulement — pas le mot de passe.', 'Giống duyệt thiết bị: quản trị điền *** vào _DeviceAuthLocks.unlockMarker, rồi chạm Kiểm tra trạng thái mở khóa. Chỉ mở khóa máy, không đổi mật khẩu.', '기기 승인과 같음: 관리자가 _DeviceAuthLocks.unlockMarker에 ***를 넣고 잠금 해제 상태를 확인. 기기만 해제되며 비밀번호는 바뀌지 않습니다.', 'เหมือนการอนุมัติอุปกรณ์: ผู้ดูแลใส่ *** ใน _DeviceAuthLocks.unlockMarker แล้วแตะตรวจสถานะปลดล็อก ปลดล็อกเครื่องเท่านั้น ไม่ใช่รหัสผ่าน');
  String get offlineAuthHint => _t(
        'After sign-in, this device stays authorized offline for up to 7 days.',
        '登录后，本机可离线授权最长 7 天。',
        'ຫຼັງເຂົ້າສູ່ລະບົບ, ອຸປະກອນນີ້ອະນຸຍາດອອບລາຍໄດ້ສູງສຸດ 7 ມື້.',
        'Après connexion, cet appareil reste autorisé hors ligne jusqu’à 7 jours.', 'Sau đăng nhập, máy này được ủy quyền offline tối đa 7 ngày.', '로그인 후 이 기기는 최대 7일 오프라인 인가가 유지됩니다.', 'หลังเข้าสู่ระบบ เครื่องนี้อนุญาตออฟไลน์ได้สูงสุด 7 วัน');
  String get signInWithPhone =>
      _t('Sign in with phone and password', '使用手机号和密码登录', 'ເຂົ້າດ້ວຍເບີໂທ ແລະ ລະຫັດຜ່ານ', 'Connexion téléphone et mot de passe', 'Đăng nhập bằng SĐT và mật khẩu', '전화번호와 비밀번호로 로그인', 'เข้าสู่ระบบด้วยเบอร์โทรและรหัสผ่าน');
  String get gasUrlNotConfigured => _t(
        'Online service is not configured. Sign-in is unavailable. Please contact admin.',
        '在线服务未配置，无法登录。请联系管理员。',
        'ບໍລິການອອນລາຍຍັງບໍ່ຕັ້ງ. ເຂົ້າບໍ່ໄດ້. ກະລຸນາຕິດຕໍ່ຜູ້ດູແລ.',
        'Service en ligne non configuré. Connexion indisponible. Contactez l’admin.', 'Dịch vụ online chưa cấu hình. Không đăng nhập được. Liên hệ quản trị.', '온라인 서비스가 설정되지 않아 로그인할 수 없습니다. 관리자에게 문의하세요.', 'บริการออนไลน์ยังไม่ตั้ง ค่าเข้าสู่ระบบไม่ได้ กรุณาติดต่อผู้ดูแล');
  String get password => _t('Password', '密码', 'ລະຫັດຜ່ານ', 'Mot de passe', 'Mật khẩu', '비밀번호', 'รหัสผ่าน');
  String get passwordMinLength => _t(
        'Password must be at least 6 characters',
        '密码至少 6 位',
        'ລະຫັດຜ່ານຕ້ອງຢ່າງໜ້ອຍ 6 ຕົວອັກສອນ',
        'Le mot de passe doit faire au moins 6 caractères', 'Mật khẩu ít nhất 6 ký tự', '비밀번호는 최소 6자', 'รหัสผ่านอย่างน้อย 6 ตัว');

  // —— Date filter ——
  String get today => _t('Today', '今天', 'ມື້ນີ້', 'Aujourd’hui', 'Hôm nay', '오늘', 'วันนี้');
  String get thisWeek => _t('This week', '本周', 'ອາທິດນີ້', 'Cette semaine', 'Tuần này', '이번 주', 'สัปดาห์นี้');
  String get thisMonth => _t('This month', '本月', 'ເດືອນນີ້', 'Ce mois', 'Tháng này', '이번 달', 'เดือนนี้');
  String get custom => _t('Custom', '自定义', 'ກຳນົດເອງ', 'Personnalisé', 'Tùy chọn', '사용자 지정', 'กำหนดเอง');
  String dateFilterSingle(String date) =>
      _t('Filter: $date', '筛选：$date', 'ກອງ: $date', 'Filtre : $date', 'Lọc: $date', '필터: $date', 'กรอง: $date');
  String dateFilterRange(String start, String end) =>
      _t('Filter: $start ~ $end', '筛选：$start ~ $end', 'ກອງ: $start ~ $end', 'Filtre : $start ~ $end', 'Lọc: $start ~ $end', '필터: $start ~ $end', 'กรอง: $start ~ $end');
  String periodSingle(String date) =>
      _t('Period: $date', '期间：$date', 'ໄລຍະ: $date', 'Période : $date', 'Kỳ: $date', '기간: $date', 'ช่วง: $date');
  String periodRange(String start, String end) =>
      _t('Period: $start ~ $end', '期间：$start ~ $end', 'ໄລຍະ: $start ~ $end', 'Période : $start ~ $end', 'Kỳ: $start ~ $end', '기간: $start ~ $end', 'ช่วง: $start ~ $end');

  // —— Checkout ——
  String get complete => _t('Complete', '完成', 'ສຳເລັດ', 'Terminer', 'Hoàn tất', '완료', 'เสร็จสิ้น');
  String get vipId => _t('VIP ID', 'VIP 编号', 'ລະຫັດ VIP', 'ID VIP', 'Mã VIP', 'VIP 번호', 'รหัส VIP');
  String get verifyVip => _t('Verify VIP', '验证 VIP', 'ຢືນຢັນ VIP', 'Vérifier VIP', 'Xác minh VIP', 'VIP 확인', 'ยืนยัน VIP');
  String get enterVipId => _t('Enter VIP ID', '请输入 VIP 编号', 'ປ້ອນລະຫັດ VIP', 'Saisir l’ID VIP', 'Nhập mã VIP', 'VIP 번호를 입력하세요', 'ใส่รหัส VIP');
  String get enterVipToApply =>
      _t('Enter VIP ID to apply discount', '输入 VIP 编号以应用折扣', 'ປ້ອນ VIP ເພື່ອໃຊ້ສ່ວນຫຼຸດ', 'Saisir l’ID VIP pour la remise', 'Nhập mã VIP để áp dụng giảm giá', '할인을 적용하려면 VIP 번호를 입력', 'ใส่รหัส VIP เพื่อใช้ส่วนลด');
  String vipVerifiedPercent(double pct) => _t(
        'Verified: ${pct.toStringAsFixed(1)}%',
        '已验证：${pct.toStringAsFixed(1)}%',
        'ຢືນຢັນແລ້ວ: ${pct.toStringAsFixed(1)}%',
        'Vérifié : ${pct.toStringAsFixed(1)} %', 'Đã xác minh: ${pct.toStringAsFixed(1)}%', '확인됨: ${pct.toStringAsFixed(1)}%', 'ยืนยันแล้ว: ${pct.toStringAsFixed(1)}%');
  String vipOfflinePercent(double pct) => _t(
        'Offline: ${pct.toStringAsFixed(1)}%',
        '离线：${pct.toStringAsFixed(1)}%',
        'ອອບລາຍ: ${pct.toStringAsFixed(1)}%',
        'Hors ligne : ${pct.toStringAsFixed(1)} %', 'Ngoại tuyến: ${pct.toStringAsFixed(1)}%', '오프라인: ${pct.toStringAsFixed(1)}%', 'ออฟไลน์: ${pct.toStringAsFixed(1)}%');
  String get receivedAmount => _t('Received amount', '实收金额', 'ຈຳນວນຮັບ', 'Montant reçu', 'Số tiền thực thu', '실수령액', 'จำนวนที่รับจริง');
  String get receivedLessThanTotal => _t(
        'Received cannot be less than total',
        '实收不能小于合计',
        'ຈຳນວນຮັບຕ້ອງບໍ່ນ້ອຍກວ່າລວມ',
        'Le montant reçu ne peut être inférieur au total', 'Thực thu không được nhỏ hơn tổng', '실수령액은 합계보다 작을 수 없습니다', 'จำนวนรับต้องไม่น้อยกว่ายอดรวม');
  String get enterValidNumber =>
      _t('Enter a valid number', '请输入有效数字', 'ປ້ອນຕົວເລກທີ່ຖືກຕ້ອງ', 'Saisir un nombre valide', 'Nhập số hợp lệ', '유효한 숫자를 입력하세요', 'ใส่ตัวเลขที่ถูกต้อง');
  String get percentageExceed100 => _t(
        'Percentage cannot exceed 100',
        '百分比不能超过 100',
        'ເປີເຊັນຕ້ອງບໍ່ເກີນ 100',
        'Le pourcentage ne peut dépasser 100', 'Phần trăm không được quá 100', '비율은 100을 넘을 수 없습니다', 'เปอร์เซ็นต์ห้ามเกิน 100');
  String get finalAmountExceedSubtotal => _t(
        'Final amount cannot exceed subtotal',
        '应付金额不能超过小计',
        'ຈຳນວນຈ່າຍຕ້ອງບໍ່ເກີນຍອດຍ່ອຍ',
        'Le montant final ne peut dépasser le sous-total', 'Số phải trả không được lớn hơn tạm tính', '최종 금액은 소계를 넘을 수 없습니다', 'ยอดที่ต้องจ่ายห้ามเกินยอดย่อย');
  String get noDiscount => _t('No discount', '无折扣', 'ບໍ່ມີສ່ວນຫຼຸດ', 'Sans remise', 'Không giảm giá', '할인 없음', 'ไม่มีส่วนลด');
  String get vipDiscount => _t('VIP discount', 'VIP 折扣', 'ສ່ວນຫຼຸດ VIP', 'Remise VIP', 'Giảm giá VIP', 'VIP 할인', 'ส่วนลด VIP');
  String get fixedAmount => _t('Fixed amount', '固定金额', 'ຈຳນວນຄົງທີ່', 'Montant fixe', 'Số tiền cố định', '정액', 'จำนวนคงที่');
  String get discountPercent => _t('Discount %', '折扣 %', 'ສ່ວນຫຼຸດ %', 'Remise %', 'Giảm %', '할인 %', 'ส่วนลด %');
  String get payAmountFinal => _t('Pay amount (final)', '应付金额', 'ຈຳນວນຈ່າຍ (ສຸດທ້າຍ)', 'Montant à payer (final)', 'Số phải trả (cuối)', '결제 금액 (최종)', 'ยอดที่ต้องจ่าย (สุดท้าย)');
  String get discountAmount => _t('Discount amount', '折扣金额', 'ຈຳນວນສ່ວນຫຼຸດ', 'Montant de remise', 'Số tiền giảm', '할인 금액', 'จำนวนส่วนลด');
  String get valueLabel => _t('Value', '数值', 'ຄ່າ', 'Valeur', 'Giá trị', '값', 'ค่า');

  // —— Local price ——
  String get localCustomPrice =>
      _t('Local custom price', '本机自定义价格', 'ລາຄາກຳນົດເອງໃນເຄື່ອງ', 'Prix local personnalisé', 'Giá tùy chỉnh trên máy', '이 기기 맞춤 가격', 'ราคาปรับเองในเครื่อง');
  String get enterValidPriceGte0 =>
      _t('Enter a valid price ≥ 0', '请输入有效价格 ≥ 0', 'ປ້ອນລາຄາທີ່ຖືກຕ້ອງ ≥ 0', 'Saisir un prix valide ≥ 0', 'Nhập giá hợp lệ ≥ 0', '0 이상 유효한 가격을 입력하세요', 'ใส่ราคาที่ถูกต้อง ≥ 0');
  String get resetToBasePrice =>
      _t('Reset to base price', '恢复原价', 'ກູ້ຄືນລາຄາພື້ນຖານ', 'Rétablir le prix de base', 'Khôi phục giá gốc', '기본가로 되돌리기', 'คืนราคาฐาน');
  String get saveLocalPrice =>
      _t('Save local price', '保存本机价格', 'ບັນທຶກລາຄາໃນເຄື່ອງ', 'Enregistrer le prix local', 'Lưu giá trên máy', '이 기기 가격 저장', 'บันทึกราคาในเครื่อง');
  String get stopSale => _t('Stop sale', '停售', 'ຢຸດຂາຍ', 'Arrêt de vente', 'Ngừng bán', '판매 중지', 'หยุดขาย');
  String get restoreToMenu =>
      _t('Restore to menu', '恢复上架', 'ເອົາກັບເມນູ', 'Remettre au menu', 'Đưa lại thực đơn', '메뉴로 복원', 'คืนเข้าเมนู');
  String get stoppedSaleTitle =>
      _t('Stopped items', '停售菜品', 'ລາຍການຢຸດຂາຍ', 'Articles arrêtés', 'Món ngừng bán', '판매 중지 항목', 'รายการหยุดขาย');
  String get stoppedSaleEmpty => _t(
        'No stopped items',
        '暂无停售菜品',
        'ບໍ່ມີລາຍການຢຸດຂາຍ',
        'Aucun article arrêté', 'Không có món ngừng bán', '판매 중지 항목 없음', 'ไม่มีรายการหยุดขาย');
  String stoppedSaleCount(int count) => _t(
        'Stopped ($count)',
        '停售 ($count)',
        'ຢຸດຂາຍ ($count)',
        'Arrêtés ($count)', 'Ngừng bán ($count)', '중지 ($count)', 'หยุดขาย ($count)');

  // —— Supplier products ——
  String get searchProduct => _t('Search product', '搜索商品', 'ຄົ້ນຫາສິນຄ້າ', 'Rechercher un produit', 'Tìm món', '상품 검색', 'ค้นหาสินค้า');
  String get noProducts => _t('No products', '暂无商品', 'ບໍ່ມີສິນຄ້າ', 'Aucun produit', 'Chưa có món', '상품 없음', 'ยังไม่มีสินค้า');
  String get noProductsSettlementHint => _t(
        'Sync the menu, then mark the ones you buy from suppliers.',
        '同步菜单后，标记向供应商采购的商品。',
        'ຊິງຄ໌ເມນູ ແລ້ວໝາຍສິນຄ້າທີ່ຊື້ຈາກຜູ້ສະໜອງ.',
        'Synchronisez le menu, puis marquez les produits achetés aux fournisseurs.', 'Đồng bộ thực đơn, rồi đánh dấu món mua từ NCC.', '메뉴를 동기화한 뒤 공급사에서 사는 상품을 표시하세요.', 'ซิงค์เมนู แล้วทำเครื่องหมายสินค้าที่ซื้อจากซัพพลายเออร์');
  String get autoRule => _t('AUTO RULE', '自动规则', 'ກົດອັດຕະໂນມັດ', 'RÈGLE AUTO', 'QUY TẮC TỰ ĐỘNG', '자동 규칙', 'กฎอัตโนมัติ');
  String get manual => _t('MANUAL', '手动', 'ດ້ວຍມື', 'MANUEL', 'THỦ CÔNG', '수동', 'มือ');
  String get settlementTag => _t('SETTLEMENT', '需结算', 'ຊຳລະ', 'RÈGLEMENT', 'CẦN QUYẾT TOÁN', '정산 필요', 'ต้องเคลียร์');
  String get noSettlementTag =>
      _t('NO SETTLEMENT', '无需结算', 'ບໍ່ຊຳລະ', 'PAS DE RÈGLEMENT', 'KHÔNG QUYẾT TOÁN', '정산 없음', 'ไม่เคลียร์');
  String get noSupplier => _t('No supplier', '无供应商', 'ບໍ່ມີຜູ້ສະໜອງ', 'Aucun fournisseur', 'Không có NCC', '공급사 없음', 'ไม่มีซัพพลายเออร์');
  String costPrefix(String amount) => _t('cost $amount', '成本 $amount', 'ຕົ້ນທຶນ $amount', 'coût $amount', 'vốn $amount', '원가 $amount', 'ต้นทุน $amount');
  String restoredToSettlement(String name) => _t(
        'Restored $name to settlement.',
        '已将 $name 恢复为需结算。',
        'ກູ້ຄືນ $name ເປັນການຊຳລະແລ້ວ.',
        '$name rétabli au règlement.', 'Đã khôi phục $name cần quyết toán.', '$name을 정산 필요로 복원했습니다.', 'กู้คืน $name เป็นต้องเคลียร์แล้ว');
  String savedProductName(String name) =>
      _t('Saved $name', '已保存 $name', 'ບັນທຶກ $name ແລ້ວ', '$name enregistré', 'Đã lưu $name', '$name 저장됨', 'บันทึก $name แล้ว');
  String get needsSettlement =>
      _t('Needs settlement', '需结算', 'ຕ້ອງຊຳລະ', 'Nécessite un règlement', 'Cần quyết toán', '정산 필요', 'ต้องเคลียร์บิล');
  String get supplier => _t('Supplier', '供应商', 'ຜູ້ສະໜອງ', 'Fournisseur', 'Nhà cung cấp', '공급사', 'ซัพพลายเออร์');
  String get defaultCostLak =>
      _t('Default cost (LAK)', '默认成本 (LAK)', 'ຕົ້ນທຶນເລີ່ມຕົ້ນ (LAK)', 'Coût par défaut (LAK)', 'Giá vốn mặc định (LAK)', '기본 원가 (LAK)', 'ต้นทุนเริ่มต้น (LAK)');
  String get restore => _t('Restore', '恢复', 'ກູ້ຄືນ', 'Restaurer', 'Khôi phục', '복원', 'กู้คืน');

  // —— Reports ——
  String get reports => _t('Reports', '报表', 'ລາຍງານ', 'Rapports', 'Báo cáo', '보고서', 'รายงาน');
  String get refresh => _t('Refresh', '刷新', 'ໂຫຼດໃໝ່', 'Actualiser', 'Làm mới', '새로고침', 'รีเฟรช');
  String get refunds => _t('Refunds', '退款', 'ຄືນເງິນ', 'Remboursements', 'Hoàn tiền', '환불', 'คืนเงิน');
  String get netSales => _t('Net sales', '净销售', 'ຍອດຂາຍສຸດທິ', 'Ventes nettes', 'Doanh thu thuần', '순매출', 'ยอดขายสุทธิ');
  String get netCashflow => _t('Net cash flow', '净现金流', 'ກະແສເງິນສຸດທິ', 'Trésorerie nette', 'Dòng tiền thuần', '순현금흐름', 'กระแสเงินสุทธิ');
  String salesCount(int n) => _t('$n sales', '$n 笔销售', '$n ການຂາຍ', '$n ventes', '$n đơn bán', '판매 $n건', '$n รายการขาย');
  String refundsCount(int n) => _t('$n refunds', '$n 笔退款', '$n ການຄືນເງິນ', '$n remboursements', '$n đơn hoàn', '환불 $n건', '$n รายการคืนเงิน');
  String expensesCount(int n) => _t('$n expenses', '$n 笔支出', '$n ລາຍຈ່າຍ', '$n dépenses', '$n khoản chi', '지출 $n건', '$n รายจ่าย');
  String get salesMinusRefunds => _t('Sales − Refunds', '销售 − 退款', 'ຂາຍ − ຄືນເງິນ', 'Ventes − Remboursements', 'Bán − Hoàn', '판매 − 환불', 'ขาย − คืนเงิน');
  String get netSalesMinusExpenses =>
      _t('Net sales − Expenses', '净销售 − 支出', 'ຍອດຂາຍສຸດທິ − ລາຍຈ່າຍ', 'Ventes nettes − Dépenses', 'Doanh thu thuần − Chi phí', '순매출 − 지출', 'ยอดขายสุทธิ − รายจ่าย');
  String get salesByPayment =>
      _t('Sales by payment', '按支付方式销售', 'ຂາຍຕາມວິທີຈ່າຍ', 'Ventes par paiement', 'Bán theo cách thanh toán', '결제수단별 판매', 'ขายตามวิธีชำระ');
  String get expensesByPayment =>
      _t('Expenses by payment', '按支付方式支出', 'ລາຍຈ່າຍຕາມວິທີຈ່າຍ', 'Dépenses par paiement', 'Chi theo cách thanh toán', '결제수단별 지출', 'รายจ่ายตามวิธีชำระ');
  String get noSalesInPeriod =>
      _t('No sales in this period', '该期间无销售', 'ບໍ່ມີການຂາຍໃນໄລຍະນີ້', 'Aucune vente sur cette période', 'Kỳ này không có bán hàng', '이 기간에 판매 없음', 'ช่วงนี้ไม่มียอดขาย');
  String get noExpensesInPeriod => _t(
        'No expenses in this period',
        '该期间无支出',
        'ບໍ່ມີລາຍຈ່າຍໃນໄລຍະນີ້',
        'Aucune dépense sur cette période', 'Kỳ này không có chi phí', '이 기간에 지출 없음', 'ช่วงนี้ไม่มีรายจ่าย');
  String get reportsLocalHint => _t(
        'Reports use sales, refunds, and expenses saved on this device. No network required. Switching accounts shows only that account’s data.',
        '报表基于本机保存的销售、退款与支出，无需网络。切换账号仅显示该账号数据。',
        'ລາຍງານໃຊ້ຂໍ້ມູນຂາຍ/ຄືນເງິນ/ລາຍຈ່າຍໃນເຄື່ອງ. ບໍ່ຕ້ອງເຄືອຂ່າຍ. ປ່ຽນບັນຊີຈະເຫັນຂໍ້ມູນຂອງບັນຊີນັ້ນເທົ່ານັ້ນ.',
        'Les rapports utilisent ventes, remboursements et dépenses sur cet appareil. Pas de réseau requis. Changer de compte n’affiche que ses données.', 'Báo cáo dùng bán, hoàn và chi lưu trên máy này. Không cần mạng. Đổi tài khoản chỉ thấy dữ liệu tài khoản đó.', '보고서는 이 기기에 저장된 판매·환불·지출을 사용합니다. 네트워크 불필요. 계정을 바꾸면 해당 계정 데이터만 보입니다.', 'รายงานใช้ขาย คืนเงิน และรายจ่ายที่บันทึกในเครื่องนี้ ไม่ต้องเน็ต เปลี่ยนบัญชีจะเห็นเฉพาะข้อมูลบัญชีนั้น');

  // —— Billing ——
  String get cannotManageBilling => _t(
        'This account cannot manage billing.',
        '此账号无法管理计费。',
        'ບັນຊີນີ້ຈັດການບິນບໍ່ໄດ້.',
        'Ce compte ne peut pas gérer la facturation.', 'Tài khoản này không quản lý được thanh toán gói.', '이 계정은 과금을 관리할 수 없습니다.', 'บัญชีนี้จัดการบิลไม่ได้');
  String billingRateCard(String monthPrice, int yearMonths, String yearPrice) => _t(
        '1 mo $monthPrice · $yearMonths mo $yearPrice',
        '1 月 $monthPrice · $yearMonths 月 $yearPrice',
        '1 ເດືອນ $monthPrice · $yearMonths ເດືອນ $yearPrice',
        '1 mois $monthPrice · $yearMonths mois $yearPrice', '1 tháng $monthPrice · $yearMonths tháng $yearPrice', '1개월 $monthPrice · $yearMonths개월 $yearPrice', '1 เดือน $monthPrice · $yearMonths เดือน $yearPrice');
  String get billingCalendarDaysHint => _t(
        'calendar days / month. Custom amount & months allowed.',
        '自然日/月。可自定义金额与月数。',
        'ມື້ຕາມປະຕິທິນ/ເດືອນ. ກຳນົດຈຳນວນ ແລະ ເດືອນເອງໄດ້.',
        'jours calendaires / mois. Montant et mois personnalisables.', 'ngày lịch / tháng. Có thể tùy số tiền và số tháng.', '달력일/월. 금액·개월 수 사용자 지정 가능.', 'วันตามปฏิทิน/เดือน กำหนดจำนวนเงินและเดือนเองได้');
  String get noMerchants => _t('No merchants', '暂无商户', 'ບໍ່ມີຮ້ານ', 'Aucun commerçant', 'Chưa có cửa hàng', '가맹점 없음', 'ยังไม่มีร้าน');
  String get collect => _t('Collect', '收款', 'ເກັບເງິນ', 'Encaisser', 'Thu tiền', '수금', 'เก็บเงิน');
  String collectTitle(String name) =>
      _t('Collect · $name', '收款 · $name', 'ເກັບເງິນ · $name', 'Encaisser · $name', 'Thu tiền · $name', '수금 · $name', 'เก็บเงิน · $name');
  String get packageLabel => _t('Package', '套餐', 'ແພັກເກດ', 'Forfait', 'Gói', '패키지', 'แพ็กเกจ');
  String oneMonthPackage(String amount) =>
      _t('1 month · $amount', '1 个月 · $amount', '1 ເດືອນ · $amount', '1 mois · $amount', '1 tháng · $amount', '1개월 · $amount', '1 เดือน · $amount');
  String yearMonthsPackage(int months, String amount) => _t(
        '$months months · $amount',
        '$months 个月 · $amount',
        '$months ເດືອນ · $amount',
        '$months mois · $amount', '$months tháng · $amount', '$months개월 · $amount', '$months เดือน · $amount');
  String get customAmountMonths =>
      _t('Custom amount / months', '自定义金额/月数', 'ກຳນົດຈຳນວນ/ເດືອນເອງ', 'Montant / mois personnalisés', 'Tùy số tiền / tháng', '금액 / 개월 사용자 지정', 'กำหนดจำนวนเงิน/เดือนเอง');
  String get months => _t('Months', '月数', 'ເດືອນ', 'Mois', 'Số tháng', '개월', 'เดือน');
  String calendarDaysEach(int days) => _t(
        '$days calendar days each',
        '每月 $days 自然日',
        '$days ມື້ຕາມປະຕິທິນຕໍ່ເດືອນ',
        '$days jours calendaires chacun', '$days ngày lịch mỗi tháng', '매월 $days 달력일', '$days วันตามปฏิทินต่อเดือน');
  String get amountLak => _t('Amount (LAK)', '金额 (LAK)', 'ຈຳນວນ (LAK)', 'Montant (LAK)', 'Số tiền (LAK)', '금액 (LAK)', 'จำนวน (LAK)');
  String get collectAndPrint =>
      _t('Collect & print', '收款并打印', 'ເກັບເງິນ ແລະ ພິມ', 'Encaisser et imprimer', 'Thu tiền và in', '수금 후 인쇄', 'เก็บเงินและพิมพ์');
  String collectedReceiptPrinted(String amount) => _t(
        'Collected $amount · receipt printed',
        '已收款 $amount · 小票已打印',
        'ເກັບ $amount ແລ້ວ · ພິມໃບບິນແລ້ວ',
        'Encaissé $amount · ticket imprimé', 'Đã thu $amount · đã in hóa đơn', '$amount 수금 · 영수증 인쇄됨', 'เก็บ $amount แล้ว · พิมพ์ใบเสร็จแล้ว');
  String collectedPrintFailed(String error) => _t(
        'Collected, but print failed: $error',
        '已收款，但打印失败：$error',
        'ເກັບແລ້ວ ແຕ່ພິມບໍ່ສຳເລັດ: $error',
        'Encaissé, mais impression échouée : $error', 'Đã thu nhưng in thất bại: $error', '수금했지만 인쇄 실패: $error', 'เก็บแล้วแต่พิมพ์ไม่สำเร็จ: $error');
  String daysLeft(int days) => _t('${days}d left', '剩余 $days 天', 'ເຫຼືອ $days ມື້', '$days j restants', 'còn $days ngày', '$days일 남음', 'เหลือ $days วัน');
  String expiresLabel(String date) =>
      _t('Expires: $date', '到期：$date', 'ໝົດອາຍຸ: $date', 'Expire : $date', 'Hết hạn: $date', '만료: $date', 'หมดอายุ: $date');

  // —— Devices ——
  String get devices => _t('Devices', '设备', 'ອຸປະກອນ', 'Appareils', 'Thiết bị', '기기', 'อุปกรณ์');
  String get cannotManageDevices => _t(
        'This account cannot manage devices.',
        '此账号无法管理设备。',
        'ບັນຊີນີ້ຈັດການອຸປະກອນບໍ່ໄດ້.',
        'Ce compte ne peut pas gérer les appareils.', 'Tài khoản này không quản lý được thiết bị.', '이 계정은 기기를 관리할 수 없습니다.', 'บัญชีนี้จัดการอุปกรณ์ไม่ได้');
  String get allDevices => _t('All devices', '全部设备', 'ອຸປະກອນທັງໝົດ', 'Tous les appareils', 'Tất cả thiết bị', '모든 기기', 'อุปกรณ์ทั้งหมด');
  String get userDevices => _t('User devices', '用户设备', 'ອຸປະກອນຜູ້ໃຊ້', 'Appareils utilisateur', 'Thiết bị người dùng', '사용자 기기', 'อุปกรณ์ผู้ใช้');
  String get noDevices => _t('No devices', '暂无设备', 'ບໍ່ມີອຸປະກອນ', 'Aucun appareil', 'Chưa có thiết bị', '기기 없음', 'ยังไม่มีอุปกรณ์');
  String get deviceApproved => _t('Device approved', '设备已批准', 'ອະນຸມັດອຸປະກອນແລ້ວ', 'Appareil approuvé', 'Thiết bị đã duyệt', '기기 승인됨', 'อนุมัติอุปกรณ์แล้ว');
  String get approvalFailed => _t('Approval failed', '批准失败', 'ອະນຸມັດບໍ່ສຳເລັດ', 'Échec de l’approbation', 'Duyệt thất bại', '승인 실패', 'อนุมัติไม่สำเร็จ');
  String get reject => _t('Reject', '拒绝', 'ປະຕິເສດ', 'Rejeter', 'Từ chối', '거부', 'ปฏิเสธ');
  String get revoke => _t('Revoke', '撤销', 'ຖອນສິດ', 'Révoquer', 'Thu hồi', '취소', 'เพิกถอน');
  String deviceActionTitle(String action) =>
      _t('$action device', '$action 设备', '$action ອຸປະກອນ', '$action l’appareil', '$action thiết bị', '기기 $action', '$action อุปกรณ์');
  String deviceActionBody(String action, String label) => _t(
        '$action $label? Sign-in sessions on that device will end immediately.',
        '$action $label？该设备上的登录会话将立即结束。',
        '$action $label? ການເຂົ້າສູ່ລະບົບໃນອຸປະກອນນັ້ນຈະສິ້ນສຸດທັນທີ.',
        '$action $label ? Les sessions sur cet appareil se terminent immédiatement.', '$action $label? Phiên đăng nhập trên máy đó sẽ kết thúc ngay.', '$action $label? 해당 기기의 로그인 세션이 즉시 종료됩니다.', '$action $label? เซสชันเข้าสู่ระบบบนเครื่องนั้นจะจบทันที');
  String get deviceRejected => _t('Device rejected', '设备已拒绝', 'ປະຕິເສດອຸປະກອນແລ້ວ', 'Appareil rejeté', 'Đã từ chối thiết bị', '기기 거부됨', 'ปฏิเสธอุปกรณ์แล้ว');
  String get deviceRevoked => _t('Device revoked', '设备已撤销', 'ຖອນສິດອຸປະກອນແລ້ວ', 'Appareil révoqué', 'Đã thu hồi thiết bị', '기기 권한 취소됨', 'เพิกถอนอุปกรณ์แล้ว');
  String actionFailed(String action) =>
      _t('$action failed', '$action 失败', '$action ບໍ່ສຳເລັດ', 'Échec : $action', '$action thất bại', '$action 실패', '$action ไม่สำเร็จ');
  String get lockDevice => _t('Lock device', '锁定设备', 'ລັອກອຸປະກອນ', 'Verrouiller l’appareil', 'Khóa thiết bị', '기기 잠금', 'ล็อกอุปกรณ์');
  String lockDeviceBody(String label) => _t(
        'Lock $label? This locks the device (not the password). '
            'Sessions end; the device must request unlock and you fill *** in _DeviceAuthLocks.',
        '锁定 $label？仅锁定设备（非密码）。会话结束；设备需申请解锁，您在 _DeviceAuthLocks 填 ***。',
        'ລັອກ $label? ລັອກອຸປະກອນ (ບໍ່ແມ່ນລະຫັດ). ສິ້ນສຸດເຊດ; ອຸປະກອນຕ້ອງຂໍປົດລັອກ ແລະ ທ່ານໃສ່ *** ໃນ _DeviceAuthLocks.',
        'Verrouiller $label ? Verrouille l’appareil (pas le mot de passe). '
            'Sessions terminées ; l’appareil doit demander le déverrouillage et vous mettez *** dans _DeviceAuthLocks.', 'Khóa $label? Chỉ khóa máy (không phải mật khẩu). Phiên kết thúc; máy phải xin mở khóa và bạn điền *** trong _DeviceAuthLocks.', '$label을 잠글까요? 기기만 잠급니다(비밀번호 아님). 세션 종료. 기기가 잠금 해제를 요청하면 _DeviceAuthLocks에 ***를 입력하세요.', 'ล็อก $label? ล็อกเครื่องเท่านั้น (ไม่ใช่รหัสผ่าน) เซสชันจบ เครื่องต้องขอปลดล็อก แล้วคุณใส่ *** ใน _DeviceAuthLocks');
  String get lock => _t('Lock', '锁定', 'ລັອກ', 'Verrouiller', 'Khóa', '잠금', 'ล็อก');
  String get deviceLocked => _t('Device locked', '设备已锁定', 'ລັອກອຸປະກອນແລ້ວ', 'Appareil verrouillé', 'Thiết bị đã khóa', '기기 잠김', 'ล็อกอุปกรณ์แล้ว');
  String get lockFailed => _t('Lock failed', '锁定失败', 'ລັອກບໍ່ສຳເລັດ', 'Échec du verrouillage', 'Khóa thất bại', '잠금 실패', 'ล็อกไม่สำเร็จ');
  String get unknownAccount => _t('Unknown account', '未知账号', 'ບັນຊີບໍ່ຮູ້ຈັກ', 'Compte inconnu', 'Tài khoản không rõ', '알 수 없는 계정', 'บัญชีไม่ทราบ');
  String get approved => _t('Approved', '已批准', 'ອະນຸມັດແລ້ວ', 'Approuvé', 'Đã duyệt', '승인됨', 'อนุมัติแล้ว');
  String get rejected => _t('Rejected', '已拒绝', 'ປະຕິເສດແລ້ວ', 'Rejeté', 'Đã từ chối', '거부됨', 'ปฏิเสธแล้ว');
  String get revoked => _t('Revoked', '已撤销', 'ຖອນສິດແລ້ວ', 'Révoqué', 'Đã thu hồi', '취소됨', 'เพิกถอนแล้ว');
  String get locked => _t('Locked', '已锁定', 'ລັອກແລ້ວ', 'Verrouillé', 'Đã khóa', '잠김', 'ล็อกแล้ว');
  String get notOnP9Allowlist => _t(
        'Not on P9 allowlist — review / lock if needed',
        '不在 P9 白名单 — 请审核/必要时锁定',
        'ບໍ່ຢູ່ໃນລາຍຊື່ P9 — ກວດ/ລັອກຖ້າຈຳເປັນ',
        'Hors liste blanche P9 — vérifier / verrouiller si besoin', 'Không trong danh sách P9 — xem / khóa nếu cần', 'P9 허용 목록 없음 — 검토 / 필요 시 잠금', 'ไม่อยู่ในรายชื่อ P9 — ตรวจ/ล็อกถ้าจำเป็น');
  String deviceIdLabel(String id) => _t('Device $id', '设备 $id', 'ອຸປະກອນ $id', 'Appareil $id', 'Thiết bị $id', '기기 $id', 'อุปกรณ์ $id');
  String get approve => _t('Approve', '批准', 'ອະນຸມັດ', 'Approuver', 'Duyệt', '승인', 'อนุมัติ');
  String get revokeAccess => _t('Revoke access', '撤销访问', 'ຖອນສິດເຂົ້າ', 'Révoquer l’accès', 'Thu hồi quyền truy cập', '접근 취소', 'เพิกถอนสิทธิ์เข้า');

  // —— Device pending ——
  String get waitingForDeviceApproval => _t(
        'Waiting for device approval',
        '等待设备审批',
        'ລໍຖ້າການອະນຸມັດອຸປະກອນ',
        'En attente d’approbation de l’appareil', 'Đang chờ duyệt thiết bị', '기기 승인 대기 중', 'รออนุมัติอุปกรณ์');
  String get deviceNotAuthorizedContactAdmin => _t(
        'Device not authorized. Please contact admin.',
        '设备未授权，请联系管理员。',
        'ອຸປະກອນຍັງບໍ່ໄດ້ຮັບອະນຸຍາດ. ກະລຸນາຕິດຕໍ່ຜູ້ດູແລ.',
        'Appareil non autorisé. Contactez l’admin.', 'Thiết bị chưa được ủy quyền. Liên hệ quản trị.', '기기가 승인되지 않았습니다. 관리자에게 문의하세요.', 'อุปกรณ์ยังไม่อนุญาต กรุณาติดต่อผู้ดูแล');
  String get sendApprovalQrToSuperWa => _t(
        'Ask an admin to send this QR to super WhatsApp. Only admin/super numbers are accepted.',
        '请管理员把此二维码发到超管 WhatsApp。仅管理员/超管号码会被识别。',
        'ໃຫ້ຜູ້ດູແລສົ່ງ QR ນີ້ໄປ WhatsApp ຊູເປີ. ຮັບແຕ່ເບີຜູ້ດູແລ/ຊູເປີ.',
        'Un admin envoie ce QR au WhatsApp super. Seuls les numéros admin/super sont reconnus.',
        'Admin gửi QR này tới WhatsApp super. Chỉ nhận số admin/super.',
        '관리자가 이 QR을 슈퍼 WhatsApp으로 보내세요. 관리자/슈퍼 번호만 인식합니다.',
        'ให้แอดมินส่ง QR นี้ไป WhatsApp ซูเปอร์ รับเฉพาะเบอร์แอดมิน/ซูเปอร์');
  String get approvalWillAutoSignIn => _t(
        'After approval this device signs in automatically. No tap needed.',
        '批准后本机将自动登录，无需再点。',
        'ອະນຸມັດແລ້ວເຄື່ອງນີ້ຈະລັອກອິນອັດຕະໂນມັດ ບໍ່ຕ້ອງກົດ.',
        'Après approbation, connexion automatique. Aucun tap.',
        'Sau khi duyệt máy sẽ đăng nhập sẵn. Không cần bấm.',
        '승인되면 자동 로그인됩니다. 다시 누를 필요 없습니다.',
        'อนุมัติแล้วเครื่องนี้จะเข้าสู่ระบบอัตโนมัติ ไม่ต้องกด');
  String get checkApprovalStatus =>
      _t('Check approval status', '检查审批状态', 'ກວດສະຖານະອະນຸມັດ', 'Vérifier l’approbation', 'Kiểm tra trạng thái duyệt', '승인 상태 확인', 'ตรวจสถานะอนุมัติ');
  String get cancelAndReturnToSignIn => _t(
        'Cancel and return to sign-in',
        '取消并返回登录',
        'ຍົກເລີກ ແລະ ກັບໄປເຂົ້າສູ່ລະບົບ',
        'Annuler et retour à la connexion', 'Hủy và về đăng nhập', '취소하고 로그인으로', 'ยกเลิกแล้วกลับไปเข้าสู่ระบบ');
  String get phone => _t('Phone', '手机号', 'ເບີໂທ', 'Téléphone', 'Số điện thoại', '전화번호', 'เบอร์โทร');
  String get deviceId => _t('Device ID', '设备 ID', 'ລະຫັດອຸປະກອນ', 'ID appareil', 'ID thiết bị', '기기 ID', 'รหัสอุปกรณ์');

  // —— Updates ——
  String get checkingForUpdates =>
      _t('Checking for updates…', '正在检查更新…', 'ກຳລັງກວດອັບເດດ…', 'Recherche de mises à jour…', 'Đang kiểm tra cập nhật…', '업데이트 확인 중…', 'กำลังตรวจอัปเดต…');
  String get checkFailed => _t('Check failed', '检查失败', 'ກວດບໍ່ສຳເລັດ', 'Échec de la vérification', 'Kiểm tra thất bại', '확인 실패', 'ตรวจไม่สำเร็จ');
  String get upToDate => _t('You are up to date', '已是最新版本', 'ເປັນເວີຊັນລ່າສຸດແລ້ວ', 'Vous êtes à jour', 'Đã là phiên bản mới nhất', '최신 버전입니다', 'เป็นเวอร์ชันล่าสุดแล้ว');
  String updateAvailable(String version) => _t(
        'Update available: $version',
        '有可用更新：$version',
        'ມີອັບເດດ: $version',
        'Mise à jour disponible : $version', 'Có bản cập nhật: $version', '업데이트 있음: $version', 'มีอัปเดต: $version');
  String currentVersion(String version) =>
      _t('Current version: $version', '当前版本：$version', 'ເວີຊັນປັດຈຸບັນ: $version', 'Version actuelle : $version', 'Phiên bản hiện tại: $version', '현재 버전: $version', 'เวอร์ชันปัจจุบัน: $version');
  String get downloading => _t('Downloading…', '下载中…', 'ກຳລັງດາວໂຫຼດ…', 'Téléchargement…', 'Đang tải…', '다운로드 중…', 'กำลังดาวน์โหลด…');
  String downloadingPercent(int pct) => _t(
        'Downloading… $pct%',
        '下载中… $pct%',
        'ກຳລັງດາວໂຫຼດ… $pct%',
        'Téléchargement… $pct %', 'Đang tải… $pct%', '다운로드 중… $pct%', 'กำลังดาวน์โหลด… $pct%');
  String downloadingMb(String mb) =>
      _t('Downloading… $mb MB', '下载中… $mb MB', 'ກຳລັງດາວໂຫຼດ… $mb MB', 'Téléchargement… $mb Mo', 'Đang tải… $mb MB', '다운로드 중… $mb MB', 'กำลังดาวน์โหลด… $mb MB');
  String get downloadFailed => _t('Download failed', '下载失败', 'ດາວໂຫຼດບໍ່ສຳເລັດ', 'Échec du téléchargement', 'Tải thất bại', '다운로드 실패', 'ดาวน์โหลดไม่สำเร็จ');
  String get openingInstaller =>
      _t('Opening installer…', '正在打开安装程序…', 'ກຳລັງເປີດຕົວຕິດຕັ້ງ…', 'Ouverture de l’installateur…', 'Đang mở trình cài…', '설치 프로그램 여는 중…', 'กำลังเปิดตัวติดตั้ง…');
  String get applyingLinuxUpdate => _t(
        'Installing update and restarting…',
        '正在安装更新并重启…',
        'ກຳລັງຕິດຕັ້ງອັບເດດ ແລະ ເປີດໃໝ່…',
        'Installation et redémarrage…', 'Đang cài cập nhật và khởi động lại…', '업데이트 설치 후 재시작 중…', 'กำลังติดตั้งอัปเดตและรีสตาร์ท…');
  String get installerOpenedHint => _t(
        'System installer opened. POS may go to background — tap Install, then reopen Lukice POS from the home screen.',
        '已打开系统安装程序。POS 会切到后台，请在安装界面点「安装」，完成后从桌面重新打开 Lukice POS。',
        'ເປີດຕົວຕິດຕັ້ງແລ້ວ. ແອັບອາດຈະກັບໜ້າຫຼັກ — ແຕະຕິດຕັ້ງ ແລ້ວເປີດ Lukice POS ໃໝ່.',
        'Installateur ouvert. L’app peut passer en arrière-plan — installez puis rouvrez Lukice POS.', 'Đã mở trình cài. App có thể về nền — chạm Cài đặt rồi mở lại Lukice POS.', '설치 프로그램이 열렸습니다. 앱이 백그라운드로 갈 수 있습니다. 설치 후 Lukice POS를 다시 여세요.', 'เปิดตัวติดตั้งแล้ว แอปอาจกลับหน้าหลัก — แตะติดตั้ง แล้วเปิด Lukice POS ใหม่');
  String get linuxUpdateAppliedHint => _t(
        'Update installed. The app will restart.',
        '更新已安装，应用即将重启。',
        'ຕິດຕັ້ງອັບເດດແລ້ວ. ແອັບຈະເປີດໃໝ່.',
        'Mise à jour installée. L’application va redémarrer.', 'Đã cài cập nhật. Ứng dụng sẽ khởi động lại.', '업데이트가 설치되었습니다. 앱이 다시 시작됩니다.', 'ติดตั้งอัปเดตแล้ว แอปจะรีสตาร์ท');
  String get installFailed => _t('Install failed', '安装失败', 'ຕິດຕັ້ງບໍ່ສຳເລັດ', 'Échec de l’installation', 'Cài thất bại', '설치 실패', 'ติดตั้งไม่สำเร็จ');
  String get platformUpdateUnsupported => _t(
        'Automatic updates are not supported on this platform yet.',
        '此平台暂不支持自动安装更新。',
        'ແພລດຟອມນີ້ຍັງບໍ່ຮອງຮັບຕິດຕັ້ງອັບເດດອັດຕະໂນມັດ.',
        'Les mises à jour automatiques ne sont pas encore prises en charge sur cette plateforme.', 'Nền tảng này chưa hỗ trợ cài cập nhật tự động.', '이 플랫폼은 아직 자동 업데이트를 지원하지 않습니다.', 'แพลตฟอร์มนี้ยังไม่รองรับติดตั้งอัปเดตอัตโนมัติ');
  String get later => _t('Later', '稍后', 'ພາຍຫຼັງ', 'Plus tard', 'Để sau', '나중에', 'ภายหลัง');
  String get close => _t('Close', '关闭', 'ປິດ', 'Fermer', 'Đóng', '닫기', 'ปิด');
  String get installAgain => _t('Install again', '重新安装', 'ຕິດຕັ້ງອີກ', 'Réinstaller', 'Cài lại', '다시 설치', 'ติดตั้งอีกครั้ง');
  String get downloadAndInstall =>
      _t('Download & install', '下载并安装', 'ດາວໂຫຼດ ແລະ ຕິດຕັ້ງ', 'Télécharger et installer', 'Tải và cài', '다운로드 및 설치', 'ดาวน์โหลดและติดตั้ง');
  String sizeMb(String mb) => _t('Size: $mb MB', '大小：$mb MB', 'ຂະໜາດ: $mb MB', 'Taille : $mb Mo', 'Dung lượng: $mb MB', '크기: $mb MB', 'ขนาด: $mb MB');
  String get updateRequired =>
      _t('This update is required.', '此更新为必需。', 'ຕ້ອງອັບເດດນີ້.', 'Cette mise à jour est obligatoire.', 'Bản cập nhật này bắt buộc.', '이 업데이트는 필수입니다.', 'อัปเดตนี้จำเป็น');
  String downloadedPath(String path) =>
      _t('Downloaded: $path', '已下载：$path', 'ດາວໂຫຼດແລ້ວ: $path', 'Téléchargé : $path', 'Đã tải: $path', '다운로드됨: $path', 'ดาวน์โหลดแล้ว: $path');

  // —— Error codes screen ——
  String get cannotViewErrorCodes => _t(
        'This account cannot view error codes.',
        '此账号无法查看错误码。',
        'ບັນຊີນີ້ເບິ່ງລະຫັດຜິດພາດບໍ່ໄດ້.',
        'Ce compte ne peut pas voir les codes d’erreur.', 'Tài khoản này không xem được mã lỗi.', '이 계정은 오류 코드를 볼 수 없습니다.', 'บัญชีนี้ดูรหัสข้อผิดพลาดไม่ได้');
  String get errorCodesSupportHint => _t(
        'On-screen errors show as Warning 00002. Meanings below are for support.',
        '界面错误显示为 Warning 00002。下方含义供技术支持参考。',
        'ຂໍ້ຜິດພາດໜ້າຈໍສະແດງເປັນ Warning 00002. ຄວາມໝາຍຂ້າງລຸ່ມສຳລັບຊ່ວຍເຫຼືອ.',
        'Les erreurs à l’écran s’affichent comme Warning 00002. Significations ci-dessous pour le support.', 'Lỗi trên màn hình hiện Warning 00002. Ý nghĩa bên dưới dành cho hỗ trợ.', '화면 오류는 Warning 00002로 표시됩니다. 아래 의미는 지원용입니다.', 'ข้อผิดพลาดบนจอแสดงเป็น Warning 00002 ความหมายด้านล่างสำหรับซัพพอร์ต');
  String warningCopied(String code) =>
      _t('Warning $code', 'Warning $code', 'Warning $code', 'Warning $code', 'Warning $code', 'Warning $code', 'Warning $code');

  // —— Data sync ——
  String get dataSync => _t('Data status', '数据同步', 'ສະຖານະຂໍ້ມູນ', 'État des données', 'Trạng thái dữ liệu', '데이터 상태', 'สถานะข้อมูล');
  String dataSyncSubtitle(int pending, int failed) => pending > 0 || failed > 0
      ? _t(
          '$pending not uploaded · $failed need attention',
          '待上传 $pending 笔 · 需处理 $failed 笔',
          'ຍັງບໍ່ອັບ $pending · ຕ້ອງກວດ $failed',
          '$pending non uploadés · $failed à traiter',
          '$pending chưa tải lên · $failed cần xử lý',
          '미업로드 $pending건 · 확인 필요 $failed건',
          'ยังไม่อัป $pending · ต้องตรวจ $failed',
        )
      : _t(
          'All records uploaded',
          '记录已全部上传',
          'ອັບໂຫຼດຄົບແລ້ວ',
          'Tout est uploadé',
          'Đã tải lên hết',
          '모든 기록 업로드됨',
          'อัปโหลดครบแล้ว',
        );
  String get refreshStatus =>
      _t('Refresh status', '刷新状态', 'ໂຫຼດສະຖານະໃໝ່', 'Actualiser le statut', 'Làm mới trạng thái', '상태 새로고침', 'รีเฟรชสถานะ');
  String get pendingSalesRefunds =>
      _t('Sales & refunds in progress', '销售与退款处理中', 'ຂາຍ/ຄືນເງິນກຳລັງຈັດການ', 'Ventes et remboursements en cours', 'Bán & hoàn đang xử lý', '판매·환불 처리 중', 'ขายและคืนเงินกำลังดำเนินการ');
  String get pendingExpenses =>
      _t('Expenses in progress', '支出处理中', 'ລາຍຈ່າຍກຳລັງຈັດການ', 'Dépenses en cours', 'Chi phí đang xử lý', '지출 처리 중', 'รายจ่ายกำลังดำเนินการ');
  String get failedUploads => _t('Needs attention', '需处理', 'ຕ້ອງກວດ', 'À traiter', 'Cần xử lý', '확인 필요', 'ต้องตรวจ');
  String get lastAttempt => _t('Last attempt', '上次尝试', 'ຄັ້ງລ່າສຸດ', 'Dernière tentative', 'Lần thử gần nhất', '마지막 시도', 'ครั้งล่าสุด');
  String get lastCompleted => _t('Last completed', '上次完成', 'ສຳເລັດລ່າສຸດ', 'Dernière réussite', 'Lần xong gần nhất', '마지막 완료', 'สำเร็จล่าสุด');
  String get noneYet => _t('None yet', '暂无', 'ຍັງບໍ່ມີ', 'Aucun pour l’instant', 'Chưa có', '아직 없음', 'ยังไม่มี');
  String get syncAutoHint => _t(
        'Records are kept on this device. Background processing runs automatically. '
            'Synced local sales from previous months are cleared on the 2nd '
            '(the 1st still keeps last month for monthly reports). '
            'If something needs attention, contact admin.',
        '记录保存在本机。后台会自动处理。'
            '已同步的上月本机销售在每月 2 号清理（1 号仍可查看上月月报）。'
            '如有需处理项，请联系管理员。',
        'ບັນທຶກເກັບໃນເຄື່ອງ. ລະບົບຈັດການອັດຕະໂນມັດ. '
            'ຂໍ້ມູນເດືອນກ່ອນ (ຊິງຄ໌ແລ້ວ) ຈະຖືກລຶບໃນວັນທີ 2 '
            '(ວັນທີ 1 ຍັງເບິ່ງລາຍງານເດືອນກ່ອນໄດ້). '
            'ຖ້າຕ້ອງກວດ ກະລຸນາຕິດຕໍ່ຜູ້ດູແລ.',
        'Les enregistrements restent sur cet appareil. Traitement automatique. '
            'Les ventes locales synchronisées du mois précédent sont effacées le 2 '
            '(le 1er conserve encore le mois précédent pour le rapport). '
            'En cas de problème, contactez l’admin.', 'Dữ liệu lưu trên máy này. Xử lý nền chạy tự động. Bán hàng tháng trước đã đồng bộ bị xóa ngày 2 (ngày 1 vẫn xem được báo cáo tháng trước). Nếu cần xử lý, liên hệ quản trị.', '기록은 이 기기에 보관됩니다. 백그라운드 처리가 자동 실행됩니다. 동기화된 이전 달 로컬 판매는 2일에 삭제됩니다(1일에는 월보용으로 전월이 남음). 확인이 필요하면 관리자에게 문의하세요.', 'บันทึกเก็บในเครื่องนี้ ระบบจัดการพื้นหลังอัตโนมัติ ยอดขายเดือนก่อนที่ซิงค์แล้วจะถูกลบวันที่ 2 (วันที่ 1 ยังดูรายงานเดือนก่อนได้) ถ้าต้องตรวจ กรุณาติดต่อผู้ดูแล');
  String get forceUploadNow =>
      _t('Upload now', '立即上传', 'ອັບໂຫຼດດຽວນີ້', 'Uploader maintenant', 'Tải lên ngay', '지금 업로드', 'อัปโหลดทันที');
  String get forceUploadRunning =>
      _t('Uploading…', '正在上传…', 'ກຳລັງອັບໂຫຼດ…', 'Upload en cours…', 'Đang tải lên…', '업로드 중…', 'กำลังอัปโหลด…');
  String get forceUploadSuccess => _t(
        'Upload finished. Refresh the list if counts look stale.',
        '上传完成。若数字未更新请点刷新。',
        'ອັບໂຫຼດສຳເລັດ. ຖ້າຕົວເລກຍັງບໍ່ຖືກ ກົດໂຫຼດໃໝ່.',
        'Upload terminé. Actualisez si les totaux semblent anciens.',
        'Tải lên xong. Làm mới nếu số liệu chưa cập nhật.',
        '업로드 완료. 숫자가 맞지 않으면 새로고침하세요.',
        'อัปโหลดเสร็จแล้ว ถ้าตัวเลขยังไม่ตรง กดรีเฟรช',
      );
  String get forceUploadFailed => _t(
        'Upload did not finish. See errors below.',
        '上传未完成，请查看下方错误。',
        'ອັບໂຫຼດຍັງບໍ່ສຳເລັດ. ເບິ່ງຂໍ້ຜິດພາດຂ້າງລຸ່ມ.',
        'Upload incomplet. Voir les erreurs ci-dessous.',
        'Tải lên chưa xong. Xem lỗi bên dưới.',
        '업로드가 끝나지 않았습니다. 아래 오류를 확인하세요.',
        'อัปโหลดยังไม่เสร็จ ดูข้อผิดพลาดด้านล่าง',
      );
  String get notUploadedListTitle => _t(
        'Not uploaded yet',
        '尚未上传',
        'ຍັງບໍ່ອັບໂຫຼດ',
        'Pas encore uploadé',
        'Chưa tải lên',
        '아직 업로드 안 됨',
        'ยังไม่อัปโหลด',
      );
  String get statusPending => _t('Waiting', '待上传', 'ລໍຖ້າອັບ', 'En attente', 'Đang chờ', '대기', 'รออัปโหลด');
  String get statusFailed => _t('Failed', '失败', 'ລົ້ມເຫລວ', 'Échec', 'Thất bại', '실패', 'ล้มเหลว');
  String get sessionExpiredUploadHint => _t(
        'Sign-in expired (00105/00114). Sign out and sign in again, then tap Upload now.',
        '登录会话已过期（00105/00114）。请退出后重新登录，再点「立即上传」。',
        'ເຊດຊັນໝົດອາຍຸ (00105/00114). ອອກແລ້ວເຂົ້າໃໝ່ ແລ້ວກົດອັບໂຫຼດດຽວນີ້.',
        'Session expirée (00105/00114). Déconnectez-vous, reconnectez-vous, puis Uploader.',
        'Phiên đăng nhập hết hạn (00105/00114). Đăng xuất, đăng nhập lại, rồi bấm Tải lên ngay.',
        '로그인 세션 만료(00105/00114). 로그아웃 후 다시 로그인하고 지금 업로드를 누르세요.',
        'เซสชันหมดอายุ (00105/00114) ออกจากระบบแล้วเข้าใหม่ จากนั้นกดอัปโหลดทันที',
      );
  String uploadErrorLabel(String code) =>
      _t('Error $code', '错误 $code', 'ຜິດພາດ $code', 'Erreur $code', 'Lỗi $code', '오류 $code', 'ข้อผิดพลาด $code');
  String get failedItemsAutoRetry =>
      _t('Items needing attention', '需处理项', 'ລາຍການຕ້ອງກວດ', 'Éléments à traiter', 'Mục cần xử lý', '확인 필요 항목', 'รายการต้องตรวจ');
  String retriedTimes(int n) =>
      _t('Retried $n times', '已重试 $n 次', 'ລອງໃໝ່ $n ຄັ້ງ', 'Réessayé $n fois', 'Đã thử lại $n lần', '$n회 재시도', 'ลองใหม่ $n ครั้ง');
  String get googleSheetConfigured =>
      _t('Service ready', '服务已就绪', 'ບໍລິການພ້ອມ', 'Service prêt', 'Dịch vụ sẵn sàng', '서비스 준비됨', 'บริการพร้อม');
  String get googleSheetNotConfigured => _t(
        'Service not ready',
        '服务未就绪',
        'ບໍລິການຍັງບໍ່ພ້ອມ',
        'Service non prêt', 'Dịch vụ chưa sẵn sàng', '서비스 미준비', 'บริการยังไม่พร้อม');
  String get googleSheetConfiguredSubtitle => _t(
        'Menu and records can sync normally',
        '菜单与记录可正常同步',
        'ເມນູ ແລະ ບັນທຶກຊິງຄ໌ໄດ້ປົກກະຕິ',
        'Menu et enregistrements peuvent se synchroniser', 'Thực đơn và dữ liệu có thể đồng bộ bình thường', '메뉴와 기록을 정상 동기화할 수 있습니다', 'เมนูและบันทึกซิงค์ได้ตามปกติ');
  String get googleSheetNotConfiguredSubtitle => _t(
        'Please contact admin',
        '请联系管理员',
        'ກະລຸນາຕິດຕໍ່ຜູ້ດູແລ',
        'Contactez l’admin', 'Vui lòng liên hệ quản trị', '관리자에게 문의하세요', 'กรุณาติดต่อผู้ดูแล');

  // —— Receipt preview ——
  String get receiptPreviewBuiltInHint => _t(
        'Same layout as the built-in printer. Logo prints above the text on device.',
        '与内置打印机相同版式。Logo 在设备上打印于文字上方。',
        'ຮູບແບບເຊັ່ນດຽວກັນເຄື່ອງພິມໃນເຄື່ອງ. ໂລໂກ້ພິມເທິງຂໍ້ຄວາມ.',
        'Même mise en page que l’imprimante intégrée. Le logo s’imprime au-dessus du texte.', 'Cùng bố cục máy in trong máy. Logo in phía trên chữ trên thiết bị.', '내장 프린터와 같은 레이아웃. 기기에서는 로고가 글 위에 인쇄됩니다.', 'เลย์เอาต์เดียวกับเครื่องพิมพ์ในเครื่อง โลโก้พิมพ์เหนือข้อความบนอุปกรณ์');

  // —— Change password ——
  String get changePasswordHint => _t(
        'Change the password for the current account. Use the new password next time you sign in.',
        '修改当前账号密码。下次登录请使用新密码。',
        'ປ່ຽນລະຫັດບັນຊີປັດຈຸບັນ. ເຂົ້າຄັ້ງຕໍ່ໄປໃຊ້ລະຫັດໃໝ່.',
        'Modifiez le mot de passe du compte actuel. Utilisez-le à la prochaine connexion.', 'Đổi mật khẩu tài khoản hiện tại. Lần đăng nhập sau dùng mật khẩu mới.', '현재 계정 비밀번호를 변경합니다. 다음 로그인부터 새 비밀번호를 사용하세요.', 'เปลี่ยนรหัสผ่านบัญชีปัจจุบัน ครั้งถัดไปเข้าสู่ระบบด้วยรหัสใหม่');
  String get currentPassword =>
      _t('Current password', '当前密码', 'ລະຫັດປັດຈຸບັນ', 'Mot de passe actuel', 'Mật khẩu hiện tại', '현재 비밀번호', 'รหัสผ่านปัจจุบัน');
  String get enterCurrentPassword =>
      _t('Enter current password', '请输入当前密码', 'ປ້ອນລະຫັດປັດຈຸບັນ', 'Saisir le mot de passe actuel', 'Nhập mật khẩu hiện tại', '현재 비밀번호를 입력하세요', 'ใส่รหัสผ่านปัจจุบัน');
  String get newPassword => _t('New password', '新密码', 'ລະຫັດໃໝ່', 'Nouveau mot de passe', 'Mật khẩu mới', '새 비밀번호', 'รหัสผ่านใหม่');
  String get newPasswordMin6 => _t(
        'New password must be at least 6 characters',
        '新密码至少 6 位',
        'ລະຫັດໃໝ່ຕ້ອງຢ່າງໜ້ອຍ 6 ຕົວອັກສອນ',
        'Le nouveau mot de passe doit faire au moins 6 caractères', 'Mật khẩu mới ít nhất 6 ký tự', '새 비밀번호는 최소 6자', 'รหัสผ่านใหม่อย่างน้อย 6 ตัว');
  String get confirmNewPassword =>
      _t('Confirm new password', '确认新密码', 'ຢືນຢັນລະຫັດໃໝ່', 'Confirmer le nouveau mot de passe', 'Xác nhận mật khẩu mới', '새 비밀번호 확인', 'ยืนยันรหัสผ่านใหม่');
  String get passwordsDoNotMatch => _t(
        'New passwords do not match',
        '两次新密码不一致',
        'ລະຫັດໃໝ່ບໍ່ກົງກັນ',
        'Les nouveaux mots de passe ne correspondent pas', 'Hai mật khẩu mới không khớp', '새 비밀번호가 일치하지 않습니다', 'รหัสผ่านใหม่ไม่ตรงกัน');
  String get passwordUpdated =>
      _t('Password updated.', '密码已更新。', 'ອັບເດດລະຫັດແລ້ວ.', 'Mot de passe mis à jour.', 'Đã cập nhật mật khẩu.', '비밀번호가 업데이트되었습니다.', 'อัปเดตรหัสผ่านแล้ว');
  String get saveNewPassword =>
      _t('Save new password', '保存新密码', 'ບັນທຶກລະຫັດໃໝ່', 'Enregistrer le nouveau mot de passe', 'Lưu mật khẩu mới', '새 비밀번호 저장', 'บันทึกรหัสผ่านใหม่');

  // —— VIP ——
  String get cannotManageVip => _t(
        'This account cannot manage VIP.',
        '此账号无法管理 VIP。',
        'ບັນຊີນີ້ຈັດການ VIP ບໍ່ໄດ້.',
        'Ce compte ne peut pas gérer les VIP.', 'Tài khoản này không quản lý được VIP.', '이 계정은 VIP를 관리할 수 없습니다.', 'บัญชีนี้จัดการ VIP ไม่ได้');
  String get noVipRecords => _t('No VIP records', '暂无 VIP 记录', 'ບໍ່ມີບັນທຶກ VIP', 'Aucun enregistrement VIP', 'Chưa có hồ sơ VIP', 'VIP 기록 없음', 'ยังไม่มีบันทึก VIP');
  String get noVipRecordsHint => _t(
        'Entering a new number at checkout creates one with 15% discount by default.',
        '结账时输入新编号将默认创建 15% 折扣 VIP。',
        'ປ້ອນເລກໃໝ່ຕອນຊຳລະຈະສ້າງ VIP ສ່ວນຫຼຸດ 15% ເລີ່ມຕົ້ນ.',
        'Saisir un nouveau numéro à l’encaissement crée un VIP avec 15 % de remise par défaut.', 'Nhập số mới lúc thanh toán sẽ tạo VIP giảm 15% mặc định.', '결제 시 새 번호를 입력하면 기본 15% 할인 VIP가 만들어집니다.', 'ใส่เลขใหม่ตอนคิดเงิน จะสร้าง VIP ส่วนลด 15% เป็นค่าเริ่ม');
  String editVip(String code) =>
      _t('Edit VIP $code', '编辑 VIP $code', 'ແກ້ໄຂ VIP $code', 'Modifier VIP $code', 'Sửa VIP $code', 'VIP $code 수정', 'แก้ VIP $code');
  String get active => _t('Active', '启用', 'ເປີດໃຊ້', 'Actif', 'Đang bật', '사용 중', 'เปิดใช้');
  String get disabled => _t('Disabled', '禁用', 'ປິດໃຊ້', 'Désactivé', 'Đã tắt', '사용 안 함', 'ปิดใช้');
  String get enterValidDiscountPercent => _t(
        'Enter a valid discount percentage.',
        '请输入有效折扣百分比。',
        'ປ້ອນເປີເຊັນສ່ວນຫຼຸດທີ່ຖືກຕ້ອງ.',
        'Saisir un pourcentage de remise valide.', 'Nhập phần trăm giảm hợp lệ.', '유효한 할인율을 입력하세요.', 'ใส่เปอร์เซ็นต์ส่วนลดที่ถูกต้อง');
  String get vipUpdated => _t('VIP updated', 'VIP 已更新', 'ອັບເດດ VIP ແລ້ວ', 'VIP mis à jour', 'Đã cập nhật VIP', 'VIP가 업데이트되었습니다', 'อัปเดต VIP แล้ว');
  String get updateFailed => _t('Update failed', '更新失败', 'ອັບເດດບໍ່ສຳເລັດ', 'Échec de la mise à jour', 'Cập nhật thất bại', '업데이트 실패', 'อัปเดตไม่สำเร็จ');
  String discountPercentValue(double pct) => _t(
        'Discount ${pct.toStringAsFixed(pct.truncateToDouble() == pct ? 0 : 1)}%',
        '折扣 ${pct.toStringAsFixed(pct.truncateToDouble() == pct ? 0 : 1)}%',
        'ສ່ວນຫຼຸດ ${pct.toStringAsFixed(pct.truncateToDouble() == pct ? 0 : 1)}%',
        'Remise ${pct.toStringAsFixed(pct.truncateToDouble() == pct ? 0 : 1)} %', 'Giảm ${pct.toStringAsFixed(pct.truncateToDouble() == pct ? 0 : 1)}%', '할인 ${pct.toStringAsFixed(pct.truncateToDouble() == pct ? 0 : 1)}%', 'ส่วนลด ${pct.toStringAsFixed(pct.truncateToDouble() == pct ? 0 : 1)}%');

  // —— Users ——
  String get usersAndDevices =>
      _t('Users & devices', '用户与设备', 'ຜູ້ໃຊ້ ແລະ ອຸປະກອນ', 'Utilisateurs et appareils', 'Người dùng & thiết bị', '사용자 및 기기', 'ผู้ใช้และอุปกรณ์');
  String get cannotManageUsers => _t(
        'This account cannot manage users.',
        '此账号无法管理用户。',
        'ບັນຊີນີ້ຈັດການຜູ້ໃຊ້ບໍ່ໄດ້.',
        'Ce compte ne peut pas gérer les utilisateurs.', 'Tài khoản này không quản lý được người dùng.', '이 계정은 사용자를 관리할 수 없습니다.', 'บัญชีนี้จัดการผู้ใช้ไม่ได้');
  String get addUser => _t('Add user', '添加用户', 'ເພີ່ມຜູ້ໃຊ້', 'Ajouter un utilisateur', 'Thêm người dùng', '사용자 추가', 'เพิ่มผู้ใช้');
  String get enableUser => _t('Enable user', '启用用户', 'ເປີດໃຊ້ຜູ້ໃຊ້', 'Activer l’utilisateur', 'Bật người dùng', '사용자 사용', 'เปิดใช้ผู้ใช้');
  String get disableUser => _t('Disable user', '禁用用户', 'ປິດໃຊ້ຜູ້ໃຊ້', 'Désactiver l’utilisateur', 'Tắt người dùng', '사용자 중지', 'ปิดใช้ผู้ใช้');
  String enableUserConfirm(String name) =>
      _t('Enable $name?', '启用 $name？', 'ເປີດໃຊ້ $name?', 'Activer $name ?', 'Bật $name?', '$name을(를) 사용할까요?', 'เปิดใช้ $name?');
  String get disableUserConfirm => _t(
        'This account will not be able to sign in. Continue?',
        '该账号将无法登录。继续？',
        'ບັນຊີນີ້ຈະເຂົ້າສູ່ລະບົບບໍ່ໄດ້. ສືບຕໍ່?',
        'Ce compte ne pourra plus se connecter. Continuer ?', 'Tài khoản này sẽ không đăng nhập được. Tiếp tục?', '이 계정은 로그인할 수 없게 됩니다. 계속할까요?', 'บัญชีนี้จะเข้าสู่ระบบไม่ได้ ดำเนินการต่อ?');
  String get userStatusUpdated =>
      _t('User status updated', '用户状态已更新', 'ອັບເດດສະຖານະຜູ້ໃຊ້ແລ້ວ', 'Statut utilisateur mis à jour', 'Đã cập nhật trạng thái người dùng', '사용자 상태가 업데이트되었습니다', 'อัปเดตสถานะผู้ใช้แล้ว');
  String get superAdmin => _t('Super admin', '超级管理员', 'Super admin', 'Super admin', 'Siêu quản trị', '슈퍼 관리자', 'ซูเปอร์แอดมิน');
  String get admin => _t('Admin', '管理员', 'Admin', 'Admin', 'Quản trị', '관리자', 'ผู้ดูแล');
  String get staff => _t('Staff', '员工', 'ພະນັກງານ', 'Personnel', 'Nhân viên', '직원', 'พนักงาน');
  String get enable => _t('Enable', '启用', 'ເປີດໃຊ້', 'Activer', 'Bật', '사용', 'เปิดใช้');
  String get disable => _t('Disable', '禁用', 'ປິດໃຊ້', 'Désactiver', 'Tắt', '중지', 'ปิดใช้');
  String menuPrefixLabel(String prefixes) =>
      _t('Menu: $prefixes', '菜单：$prefixes', 'ເມນູ: $prefixes', 'Menu : $prefixes', 'Thực đơn: $prefixes', '메뉴: $prefixes', 'เมนู: $prefixes');
  String get createLoginAccount =>
      _t('Create login account', '创建登录账号', 'ສ້າງບັນຊີເຂົ້າສູ່ລະບົບ', 'Créer un compte de connexion', 'Tạo tài khoản đăng nhập', '로그인 계정 만들기', 'สร้างบัญชีเข้าสู่ระบบ');
  String get userCreateDeviceHint => _t(
        'After first sign-in on a new device, approve it under Users & devices.',
        '新设备首次登录后，请在「用户与设备」中批准。',
        'ຫຼັງເຂົ້າຄັ້ງທຳອິດໃນອຸປະກອນໃໝ່, ອະນຸມັດໃນ Users & devices.',
        'Après la première connexion sur un nouvel appareil, approuvez-le dans Utilisateurs et appareils.', 'Sau lần đăng nhập đầu trên máy mới, hãy duyệt trong Người dùng & thiết bị.', '새 기기에서 처음 로그인한 뒤 사용자 및 기기에서 승인하세요.', 'หลังเข้าสู่ระบบครั้งแรกบนเครื่องใหม่ ให้อนุมัติใน ผู้ใช้และอุปกรณ์');
  String get displayName => _t('Display name', '显示名称', 'ຊື່ສະແດງ', 'Nom affiché', 'Tên hiển thị', '표시 이름', 'ชื่อที่แสดง');
  String get enterDisplayName =>
      _t('Enter a display name', '请输入显示名称', 'ປ້ອນຊື່ສະແດງ', 'Saisir un nom affiché', 'Nhập tên hiển thị', '표시 이름을 입력하세요', 'ใส่ชื่อที่แสดง');
  String get enterValidPhone => _t(
        'Enter a valid phone number',
        '请输入有效手机号',
        'ປ້ອນເບີໂທທີ່ຖືກຕ້ອງ',
        'Saisir un numéro de téléphone valide', 'Nhập SĐT hợp lệ', '유효한 전화번호를 입력하세요', 'ใส่เบอร์โทรที่ถูกต้อง');
  String get initialPassword =>
      _t('Initial password', '初始密码', 'ລະຫັດເລີ່ມຕົ້ນ', 'Mot de passe initial', 'Mật khẩu ban đầu', '초기 비밀번호', 'รหัสผ่านเริ่มต้น');
  String get role => _t('Role', '角色', 'ບົດບາດ', 'Rôle', 'Vai trò', '역할', 'บทบาท');
  String get rolePosAdmin =>
      _t('POS admin', 'POS 管理员', 'ຜູ້ບໍລິຫານ POS', 'Admin POS', 'Quản trị POS', 'POS 관리자', 'ผู้ดูแล POS');
  String get roleMerchantAdmin =>
      _t('Shop admin', '商户管理员', 'ຜູ້ບໍລິຫານຮ້ານ', 'Admin boutique', 'Quản trị cửa hàng', '매장 관리자', 'ผู้ดูแลร้าน');
  String get roleStaff => _t('Staff', '员工', 'ພະນັກງານ', 'Employé', 'Nhân viên', '직원', 'พนักงาน');
  String get userAddedFirstSignInHint => _t(
        'User added. First sign-in on a new device still needs approval.',
        '用户已添加。新设备首次登录仍需审批。',
        'ເພີ່ມຜູ້ໃຊ້ແລ້ວ. ການເຂົ້າຄັ້ງທຳອິດໃນອຸປະກອນໃໝ່ຍັງຕ້ອງອະນຸມັດ.',
        'Utilisateur ajouté. La première connexion sur un nouvel appareil nécessite encore une approbation.', 'Đã thêm người dùng. Lần đăng nhập đầu trên máy mới vẫn cần duyệt.', '사용자를 추가했습니다. 새 기기 첫 로그인은 여전히 승인이 필요합니다.', 'เพิ่มผู้ใช้แล้ว การเข้าสู่ระบบครั้งแรกบนเครื่องใหม่ยังต้องอนุมัติ');

  // —— Technicians & Massage ——
  String get navTechnicians =>
      _t('Technicians', '技师管理', 'ຈັດການໝໍນວດ', 'Massothérapeutes', 'Kỹ thuật viên', '관리사 관리', 'จัดการพนักงานนวด');
  String get technicianSettingsSubtitle => _t(
        'Manage technicians, phone and commissions',
        '管理技师名册、联系电话与提成方式',
        'ຈັດການໝໍນວດ, ເບີໂທ ແລະ ຄອມມິດຊັ່ນ',
        'Gérer les thérapeutes, tél. et commissions', 'Quản lý KTV, SĐT và hoa hồng', '관리사 명단, 연락처 및 커미션 관리', 'จัดการพนักงานนวด เบอร์โทรและคอมมิชชั่น');
  String get addTechnician =>
      _t('Add technician', '添加技师', 'ເພີ່ມໝໍນວດ', 'Ajouter thérapeute', 'Thêm KTV', '관리사 추가', 'เพิ่มพนักงานนวด');
  String get editTechnician =>
      _t('Edit technician', '编辑技师', 'ແກ້ໄຂໝໍນວດ', 'Modifier thérapeute', 'Sửa KTV', '관리사 수정', 'แก้ไขพนักงานนวด');
  String get techNo =>
      _t('Tech No.', '工号/编号', 'ເບີປະຈຳຕົວ', 'N° Thérapeute', 'Mã KTV', '관리사 번호', 'รหัสพนักงาน');
  String get techName =>
      _t('Name', '姓名', 'ຊື່ໝໍນວດ', 'Nom', 'Tên', '이름', 'ชื่อ');
  String get techPhone =>
      _t('Phone', '联系电话', 'ເບີໂທ', 'Téléphone', 'SĐT', '전화번호', 'เบอร์โทร');
  String get commissionMode =>
      _t('Commission mode', '提成模式', 'ຮູບແບບຄອມມິດຊັ່ນ', 'Mode commission', 'Chế độ hoa hồng', '커미션 방식', 'รูปแบบคอมมิชชั่น');
  String get percentage =>
      _t('Percentage (%)', '百分比 (%)', 'ເປີເຊັນ (%)', 'Pourcentage (%)', 'Phần trăm (%)', '백분율 (%)', 'เปอร์เซ็นต์ (%)');
  String get inheritStore =>
      _t('Follow store default', '跟随全店预设', 'ຕາມຮ້ານກຳນົດ', 'Suivre le magasin', 'Theo mặc định quán', '매장 기본 따름', 'ตามที่ร้านกำหนด');
  String get requestBonus =>
      _t('Request bonus', '点钟额外补贴', 'ເງິນລູກຄ້າເລືອກເພີ່ມ', 'Prime demande', 'Thưởng yêu cầu', '지명 보너스', 'โบนัสลูกค้าเจาะจง');
  String get activeStatus =>
      _t('Active', '在岗', 'ພວມເຮັດວຽກ', 'Actif', 'Đang làm', '근무 중', 'ทำงาน');
  String get onLeaveStatus =>
      _t('On leave', '休假', 'ພັກຜ່ອນ', 'En congé', 'Nghỉ phép', '휴무', 'ลาพัก');
  String get selectTechnician =>
      _t('Select technician', '选择服务技师', 'ເລືອກໝໍນວດ', 'Choisir thérapeute', 'Chọn KTV', '관리사 선택', 'เลือกพนักงานนวด');
  String get turnService =>
      _t('Turn', '轮钟', 'ຕາມຄິວ', 'Tour', 'Theo tua', '순번', 'ตามคิว');
  String get requestService =>
      _t('Request', '点钟', 'ລູກຄ້າເລືອກ', 'Demande', 'Chỉ định', '지명', 'ลูกค้าเลือก');
  String get noTechniciansYet => _t(
        'No technicians yet. Tap add to register.',
        '暂无技师，请点击下方添加。',
        'ຍັງບໍ່ມີໝໍນວດ, ກະລຸນາເພີ່ມ.',
        'Aucun thérapeute.', 'Chưa có KTV, vui lòng thêm.', '관리사가 없습니다. 추가하세요.', 'ยังไม่มีพนักงานนวด กรุณากดเพิ่ม');
  String get techAdvance =>
      _t('Tech advance', '技师借支', 'ໝໍນວດເບີກລ່ວງໜ້າ', 'Avance thérapeute', 'KTV ứng lương', '관리사 가불', 'พนักงานเบิกล่วงหน้า');
  String get techAdvanceHint => _t(
        'Technician cash advance deduction',
        '技师预支现金扣减',
        'ເບີກເງິນສົດລ່ວງໜ້າ',
        'Avance sur salaire', 'Trừ tiền ứng trước', '관리사 현금 가불 차감', 'หักเงินเบิกล่วงหน้า');
  String get techPayrollReport => _t(
        'Technician Daily Shift Settlement',
        '技师提成日结',
        'ສະຫຼຸບຄອມມິດຊັ່ນໝໍນວດ',
        'Rapport de shift', 'Bảng chốt ca KTV', '관리사 일일 마감 정산', 'สรุปคอมมิชชั่นพนักงานนวด');
  String get netCommission =>
      _t('Net commission', '净提成', 'ຄອມມິດຊັ່ນສຸດທິ', 'Commission nette', 'Hoa hồng thực', '순 커미션', 'คอมมิชชั่นสุทธิ');
  String get techSignature =>
      _t('Tech signature', '技师签字', 'ລາຍເຊັນໝໍນວດ', 'Signature', 'Chữ ký KTV', '관리사 서명', 'ลายเซ็นพนักงาน');
  String get actualPaid =>
      _t('Actual paid', '实发现金', 'ເງິນສົດຕົວຈິງ', 'Montant payé', 'Thực nhận', '실지급 현금', 'จ่ายจริง');
  String get storeCommissionRule => _t(
        'Store default commission rule',
        '全店默认提成规则',
        'ກົດຄອມມິດຊັ່ນຂອງຮ້ານ',
        'Règle commission magasin', 'Quy tắc hoa hồng quán', '매장 기본 커미션 규칙', 'กฎคอมมิชชั่นของร้าน');
  String get grossCommission =>
      _t('Gross commission', '总提成', 'ຄອມມິດຊັ່ນລວມ', 'Commission brute', 'Tổng hoa hồng', '총 커미션', 'คอมมิชชั่นรวม');
  String get servicesTotal =>
      _t('Services total', '项目总额', 'ລວມຄ່ານວດ', 'Total services', 'Tổng dịch vụ', '서비스 총액', 'ยอดรวมบริการ');
  String get technicianSummary =>
      _t('Technician summary', '技师提成汇总', 'ສະຫຼຸບຄອມມິດຊັ່ນ', 'Résumé thérapeutes', 'Tổng kết KTV', '관리사 커미션 총괄', 'สรุปคอมมิชชั่นพนักงาน');
}
