/// Built-in admin handbook. Follows UI locale: zh / en / lo.
class ManualChapter {
  const ManualChapter({required this.id, required this.title, required this.body});
  final String id;
  final String title;
  final String body;
}

class AdminManual {
  static List<ManualChapter> chapters(String locale) {
    switch (locale) {
      case 'en':
        return _en;
      case 'lo':
        return _lo;
      default:
        return _zh;
    }
  }

  /// Merchant onboarding subset (same text as the handbook chapter).
  static ManualChapter onboard(String locale) =>
      chapters(locale).firstWhere((c) => c.id == 'merchants', orElse: () => chapters(locale).first);
}

const _zh = <ManualChapter>[
  ManualChapter(
    id: 'overview',
    title: '1. 这是什么',
    body: '这是 Lukice POS 5.0 管理端，只给公司内部用。\n'
        '管理端 + 服务器 可以单独跑；商户 App + Sheet 可以单独跑。两边账号密码不通。\n'
        '管理端只打服务器。商户 App 只打 Sheet / GAS。不要让商户 App 填服务器地址。\n'
        '界面语言：中文 / English / ລາວ，只改本机管理端，不影响商户 POS。',
  ),
  ManualChapter(
    id: 'login',
    title: '2. 登录',
    body: '打开后直接登录，不用填服务器地址（已打进安装包）。\n'
        '超管默认手机号见部署备忘。业务员由超管在「管理员」里添加。\n'
        '登录失败：检查网络能否访问服务器 :8090，或超管是否已创建该业务员。',
  ),
  ManualChapter(
    id: 'merchants',
    title: '3. 开户与商户',
    body: '隔离：管理端改商户 → 服务器保存 → 即时同步到 Sheet。Sheet 凭证只给商户登录核对，不要手改密码列。\n\n'
        '准备：电话（登录号）、初始密码≥6 位、店名、收银模式 retail/restaurant、试用天数（空=默认）、菜单权限（空=默认 d，全菜单填 ALL）、收信号（可空=登录电话，群填 xxx@g.us）。\n\n'
        '标准步骤：\n'
        '1) 商户 → 新建商户。成功会写 Users、试用席位、WA 收信行。\n'
        '2) 「提醒发送」若关着，把密码口头/短信告诉店主。\n'
        '3) 店主用商户 App 第一次登录 → 设备多为 pending。\n'
        '4) 设备列表筛待批准 →「批准」或「启用（解锁+批准）」。\n'
        '5) 店主再点登录 /「检查解锁状态」。没第 4 步，户开了也进不去。\n\n'
        '当天再确认：菜单权限、第二台机先配额再批准、员工、正式收费用按机充值、收信号、改店名走改资料（不改电话）。\n\n'
        '常见问题：\n'
        '• 手机号已存在 → 改密/改资料/恢复，不要再创建。\n'
        '• 00109 密码太短 · 00116 电话无效。\n'
        '• 创建失败 → 看服务器日志、5.0 Web App 与 secret，不要打 4.0 表。\n'
        '• 一直 pending → 未批准设备。\n'
        '• 锁定 00123/00127 →「解锁登录」后店主点检查解锁。\n'
        '• 菜单很少 → prefixes 空是 d；全菜写 ALL；换汇独立编号 x（例 d+x / ALL+x），空/ALL 不含换汇。改完必须推 Sheet。\n'
        '• 01006 → 开户/充值/解锁/批准/灌菜单/发日报只走管理端。',
  ),
  ManualChapter(
    id: 'devices',
    title: '4. 设备',
    body: '新机第一次登录 = pending，必须批准才能收银。\n'
        '「启用（解锁+批准）」处理 pending/锁机；「启用机」只把停用机改回已批准。\n'
        '配额不够先加大设备配额再批准。主设备、解绑、锁定都在设备模块。\n'
        '填商户电话后自动列出设备：一台自动选中，多台请点选再提交。可空操作可选「账号席位」。',
  ),
  ManualChapter(
    id: 'billing',
    title: '5. 订阅',
    body: '席位在 Devices 上：到期日、套餐状态。\n'
        '按机充值、快到期名单、纠错到期日（不收钱）、计费参数、充值流水都在「订阅」。\n'
        '充值选月或年：默认 6 个月 / 1 年及对应金额，不必改就不用手填。金额和月数在「计费参数」里改。\n'
        '设备自动拉取：一账号多机、一商户多账号多机，勾选或全选后逐机充值。\n'
        '过期后宽限期仍可登录；之后拦截 getMenu / 上传流水（01001）。',
  ),
  ManualChapter(
    id: 'menu',
    title: '6. 菜单',
    body:         '菜单真源在服务器 PG。空库启动会自动灌入与 4.0 相同的种子菜单（综合/住宿/大巴/饮品/川菜/泰菜等）。\n'
        '分类页可新增大类（编号空则自动 a–z，x 留给换汇）。再「批量加商品」：选大类，粘贴「名称 价格」或上传 csv/tsv。编号由服务器生成。\n'
        '改完必须「同步到 Sheet」，商户 App 才看得到。\n'
        '菜图可后做：Ubuntu 上按编号多选已压缩图（默认 ≤200KB），文件名=商品编号。不要再扫 4.0 Drive。',
  ),
  ManualChapter(
    id: 'whatsapp',
    title: '7. WhatsApp',
    body: '复用现网桥，不要 logout，不要改 4.0 桥的日报调度。\n'
        '「提醒发送」总开关默认关；打开后 5.0 才真发。2.0/4.0 现网日报不受影响。\n'
        '各店在「商户 → 收信/订阅」开六类（到期/充值/安全/开户/日报/月报），默认全关。日报/月报仅超管可见。\n'
        '现网共用桥只有超管会话。不要 logout，不要扫码替换超管。\n'
        '日报/月报由 5.0 Server 按调度发（默认 23:00 Asia/Vientiane）。立即发必须选店，禁止空=全网。\n'
        '试发填谁发给谁；号码对上店则按该类订阅。关总闸会失败。',
  ),
  ManualChapter(
    id: 'reports',
    title: '8. 报表与结算',
    body: '日报月报、销售/支出/换汇汇总与明细、汇率表都在「报表」。可导出 CSV / Excel。\n'
        '结算：未结义务不随月清；已结可点开行。\n'
        'Admin 独立店库存买卖在「收支」：进货带成本/售价/产品编号，卖出默认售价（可改价），单品或多选。帐目存在服务器，仅超管可见汇总/明细。',
  ),
  ManualChapter(
    id: 'system',
    title: '9. 系统',
    body: '语言：界面 / 小票样张 / 菜单显示语言，仅本机。\n'
        '打印机：与 4.0 相同，搜索 P9 内置 / 网络 :9100 / USB / 蓝牙 / BLE，点选确认纸宽。门店打印机仍在商户 App。\n'
        '同步状态：看 Sheet ingest。升级包：只读服务器配置的 5.0 Drive 夹，不读 GS。\n'
        '关于：版本与架构摘要。说明书：就是本页，随界面语言切换。',
  ),
  ManualChapter(
    id: 'dont',
    title: '10. 不要踩的坑',
    body: '• 不要走 /admin/action 写 Sheet，只走管理端 /ops/*。\n'
        '• 不要让商户 App 打服务器；不要在 POS 里开户/批准/充值（01006）。\n'
        '• 不要手改 Users 密码列。\n'
        '• 不要用表格菜单开户/充值/解锁。\n'
        '• 不要在 4.0 现网表上开 5.0 测试户。\n'
        '• 不要为了修 WA 去 logout 现网桥。\n'
        '• 开户 ≠ 批准设备。\n'
        '• prefixes 空/ALL 是菜（不含换汇）；换汇独立编号 x，例 ALL+x。',
  ),
];

const _en = <ManualChapter>[
  ManualChapter(
    id: 'overview',
    title: '1. What this is',
    body: 'This is Lukice POS 5.0 Admin for internal staff only.\n'
        'Admin + Server can run alone; merchant App + Sheet can run alone. Passwords do not mix.\n'
        'Admin talks only to the Server. Merchant App talks only to Sheet / GAS. Never put the Server URL in the merchant App.\n'
        'UI languages: 中文 / English / ລາວ. This device only; merchant POS language is unchanged.',
  ),
  ManualChapter(
    id: 'login',
    title: '2. Sign in',
    body: 'Just sign in. The Server address is baked into the build.\n'
        'Super phone is in the deploy notes. Operators are created under Operators.\n'
        'If login fails: check :8090 reachability, or whether the operator exists.',
  ),
  ManualChapter(
    id: 'merchants',
    title: '3. Onboarding & merchants',
    body: 'Admin changes a merchant → Server saves → Sheet is updated immediately. Do not hand-edit password columns on the Sheet.\n\n'
        'Prepare: phone (login), password ≥ 6 chars, shop name, pos mode retail/restaurant, trial days (empty = default), menu prefixes (empty = d, full menu = ALL), WhatsApp To (empty = login phone, group = xxx@g.us).\n\n'
        'Steps:\n'
        '1) Merchants → Create. Writes Users, trial seat, WA target.\n'
        '2) If Reminder send is off, give the password verbally/SMS.\n'
        '3) Merchant App first login → device is usually pending.\n'
        '4) Devices → Approve or Enable (unlock + approve).\n'
        '5) Merchant taps login / check unlock again. Without step 4 they cannot enter.\n\n'
        'FAQ:\n'
        '• Phone exists → reset password / edit / resume, do not create again.\n'
        '• 00109 password too short · 00116 bad phone.\n'
        '• Create failed → check Server logs, 5.0 Web App + secret; not the 4.0 sheet.\n'
        '• Stuck pending → device not approved.\n'
        '• Lock 00123/00127 → Unlock login, then merchant checks unlock.\n'
        '• Tiny menu → empty prefixes mean d; set ALL or d+j1 then push Sheet.\n'
        '• 01006 → onboard / recharge / unlock / approve / menu / reports are admin-only.',
  ),
  ManualChapter(
    id: 'devices',
    title: '4. Devices',
    body: 'First login = pending until approved.\n'
        'Enable (unlock + approve) handles pending/locked. Enable machine only flips disabled → approved.\n'
        'Raise device quota before approving extra machines. After you enter the phone, devices load automatically: one is selected, several need a tap, then submit. Optional actions can use Account seat.',
  ),
  ManualChapter(
    id: 'billing',
    title: '5. Billing',
    body: 'Seats live on Devices (expiry, plan).\n'
        'Recharge, expiring list, adjust expiry (no charge), billing config, recharge log are under Billing.\n'
        'Recharge is month or year: default 6 months / 1 year with list prices. Edit only if you need a different amount or duration.\n'
        'Devices load automatically for the whole shop (all accounts / machines). Check some or Select all.\n'
        'After expiry + grace, getMenu / upload ledger return 01001.',
  ),
  ManualChapter(
    id: 'menu',
    title: '6. Menu',
    body:         'Source of truth is Server PG. Empty DB auto-seeds the same 4.0 catalog (general / stay / bus / drinks / Sichuan / Thai…).\n'
        'Add a big category on Categories (letter auto if empty; x is FX). Then Bulk add: pick category, paste “name price” or upload csv/tsv. Codes are assigned by the server.\n'
        'Always Sync to Sheet afterwards. Merchant App still reads Sheet only.\n'
        'Images can wait: on Ubuntu multi-select already-numbered files (default ≤200KB), filename = item code. Do not use the 4.0 Drive folder.',
  ),
  ManualChapter(
    id: 'whatsapp',
    title: '7. WhatsApp',
    body: 'Reuse the live bridge. Do not logout. Do not patch the 4.0 report scheduler.\n'
        '“Reminder send” is off by default. Turn it on only when 5.0 should really send. 2.0/4.0 reports stay untouched.\n'
        'Each shop subscribes under Merchants → Recipient/subscribe (expiry / recharge / security / onboard / daily / monthly). All default off. Daily/monthly are super-only.\n'
        'Live shared bridge is super’s session only. Do not logout. Do not scan QR to replace super.\n'
        'Daily/monthly are sent by 5.0 Server (default 23:00 Asia/Vientiane). Send-now requires a shopKey; empty = all is forbidden.\n'
        'Test send goes to the number you type. If it maps to a shop, that shop’s subscription for the kind applies.',
  ),
  ManualChapter(
    id: 'reports',
    title: '8. Reports & settlement',
    body: 'Daily/monthly, sales/expense/FX summaries and details, FX rates: Reports. CSV / Excel export.\n'
        'Settlement: open obligations are not purged with the month. Closed rows can be opened.\n'
        'Admin shop stock buy/sell is under Cashbook: purchase with cost/price/product id; sell uses default price (edit only if needed), single or multi. Books live on the Server; only super can see summary/list.',
  ),
  ManualChapter(
    id: 'system',
    title: '9. System',
    body: 'Language: UI / receipt sample / menu labels, this device only.\n'
        'Printer: same as 4.0 — scan P9 built-in / network :9100 / USB / Bluetooth / BLE, tap and confirm paper width. Store printers stay in the merchant App.\n'
        'Sync status: Sheet ingest. Updates: 5.0 Drive folder from Server env, not GS.\n'
        'Manual: this handbook, follows UI language.',
  ),
  ManualChapter(
    id: 'dont',
    title: '10. Do not',
    body: '• Do not write Sheet via /admin/action; use /ops/* only.\n'
        '• Do not point merchant App at the Server; no onboard/approve/recharge in POS (01006).\n'
        '• Do not hand-edit Users password columns.\n'
        '• Do not use Sheet menus for onboard/recharge/unlock.\n'
        '• Do not open 5.0 test merchants on the live 4.0 sheet.\n'
        '• Do not logout the live WA bridge to “fix” WhatsApp.\n'
        '• Onboard ≠ device approve.\n'
        '• Empty prefixes are not full menu; full menu must be ALL.',
  ),
];

const _lo = <ManualChapter>[
  ManualChapter(
    id: 'overview',
    title: '1. ນີ້ແມ່ນຫຍັງ',
    body: 'ນີ້ແມ່ນ Lukice POS 5.0 ສຳລັບທີມງານພາຍໃນເທົ່ານັ້ນ.\n'
        'ຜູ້ບໍລິຫານ + Server ແລ່ນຄົນດຽວໄດ້; ແອັບຮ້ານ + Sheet ແລ່ນຄົນດຽວໄດ້. ລະຫັດບໍ່ຜະສົມກັນ.\n'
        'ຜູ້ບໍລິຫານເວົ້າກັບ Server ເທົ່ານັ້ນ. ແອັບຮ້ານເວົ້າກັບ Sheet / GAS ເທົ່ານັ້ນ. ຫ້າມໃສ່ທີ່ຢູ່ Server ໃນແອັບຮ້ານ.\n'
        'ພາສາໜ້າຈໍ: ຈີນ / English / ລາວ. ສະເພາະເຄື່ອງນີ້; ພາສາ POS ຮ້ານບໍ່ປ່ຽນ.',
  ),
  ManualChapter(
    id: 'login',
    title: '2. ເຂົ້າສູ່ລະບົບ',
    body: 'ເປີດແລ້ວລັອກອິນໄດ້ເລີຍ ບໍ່ຕ້ອງໃສ່ທີ່ຢູ່ເຊີບເວີ (ຕິດໃນຊຸດຕິດຕັ້ງແລ້ວ).\n'
        'ເບີຊູເປີຢູ່ໃນໃບມອບວຽກ. ພະນັກງານຖືກສ້າງຢູ່ໃນ “ຜູ້ດູແລ”.\n'
        'ຖ້າເຂົ້າບໍ່ໄດ້: ກວດວ່າເຊື່ອມ :8090 ໄດ້ບໍ່, ຫຼື ພະນັກງານຖືກສ້າງແລ້ວບໍ່.',
  ),
  ManualChapter(
    id: 'merchants',
    title: '3. ເປີດບັນຊີ ແລະ ຮ້ານ',
    body: 'ຜູ້ບໍລິຫານປ່ຽນຮ້ານ → Server ບັນທຶກ → Sheet ອັບເດດທັນທີ. ຫ້າມແກ້ຖັນລະຫັດໃນ Sheet ດ້ວຍມື.\n\n'
        'ກຽມ: ເບີໂທ (ລັອກອິນ), ລະຫັດ ≥ 6 ຕົວ, ຊື່ຮ້ານ, ໂໝດ retail/restaurant, ວັນທົດລອງ (ວ່າງ = ຄ່າເລີ່ມ), ສິດເມນູ (ວ່າງ = d, ທັງໝົດ = ALL), ເບີຮັບ WA (ວ່າງ = ເບີລັອກອິນ, ກຸ່ມ = xxx@g.us).\n\n'
        'ຂັ້ນຕອນ:\n'
        '1) ຮ້ານ → ສ້າງຮ້ານໃໝ່.\n'
        '2) ຖ້າປິດສົ່ງເຕືອນ ໃຫ້ລະຫັດດ້ວຍປາກ/SMS.\n'
        '3) ແອັບຮ້ານລັອກອິນຄັ້ງທຳອິດ → ເຄື່ອງມັກ pending.\n'
        '4) ອຸປະກອນ → ອະນຸມັດ ຫຼື ເປີດ (ປົດລັອກ+ອະນຸມັດ).\n'
        '5) ເຈົ້າຂອງຮ້ານກົດລັອກອິນ / ກວດປົດລັອກອີກ. ບໍ່ມີຂັ້ນ 4 ເຂົ້າບໍ່ໄດ້.\n\n'
        'ຄຳຖາມ:\n'
        '• ເບີມີແລ້ວ → ປ່ຽນລະຫັດ/ແກ້ຂໍ້ມູນ/ເປີດຄືນ ຢ່າສ້າງຊ້ຳ.\n'
        '• 00109 ລະຫັດສັ້ນ · 00116 ເບີບໍ່ຖືກ.\n'
        '• ສ້າງບໍ່ສຳເລັດ → ເບິ່ງລັອກ Server, Web App 5.0 ແລະ secret; ຢ່າໃຊ້ຕາຕະລາງ 4.0.\n'
        '• ຄ້າງ pending → ຍັງບໍ່ອະນຸມັດເຄື່ອງ.\n'
        '• ລັອກ 00123/00127 → ປົດລັອກເຂົ້າສູ່ລະບົບ ແລ້ວໃຫ້ຮ້ານກວດ.\n'
        '• ເມນູນ້ອຍ → prefixes ວ່າງ = d; ຕັ້ງ ALL ຫຼື d+j1 ແລ້ວຕ້ອງຊິງ Sheet.\n'
        '• 01006 → ເປີດບັນຊີ/ເຕີມເງິນ/ປົດລັອກ/ອະນຸມັດ/ເມນູ/ລາຍງານ ໃຊ້ແຕ່ຜູ້ບໍລິຫານ.',
  ),
  ManualChapter(
    id: 'devices',
    title: '4. ອຸປະກອນ',
    body: 'ລັອກອິນຄັ້ງທຳອິດ = pending ຈົນອະນຸມັດ.\n'
        'ເປີດ (ປົດລັອກ+ອະນຸມັດ) ສຳລັບ pending/ຖືກລັອກ. ເປີດເຄື່ອງ ພຽງປ່ຽນ disabled → approved.\n'
        'ເພີ່ມໂຄຕ້າກ່ອນອະນຸມັດເຄື່ອງເພີ່ມ. ໃສ່ເບີແລ້ວຈະດຶງອຸປະກອນອັດຕະໂນມັດ: ໜຶ່ງເຄື່ອງເລືອກໃຫ້, ຫຼາຍເຄື່ອງຕ້ອງແຕະເລືອກ.',
  ),
  ManualChapter(
    id: 'billing',
    title: '5. ສະມາຊິກ',
    body: 'ບ່ອນນັ່ງຢູ່ໃນ Devices (ວັນໝົດ, ແຜນ).\n'
        'ເຕີມເງິນ, ລາຍຊື່ໃກ້ໝົດ, ແກ້ວັນໝົດ (ບໍ່ເກັບເງິນ), ຕົວກໍານົດ, ປະຫວັດເຕີມເງິນ ຢູ່ໃນ “ສະມາຊິກ”.\n'
        'ເຕີມເງິນເລືອກເດືອນ ຫຼື ປີ: ຄ່າເລີ່ມ 6 ເດືອນ / 1 ປີ ພ້ອມລາຄາ. ປ່ຽນເອງເມື່ອຈຳເປັນ.\n'
        'ອຸປະກອນດຶງອັດຕະໂນມັດ: ຫຼາຍບັນຊີ/ຫຼາຍເຄື່ອງ ໝາຍເລືອກ ຫຼື ເລືອກທັງໝົດ.\n'
        'ໝົດອາຍຸ + ປະລານ ແລ້ວ getMenu / ອັບໂຫຼດລາຍການ ຈະໄດ້ 01001.',
  ),
  ManualChapter(
    id: 'menu',
    title: '6. ເມນູ',
    body:         'ແຫຼ່ງຈິງຢູ່ PG. ຖ້າວ່າງ ຈະຖອກເມນູດຽວກັບ 4.0 ອັດຕະໂນມັດ. ແກ້ໝວດ/ສິນຄ້າ/ຮູບ ແລ້ວ “ຊິງໄປ Sheet”.\n'
        'ເພີ່ມໝວດໃຫຍ່ໃນໜ້າໝວດ (ຫວ່າງ = ຕົວອັກສອນອັດຕະໂນມັດ). ຈາກນັ້ນເພີ່ມສິນຄ້າ: ວາງ “ຊື່ ລາຄາ” ຫຼື ອັບ csv. ເລກສິນຄ້າອອກໂດຍເຊີບເວີ.\n'
        'ແອັບຮ້ານຍັງອ່ານ Sheet. ຖ້າບໍ່ຊິງ ຮ້ານຈະບໍ່ເຫັນເມນູໃໝ່.\n'
        'ຮູບຈະເຮັດພາຍຫຼັງໄດ້: ເລືອກຫຼາຍໄຟລ໌ຕາມເລກ (≤200KB). ຢ່າໃຊ້ໂຟນເດີ Drive ຂອງ 4.0.',
  ),
  ManualChapter(
    id: 'whatsapp',
    title: '7. WhatsApp',
    body: 'ໃຊ້ຂົວປະຈຸບັນ. ຫ້າມ logout. ຫ້າມແກ້ຕາຕະລາງລາຍງານ 4.0.\n'
        '“ສົ່ງເຕືອນ” ປິດເປັນຄ່າເລີ່ມ; ເປີດເມື່ອ 5.0 ຄວນສົ່ງຈິງ. ລາຍງານ 2.0/4.0 ບໍ່ປ່ຽນ.\n'
        'ແຕ່ລະຮ້ານສະໝັກ 6 ປະເພດຢູ່ໜ້າຮ້ານ. ຄ່າເລີ່ມປິດ. ລາຍງານວັນ/ເດືອນ ສະເພາະຊູເປີ.\n'
        'ຂົວຮ່ວມມີ WA ພຽງອັນດຽວ (ຊູເປີ). ຫ້າມ logout. ຫ້າມສະແກນແທນຊູເປີ.\n'
        'ລາຍງານວັນ/ເດືອນສົ່ງໂດຍ Server 5.0. ສົ່ງດຽວນີ້ຕ້ອງເລືອກຮ້ານ.\n'
        'ທົດສອບສົ່ງໄປເບີທີ່ໃສ່; ຖ້າຕິດຮ້ານ ຈະຕາມປະເພດທີ່ສະໝັກ.',
  ),
  ManualChapter(
    id: 'reports',
    title: '8. ລາຍງານ ແລະ ຊຳລະ',
    body: 'ລາຍງານວັນ/ເດືອນ, ສະຫຼຸບ/ລາຍລະອຽດ ຂາຍ-ຈ່າຍ-ແລກປ່ຽນ, ອັດຕາ: ຢູ່ “ລາຍງານ”. ສົ່ງອອກ CSV / Excel.\n'
        'ຊຳລະ: ພັນທະທີ່ຍັງບໍ່ປິດ ບໍ່ຖືກລຶບຕາມເດືອນ.\n'
        'ຮ້ານ Admin: ນຳເຂົ້າ (ຕົ້ນທຶນ/ລາຄາ/ລະຫັດສິນຄ້າ) ແລະ ຂາຍລາຄາເລີ່ມ (ແກ້ຖ້າຕ້ອງການ) ຢູ່ “ລາຍຮັບ-ຈ່າຍ”. ບັນຊີຢູ່ Server; ສະເພາະ super ເຫັນສະຫຼຸບ/ລາຍການ.',
  ),
  ManualChapter(
    id: 'system',
    title: '9. ລະບົບ',
    body: 'ພາສາ: ໜ້າຈໍ / ໃບບິນຕົວຢ່າງ / ເມນູ — ສະເພາະເຄື່ອງນີ້.\n'
        'ເຄື່ອງພິມ: ຄົ້ນຫາແບບ 4.0 (P9 / ເຄືອຂ່າຍ :9100 / USB / ບລູທູດ / BLE) ແລ້ວເລືອກຢືນຢັນ. ເຄື່ອງພິມຮ້ານຢູ່ໃນແອັບຮ້ານ.\n'
        'ສະຖານະຊິງ: ingest Sheet. ອັບເດດ: ໂຟນເດີ Drive 5.0 ຈາກ Server ບໍ່ອ່ານ GS.\n'
        'ຄູ່ມື: ໜ້ານີ້, ຕາມພາສາໜ້າຈໍ.',
  ),
  ManualChapter(
    id: 'dont',
    title: '10. ສິ່ງທີ່ຢ່າເຮັດ',
    body: '• ຢ່າຂຽນ Sheet ຜ່ານ /admin/action; ໃຊ້ /ops/* ເທົ່ານັ້ນ.\n'
        '• ຢ່າໃຫ້ແອັບຮ້ານຕີ Server; ຢ່າເປີດບັນຊີ/ອະນຸມັດ/ເຕີມເງິນໃນ POS (01006).\n'
        '• ຢ່າແກ້ຖັນລະຫັດ Users ດ້ວຍມື.\n'
        '• ຢ່າໃຊ້ເມນູຕາຕະລາງເພື່ອເປີດບັນຊີ/ເຕີມເງິນ/ປົດລັອກ.\n'
        '• ຢ່າເປີດຮ້ານທົດສອບ 5.0 ເທິງຕາຕະລາງ 4.0 ສົດ.\n'
        '• ຢ່າ logout ຂົວ WA ເພື່ອ “ແກ້” WhatsApp.\n'
        '• ເປີດບັນຊີ ≠ ອະນຸມັດເຄື່ອງ.\n'
        '• prefixes ວ່າງບໍ່ແມ່ນເມນູທັງໝົດ; ທັງໝົດຕ້ອງຂຽນ ALL.',
  ),
];
