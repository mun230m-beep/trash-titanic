# trash-titanic

مجموعة سكربتات ومكتبات واجهات Roblox (Luau). المكتبة الأساسية والمطوّرة هي **NOVA UI** في
الملف `freebuffarena`.

| الملف | الوصف |
|---|---|
| `freebuffarena` | **NOVA UI v1.1.0** — مكتبة الواجهات الرئيسية (ملف واحد، 16 عنصرًا، ثيمات، إعدادات، إشعارات) |
| `examples/nova_demo.lua` | سكربت تجريبي يعرض كل عناصر NOVA |
| `docs/NOVA.md` | دليل NOVA الكامل (عربي) + قائمة التغييرات |
| `tests/` | بيئة Roblox وهمية + 206 اختبارًا يعمل بدون Roblox |
| `MainUIChatgpt` | سكربت Trash Titanic (يستخدم مكتبة `Arenaai`) |
| `Arenaai`, `ArenaAiLibraryUI`, `claudai`, `MainuiVenice`, `MainUI` | نسخ/تجارب سابقة لمكتبات واجهات مختلفة |

## التشغيل السريع

> ملاحظة: المكتبة منشورة الآن على الفرع `arena/8f8f15e6-trash-titanic`. فرع `main` تاريخه مستقل
> ويحتوي نسخة أقدم باسم `FreeBuff`، لذلك الدمج يحتاج توحيد تاريخ الفروع (أو نقل `freebuffarena`
> إلى `main` يدويًا). بعد ذلك يمكن استبدال اسم الفرع في الروابط أعلاه بـ `main`.

```lua
local Nova = loadstring(game:HttpGet(
	"https://raw.githubusercontent.com/mun230m-beep/trash-titanic/arena/8f8f15e6-trash-titanic/freebuffarena"))()

local Window = Nova:CreateWindow({ Title = "My Hub", Subtitle = "v1.0" })
local Tab = Window:Tab({ Name = "Main", Icon = "home" })
local Section = Tab:Section({ Name = "Farming" })

Section:Toggle({ Name = "Auto farm", Default = false, Callback = function(on)
	Nova:NotifySuccess("Auto farm", on and "Started." or "Stopped.")
end })

Window:SettingsTab()   -- إعدادات + ثيمات + صوت + Overlays
```

الدليل الكامل: [`docs/NOVA.md`](docs/NOVA.md) — عرض كامل: [`examples/nova_demo.lua`](examples/nova_demo.lua).

## الاختبارات

```bash
lua tests/run_tests.lua      # أو: python -c "import lupa; lupa.LuaRuntime().execute('dofile(\"tests/run_tests.lua\")')"
```

لا تحتاج Roblox: `tests/mock_roblox.lua` تنفّذ Instance والتويعات والخدمات والجدولة و JSON
ودوال الملفات الخاصة بالـ executor.
