# NOVA UI — الدليل الكامل (v1.1.0)

مكتبة واجهات Roblox/Luau في ملف واحد، بدون مكتبات خارجية وبدون أصول مرفوعة، تعمل من أي Executor
يدعم `loadstring` + `HttpGet`، وتتراجع بأمان إذا كانت بعض الدوال غير متوفرة (مثل ملفات الحفظ).

```
https://raw.githubusercontent.com/mun230m-beep/trash-titanic/arena/8f8f15e6-trash-titanic/freebuffarena
```

---

## 1. البداية السريعة

```lua
local Nova = loadstring(game:HttpGet(
	"https://raw.githubusercontent.com/mun230m-beep/trash-titanic/arena/8f8f15e6-trash-titanic/freebuffarena"))()

local Window = Nova:CreateWindow({
	Title = "My Hub",
	Subtitle = "v1.0",
	Size = UDim2.fromOffset(700, 460),
	ToggleKey = Enum.KeyCode.RightShift,
	SaveLayout = true,      -- يتذكّر الحجم والمكان بين الجلسات
	Blur = false,           -- تعتيم خلفية اللعبة
	Status = "Ready",       -- نص الشريط السفلي
})

local Tab = Window:Tab({ Name = "Main", Icon = "home" })
local Section = Tab:Section({ Name = "Farming", Side = "Left" })

Section:Toggle({
	Name = "Auto farm",
	Default = false,
	Keybind = Enum.KeyCode.F,        -- اختصار اختياري
	Callback = function(enabled)
		Nova:NotifySuccess("Auto farm", enabled and "Started." or "Stopped.")
	end,
})

Window:SettingsTab()   -- تبويب جاهز: إعدادات، ثيمات، صوت، Overlays، About
```

الحروف المستخدمة داخل الواجهة:

| النوع | الوصول |
|---|---|
| نافذة | `Nova:CreateWindow(config)` |
| تبويب | `Window:Tab({ Name, Icon })` |
| قسم | `Tab:Section({ Name, Side = "Left" / "Right" })` |
| قسم فرعي | `Section:Subsection({ Name })` |
| إعدادات | `Window:SettingsTab()` |

---

## 2. العناصر (16 نوعًا)

كل عنصر يرجع كائنًا فيه `:Set()` و`:Get()`، و`Set()` **صامت افتراضيًا** حتى لا يُنفّذ منطق
السكربت عند تحميل إعداد محفوظ. إذا تبغى تشغيل `Callback` استخدم `:SetValue()`.

```lua
Section:Button({ Name, Description, Callback, Variant, Icon, RightText, Copy, Enabled })
Section:Toggle({ Name, Description, Default, Callback, Keybind })
Section:Slider({ Name, Min, Max, Step, Decimals, Default, Suffix, Format })
Section:Dropdown({ Name, Options, Default, Searchable, OnOptionsChanged })
Section:MultiDropdown({ Name, Options, Default })
Section:Input({ Name, Placeholder, Default, ClearButton, Type = "number" })
Section:Keybind({ Name, Key, Modifiers, Callback })         -- يدعم أزرار الماوس
Section:Colorpicker({ Name, Default, Transparency })
Section:Label({ Name })
Section:Paragraph({ Title, Content })
Section:Divider({ Name })
Section:ProgressBar({ Name, Min, Max, Default, Suffix, ShowTotal, Color })
Section:TextArea({ Name, Placeholder, Default, MaxLength, Height })
Section:RadioGroup({ Name, Options, Default })
Section:Stat({ Name, Default, Caption, TextSize })
Section:Chip({ Name, Text, Tone, Color })
```

### تفاصيل العناصر الجديدة

```lua
local bar = Section:ProgressBar({ Name = "Progress", Max = 100 })
bar:Set(40) ; bar:Add(10) ; bar:SetRange(0, 200) ; bar:Get()

local area = Section:TextArea({ Name = "Notes", MaxLength = 400 })
area:Set("x") ; area:Append("y") ; area:Clear() ; area:Get()

local radio = Section:RadioGroup({ Name = "Mode", Options = { "Safe", "Fast" } })
radio:Set("Fast") ; radio:Get() ; radio:SetOptions({ "A", "B" }) ; radio:GetOptions()

local stat = Section:Stat({ Name = "Coins", Default = 0, Caption = "total" })
stat:Set(1200) ; stat:SetCaption("this session")

local chip = Section:Chip({ Name = "Status", Text = "Idle", Tone = "Success" })
chip:Set("Farming") ; chip:SetTone("Warning") ; chip:SetColor(Color3.fromRGB(255, 80, 80))
```

`Tone` / `Variant` يقبلان: `Default`, `Accent`, `Danger`, `Success`, `Warning`, `Ghost`.

### معرّفات ثابتة للحفظ

معرّف أي عنصر = مساره القابل للقراءة: `main_combat_auto_farm`، ويمكن تثبيته يدويًا:

```lua
Section:Toggle({ Name = "Auto farm", Id = "auto_farm" })
```

بهذا لا تتأثر ملفات الحفظ إذا أضفت أو رتّبت عناصر جديدة في السكربت (كانت المشكلة في 1.0.0).

---

## 3. النافذة

```lua
Window:SetSize(800, 520)          -- مع حد أدنى آمن
Window:SetScale(1.1)              -- تصغير/تكبير الواجهة كلها
Window:Center()
Window:SetTransparency(0.2)
Window:SetCorner(12)
Window:SetBlur(true) ; Window:SetBlurSize(24)
Window:SetResizable(false)
Window:SetStatus("Farming 12/40") ; Window:GetStatus()
Window:SetFooter("build 42")
Window:Maximize() ; Window:Unmaximize() ; Window:ToggleMaximize() ; Window:IsMaximized()
Window:Minimize() ; Window:Restore() ; Window:IsMinimized()
Window:Show() ; Window:Hide() ; Window:Toggle() ; Window:IsVisible()
Window:SetToggleKey(Enum.KeyCode.Insert) ; Window:GetToggleKey()
Window:SetTitle("New") ; Window:SetSubtitle("sub")
Window:Search("delay") ; Window:FocusSearch() ; Window:HideSearch()
Window:SaveLayout() ; Window:LoadLayout() ; Window:ResetLayout() ; Window:GetLayout()
Window:SettingsTab() ; Window:Destroy()
```

اختصارات: `Right Shift` لإخفاء/إظهار النافذة (قابل للتغيير)، `Ctrl+F` للبحث، `Escape` لتفريغ البحث.

شارات التبويب:

```lua
Tab:SetBadge(3)      -- نقطة رقمية على التبويب
Tab:GetBadge()       -- nil / رقم
Tab:SetBadge(0)      -- إزالة
```

---

## 4. الإشعارات

```lua
Nova.Notify({
	Title = "Saved",
	Description = "Configuration written.",
	Type = "Success",              -- Info | Success | Warning | Error
	Duration = 3,                  -- 0 = لا يختفي تلقائيًا
	Key = "save",                  -- إشعار بنفس المفتاح يُستبدل بدل التكديس
	Actions = {
		{ Text = "Copy", Callback = function() end },
		{ Text = "Undo", Callback = function() end },
	},
})

Nova:NotifySuccess("Done", "All good")
Nova:NotifyError("Failed")
Nova:NotifyWarning("Careful", "check the settings")
Nova.Notify("Title", "Body")       -- اختصار

Nova.Notification:SetPosition("TopRight")   -- TopLeft | TopCenter | BottomLeft | BottomRight | BottomCenter
Nova.Notification:SetMaxVisible(4)
Nova.Notification:Clear()
```

---

## 5. الإعدادات (Save / Load / Export / Import / Auto Save)

```lua
Nova:SaveConfig("farm")        -- يحفظ القيم + الثيم + الصوت
Nova:LoadConfig("farm")

Nova.Config:List()             -- أسماء الملفات
Nova.Config:Rename("farm", "farm2")
Nova.Config:Delete("farm")
Nova.Config:Export("farm")     -- يرجع JSON كنص
Nova.Config:Import("farm2", text, true, true)   -- (overwrite, applyNow)

Nova.Config:SetAutoLoad(true)  -- يحمّل آخر إعداد عند التشغيل
Nova.Config:SetAutoSave(true, 10)  -- كتابة دورية كل 10 ثوانٍ
```

الملفات تروح في `NovaUI/` داخل مجلد الـ workspace الخاص بالـ executor. إذا لم تتوفر دوال
الملفات، تتحول المكتبة إلى الذاكرة فقط مع رسالة واضحة بدل خطأ.

---

## 6. الثيمات

11 ثيمًا مدمجًا: `Dark`, `Midnight`, `Carbon`, `Ocean`, `Amethyst`, `Emerald`, `Crimson`,
`Neon`, `Rose`, `Sand`, `Light`.

```lua
Nova:SetTheme("Neon")
Nova:SetAccent(Color3.fromRGB(255, 120, 0))
Nova.ThemeManager:SetColor("Background", Color3.fromRGB(10, 10, 12))
Nova.ThemeManager:SetRGB(true)          -- تدرّج ألوان تلقائي
Nova.ThemeManager:SetRGBSpeed(0.12)

-- ثيم مخصص + تصدير/استيراد JSON
Nova.ThemeManager:CreateTheme("Mine", Nova.Themes.Ocean, true)
local text = Nova.ThemeManager:ExportTheme("Mine")
Nova.ThemeManager:ImportTheme("Copied", text, true)
Nova.ThemeManager:DeleteCustomTheme("Copied")
```

`Nova.ThemeManager:OnApply(function(theme) ... end)` يتيح لك إعادة تلوين عناصر مخصصة بعد أي تغيير ثيم.

---

## 7. الاختصارات (Keybinds)

```lua
Section:Keybind({ Name = "Start", Key = Enum.KeyCode.F, Callback = function() end })
Section:Keybind({ Name = "Right click", Key = Enum.UserInputType.MouseButton2 })

Nova.Keybinds:GetAll()
Nova.Keybinds:SetEnabled(false)
Nova.Keybinds:Clear()
Nova.Keybinds:FindConflict(Enum.KeyCode.F, { Shift = false })
Nova.Keybinds:ComboString(entry)
```

- التعارض يُرفض مع رسالة توضّح أي إجراء يستخدم المفتاح.
- `element:Set(key)` يرجع `false, conflictEntry` عند التعارض.
- الضغط على `Escape` أثناء التسجيل يلغي، و`Backspace`/`Delete` يمسح الاختصار.

---

## 8. الواجهة البرمجية المساعدة

```lua
Nova.Version                 -- "1.1.0"
Nova:GetWindow()             -- النافذة الحالية
Nova:IsAlive()
Nova.Visible                 -- هل النافذة ظاهرة
Nova.Caps.Files              -- هل ملفات الـ executor متوفرة
Nova.Caps.Clipboard
Nova.Caps.identifyexecutor
Nova.Sound:SetVolume(0.5) ; Nova.Sound:SetMuted(true) ; Nova.Sound:SetEnabled(false)
Nova.Watermark:SetTitle("My Hub") ; Nova.Watermark:SetVisible(false)
Nova:Unload()                -- تنظيف كامل (يساوي Nova:Destroy())
```

---

## 9. ما الجديد في 1.1.0

**إصلاحات**

1. معرّفات العناصر ثابتة وقابلة للقراءة (كانت عدّادًا يتغير عند إضافة عنصر جديد فتُفقد الإعدادات).
2. تخزين مرجع البحث في الأقسام والأقسام الفرعية (كان يسرب مدخلات في السجل ولا يحدّث البحث بعد إعادة التسمية).
3. `Dropdown:SetOptions` ما يخلي قيمة محذوفة معلّقة.
4. `Slider` يدعم `Decimals` وصياغة عشرية حسب `Step` (كان يثبّت منزلتين).
5. `Keybind:Set` يرجع تفاصيل التعارض.
6. حذف القسم/القسم الفرعي ينظّف عناصره ومدخلات الإعدادات والبحث.

**إضافات**

- عناصر جديدة: `ProgressBar`, `TextArea`, `RadioGroup`, `Stat`, `Chip`.
- أنماط أزرار: `Variant`, `RightText`, `SetEnabled`, `SetText`.
- إشعارات: مواضع، أزرار إجراءات، مفتاح لمنع التكرار، إشعارات دائمة، `NotifySuccess/Error/Warning`.
- نافذة: تكبير/استعادة، تحجيم، شفافية، حواف، Blur، شريط حالة، شارات تبويب، حفظ/استعادة التخطيط، `Ctrl+F`.
- 4 ثيمات جديدة + RGB بسرعة قابلة للضبط + إنشاء/تصدير/استيراد ثيمات.
- إعدادات: تصدير/استيراد نصي، حفظ تلقائي دوري، رسائل أدق.
- اختصارات: دعم أزرار الماوس، `GetAll`, `Clear`.
- `Nova.ThemeManager:OnApply` لإعادة تلوين مخصصة.

---

## 10. الاختبارات

المستودع يحتوي بيئة Roblox وهمية (headless) واختبارات كاملة:

```bash
lua tests/run_tests.lua
```

تغطي 206 فحصًا: تحميل المكتبة، كل العناصر، الثيمات، الإشعارات، الحفظ/الاستيراد، ثبات
المعرّفات بعد إعادة ترتيب العناصر، حفظ التخطيط، و`Unload`.
