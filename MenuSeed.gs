/**
 * Menu seed — flat editable rows: group / category / name / price / code.
 * Prices are plain LAK numbers (no currency symbol). App/UI displays ₭.
 * Synced from live Menu sheet 2026-08-07 (spreadsheet 1WCWwDtUL2ml2wHSadTnTZocWWR3mJirs90eF5MgJCc0).
 * Admin a2* names keep 中文 / ລາວ bilingual overlay.
 *
 * 无定时器。仅：setupLukicePos 空表灌种，或编辑器手动 seedMenuFromPosSystem /
 * syncBeveragesMenu / syncSichuanMenu / syncThaiMenu / syncAdminServicesMenu。
 */
const POS_SYSTEM_MENU_SEED = [
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",name:"zh:其他收入|en:Other income|lo:ລາຍຮັບອື່ນ|th:รายได้อื่น",price:"10000",code:"a1000001",note:"",imageUrl:"",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a1",version:"32",updatedAt:"2026-08-07T14:31:27+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",name:"zh:汽油|en:Gasoline|lo:ນ້ຳມັນເບນຊິນ|th:น้ำมันเบนซิน",price:"100000",code:"a1000002",note:"",imageUrl:"",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a1",version:"24",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",name:"zh:维修|en:Repair|lo:ການສ້ອມແປງ|th:ซ่อมแซม",price:"10000",code:"a1000003",note:"",imageUrl:"",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a1",version:"36",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",name:"zh:二手销售|en:Second hand sales|lo:ຂາຍມືສອງ|th:ขายมือสอง",price:"1000000",code:"a1000004",note:"",imageUrl:"",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a1",version:"35",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:修改账户密码|en:Change account password|lo:ປ່ຽນລະຫັດຜ່ານບັນຊີ|th:เปลี่ยนรหัสผ่านบัญชี",price:"100000",code:"a2000001",note:"admin",imageUrl:"",sortOrder:"1",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:解锁账户密码|en:Unlock account password|lo:ປົດລັອກລະຫັດຜ່ານບັນຊີ|th:ปลดล็อครหัสผ่านบัญชี",price:"100000",code:"a2000002",note:"admin",imageUrl:"",sortOrder:"2",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:换设备|en:Change device|lo:ປ່ຽນອຸປະກອນ|th:เปลี่ยนอุปกรณ์",price:"100000",code:"a2000003",note:"admin",imageUrl:"",sortOrder:"3",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:多设备使用|en:Multi-device use|lo:ໃຊ້ຫຼາຍອຸປະກອນ|th:ใช้อุปกรณ์หลายเครื่อง",price:"100000",code:"a2000004",note:"admin",imageUrl:"",sortOrder:"4",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:无线财务报表|en:Wireless finance report|lo:ລາຍງານການເງິນໄຮ້ສາຍ|th:รายงานการเงินไร้สาย",price:"100000",code:"a2000005",note:"admin",imageUrl:"",sortOrder:"5",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:月租|en:Monthly rent|lo:ຄ່າເຊົ່າລາຍເດືອນ|th:ค่าเช่ารายเดือน",price:"100000",code:"a2000006",note:"admin",imageUrl:"",sortOrder:"6",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:年租|en:Yearly rent|lo:ຄ່າເຊົ່າລາຍປີ|th:ค่าเช่ารายปี",price:"100000",code:"a2000007",note:"admin",imageUrl:"",sortOrder:"7",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:P8 设备|en:P8 device|lo:ອຸປະກອນ P8|th:อุปกรณ์ P8",price:"100000",code:"a2000008",note:"admin",imageUrl:"https://drive.google.com/uc?export=view&id=1418UzqIuwReKJvURbgdhEQ4GY4V25CrO",sortOrder:"8",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T14:44:41+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:P10 设备|en:P10 device|lo:ອຸປະກອນ P10|th:อุปกรณ์ P10",price:"100000",code:"a2000009",note:"admin",imageUrl:"https://drive.google.com/uc?export=view&id=1418UzqIuwReKJvURbgdhEQ4GY4V25CrO",sortOrder:"9",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"36",updatedAt:"2026-08-07T14:45:38+07:00"},
  {group:"zh:综合|en:General|lo:ທົ່ວໄປ|th:ทั่วไป",category:"zh:管理服务|en:Admin|lo:ບໍລິການຜູ້ດູແລ|th:บริการแอดมิน",name:"zh:安装费|en:Installation fee|lo:ຄ່າຕິດຕັ້ງ|th:ค่าติดตั้ง",price:"100000",code:"a2000010",note:"admin",imageUrl:"",sortOrder:"10",active:"TRUE",deleted:"FALSE",groupCode:"a",categoryCode:"a2",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:住宿|en:Accommodation|lo:ທີ່ພັກ|th:ที่พัก",category:"zh:住宿|en:Accommodation|lo:ທີ່ພັກ|th:ที่พัก",name:"zh:双人房山景|en:Double Room Mountain view|lo:ຫ້ອງຄູ່ມຸມພູ|th:ห้องคู่วิวภูเขา",price:"350000",code:"b1000001",note:"1 night",imageUrl:"https://drive.google.com/uc?export=view&id=1TznSMOwgvypGH_VfNPKOCqlFQjvOJ3ce",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"b",categoryCode:"b1",version:"26",updatedAt:"2026-08-07T14:16:08+07:00"},
  {group:"zh:住宿|en:Accommodation|lo:ທີ່ພັກ|th:ที่พัก",category:"zh:住宿|en:Accommodation|lo:ທີ່ພັກ|th:ที่พัก",name:"zh:双人房|en:Double room|lo:ຫ້ອງຄູ່|th:ห้องคู่",price:"250000",code:"b1000002",note:"1 night",imageUrl:"https://drive.google.com/uc?export=view&id=16o_MweVdCiZIeMkWk-sa3HXW6XexARAp",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"b",categoryCode:"b1",version:"27",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:住宿|en:Accommodation|lo:ທີ່ພັກ|th:ที่พัก",category:"zh:住宿|en:Accommodation|lo:ທີ່ພັກ|th:ที่พัก",name:"zh:双床房|en:Twin room|lo:ຫ້ອງຕຽງຄູ່|th:ห้องเตียงคู่",price:"350000",code:"b1000003",note:"1 night",imageUrl:"https://drive.google.com/uc?export=view&id=1fJJNv8pvWnK-Dc9w6m9wqNYKcdioSUR5",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"b",categoryCode:"b1",version:"28",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",category:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",name:"zh:全日攀岩一日游|en:Full day tour Rock climbing|lo:ທົວປີນผາໝົດມື້|th:ทัวร์ปีนผาทั้งวัน",price:"1000000",code:"c1000001",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1HpPbntiNkG8G8Nz0n7mkHAw1VBGJyxKd",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"c",categoryCode:"c1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",category:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",name:"zh:全日旅游服务|en:Full day tour service|lo:ບໍລິການທົວໝົດມື້|th:บริการทัวร์ทั้งวัน",price:"430000",code:"c1000002",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1vW3-qg62lZ78mZWBv6UqFN4NoVf8mVxn",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"c",categoryCode:"c1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",category:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",name:"zh:半日攀岩游|en:Half day tour Rock climbing|lo:ທົວປີນผາครึ่งມື້|th:ทัวร์ปีนผาครึ่งวัน",price:"750000",code:"c1000003",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1Yyzm0NyDh6iNoiP_DyMFA7dUulZmQfKb",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"c",categoryCode:"c1",version:"31",updatedAt:"2026-08-07T14:18:14+07:00"},
  {group:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",category:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",name:"zh:半日旅游服务|en:Half day tour service|lo:ບໍລິການທົວครึ่งມື້|th:บริการทัวร์ครึ่งวัน",price:"400000",code:"c1000004",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1vW3-qg62lZ78mZWBv6UqFN4NoVf8mVxn",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"c",categoryCode:"c1",version:"34",updatedAt:"2026-08-07T14:40:58+07:00"},
  {group:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",category:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",name:"zh:皮划艇|en:Kayaking|lo:ພາຍເຄຍັກ|th:พายเรือคายัค",price:"100000",code:"c1000005",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1FIaD1ilXvay9sgcvBaULiM9tlqRyUMIs",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"c",categoryCode:"c1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",category:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",name:"zh:河上漂流圈|en:River Tubing|lo:ລອຍທໍ່ນ້ຳ|th:ล่องแก่งยาง",price:"130000",code:"c1000006",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1VZMm3Cq791okC09Nqiorrah09R7nOKs_",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"c",categoryCode:"c1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",category:"zh:活动|en:Activities|lo:ກິດຈະກຳ|th:กิจกรรม",name:"zh:高空滑索|en:Zipline|lo:ສະລາຍສາຍ|th:ซิปไลน์",price:"300000",code:"c1000007",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1cJk_D6sF4SYRc8s0w_M804ufc6sovwbS",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"c",categoryCode:"c1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:包车 VV–万象|en:Private van VV–VTE|lo:ວານເອກຊະຊົນ VV-VTE|th:รถตู้ส่วนตัว VV-VTE",price:"1700000",code:"d1000001",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"21",updatedAt:"2026-08-07T14:17:40+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:班车往琅勃拉邦|en:Shuttle bus to Luang Prabang|lo:ລົດຕູ້ໄປຫຼວງພະບາງ|th:รถตู้ไปหลวงพระบาง",price:"350000",code:"d1000002",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1KRsIhvGDcwacEGnjqCvukeKTnMWPbsc1",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–河内卧铺大巴|en:VV–Hanoi Sleeping bus|lo:ລົດນອນ VV-ຮ່າໂນ້ຍ|th:รถนอน VV-ฮานอย",price:"1000000",code:"d1000003",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"22",updatedAt:"2026-08-07T14:17:43+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–沙湾拿吉卧铺大巴|en:VV–Savannakhet Sleeping bus|lo:ລົດນອນ VV-ສະຫວັນນະເຂດ|th:รถนอน VV-สะหวันนะเขต",price:"550000",code:"d1000004",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"23",updatedAt:"2026-08-07T14:17:44+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–泰寮友谊桥|en:VV–Thai Bridge|lo:VV-ຂົວໄທ|th:VV-สะพานไทย",price:"250000",code:"d1000005",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"23",updatedAt:"2026-08-07T14:17:45+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–四千美岛卧铺大巴|en:VV–4000 Islands Sleeping bus|lo:ລົດນອນ VV-4000 ເກາະ|th:รถนอน VV-4000 เกาะ",price:"880000",code:"d1000006",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"24",updatedAt:"2026-08-07T14:17:46+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–曼谷|en:VV–Bangkok|lo:VV-ກຸງເທพ|th:VV-กรุงเทพ",price:"1000000",code:"d1000007",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"25",updatedAt:"2026-08-07T14:17:47+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–清迈|en:VV–Chiang Mai|lo:VV-ຊຽງໃໝ່|th:VV-เชียงใหม่",price:"1200000",code:"d1000008",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"25",updatedAt:"2026-08-07T14:17:49+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–岘港卧铺大巴|en:VV–Danang Sleeping bus|lo:ລົດນອນ VV-ດານັງ|th:รถนอน VV-ดานัง",price:"1150000",code:"d1000009",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"25",updatedAt:"2026-08-07T14:17:48+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–顺化卧铺大巴|en:VV–Hue Sleeping bus|lo:ລົດນອນ VV-ເຮ|th:รถนอน VV-เว้",price:"1000000",code:"d1000010",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"26",updatedAt:"2026-08-07T14:17:50+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–廊开|en:VV–Nong Khai|lo:VV-ໜອງຄາຍ|th:VV-หนองคาย",price:"300000",code:"d1000011",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–巴色卧铺大巴|en:VV–Pakse Sleeping bus|lo:ລົດນອນ VV-ປາກເຊ|th:รถนอน VV-ปากเซ",price:"550000",code:"d1000012",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"27",updatedAt:"2026-08-07T14:17:53+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–芭堤雅|en:VV–Pattaya|lo:VV-ພັດທະຍາ|th:VV-พัทยา",price:"1200000",code:"d1000013",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"1",updatedAt:"2026-08-07T07:11:55+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–金边卧铺大巴|en:VV–Phnom Penh Sleeping bus|lo:ລົດນອນ VV-ພະນົມເປັນ|th:รถนอน VV-พนมเปญ",price:"1550000",code:"d1000014",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"27",updatedAt:"2026-08-07T14:17:53+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–暹粒卧铺大巴|en:VV–Siem Reap Sleeping bus|lo:ລົດນອນ VV-ເສຍມເຣັບ|th:รถนอน VV-เสียมเรียบ",price:"1550000",code:"d1000015",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"28",updatedAt:"2026-08-07T14:17:55+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–他曲卧铺大巴|en:VV–Thakhek Sleeping bus|lo:ລົດນອນ VV-ທ່າແຂກ|th:รถนอน VV-ท่าแขก",price:"550000",code:"d1000016",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"28",updatedAt:"2026-08-07T14:17:55+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–乌隆|en:VV–Udon Thani|lo:VV-ອຸດອນທານີ|th:VV-อุดรธานี",price:"330000",code:"d1000017",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"28",updatedAt:"2026-08-07T14:17:55+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–万象|en:VV–VTE|lo:VV-ວຽງຈັນ|th:VV-เวียงจันทน์",price:"230000",code:"d1000018",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"29",updatedAt:"2026-08-07T14:17:57+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–荣市卧铺大巴|en:VV–Vinh Sleeping bus|lo:ລົດນອນ VV-ວິນ|th:รถนอน VV-วินห์",price:"1000000",code:"d1000019",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"29",updatedAt:"2026-08-07T14:17:58+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:万象班车 16:00|en:Bus to Vientiane 16:00|lo:ລົດໄປວຽງຈັນ 16:00|th:รถไปเวียงจันทน์ 16:00",price:"300000",code:"d1000020",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"30",updatedAt:"2026-08-07T14:17:59+07:00"},
  {group:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",category:"zh:大巴|en:BUS|lo:ລົດເມ|th:รถบัส",name:"zh:VV–他曲 VIP 大巴|en:VV–Thakhek VIP BUS|lo:ລົດ VIP VV-ທ່າແຂກ|th:รถ VIP VV-ท่าแขก",price:"450000",code:"d1000021",note:"Keep cash with you! (theft risk)",imageUrl:"https://drive.google.com/uc?export=view&id=1mFSVYDKiyUwWHWCzPANQ6KXp-fJthyZf",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"d",categoryCode:"d1",version:"30",updatedAt:"2026-08-07T14:18:00+07:00"},
  {group:"zh:热气球与滑翔伞|en:Balloon & Paragliding|lo:ປູມແລະຮ່ມຊິ້ງ|th:บอลลูนและพาราไกลด์",category:"zh:热气球与滑翔伞|en:Balloon & Paragliding|lo:ປູມແລະຮ່ມຊິ້ງ|th:บอลลูนและพาราไกลด์",name:"zh:热气球（含保险）|en:Hot air balloon (insurance included)|lo:ປູມລອຍຟ້າ (ມີປະກັນ)|th:บอลลูน (รวมประกัน)",price:"2300000",code:"e1000001",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1lO9ktugAkA3JZ5LrQ7L6s1vSQZyyeV4k",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"e",categoryCode:"e1",version:"17",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:热气球与滑翔伞|en:Balloon & Paragliding|lo:ປູມແລະຮ່ມຊິ້ງ|th:บอลลูนและพาราไกลด์",category:"zh:热气球与滑翔伞|en:Balloon & Paragliding|lo:ປູມແລະຮ່ມຊິ້ງ|th:บอลลูนและพาราไกลด์",name:"zh:滑翔伞（含保险）|en:Paragliding (insurance included)|lo:ຮ່ມຊິ້ງ (ມີປະກັນ)|th:พาราไกลด์ (รวมประกัน)",price:"2300000",code:"e1000002",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1N6pIP8Hl9CLKFCQrY5q2vw9jNflqLrR4",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"e",categoryCode:"e1",version:"16",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:越野车|en:Buggy|lo:ລົດບັກກີ|th:บักกี้",category:"zh:越野车|en:Buggy|lo:ລົດບັກກີ|th:บักกี้",name:"zh:越野车 2 座 1 小时|en:Buggy 2 seats 1 hour|lo:ບັກກີ 2 ບ່ອນນັ່ງ 1 ຊົ່ວໂມງ|th:บักกี้ 2 ที่นั่ง 1 ชม.",price:"500000",code:"f1000001",note:"1 buggy",imageUrl:"https://drive.google.com/uc?export=view&id=1hdyhiNM8pMNN1KM327bSdFheHgHTb4Q0",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"f",categoryCode:"f1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:越野车|en:Buggy|lo:ລົດບັກກີ|th:บักกี้",category:"zh:越野车|en:Buggy|lo:ລົດບັກກີ|th:บักกี้",name:"zh:越野车 2 座 2 小时|en:Buggy 2 seats 2 hours|lo:ບັກກີ 2 ບ່ອນນັ່ງ 2 ຊົ່ວໂມງ|th:บักกี้ 2 ที่นั่ง 2 ชม.",price:"600000",code:"f1000002",note:"1 buggy",imageUrl:"https://drive.google.com/uc?export=view&id=15ydcrwijHJD19e0jB0sOPpQf_YK_XY74",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"f",categoryCode:"f1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:越野车|en:Buggy|lo:ລົດບັກກີ|th:บักกี้",category:"zh:越野车|en:Buggy|lo:ລົດບັກກີ|th:บักกี้",name:"zh:越野车 4 座 1 小时|en:Buggy 4 seats 1 hour|lo:ບັກກີ 4 ບ່ອນນັ່ງ 1 ຊົ່ວໂມງ|th:บักกี้ 4 ที่นั่ง 1 ชม.",price:"700000",code:"f1000003",note:"1 buggy",imageUrl:"https://drive.google.com/uc?export=view&id=1hj2YxriDO7XVIcJ_4Ssw8pRal4Zyr74x",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"f",categoryCode:"f1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:越野车|en:Buggy|lo:ລົດບັກກີ|th:บักกี้",category:"zh:越野车|en:Buggy|lo:ລົດບັກກີ|th:บักกี้",name:"zh:越野车 4 座 2 小时|en:Buggy 4 seats 2 hours|lo:ບັກກີ 4 ບ່ອນນັ່ງ 2 ຊົ່ວໂມງ|th:บักกี้ 4 ที่นั่ง 2 ชม.",price:"850000",code:"f1000004",note:"1 buggy",imageUrl:"https://drive.google.com/uc?export=view&id=1dvyAoY3BwS_i4HlbtuSgUSTpoCgxj-P6",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"f",categoryCode:"f1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:6 小时加急|en:6-hour Rush|lo:ດ່ວນ 6 ຊົ່ວໂມງ|th:ด่วน 6 ชม.",price:"21000",code:"g1000001",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=19hn4MZO9j31zkqWIIVMBEXtlQywlUkR7",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"5",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:精洗|en:Delicate Wash|lo:ຊັກຊຸດລະອຽດ|th:ซักผ้าละเอียด",price:"38000",code:"g1000002",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"11",updatedAt:"2026-08-07T14:17:01+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:精洗 + 6 小时加急|en:Delicate Wash + 6-hour Rush|lo:ຊັກລະອຽດ + ດ່ວນ 6 ຊົ່ວໂມງ|th:ซักละเอียด + ด่วน 6 ชม.",price:"59000",code:"g1000003",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"13",updatedAt:"2026-08-07T14:17:05+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:精洗 + 仅烘干|en:Delicate Wash + Dryer only|lo:ຊັກລະອຽດ + ເຄື່ອງອົບ|th:ซักละเอียด + อบอย่างเดียว",price:"53000",code:"g1000004",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"14",updatedAt:"2026-08-07T14:17:08+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:仅烘干|en:Dryer only|lo:ເຄື່ອງອົບເທົ່ານັ້ນ|th:อบอย่างเดียว",price:"15000",code:"g1000005",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"15",updatedAt:"2026-08-07T14:17:09+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:洗衣服务 1kg|en:Laundry service 1kg|lo:ຊັກລີດ 1 ກິໂລ|th:ซักรีด 1 กก.",price:"30000",code:"g1000006",note:"1kg",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"FALSE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"17",updatedAt:"2026-08-07T14:17:10+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:快洗|en:Quick wash|lo:ຊັກໄວ|th:ซักด่วน",price:"30000",code:"g1000007",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"19",updatedAt:"2026-08-07T14:17:13+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:快洗 + 仅烘干|en:Quick wash + Dryer only|lo:ຊັກໄວ + ເຄື່ອງອົບ|th:ซักด่วน + อบอย่างเดียว",price:"45000",code:"g1000008",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"8",updatedAt:"2026-08-07T14:16:51+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:洗鞋|en:Shoe Washing|lo:ຊັກເກີບ|th:ซักรองเท้า",price:"85000",code:"g1000009",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"9",updatedAt:"2026-08-07T14:16:58+07:00"},
  {group:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",category:"zh:洗衣|en:Laundry|lo:ຊັກລີດ|th:ซักรีด",name:"zh:去渍|en:Stain Removal|lo:ຂັດຮອຍເປື້ອນ|th:ขจัดคราบ",price:"20000",code:"g1000010",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1S2l72QXfRbp7FZfzCv3MbXEv_cipBXxC",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"g",categoryCode:"g1",version:"10",updatedAt:"2026-08-07T14:17:00+07:00"},
  {group:"zh:接送交通|en:Shuttle & Transport|lo:ຂົນສົ່ງ|th:รถรับส่ง",category:"zh:接送交通|en:Shuttle & Transport|lo:ຂົນສົ່ງ|th:รถรับส่ง",name:"zh:租摩托全天|en:Scooter rental all day|lo:ເຊົ່າລົດຈັກ|th:เช่าสกู๊ตเตอร์",price:"180000",code:"h1000001",note:"1 bike",imageUrl:"https://drive.google.com/uc?export=view&id=1LvuHiFOE51X7bJzcZHr8sfOqL3Fsc51G",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"h",categoryCode:"h1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:接送交通|en:Shuttle & Transport|lo:ຂົນສົ່ງ|th:รถรับส่ง",category:"zh:接送交通|en:Shuttle & Transport|lo:ຂົນສົ່ງ|th:รถรับส่ง",name:"zh:万象班车 09/10/12/14 点|en:Shuttle to Vientiane 09/10/12/14|lo:ລົດໄປວຽງຈັນ 09/10/12/14|th:รถตู้ไปเวียงจันทน์ 09/10/12/14",price:"230000",code:"h1000002",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1eQiD4x5p2xIDBvn9nKWp_BTmAKvx_Vjy",sortOrder:"0",active:"FALSE",deleted:"FALSE",groupCode:"h",categoryCode:"h1",version:"20",updatedAt:"2026-08-07T14:17:22+07:00"},
  {group:"zh:接送交通|en:Shuttle & Transport|lo:ຂົນສົ່ງ|th:รถรับส่ง",category:"zh:接送交通|en:Shuttle & Transport|lo:ຂົນສົ່ງ|th:รถรับส่ง",name:"zh:嘟嘟车–火车站|en:Tutu – train station|lo:ຕູຕູ–ສະຖານີລົດໄຟ|th:ตุ๊กตุ๊ก–สถานีรถไฟ",price:"100000",code:"h1000003",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=1XdkVn9JUS9Suc-Hjz-hA_VKRSAOgBOgZ",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"h",categoryCode:"h1",version:"20",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:接送交通|en:Shuttle & Transport|lo:ຂົນສົ່ງ|th:รถรับส่ง",category:"zh:接送交通|en:Shuttle & Transport|lo:ຂົນສົ່ງ|th:รถรับส่ง",name:"zh:嘟嘟车|en:Tutu car|lo:ລົດຕູຕູ|th:รถตุ๊กตุ๊ก",price:"100000",code:"h1000004",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1jwXtkT1TYiw6eJoxaK6tRFSkV5h_yMy_",sortOrder:"0",active:"FALSE",deleted:"FALSE",groupCode:"h",categoryCode:"h1",version:"21",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:火车|en:Train|lo:ລົດໄຟ|th:รถไฟ",category:"zh:火车|en:Train|lo:ລົດໄຟ|th:รถไฟ",name:"zh:VV–琅勃拉邦火车|en:VV – Luang Prabang|lo:VV–ຫຼວງພະບາງ|th:VV–หลวงพระบาง",price:"300000",code:"i1000001",note:"1 person",imageUrl:"https://drive.google.com/uc?export=view&id=18Zmx_vGA_tnBUg32O6M2-hpdmxns6GvQ",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"i",categoryCode:"i1",version:"22",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:百事/可乐/七喜/怡泉|en:Pepsi / Cola / 7UP / Schweppes|lo:ເປັບຊີ / ໂຄລາ / ເຊເວັບ|th:เป๊ปซี่ / โคล่า / เซเว่นอัพ",price:"15000",code:"j1000001",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1Umbq-lPlG4NGtvKd9DE3jhE7qw8BwNbP",sortOrder:"0",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:森美苹果酒|en:Somersby|lo:ຊອມເມີສະບີ|th:ซอมเมอร์สบี้",price:"25000",code:"j1000002",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1VlI49popygePrGKkE9Lx4lbvX3OJhcrF",sortOrder:"1",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:黄/红 Sting|en:Yellow / Red Sting|lo:ສະຕິງເຫຼືອງ / ແດງ|th:สติงเหลือง / แดง",price:"20000",code:"j1000003",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1g5tngh8sCQ0tlX-VKhgO9t1e_x6TkheX",sortOrder:"2",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:烧酒|en:Soju|lo:ໂຊຈູ|th:โซจู",price:"50000",code:"j1000004",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1znzvWdtWUa_CO-WNlAyoDffd2Od6QLim",sortOrder:"3",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:百事大瓶|en:Pepsi (Large Bottle)|lo:ເປັບຊີຂວດໃຫຍ່|th:เป๊ปซี่ขวดใหญ่",price:"40000",code:"j1000005",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1F6J3oL0wrC2JNsRzGe3789SiIkZNatjn",sortOrder:"4",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:百事/七喜玻璃瓶|en:Pepsi / 7UP (Glass Bottle)|lo:ເປັບຊີ / ເຊເວັບແກ້ວ|th:เป๊ปซี่ / เซเว่นอัพขวดแก้ว",price:"15000",code:"j1000006",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1L5jgINdANXPESTd2doYKB2q5-0fYK8D7",sortOrder:"5",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:老挝啤酒（小瓶/小罐）|en:Beer Lao (small / small can)|lo:ເບຍລາວນ້ອຍ|th:เบียร์ลาวเล็ก",price:"20000",code:"j1000007",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1oqO4auJi5nj4jStsbEJ8kXUulJSloS9M",sortOrder:"6",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:老挝啤酒（黑/白/大）|en:Beer Lao Dark / White / big|lo:ເບຍລາວໃຫຍ່|th:เบียร์ลาวใหญ่",price:"30000",code:"j1000008",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=19vmRYvSybch77ZO0fPxlE6bqD2-WaMCt",sortOrder:"7",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:中瓶矿泉水|en:Medium bottled Water|lo:ນ້ຳດື່ມຂວດກາງ|th:น้ำดื่มขวดกลาง",price:"5000",code:"j1000009",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1u0wqdPOb75QUmTBcdsaixS_lgFIkmnlz",sortOrder:"8",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:大桶水|en:Big Water|lo:ນ້ຳດື່ມຂວດໃຫຍ່|th:น้ำดื่มขวดใหญ่",price:"15000",code:"j1000010",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1X-cDNFQ3cZfG-14hqt-RVPaU9Oyz5N1g",sortOrder:"9",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",category:"zh:饮品|en:Beverages|lo:ເຄື່ອງດື່ມ|th:เครื่องดื่ม",name:"zh:Oishi 绿茶|en:Oishi|lo:ໂອອິຊິ|th:โออิชิ",price:"25000",code:"j1000011",note:"",imageUrl:"https://drive.google.com/uc?export=view&id=1n1zzpV4omjrZjp9dEfq1OjsdFEengQZj",sortOrder:"10",active:"TRUE",deleted:"FALSE",groupCode:"j",categoryCode:"j1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:麻婆豆腐|en:Mapo Tofu|lo:ເຕົ້າຮູ່ມ້າພໍ|th:เต้าหู้หมาปอ",price:"45000",code:"k1000001",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1cIlZyXgp-A81maV4Pu_jUwD5NsWbRiaE",sortOrder:"1",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:宫保鸡丁|en:Kung Pao Chicken|lo:ໄກ່ກົງເບົາ|th:ไก่กังเบา",price:"55000",code:"k1000002",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=11v99FPm5_eg_VmkEmCdWEIIP1ZRPlgdg",sortOrder:"2",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:回锅肉|en:Twice-Cooked Pork|lo:ໝູຄືນໝໍ້|th:หมูผัดสองครั้ง",price:"55000",code:"k1000003",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1rjnUvThUrUcvsGDBeJL2ZkAIHboq8uqV",sortOrder:"3",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:鱼香肉丝|en:Fish-Fragrant Shredded Pork|lo:ໝູສາຍກິ່ນປາ|th:หมูเส้นรสปลา",price:"50000",code:"k1000004",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1RnCObaJRSnSVciOh2-VdgmvKDM25yE-F",sortOrder:"4",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:鱼香茄子|en:Fish-Fragrant Eggplant|lo:ໝາກເຂືອກິ່ນປາ|th:มะเขือยาวรสปลา",price:"40000",code:"k1000005",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1oX-IgpehWhekdgPmFddswMSa_xO6f8m7",sortOrder:"5",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:水煮牛肉|en:Boiled Beef in Chili Oil|lo:ຊີ້ນງົວຕົ້ມເຜັດ|th:เนื้อวัวต้มน้ำมันพริก",price:"75000",code:"k1000006",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=17aYdTLsG_echZ3PtUTChOJ0XnF7w8kaA",sortOrder:"6",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:水煮鱼|en:Boiled Fish in Chili Oil|lo:ປາຕົ້ມເຜັດ|th:ปลาต้มน้ำมันพริก",price:"85000",code:"k1000007",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=16_LnEVK_xkvUl6g8wUCdP57tVMfrr9hM",sortOrder:"7",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:辣子鸡|en:Chongqing Spicy Chicken|lo:ໄກ່ພິກເຜັດ|th:ไก่พริกแห้ง",price:"65000",code:"k1000008",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=10OLR7IsrId93pxxtWwc_2HIN8gKwT9qY",sortOrder:"8",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:口水鸡|en:Mouthwatering Chicken|lo:ໄກ່ນ້ຳລາຍ|th:ไก่เย็นน้ำลายไหล",price:"55000",code:"k1000009",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1tF_q-oCYU5JR1bwBjK1hOpHazXyaZhUq",sortOrder:"9",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:夫妻肺片|en:Sliced Beef in Chili Sauce|lo:ຊີ້ນງົວແຊ່ນ້ຳພິກ|th:เนื้อพับชิ้นน้ำพริก",price:"50000",code:"k1000010",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1rRFWG5BqtVQuefcfvkBvL_8o7mJV7lHz",sortOrder:"10",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:担担面|en:Dan Dan Noodles|lo:ເຂົ້າຫມີ່ດານດານ|th:บะหมี่ตันตัน",price:"35000",code:"k1000011",note:"1 bowl",imageUrl:"https://drive.google.com/uc?export=view&id=1HnWPBFfD7_A1rzIOKNl2tO_UhOLJaMan",sortOrder:"11",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:红油抄手|en:Chili Oil Wontons|lo:ກຽວທອດນ້ຳມັນພິກ|th:เกี๊ยวน้ำมันพริก",price:"35000",code:"k1000012",note:"1 bowl",imageUrl:"https://drive.google.com/uc?export=view&id=1tNgilGBPLzv94DBJQYKSmJXM8_4J0YM4",sortOrder:"12",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:酸辣汤|en:Hot & Sour Soup|lo:ຊຸບສົ້ມເຜັດ|th:ซุปเปรี้ยวเผ็ด",price:"30000",code:"k1000013",note:"1 bowl",imageUrl:"https://drive.google.com/uc?export=view&id=1-bL_CiX5VljnTV4vVPHPLPq-oyyik8Kz",sortOrder:"13",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:干煸四季豆|en:Dry-Fried Green Beans|lo:ຖົ່ວຝັກໄຟແຫ້ງ|th:ถั่วฝักยาวผัดแห้ง",price:"35000",code:"k1000014",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1_S2TybrYBIgaeWI0_zRuE0r4fn79NoRY",sortOrder:"14",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:蚂蚁上树|en:Ants Climbing a Tree|lo:ເສັ້ນຈຸ້ນໝູສັບ|th:วุ้นเส้นหมูสับ",price:"40000",code:"k1000015",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1cwE-_iYSMb8lIwuooHuJQeSgu1gb7j8Z",sortOrder:"15",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:蒜泥白肉|en:Garlic Pork Slices|lo:ໝູຂາວກະທຽມ|th:หมูขาวกระเทียม",price:"45000",code:"k1000016",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1qYnJhqIOBwZZ0s1Pkn5FeIV7Mswz9cCe",sortOrder:"16",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:青椒肉丝|en:Pepper Pork Strips|lo:ໝູສາຍພິກຂຽວ|th:หมูเส้นพริกหยวก",price:"45000",code:"k1000017",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1omL96xs_6NUXKsBb12yd8g_ZgX5DxQcL",sortOrder:"17",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:粉蒸排骨|en:Steamed Ribs with Rice Flour|lo:ຊີ້ກົກຫມູນຶ່ງແປ້ງ|th:ซี่โครงนึ่งแป้ง",price:"60000",code:"k1000018",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1ETFIX2DMrxywrnnwU_saSr5pdzAfwtHl",sortOrder:"18",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:毛血旺|en:Mao Xue Wang|lo:ເລືອດໝູຕົ້ມເຜັດ|th:เลือดหมูต้มเผ็ด",price:"70000",code:"k1000019",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1aGbrahz1WEEc6aai1zMoo9B6IcIn7h8E",sortOrder:"19",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  {group:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",category:"zh:川菜|en:Sichuan|lo:ອາຫານສິເສວນ|th:อาหารเสฉวน",name:"zh:白米饭|en:Steamed Rice|lo:ເຂົ້າຈ້າວ|th:ข้าวสวย",price:"10000",code:"k1000020",note:"1 bowl",imageUrl:"https://drive.google.com/uc?export=view&id=13l8qZoUsxm7YYzRlNj0UwH0AZYpkhkyt",sortOrder:"20",active:"TRUE",deleted:"FALSE",groupCode:"k",categoryCode:"k1",version:"1",updatedAt:"2026-08-07T14:32:33+07:00"},
  // Thai (l*) — prices ≈ Vientiane dine-in LAK (Arom Pakse / local Thai restaurants, 2026)
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:泰式炒河粉|en:Pad Thai|lo:ຜັດໄທ|th:ผัดไทย",price:"95000",code:"l1000001",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=12DYW2cTH4EPpglVySmS_YAtVYJ99jdxS",sortOrder:"1",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:打抛猪/鸡|en:Pad Kra Pao|lo:ກະເພົາ|th:ผัดกะเพรา",price:"95000",code:"l1000002",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1_0p0E3-p5y1PuwC8-m8JpeHs9hlWQbLP",sortOrder:"2",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:泰式酱油炒面|en:Pad See Ew|lo:ຜັດຊີອິ້ວ|th:ผัดซีอิ๊ว",price:"95000",code:"l1000003",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1y-KVPUmtNImDj3-bWMOcwKq-Gx6k60pX",sortOrder:"3",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:醉面（辣炒宽面）|en:Drunken Noodles|lo:ຜັດຂີ້ເມົາ|th:ผัดขี้เมา",price:"120000",code:"l1000004",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1phHmTxpV3l-CRBRKxcd901lqRniilLIW",sortOrder:"4",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:泰式炒饭|en:Thai Fried Rice|lo:ເຂົ້າຜັດໄທ|th:ข้าวผัด",price:"95000",code:"l1000005",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1bI2NlbcQL1U31a2E2GhlkMgyG97duWmT",sortOrder:"5",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:冬阴功虾汤|en:Tom Yum Goong|lo:ຕົ້ມຍຳກຸ້ງ|th:ต้มยำกุ้ง",price:"150000",code:"l1000006",note:"1 bowl",imageUrl:"https://drive.google.com/uc?export=view&id=1OTXXOy8pnJ54u8og0TiN7_5WtkdFuyTt",sortOrder:"6",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:椰奶鸡汤|en:Tom Kha Gai|lo:ຕົ້ມຂ່າໄກ່|th:ต้มข่าไก่",price:"120000",code:"l1000007",note:"1 bowl",imageUrl:"https://drive.google.com/uc?export=view&id=1d1B7EKo6XiK-NkWa4P_dLnau__W9Cn5x",sortOrder:"7",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:绿咖喱鸡|en:Green Curry Chicken|lo:ແກງຂຽວຫວານໄກ່|th:แกงเขียวหวานไก่",price:"150000",code:"l1000008",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1m1Q7G26Yvv7MfriJl4DkB7o7jNg1eWeY",sortOrder:"8",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:红咖喱|en:Red Curry|lo:ແກງແດດ|th:แกงเผ็ด",price:"150000",code:"l1000009",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1h6GlGi4ZtPidg0AUn8fUUvil2ObsHT8s",sortOrder:"9",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:马萨曼咖喱|en:Massaman Curry|lo:ແກງມັດສະມັນ|th:แกงมัสมั่น",price:"150000",code:"l1000010",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1Ux0U_WcwRo8cI6TTp5rmMMLISDJ9UEI0",sortOrder:"10",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:帕能咖喱|en:Panang Curry|lo:ພະແນງ|th:พะแนง",price:"120000",code:"l1000011",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1-SMklGmDk3bH-EgmJaB-_6JFYdb-3Lhn",sortOrder:"11",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:青木瓜沙拉|en:Som Tum|lo:ຕຳໝາກຫຸ່ງ|th:ส้มตำ",price:"65000",code:"l1000012",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=14FJ12f57JHXzBnDAS6z7sABRfHXKq3HR",sortOrder:"12",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:泰北猪肉末沙拉|en:Larb Moo|lo:ລາບໝູ|th:ลาบหมู",price:"150000",code:"l1000013",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1dnamtC1hk374BScPK14EnAiRGUOTtnb5",sortOrder:"13",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:腰果鸡丁|en:Cashew Chicken|lo:ໄກ່ຜັດເມັດໝາກມ່ວງຫິມະພານ|th:ไก่ผัดเม็ดมะม่วงหิมพานต์",price:"150000",code:"l1000014",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1-mXue0cK6wJfJ7lgrh2lGYR6xiKXKErs",sortOrder:"14",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:空心菜炒蒜|en:Morning Glory Stir-Fry|lo:ຜັກບົ້ງໄຟແດງ|th:ผัดผักบุ้งไฟแดง",price:"80000",code:"l1000015",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=120MM7sljN_w33anc0RtxL95Kr1H94NJe",sortOrder:"15",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:蒜香炸猪|en:Garlic Fried Pork|lo:ໝູທອດກະທຽມ|th:หมูทอดกระเทียม",price:"120000",code:"l1000016",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1hCVYU4Kh6bvrFCuDGY5UdSDvTwxVhJhP",sortOrder:"16",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:泰式春卷|en:Thai Spring Rolls|lo:ປໍເປີ້ຍໄທ|th:เปาะเปี๊ยะทอด",price:"80000",code:"l1000017",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1ATrUW-IUtFGbjQXNnJ8G-bb462_GJaYp",sortOrder:"17",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:芒果糯米饭|en:Mango Sticky Rice|lo:ເຂົ້າໜຽວໝາກມ່ວງ|th:ข้าวเหนียวมะม่วง",price:"120000",code:"l1000018",note:"1 serve",imageUrl:"https://drive.google.com/uc?export=view&id=1g5D__-1bCpRDN_zHFTkNw9FP4GxU7OhZ",sortOrder:"18",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:泰式奶茶|en:Thai Iced Tea|lo:ຊານົມໄທ|th:ชาไทย",price:"40000",code:"l1000019",note:"1 cup",imageUrl:"https://drive.google.com/uc?export=view&id=1WNOVHsebZjJJxV0EvmnJubcv1j1JQd2Z",sortOrder:"19",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:白米饭|en:Steamed Rice|lo:ເຂົ້າຈ້າວ|th:ข้าวสวย",price:"10000",code:"l1000020",note:"1 bowl",imageUrl:"https://drive.google.com/uc?export=view&id=1EKZyyTUfLL3syIMNIyZUU8MyqURYHn0M",sortOrder:"20",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T18:35:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:海鲜炒河粉|en:Seafood Pad Thai|lo:ຜັດໄທທະເລ|th:ผัดไทยทะเล",price:"120000",code:"l1000021",note:"1 serve",imageUrl:"",sortOrder:"21",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:菠萝炒饭|en:Pineapple Fried Rice|lo:ເຂົ້າຜັດສັບປະລົດ|th:ข้าวผัดสับปะรด",price:"120000",code:"l1000022",note:"1 serve",imageUrl:"",sortOrder:"22",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:蟹肉炒饭|en:Crab Fried Rice|lo:ເຂົ້າຜັດປູ|th:ข้าวผัดปู",price:"150000",code:"l1000023",note:"1 serve",imageUrl:"",sortOrder:"23",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:打抛鱿鱼|en:Basil Squid|lo:ປາມຶກຜັດກະເພົາ|th:ปลาหมึกผัดกะเพรา",price:"150000",code:"l1000024",note:"1 serve",imageUrl:"",sortOrder:"24",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:糖醋鱼|en:Sweet & Sour Fish|lo:ປາສົ້ມຫວານ|th:ปลาเปรี้ยวหวาน",price:"150000",code:"l1000025",note:"1 serve",imageUrl:"",sortOrder:"25",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:冬阴功鸡汤|en:Tom Yum Gai|lo:ຕົ້ມຍຳໄກ່|th:ต้มยำไก่",price:"120000",code:"l1000026",note:"1 bowl",imageUrl:"",sortOrder:"26",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:黄咖喱鸡|en:Yellow Curry Chicken|lo:ແກງຫຼືອງໄກ່|th:แกงกะหรี่ไก่",price:"150000",code:"l1000027",note:"1 serve",imageUrl:"",sortOrder:"27",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:什锦蔬菜炒|en:Mixed Vegetable Stir-Fry|lo:ຜັກລວມຜັດ|th:ผัดผักรวม",price:"80000",code:"l1000028",note:"1 serve",imageUrl:"",sortOrder:"28",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:打抛茄子|en:Basil Eggplant|lo:ໝາກເຂືອຜັດກະເພົາ|th:มะเขือยาวผัดกะเพรา",price:"95000",code:"l1000029",note:"1 serve",imageUrl:"",sortOrder:"29",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:脆皮五花肉|en:Crispy Pork Belly|lo:ໝູກອບ|th:หมูกรอบ",price:"150000",code:"l1000030",note:"1 serve",imageUrl:"",sortOrder:"30",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:鸡肉沙爹|en:Chicken Satay|lo:ໄກ່ສະເຕະ|th:ไก่สะเต๊ะ",price:"95000",code:"l1000031",note:"1 serve",imageUrl:"",sortOrder:"31",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:炸虾|en:Fried Prawns|lo:ກຸ້ງທອດ|th:กุ้งทอด",price:"150000",code:"l1000032",note:"1 serve",imageUrl:"",sortOrder:"32",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:冬粉沙拉|en:Glass Noodle Salad|lo:ຍຳວຸ້ນເສັ້ນ|th:ยำวุ้นเส้น",price:"95000",code:"l1000033",note:"1 serve",imageUrl:"",sortOrder:"33",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:瀑布猪肉沙拉|en:Nam Tok Moo|lo:ນ້ຳຕົກໝູ|th:น้ำตกหมู",price:"150000",code:"l1000034",note:"1 serve",imageUrl:"",sortOrder:"34",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:糯米饭|en:Sticky Rice|lo:ເຂົ້າໜຽວ|th:ข้าวเหนียว",price:"15000",code:"l1000035",note:"1 basket",imageUrl:"",sortOrder:"35",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:椰子冰淇淋|en:Coconut Ice Cream|lo:ໄອສະຄຣີມຫມາກພ້າວ|th:ไอศกรีมมะพร้าว",price:"65000",code:"l1000036",note:"1 serve",imageUrl:"",sortOrder:"36",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:泰式冰咖啡|en:Thai Iced Coffee|lo:ກາເຟເຢັນໄທ|th:กาแฟเย็น",price:"40000",code:"l1000037",note:"1 cup",imageUrl:"",sortOrder:"37",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:鲜椰汁|en:Fresh Coconut Water|lo:ນ້ຳຫມາກພ້າວອ່ອນ|th:น้ำมะพร้าว",price:"30000",code:"l1000038",note:"1 cup",imageUrl:"",sortOrder:"38",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:酸辣虾沙拉|en:Spicy Prawn Salad|lo:ຍຳກຸ້ງ|th:ยำกุ้ง",price:"150000",code:"l1000039",note:"1 serve",imageUrl:"",sortOrder:"39",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
  {group:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",category:"zh:泰菜|en:Thai|lo:ອາຫານໄທ|th:อาหารไทย",name:"zh:泰式煎饺|en:Thai Fried Dumplings|lo:ກຽວທອດ|th:เกี๊ยวทอด",price:"80000",code:"l1000040",note:"1 serve",imageUrl:"",sortOrder:"40",active:"TRUE",deleted:"FALSE",groupCode:"l",categoryCode:"l1",version:"1",updatedAt:"2026-08-07T19:30:00+07:00"},
];

/** Massage & SPA (group p) — Vientiane mid-high price list 2026-08-17 */
const MASSAGE_MENU_SEED = [
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:老式传统按摩 60分钟|en:Traditional Lao Massage 60 min|lo:ນວດແບບດັ້ງເດີມ 60 ນາທີ|th:นวดลาวดั้งเดิม 60 นาที",price:"150000",code:"p1000001",note:"无油乾压，经络压抚与被动拉伸",imageUrl:"",sortOrder:"2",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:老式传统按摩 90分钟|en:Traditional Lao Massage 90 min|lo:ນວດແບບດັ້ງເດີມ 90 ນາທີ|th:นวดลาวดั้งเดิม 90 นาที",price:"220000",code:"p1000002",note:"无油乾压，经络压抚与被动拉伸",imageUrl:"",sortOrder:"3",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:老式传统按摩 120分钟|en:Traditional Lao Massage 120 min|lo:ນວດແບບດັ້ງເດີມ 120 ນາທີ|th:นวดลาวดั้งเดิม 120 นาที",price:"280000",code:"p1000003",note:"无油乾压，经络压抚与被动拉伸",imageUrl:"",sortOrder:"4",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:足部反射按摩 60分钟|en:Foot Reflexology 60 min|lo:ນວດກົດຈຸດຝ່າເທົ້າ 60 ນາທີ|th:นวดกดจุดฝ่าเท้า 60 นาที",price:"140000",code:"p1000004",note:"含小腿舒缓与足底穴位按压",imageUrl:"",sortOrder:"5",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:足部反射按摩 90分钟|en:Foot Reflexology 90 min|lo:ນວດກົດຈຸດຝ່າເທົ້າ 90 ນາທີ|th:นวดกดจุดฝ่าเท้า 90 นาที",price:"200000",code:"p1000005",note:"含小腿舒缓与足底穴位按压",imageUrl:"",sortOrder:"6",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:足部反射按摩 120分钟|en:Foot Reflexology 120 min|lo:ນວດກົດຈຸດຝ່າເທົ້າ 120 ນາທີ|th:นวดกดจุดฝ่าเท้า 120 นาที",price:"260000",code:"p1000006",note:"含小腿舒缓与足底穴位按压",imageUrl:"",sortOrder:"7",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:头肩颈背舒压 60分钟|en:Head Shoulder & Back 60 min|lo:ຫົວໄຫຼ່ຄໍຫຼັງ 60 ນາທີ|th:หัวไหล่คอหลัง 60 นาที",price:"160000",code:"p1000007",note:"针对久坐族群重点放松",imageUrl:"",sortOrder:"8",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:头肩颈背舒压 90分钟|en:Head Shoulder & Back 90 min|lo:ຫົວໄຫຼ່ຄໍຫຼັງ 90 ນາທີ|th:หัวไหล่คอหลัง 90 นาที",price:"230000",code:"p1000008",note:"针对久坐族群重点放松",imageUrl:"",sortOrder:"9",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:传统与基础|en:Traditional & Basic|lo:ພື້ນຖານ|th:พื้นฐาน",name:"zh:头肩颈背舒压 120分钟|en:Head Shoulder & Back 120 min|lo:ຫົວໄຫຼ່ຄໍຫຼັງ 120 ນາທີ|th:หัวไหล่คอหลัง 120 นาที",price:"300000",code:"p1000009",note:"针对久坐族群重点放松",imageUrl:"",sortOrder:"10",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p1",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:芳香精油按摩 60分钟|en:Aroma Oil Therapy 60 min|lo:ນວດນ້ຳມັນຫອມ 60 ນາທີ|th:นวดอโรมatherapy 60 นาที",price:"220000",code:"p1000010",note:"天然植萃精油，顺气淋巴推拿",imageUrl:"",sortOrder:"11",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:芳香精油按摩 90分钟|en:Aroma Oil Therapy 90 min|lo:ນວດນ້ຳມັນຫອມ 90 ນາທີ|th:นวดอโรมatherapy 90 นาที",price:"300000",code:"p1000011",note:"天然植萃精油，顺气淋巴推拿",imageUrl:"",sortOrder:"12",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:芳香精油按摩 120分钟|en:Aroma Oil Therapy 120 min|lo:ນວດນ້ຳມັນຫອມ 120 ນາທີ|th:นวดอโรมatherapy 120 นาที",price:"380000",code:"p1000012",note:"天然植萃精油，顺气淋巴推拿",imageUrl:"",sortOrder:"13",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:老挝有机草药包热敷 60分钟|en:Herbal Compress 60 min|lo:ປຶກສมุนໄພ 60 ນາທີ|th:ประคบสมุนไพร 60 นาที",price:"250000",code:"p1000013",note:"香茅、生姜与姜黄草藥包温热敷体",imageUrl:"",sortOrder:"14",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:老挝有机草药包热敷 90分钟|en:Herbal Compress 90 min|lo:ປຶກສมุนໄພ 90 ນາທີ|th:ประคบสมุนไพร 90 นาที",price:"350000",code:"p1000014",note:"香茅、生姜与姜黄草藥包温热敷体",imageUrl:"",sortOrder:"15",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:老挝有机草药包热敷 120分钟|en:Herbal Compress 120 min|lo:ປຶກສมุนໄພ 120 ນາທີ|th:ประคบสมุนไพร 120 นาที",price:"450000",code:"p1000015",note:"香茅、生姜与姜黄草藥包温热敷体",imageUrl:"",sortOrder:"16",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:深层肌肉筋膜释放 60分钟|en:Deep Tissue Massage 60 min|lo:ນວດເລິກ 60 ນາທີ|th:นวดลึก 60 นาที",price:"260000",code:"p1000016",note:"肘推与重压，释放深层紧绷",imageUrl:"",sortOrder:"17",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:深层肌肉筋膜释放 90分钟|en:Deep Tissue Massage 90 min|lo:ນວດເລິກ 90 ນາທີ|th:นวดลึก 90 นาที",price:"360000",code:"p1000017",note:"肘推与重压，释放深层紧绷",imageUrl:"",sortOrder:"18",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:深层肌肉筋膜释放 120分钟|en:Deep Tissue Massage 120 min|lo:ນວດເລິກ 120 ນາທີ|th:นวดลึก 120 นาที",price:"460000",code:"p1000018",note:"肘推与重压，释放深层紧绷",imageUrl:"",sortOrder:"19",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:热石能量调理 90分钟|en:Hot Stone Massage 90 min|lo:ນວດຫີນຮ້ອນ 90 ນາທີ|th:นวดหินร้อน 90 นาที",price:"380000",code:"p1000019",note:"加热火山能量石滑压",imageUrl:"",sortOrder:"20",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:热石能量调理 120分钟|en:Hot Stone Massage 120 min|lo:ນວດຫີນຮ້ອນ 120 ນາທີ|th:นวดหินร้อน 120 นาที",price:"480000",code:"p1000020",note:"加热火山能量石滑压",imageUrl:"",sortOrder:"21",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:四手同步双人按摩 60分钟|en:Four-Hands Massage 60 min|lo:ນວດສີ່ມື 60 ນາທີ|th:นวดสี่มือ 60 นาที",price:"350000",code:"p1000021",note:"两位按摩师同步对称推拿",imageUrl:"",sortOrder:"22",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:四手同步双人按摩 90分钟|en:Four-Hands Massage 90 min|lo:ນວດສີ່ມື 90 ນາທີ|th:นวดสี่มือ 90 นาที",price:"500000",code:"p1000022",note:"两位按摩师同步对称推拿",imageUrl:"",sortOrder:"23",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:精油与特艺|en:Oil & Specialty|lo:ນ້ຳມັນແລະພິເສດ|th:ออยล์และพิเศษ",name:"zh:四手同步双人按摩 120分钟|en:Four-Hands Massage 120 min|lo:ນວດສີ່ມື 120 ນາທີ|th:นวดสี่มือ 120 นาที",price:"650000",code:"p1000023",note:"两位按摩师同步对称推拿",imageUrl:"",sortOrder:"24",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p2",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:身体焕肤|en:Body & Local Care|lo:ຜິວໜັງ|th:ผิวและท้องถิ่น",name:"zh:全身磨砂去角質 60分钟|en:Body Scrub 60 min|lo:ຂັດຜິວ 60 ນາທີ|th:ขัดผิว 60 นาที",price:"250000",code:"p1000024",note:"咖啡/椰子/海盐磨砂",imageUrl:"",sortOrder:"25",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p3",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:身体焕肤|en:Body & Local Care|lo:ຜິວໜັງ|th:ผิวและท้องถิ่น",name:"zh:全身草藥敷体 60分钟|en:Body Wrap 60 min|lo:ພັນຜິວສมุนໄพ 60 ນາທີ|th:พันตัวสมุนไพร 60 นาที",price:"280000",code:"p1000025",note:"滋养泥包覆敷体",imageUrl:"",sortOrder:"26",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p3",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:身体焕肤|en:Body & Local Care|lo:ຜິວໜັງ|th:ผิวและท้องถิ่น",name:"zh:保湿排毒面部护理 60分钟|en:Facial Care 60 min|lo:ບຳລຸງໜ້າ 60 ນາທີ|th:ดูแลใบหน้า 60 นาที",price:"300000",code:"p1000026",note:"清洁、按摩、敷膜与保湿",imageUrl:"",sortOrder:"27",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p3",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
  {group:"zh:按摩|en:Massage & SPA|lo:ນວດແລະສпа|th:นวดและสปา",category:"zh:身体焕肤|en:Body & Local Care|lo:ຜິວໜັງ|th:ผิวและท้องถิ่น",name:"zh:草药蒸气浴/桑拿 45分钟|en:Herbal Steam Sauna 45 min|lo:ອົບສมุนໄพ 45 ນາທີ|th:อบสมุนไพร 45 นาที",price:"100000",code:"p1000027",note:"老挝草药蒸气",imageUrl:"",sortOrder:"28",active:"TRUE",deleted:"FALSE",groupCode:"p",categoryCode:"p3",version:"1",updatedAt:"2026-08-17T02:25:00+07:00"},
];

function menuLocaleTags_(text) {
  const tags = {};
  String(text || '')
    .split('|')
    .forEach(part => {
      const m = /^\s*([a-z]{2,8})\s*:\s*(.+)\s*$/i.exec(String(part || '').trim());
      if (!m) {
        return;
      }
      let code = m[1].toLowerCase();
      if (code === 'cn') {
        code = 'zh';
      }
      if (code === 'lao') {
        code = 'lo';
      }
      tags[code] = true;
    });
  return tags;
}

function hasFullMenuLocales_(text) {
  const tags = menuLocaleTags_(text);
  return !!(tags.zh && tags.en && tags.lo && tags.th);
}

function pickMenuLocalizedText_(current, seedText) {
  const cur = String(current || '').trim();
  const seed = String(seedText || '').trim();
  if (hasFullMenuLocales_(cur)) {
    return cur;
  }
  if (seed && hasFullMenuLocales_(seed)) {
    return seed;
  }
  return cur;
}

function menuSeedByCode_() {
  const byCode = {};
  POS_SYSTEM_MENU_SEED.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    if (code) {
      byCode[code] = row;
    }
  });
  return byCode;
}

function menuSeedGroupNames_() {
  const map = {};
  POS_SYSTEM_MENU_SEED.forEach(row => {
    const gc = String(row.groupCode || '').trim().toLowerCase();
    if (gc && row.group) {
      map[gc] = row.group;
    }
  });
  return map;
}

function menuSeedCategoryNames_() {
  const map = {};
  POS_SYSTEM_MENU_SEED.forEach(row => {
    const cc = String(row.categoryCode || '').trim().toLowerCase();
    if (cc && row.category) {
      map[cc] = row.category;
    }
  });
  return map;
}

/**
 * Sheet cells without zh|en|lo|th tags → overlay from POS_SYSTEM_MENU_SEED by code.
 * options.writeBack — persist repaired cells to Menu sheet.
 */
function repairMenuLocalesFromSeed_(options) {
  const writeBack = !!(options && options.writeBack);
  const now = nowIso_();
  const byCode = menuSeedByCode_();
  const groupNames = menuSeedGroupNames_();
  const categoryNames = menuSeedCategoryNames_();
  let repaired = 0;

  readRecords_(CONFIG.MENU_SHEET).forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    const seed = code ? byCode[code] : null;
    const groupCode = String(row.groupCode || '').trim().toLowerCase();
    const categoryCode = String(row.categoryCode || '').trim().toLowerCase();
    const nextGroup = pickMenuLocalizedText_(
      row.group,
      (seed && seed.group) || groupNames[groupCode],
    );
    const nextCategory = pickMenuLocalizedText_(
      row.category,
      (seed && seed.category) || categoryNames[categoryCode],
    );
    const nextName = pickMenuLocalizedText_(row.name, seed && seed.name);
    const patch = {};
    if (String(row.group || '').trim() !== String(nextGroup || '').trim()) {
      patch.group = nextGroup;
    }
    if (String(row.category || '').trim() !== String(nextCategory || '').trim()) {
      patch.category = nextCategory;
    }
    if (String(row.name || '').trim() !== String(nextName || '').trim()) {
      patch.name = nextName;
    }
    if (Object.keys(patch).length === 0) {
      return;
    }
    repaired += 1;
    if (writeBack) {
      patch.updatedAt = now;
      updateRecord_(CONFIG.MENU_SHEET, row._row, patch);
    }
  });

  return { repaired };
}

function overlayMenuCatalogLocalesFromSeed_(catalog) {
  if (!catalog) {
    return catalog;
  }
  const byCode = menuSeedByCode_();
  const groupNames = menuSeedGroupNames_();
  const categoryNames = menuSeedCategoryNames_();

  (catalog.groups || []).forEach(group => {
    const seedName = groupNames[String(group.id || '').toLowerCase()];
    if (seedName) {
      group.name = pickMenuLocalizedText_(group.name, seedName);
    }
  });
  (catalog.categories || []).forEach(category => {
    const seedName = categoryNames[String(category.id || '').toLowerCase()];
    if (seedName) {
      category.name = pickMenuLocalizedText_(category.name, seedName);
    }
  });
  (catalog.products || []).forEach(product => {
    const seed = byCode[String(product.id || '').toLowerCase()];
    if (seed) {
      product.name = pickMenuLocalizedText_(product.name, seed.name);
    }
  });
  return catalog;
}

/**
 * Full reseed Menu sheet as flat product rows (clears data + resets headers).
 * Old productIds in SalesLedger are left as historical text.
 */
function seedMenuFromPosSystem() {
  const spreadsheet = getSpreadsheet_();
  const sheet = resetMenuSheet_(spreadsheet);
  const now = nowIso_();

  POS_SYSTEM_MENU_SEED.forEach(row => {
    appendRecord_(CONFIG.MENU_SHEET, {
      group: row.group,
      category: row.category,
      name: row.name,
      price: row.price,
      code: row.code || '',
      note: row.note || '',
      imageUrl: row.imageUrl || '',
      sortOrder: row.sortOrder || '0',
      active: row.active || 'TRUE',
      deleted: row.deleted || 'FALSE',
      groupCode: row.groupCode || '',
      categoryCode: row.categoryCode || '',
      version: row.version || '1',
      updatedAt: now,
    });
  });

  const normalized = normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
  const result = {
    ok: true,
    products: POS_SYSTEM_MENU_SEED.length,
    groups: normalized.groups.length,
    categories: normalized.categories.length,
    menuVersion: getAdminConfig_('MENU_VERSION'),
    message: 'Menu seeded as flat rows (group/category/name). Sync menu in the App.',
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}


/**
 * Upsert Massage & SPA products by code (group p).
 */
function syncMassageMenu() {
  ensureSheet_(getSpreadsheet_(), CONFIG.MENU_SHEET, MENU_HEADERS);
  const existing = readRecords_(CONFIG.MENU_SHEET);
  const seed = MASSAGE_MENU_SEED.slice();
  const now = nowIso_();
  let added = 0;
  let updated = 0;
  const byCode = {};
  existing.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    if (code) byCode[code] = row;
  });
  seed.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    const current = code ? byCode[code] : null;
    if (!current) {
      appendRecord_(CONFIG.MENU_SHEET, {
        group: row.group,
        category: row.category,
        name: row.name,
        price: row.price,
        code: row.code || '',
        note: row.note || '',
        imageUrl: row.imageUrl || '',
        sortOrder: row.sortOrder || '0',
        active: 'TRUE',
        deleted: 'FALSE',
        groupCode: row.groupCode || 'p',
        categoryCode: row.categoryCode || 'p1',
        version: row.version || '1',
        updatedAt: now,
      });
      added += 1;
      return;
    }
    updateRecord_(CONFIG.MENU_SHEET, current._row, {
      group: row.group,
      category: row.category,
      name: row.name,
      price: row.price,
      code: row.code || current.code || '',
      note: row.note || '',
      imageUrl: row.imageUrl || current.imageUrl || '',
      sortOrder: row.sortOrder || '0',
      active: 'TRUE',
      deleted: 'FALSE',
      groupCode: row.groupCode || current.groupCode || 'p',
      categoryCode: row.categoryCode || current.categoryCode || 'p1',
      updatedAt: now,
    });
    updated += 1;
  });
  if (added + updated > 0) {
    normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
  }
  return { ok: true, added, updated, seedRows: seed.length, menuVersion: getAdminConfig_('MENU_VERSION') };
}

/** Alias for syncBeveragesMenu. */
function appendBeveragesMenu() {
  return syncBeveragesMenu();
}

/**
 * Upsert Beverages products by code (group j). Deactivates legacy p-bev-* codes.
 */
function syncBeveragesMenu() {
  ensureSheet_(getSpreadsheet_(), CONFIG.MENU_SHEET, MENU_HEADERS);
  const existing = readRecords_(CONFIG.MENU_SHEET);
  const beverageSeed = POS_SYSTEM_MENU_SEED.filter(
    row =>
      String(row.groupCode || '').toLowerCase() === 'j' ||
      String(row.group || '').toLowerCase() === 'beverages' ||
      String(row.group || '').indexOf('en:Beverages') >= 0,
  );
  const keepCodes = {};
  beverageSeed.forEach(row => {
    if (row.code) keepCodes[String(row.code).toLowerCase()] = true;
  });

  const now = nowIso_();
  let added = 0;
  let updated = 0;
  let deactivated = 0;

  const byCode = {};
  existing.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    if (code) byCode[code] = row;
  });

  beverageSeed.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    const current = code ? byCode[code] : null;
    if (!current) {
      appendRecord_(CONFIG.MENU_SHEET, {
        group: row.group,
        category: row.category,
        name: row.name,
        price: row.price,
        code: row.code || '',
        note: row.note || '',
        imageUrl: row.imageUrl || '',
        sortOrder: row.sortOrder || '0',
        active: 'TRUE',
        deleted: 'FALSE',
        groupCode: row.groupCode || 'j',
        categoryCode: row.categoryCode || 'j1',
        version: row.version || '1',
        updatedAt: now,
      });
      added += 1;
      return;
    }
    updateRecord_(CONFIG.MENU_SHEET, current._row, {
      group: row.group,
      category: row.category,
      name: row.name,
      price: row.price,
      code: row.code || current.code || '',
      note: row.note || '',
      imageUrl: row.imageUrl || current.imageUrl || '',
      sortOrder: row.sortOrder || '0',
      active: 'TRUE',
      deleted: 'FALSE',
      groupCode: row.groupCode || current.groupCode || 'j',
      categoryCode: row.categoryCode || current.categoryCode || 'j1',
      updatedAt: now,
    });
    updated += 1;
  });

  existing.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    const isLegacy = code.startsWith('p-bev-');
    const groupCode = String(row.groupCode || '').trim().toLowerCase();
    const isExtraBev =
      (groupCode === 'j' || String(row.group || '').toLowerCase().indexOf('beverage') >= 0) &&
      code.startsWith('j') &&
      code.length > 1 &&
      !keepCodes[code] &&
      !beverageSeed.some(s => String(s.code || '').toLowerCase() === code);
    if (!isLegacy && !isExtraBev) return;
    if (String(row.active || '').toUpperCase() === 'FALSE') return;
    updateRecord_(CONFIG.MENU_SHEET, row._row, { active: 'FALSE', updatedAt: now });
    deactivated += 1;
  });

  if (added + updated + deactivated > 0) {
    normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
  }

  const result = {
    ok: true,
    added,
    updated,
    deactivated,
    menuVersion: getAdminConfig_('MENU_VERSION'),
    message: `Beverages synced (added ${added}, updated ${updated}, deactivated ${deactivated}). Sync menu in the App.`,
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}

/**
 * Upsert General → Admin (a2*) service SKUs without wiping the Menu sheet.
 * Run once in Apps Script editor, then Sync menu in the App.
 * Entire General (`a…`) is admin-gated; these SKUs sit under category Admin.
 */
function syncAdminServicesMenu() {
  ensureSheet_(getSpreadsheet_(), CONFIG.MENU_SHEET, MENU_HEADERS);
  const existing = readRecords_(CONFIG.MENU_SHEET);
  const seed = POS_SYSTEM_MENU_SEED.filter(
    row => String(row.categoryCode || '').trim().toLowerCase() === 'a2',
  );
  const byCode = {};
  existing.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    if (code) byCode[code] = row;
  });

  const now = nowIso_();
  let added = 0;
  let updated = 0;

  seed.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    const current = code ? byCode[code] : null;
    if (!current) {
      appendRecord_(CONFIG.MENU_SHEET, {
        group: row.group,
        category: row.category,
        name: row.name,
        price: row.price,
        code: row.code || '',
        note: row.note || '',
        imageUrl: row.imageUrl || '',
        sortOrder: row.sortOrder || '0',
        active: 'TRUE',
        deleted: 'FALSE',
        groupCode: row.groupCode || 'a',
        categoryCode: row.categoryCode || 'a2',
        version: row.version || '1',
        updatedAt: now,
      });
      added += 1;
      return;
    }
    updateRecord_(CONFIG.MENU_SHEET, current._row, {
      group: row.group,
      category: row.category,
      name: row.name,
      price: row.price,
      code: row.code || current.code || '',
      note: row.note || '',
      sortOrder: row.sortOrder || '0',
      active: 'TRUE',
      deleted: 'FALSE',
      groupCode: row.groupCode || current.groupCode || 'a',
      categoryCode: row.categoryCode || current.categoryCode || 'a2',
      updatedAt: now,
    });
    updated += 1;
  });

  if (added + updated > 0) {
    normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
  }

  const result = {
    ok: true,
    added,
    updated,
    products: seed.length,
    menuVersion: getAdminConfig_('MENU_VERSION'),
    message: `Admin services synced (added ${added}, updated ${updated}). Sync menu in the App.`,
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}

/**
 * Upsert Sichuan dishes by code. Does NOT create a separate drinks menu —
 * restaurant uses shared Beverages (group j / codes j*).
 * Run once in Apps Script editor, then Sync menu in the App.
 * Restaurant merchant prefixes: k,j (or k+j).
 */
function syncSichuanMenu() {
  ensureSheet_(getSpreadsheet_(), CONFIG.MENU_SHEET, MENU_HEADERS);
  const existing = readRecords_(CONFIG.MENU_SHEET);
  const seed = POS_SYSTEM_MENU_SEED.filter(
    row =>
      String(row.groupCode || '').toLowerCase() === 'k' ||
      String(row.group || '').toLowerCase() === 'sichuan' ||
      String(row.group || '').indexOf('en:Sichuan') >= 0,
  );
  const byCode = {};
  existing.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    if (code) byCode[code] = row;
  });

  const now = nowIso_();
  let added = 0;
  let updated = 0;

  seed.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    const current = code ? byCode[code] : null;
    if (!current) {
      appendRecord_(CONFIG.MENU_SHEET, {
        group: row.group,
        category: row.category,
        name: row.name,
        price: row.price,
        code: row.code || '',
        note: row.note || '',
        imageUrl: row.imageUrl || '',
        sortOrder: row.sortOrder || '0',
        active: 'TRUE',
        deleted: 'FALSE',
        groupCode: row.groupCode || 'k',
        categoryCode: row.categoryCode || 'k1',
        version: row.version || '1',
        updatedAt: now,
      });
      added += 1;
      return;
    }
    updateRecord_(CONFIG.MENU_SHEET, current._row, {
      group: row.group,
      category: row.category,
      name: row.name,
      price: row.price,
      code: row.code || current.code || '',
      note: row.note || '',
      sortOrder: row.sortOrder || '0',
      active: 'TRUE',
      deleted: 'FALSE',
      groupCode: row.groupCode || current.groupCode || 'k',
      categoryCode: row.categoryCode || current.categoryCode || 'k1',
      updatedAt: now,
    });
    updated += 1;
  });

  if (added + updated > 0) {
    normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
  }

  const beverageCount = existing.filter(
    row =>
      String(row.group || '').toLowerCase() === 'beverages' &&
      String(row.active || '').toUpperCase() !== 'FALSE',
  ).length;

  const result = {
    ok: true,
    added,
    updated,
    sichuanDishes: seed.length,
    sharedBeveragesActive: beverageCount,
    menuVersion: getAdminConfig_('MENU_VERSION'),
    message:
      'Sichuan synced (added ' +
      added +
      ', updated ' +
      updated +
      '). Drinks: use existing Beverages (' +
      beverageCount +
      ' active). Restaurant prefixes: k,j. Sync menu in the App.',
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}

/**
 * Upsert Thai dishes by code (group l / 泰国菜). Prices are VTE LAK reference.
 * Run once in Apps Script editor (or clasp run), then Sync menu in the App.
 * Restaurant merchant prefixes: l,j (or l+j).
 */
function syncThaiMenu() {
  ensureSheet_(getSpreadsheet_(), CONFIG.MENU_SHEET, MENU_HEADERS);
  const existing = readRecords_(CONFIG.MENU_SHEET);
  const seed = POS_SYSTEM_MENU_SEED.filter(
    row =>
      String(row.groupCode || '').toLowerCase() === 'l' ||
      String(row.group || '').toLowerCase() === 'thai' ||
      String(row.group || '').trim() === '泰国菜' ||
      String(row.group || '').indexOf('en:Thai') >= 0,
  );
  const byCode = {};
  existing.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    if (code) byCode[code] = row;
  });

  const now = nowIso_();
  let added = 0;
  let updated = 0;

  seed.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    const current = code ? byCode[code] : null;
    if (!current) {
      appendRecord_(CONFIG.MENU_SHEET, {
        group: row.group,
        category: row.category,
        name: row.name,
        price: row.price,
        code: row.code || '',
        note: row.note || '',
        imageUrl: row.imageUrl || '',
        sortOrder: row.sortOrder || '0',
        active: 'TRUE',
        deleted: 'FALSE',
        groupCode: row.groupCode || 'l',
        categoryCode: row.categoryCode || 'l1',
        version: row.version || '1',
        updatedAt: now,
      });
      added += 1;
      return;
    }
    updateRecord_(CONFIG.MENU_SHEET, current._row, {
      group: row.group,
      category: row.category,
      name: row.name,
      price: row.price,
      code: row.code || current.code || '',
      note: row.note || '',
      imageUrl: row.imageUrl || current.imageUrl || '',
      sortOrder: row.sortOrder || '0',
      active: 'TRUE',
      deleted: 'FALSE',
      groupCode: row.groupCode || current.groupCode || 'l',
      categoryCode: row.categoryCode || current.categoryCode || 'l1',
      updatedAt: now,
    });
    updated += 1;
  });

  if (added + updated > 0) {
    normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
  }

  const beverageCount = existing.filter(
    row =>
      String(row.group || '').toLowerCase() === 'beverages' &&
      String(row.active || '').toUpperCase() !== 'FALSE',
  ).length;

  const result = {
    ok: true,
    added,
    updated,
    thaiDishes: seed.length,
    sharedBeveragesActive: beverageCount,
    menuVersion: getAdminConfig_('MENU_VERSION'),
    message:
      'Thai synced (added ' +
      added +
      ', updated ' +
      updated +
      '). Drinks: use existing Beverages (' +
      beverageCount +
      ' active). Restaurant prefixes: l,j. Sync menu in the App.',
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}

/**
 * Upsert every POS_SYSTEM_MENU_SEED row by code (multilingual names, prices, groups).
 * Keeps existing imageUrl when seed imageUrl is empty. Does not wipe the sheet.
 */
function syncAllMenuFromSeed() {
  ensureSheet_(getSpreadsheet_(), CONFIG.MENU_SHEET, MENU_HEADERS);
  const existing = readRecords_(CONFIG.MENU_SHEET);
  const byCode = {};
  existing.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    if (code) byCode[code] = row;
  });

  const now = nowIso_();
  let added = 0;
  let updated = 0;

  POS_SYSTEM_MENU_SEED.forEach(row => {
    const code = String(row.code || '').trim().toLowerCase();
    if (!code) return;
    const current = byCode[code];
    const imageUrl =
      String(row.imageUrl || '').trim() || String((current && current.imageUrl) || '').trim();
    if (!current) {
      appendRecord_(CONFIG.MENU_SHEET, {
        group: row.group,
        category: row.category,
        name: row.name,
        price: row.price,
        code: row.code || '',
        note: row.note || '',
        imageUrl: imageUrl,
        sortOrder: row.sortOrder || '0',
        active: row.active || 'TRUE',
        deleted: row.deleted || 'FALSE',
        groupCode: row.groupCode || '',
        categoryCode: row.categoryCode || '',
        version: row.version || '1',
        updatedAt: now,
      });
      added += 1;
      return;
    }
    updateRecord_(CONFIG.MENU_SHEET, current._row, {
      group: row.group,
      category: row.category,
      name: row.name,
      price: row.price,
      code: row.code || current.code || '',
      note: row.note != null ? row.note : current.note || '',
      imageUrl: imageUrl,
      sortOrder: row.sortOrder || current.sortOrder || '0',
      active: row.active || 'TRUE',
      deleted: row.deleted || 'FALSE',
      groupCode: row.groupCode || current.groupCode || '',
      categoryCode: row.categoryCode || current.categoryCode || '',
      updatedAt: now,
    });
    updated += 1;
  });

  if (added + updated > 0) {
    normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
  }

  const result = {
    ok: true,
    added,
    updated,
    seedRows: POS_SYSTEM_MENU_SEED.length,
    menuVersion: getAdminConfig_('MENU_VERSION'),
    message:
      'Full menu seed synced (added ' +
      added +
      ', updated ' +
      updated +
      '). Sync menu in the App.',
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}
