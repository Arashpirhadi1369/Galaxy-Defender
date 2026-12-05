# Galaxy Defender v1.0.1 — پروژه کامل Godot (Release Candidate)

این ZIP شامل **سورس قابل ویرایش** بازی است؛ APK از داخل Godot شما ساخته می‌شود. بازی آفلاین است و نیازی به Laravel، حساب کاربری یا اینترنت ندارد.

## امکانات قابل بازی

- Campaign با ۶ مرحله، سه موج در هر مرحله و Boss پایانی
- Endless و Boss Practice برای آزمون مستقیم
- ۱۰ نوع دشمن، ۳ نوع Boss دو‌فازی، ۵ سلاح و آیتم‌های قدرتی
- ۴ سفینه قابل انتخاب و خرید، ارتقای دائمی و دستاوردها
- موسیقی، افکت‌های تصویری، تنظیمات کیفیت، کنترل ماوس و لمس نسبی
- رکورد، کیف اعتبار و پیشرفت ذخیره‌شونده در `user://galaxy_defender.cfg`
- شمارش معکوس شروع/ادامه، راهنمای اولین اجرا و گزینه خاموشی لرزش

برای اصلاحات لمسی و اسکرول به فایل `TOUCH_FIX_FA.md` مراجعه کنید.

## نصب و تست با Godot 4.7.2

1. از پوشه نسخه v0.9.1 و داده گوشی نسخه پشتیبان داشته باشید.
2. این پروژه را در یک پوشه مستقل Extract کنید و `project.godot` را با Godot 4.7.2 Standard باز کنید.
3. فایل‌های پروژه را با پوشه قدیمی روی هم کپی نکنید، مگر اینکه پچ v0.9.1 → v1.0 را انتخاب کرده باشید.
4. روی F5 بزنید. بازی بار اول صفحه HOW TO PLAY نشان می‌دهد؛ Start Campaign را انتخاب کنید.
5. حین بازی Pause/Resume را تست کنید. شمارش معکوس باید نمایش داده شود و طی آن دشمن و گلوله حرکت نکنند.
6. از Settings گزینه SCREEN SHAKE را خاموش و روشن کنید؛ سپس یک Boss را امتحان کنید.
7. یک آیتم یا سفینه خریداری کنید، بازی را ببندید و دوباره باز کنید؛ اعتبار و خرید باید حفظ شده باشند.
8. Export Android را طبق `RELEASE_CHECKLIST_FA.md` تنظیم کنید و فقط بعد از تأیید F5 به APK بروید.

## بررسی‌های آفلاین (بدون Godot)

```powershell
python .\tools\check_indent.py
python .\tools\check_structure.py
python .\tools\test_progression_data.py
python .\tools\test_phase7_static.py
python .\tools\test_phase8_static.py
python .\tools\test_v101_touch_static.py
```

## بررسی با Godot در ویندوز

```powershell
.\tools\RUN_GODOT_CHECKS.ps1 -GodotExe "C:\Tools\Godot_v4.7.2-stable_win64.exe"
```

این PowerShell یک بررسی واقعی parser و smoke-test اجرا می‌کند. نام و مسیر EXE را با مسیر واقعی سیستم خود جایگزین کنید. تست روی گوشی هنوز لازم است.

## فایل‌های جدید فاز نهایی

- `scripts/game.gd`: راهنمای اولین اجرا، شمارش معکوس، تنظیم کاهش لرزش و صفحه About
- `scripts/ui.gd`: منوی نهایی، About، Help، Countdown و تنظیمات
- `scripts/save_data.gd`: fallback بکاپ ذخیره
- `tools/test_phase8_static.py`: نگهبان رگرسیون آفلاین
- `tools/phase8_smoke.gd`: smoke-test داخل Godot
- `RELEASE_CHECKLIST_FA.md`: چک‌لیست انتشار و امضای اندروید
- `TEST_PLAN_FA.md`: تست دستی روی گوشی

**مرز بررسی:** موفقیت تست آفلاین به معنی اجرای موفق در Godot/Android نیست. تا تأیید دستی، نسخه Release Candidate است.
