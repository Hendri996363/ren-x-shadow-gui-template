# REN X SHADOW GUI Template

Template GUI standalone bergaya dark glass untuk script Lua/Luau. Template ini menyediakan shell UI reusable—dashboard, sidebar, search, tab, card, toggle, slider, sub-option, locked/VIP example, notification, minimize/floating dock, drag window, dan konfigurasi tampilan.

> **Penting:** Template ini hanya berisi UI dan contoh callback. Tidak ada logic gameplay, ESP, aimbot, remote event, farming, combat automation, atau fitur game-specific di dalam template.

## File

- `ren_x_shadow_gui_template_complete.lua` — versi lengkap dengan Dashboard overview dan tab Main berisi contoh referensi lengkap: System Status 100/100, Auto Farm toggle, VIP/Locked card, serta Unlock VIP Feature. Juga tersedia Elements catalog, slider, Select dropdown, dan Config & UI.

## Fitur UI

- Branding REN X SHADOW dengan tema hitam, silver, dan violet.
- Sidebar: Dashboard, Main, Visuals, Combat, Misc, Config, Elements, Config & UI.
- Search bar untuk menyaring feature card berdasarkan title dan description.
- Feature card full-width yang nyaman untuk mobile.
- Tab Main langsung menampilkan contoh utama seperti pada referensi; Dashboard hanya digunakan sebagai overview.
- Toggle baru yang konsisten dengan contoh di tab Main pada seluruh feature card, slider drag, Select dropdown, sub-option drawer untuk kompatibilitas API, tag VIP/BETA, progress/status card, dan locked button.
- Minimize window ke floating logo, drag window, notifikasi, dan API global untuk menambah feature.

## Cara menjalankan

Salin isi file `ren_x_shadow_gui_template_complete.lua` ke executor yang Anda gunakan. File ini adalah versi lengkap dan menjadi satu-satunya template yang dipelihara.

Jika file berada di repository ini, URL raw-nya berbentuk:

```lua
local guiSource = game:HttpGet(
    "https://raw.githubusercontent.com/Hendri996363/ren-x-shadow-gui-template/main/ren_x_shadow_gui_template_complete.lua"
)
loadstring(guiSource)()
```

Atau gunakan loader Anda sendiri:

```lua
loadstring(game:HttpGet("URL_RAW_TEMPLATE_ANDA"))()
```

Template membuat objek berikut:

```lua
_G.RenxShadowGUI
_G.RenxShadowAddFeature
_G.RenxShadowGUIReady
```

## Integrasi feature

Gunakan API `AddFeature` setelah template selesai dimuat:

```lua
local GUI = _G.RenxShadowGUI
if not GUI then
    warn("REN X SHADOW GUI belum siap")
    return
end

GUI:AddFeature({
    Tab = "Main",
    Title = "Example Feature",
    Desc = "Contoh toggle yang bisa dihubungkan ke logic Anda.",
    Flag = "ExampleFeature",
    Default = false,
    Callback = function(enabled)
        print("Example Feature:", enabled)
        -- Hubungkan logic feature Anda di sini.
    end,
})
```

Alias global juga tersedia:

```lua
_G.RenxShadowAddFeature({
    Tab = "Misc",
    Title = "Utility Example",
    Desc = "Contoh feature utility.",
    Flag = "UtilityExample",
    Default = false,
    Callback = function(enabled)
        -- Logic feature Anda.
    end,
})
```

Tab yang tersedia pada versi complete:

```text
Dashboard
Main
Visuals
Combat
Misc
Config
Elements
Config & UI
```

Gunakan `Main`, `Visuals`, `Combat`, `Misc`, `Config`, `Elements`, atau `Config & UI` untuk feature baru. `Dashboard` dipakai untuk overview, sedangkan contoh UI utama ada di `Main`.

## Menunggu UI siap

Jika loader Anda berjalan asynchronous, tunggu flag berikut sebelum mendaftarkan feature:

```lua
repeat
    task.wait()
until _G.RenxShadowGUIReady == true

local GUI = _G.RenxShadowGUI
```

## Toggle dengan loop aman

Jangan memakai `while true do` tanpa kondisi stop. Engine menyediakan `BindLoop` dan `UnbindLoop`:

```lua
local GUI = _G.RenxShadowGUI
local RunService = game:GetService("RunService")

GUI:AddFeature({
    Tab = "Main",
    Title = "Loop Example",
    Desc = "Contoh loop yang berhenti saat toggle dimatikan.",
    Flag = "LoopExample",
    Default = false,
    Callback = function(enabled)
        if enabled then
            GUI:BindLoop("LoopExample", RunService.Heartbeat, function()
                -- Satu langkah logic per heartbeat.
            end)
        else
            GUI:UnbindLoop("LoopExample")
        end
    end,
})
```

Saat UI ditutup, template memanggil `UnbindAll()` untuk membersihkan loop yang terdaftar.

## Slider

```lua
GUI:AddFeature({
    Tab = "Config & UI",
    Title = "Speed Setting",
    Desc = "Contoh slider dengan rentang 1 sampai 100.",
    Flag = "SpeedSetting",
    Default = false,
    Sliders = {
        {
            Key = "SpeedValue",
            Label = "Speed",
            Min = 1,
            Max = 100,
            Step = 1,
            Default = 25,
            OnChanged = function(value)
                print("Speed value:", value)
            end,
        },
    },
})
```

Parameter slider: `Key`, `Label`, `Min`, `Max`, `Step`, `Default`, dan `OnChanged`.

Pada versi terbaru, slider bisa dioperasikan dengan tiga cara: geser track menggunakan mouse, sentuh/geser track pada perangkat mobile, atau gunakan tombol `-` dan `+`. Drag mobile memakai event touch-move global agar tetap mengikuti jari walaupun input berpindah dari hitbox slider. Nilai akan mengikuti `Step`, lalu dibatasi otomatis antara `Min` dan `Max`.

Baca nilai terakhir dengan:

```lua
local value = GUI:GetValue("SpeedValue", 25)
```

## Select dropdown

Versi complete menyediakan Select dropdown reusable. Contoh ini membuka drawer pilihan saat tombol nilai atau panah ditekan:

```lua
GUI:AddFeature({
    Tab = "Elements",
    Title = "Vehicle Select",
    Desc = "Pilih salah satu opsi.",
    Flag = "VehicleSelect",
    Default = false,
    Select = {
        Key = "VehicleValue",
        Default = "Sedan",
        Options = { "Sedan", "SUV", "Motorcycle", "Truck" },
        Callback = function(value)
            print("Pilihan:", value)
        end,
    },
})
```

Baca pilihan terakhir dengan:

```lua
local selected = GUI:GetSelect("VehicleValue", "Sedan")
```

Contoh `Example Toggle` lama dan nested toggle duplikat sudah dihapus dari template complete. Semua tab yang memakai `AddFeature` sekarang menggunakan toggle baru yang sama seperti di `Main`; tidak ada lagi renderer toggle lama di `Elements`, `Misc`, `Config & UI`, `Visuals`, atau `Combat`. `SubOptions` tetap didukung untuk kompatibilitas integrasi lama, tetapi tidak lagi dipakai oleh contoh utama.

## Sub-option

```lua
GUI:AddFeature({
    Tab = "Visuals",
    Title = "Visual Module",
    Desc = "Contoh feature dengan opsi tambahan.",
    Flag = "VisualModule",
    Default = false,
    SubOptions = {
        {
            Key = "ShowNames",
            Label = "Show names",
            Default = true,
            Callback = function(enabled) print("Show names:", enabled) end,
        },
        {
            Key = "ShowDistance",
            Label = "Show distance",
            Default = false,
            Callback = function(enabled) print("Show distance:", enabled) end,
        },
    },
})
```

## Tag dan VIP example

`Tag` hanya mengubah tampilan card. Sistem entitlement/key tidak termasuk dalam template dan harus dibuat terpisah oleh pemilik script.

```lua
GUI:AddFeature({
    Tab = "Main",
    Title = "Premium Module",
    Desc = "Contoh card dengan tag VIP.",
    Tag = "VIP",
    Flag = "PremiumModule",
    Default = false,
})
```

## Notifikasi

```lua
GUI:Notify("Module", "Feature berhasil dijalankan", 2)
```

## Menyesuaikan tema

Palet utama berada di tabel `Theme` pada source template:

- `ObsidianVoid` — background paling gelap.
- `ObsidianPanel` — panel sidebar dan workspace.
- `ObsidianCard` — permukaan card.
- `RoyalAmethyst` — aksen ungu utama.
- `AmethystGlow` — highlight dan glow.
- `PurpleAccent` — aksen tombol dan outline.
- `PureWhite` — teks utama.
- `TextSecondary` — teks deskripsi.
- `BorderSubtle` — border normal.

## Asset logo

Asset logo dikonfigurasi di bagian `RENX_ASSETS`:

```lua
local RENX_ASSETS = {
    logo_id = "rbxassetid://81123012654017",
    bg_id = "rbxassetid://81123012654017",
    bg_transparency = 0.78,
    minisize_logo_id = "rbxassetid://81123012654017",
}
```

Ganti asset ID hanya dengan asset yang Anda miliki atau boleh Anda gunakan.

## Struktur integrasi yang disarankan

Pisahkan UI dan logic:

```text
main.lua
modules/
  gui.lua
  features.lua
  state.lua
```

Urutan integrasi:

1. Muat template GUI.
2. Tunggu `_G.RenxShadowGUIReady == true` jika diperlukan.
3. Daftarkan feature dengan `GUI:AddFeature(...)`.
4. Simpan state toggle di tabel milik script Anda.
5. Bersihkan loop ketika toggle off atau UI ditutup.
6. Jangan mengubah engine UI jika cukup memakai API `AddFeature`.

## Kompatibilitas dan catatan

- Template ditulis untuk Luau/Roblox dan memakai Instance UI native.
- Lucide icon library dimuat secara opsional; jika gagal, template memakai fallback sederhana.
- Terdapat shim kompatibilitas untuk beberapa environment yang tidak menyediakan seluruh API `task` atau filesystem.
- Template menghapus `RenXShadowGui` lama saat startup agar tidak terjadi duplikasi instance.
- Jangan menjalankan template berulang kali saat masih loading.
- Jangan memasukkan credential, key pribadi, webhook rahasia, atau source payload ke repository public.

## Lisensi dan penggunaan

Template ini disediakan sebagai fondasi UI reusable untuk project REN X SHADOW. Sesuaikan callback, asset, dan branding dengan hak penggunaan Anda sendiri.

**REN × SHADOW © 2026**
