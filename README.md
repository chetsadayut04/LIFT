# LIFT

แอปบันทึกและติดตามการออกกำลังกายแบบยกน้ำหนัก (weightlifting tracker) พัฒนาด้วย Flutter รองรับทั้ง Android, iOS, Web และ Windows

## ฟีเจอร์

- **หน้าหลักและบันทึกการฝึก** — เริ่ม/บันทึกเซสชันการออกกำลังกาย เพิ่มท่าและเซ็ต พร้อมตัวจับเวลาพัก (rest timer + การแจ้งเตือน)
- **ตารางฝึก (Routines)** — สร้าง แก้ไข และจัดการตารางฝึก พร้อมแชร์/สแกน QR และรูปประกอบ
- **ประวัติ** — ดูรายการเซสชันที่ผ่านมาและรายละเอียดของแต่ละเซสชัน
- **สถิติ** — กราฟและสรุปข้อมูลความก้าวหน้า (`fl_chart`)
- **โค้ช AI** — แชตปรึกษาการฝึกผ่าน Supabase Edge Function (`ai-coach`)
- **โปรไฟล์และการตั้งค่า** — ล็อกอิน/รีเซ็ตรหัสผ่านด้วย Supabase Auth, บันทึกน้ำหนักตัว, ตั้งค่าหน่วยน้ำหนัก (กก./ปอนด์) และภาษา (ไทย/อังกฤษ)
- บันทึกข้อมูลลงเครื่องด้วย SQLite (native, desktop, web) และซิงค์ข้อมูลกับ Supabase (พร้อมตัวรับฟัง Realtime)

## เทคโนโลยีที่ใช้

- [Flutter](https://flutter.dev) / Dart (SDK `^3.9.2`)
- [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) — state management
- [supabase_flutter](https://pub.dev/packages/supabase_flutter) — Auth, Cloud Sync/Realtime และ Edge Functions (`supabase/`)
- [sqflite](https://pub.dev/packages/sqflite) / [sqflite_common_ffi](https://pub.dev/packages/sqflite_common_ffi) / [sqflite_common_ffi_web](https://pub.dev/packages/sqflite_common_ffi_web) — ฐานข้อมูล SQLite ในเครื่อง (mobile, desktop, web)
- [fl_chart](https://pub.dev/packages/fl_chart) — กราฟสถิติ
- [google_fonts](https://pub.dev/packages/google_fonts) — ฟอนต์ (Space Grotesk / Inter / Barlow Condensed)
- [shared_preferences](https://pub.dev/packages/shared_preferences) — เก็บค่าตั้งค่า (หน่วยน้ำหนัก, ภาษา)
- [flutter_markdown](https://pub.dev/packages/flutter_markdown) — แสดงผลข้อความจากโค้ช AI
- [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) / [live_activities](https://pub.dev/packages/live_activities) — แจ้งเตือนตัวจับเวลาพัก
- [qr_flutter](https://pub.dev/packages/qr_flutter) / [mobile_scanner](https://pub.dev/packages/mobile_scanner) / [image_picker](https://pub.dev/packages/image_picker) — QR และรูปภาพ
- Firebase Hosting — สำหรับ deploy เวอร์ชันเว็บ

## เริ่มต้นใช้งาน

ต้องติดตั้ง [Flutter SDK](https://docs.flutter.dev/get-started/install) ก่อน

```bash
# ติดตั้ง dependencies
flutter pub get

# รันแอป (เลือกอุปกรณ์/emulator ที่เชื่อมต่ออยู่)
flutter run

# รันบนเว็บโดยเฉพาะ
flutter run -d chrome
```

## คำสั่งที่ใช้บ่อย

| คำสั่ง | ใช้ทำอะไร |
|---|---|
| `flutter analyze` | ตรวจสอบโค้ดตามกฎ lint |
| `dart format .` | จัดรูปแบบโค้ด |
| `flutter test` | รันเทส |
| `flutter build web` | build เวอร์ชันเว็บ |
| `firebase deploy --only hosting` | deploy เวอร์ชันเว็บขึ้น Firebase Hosting |

## โครงสร้างโปรเจกต์

```
lib/
  main.dart            entry point (init Supabase, DB factory, SharedPreferences)
  app.dart             MaterialApp, ธีม OLED dark, auth/cache gate, 5-tab bottom navigation
  core/
    constants/         ท่าออกกำลังกายตั้งต้น (preset_exercises)
    database/          การเชื่อมต่อ SQLite (database_helper, db_factory*) และ DAO
    models/            โมเดลข้อมูล (session, workout_set, exercise, routine*, profile, weight_log)
    providers/         provider กลาง (cache, tab, theme, translation, unit)
    services/          บริการเบื้องหลัง (background_timer_service)
    theme/             ชุดสีระบบ (app_colors)
    utils/             ตัวช่วยค้นหาท่าและจัดการรูปภาพ
  features/
    home/              หน้าหลัก / ภาพรวมวันนี้
    workout/           บันทึกการฝึก, ตารางฝึก (routines), เซ็ต, ตัวจับเวลาพัก
    history/           ประวัติเซสชันและรายละเอียด
    stats/             สถิติและกราฟ
    ai_coach/          แชตโค้ช AI
    auth/              ล็อกอินและรีเซ็ตรหัสผ่าน
    profile/           โปรไฟล์, น้ำหนักตัว, ตั้งค่าภาษา/หน่วย
supabase/
  schema.sql           migration และ RLS สำหรับ routines, ai_chat_messages, custom_exercises
  functions/ai-coach/  Edge Function สำหรับโค้ช AI
```

แต่ละฟีเจอร์แยกไฟล์ `*_provider.dart` (state/logic) และ `*_screen.dart` (UI) ออกจากกัน
