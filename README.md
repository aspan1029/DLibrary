# DLibrary

UI library untuk Roblox (client). Satu ModuleScript, tanpa dependensi luar.

Logo D mengambang selalu tampil. Ketuk logo untuk membuka atau menutup window.

## Pasang

1. Di Roblox Studio (atau Rustudio), buat **ModuleScript** bernama `DLibrary` di `ReplicatedStorage`.
2. Paste isi `DLibrary_v2.lua` ke dalamnya.
3. Buat **LocalScript** di `StarterPlayer > StarterPlayerScripts`, lalu paste isi `DLibraryDemo_v2.lua` (opsional, untuk coba-coba).

## Pemakaian cepat

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DLibrary = require(ReplicatedStorage:WaitForChild("DLibrary"))

local Window = DLibrary:CreateWindow({
	Title = "Nama Game",
	Subtitle = "Menu",
	ToggleKey = Enum.KeyCode.RightControl,
})

local Tab = Window:AddTab({ Title = "General" })
local Section = Tab:AddSection("Pengaturan")

Section:AddToggle({
	Title = "Fitur A",
	Default = false,
	Flag = "featureA",
	Callback = function(value)
		print("Fitur A:", value)
	end,
})
```

## Referensi API

### DLibrary

| Fungsi | Keterangan |
|---|---|
| `DLibrary:CreateWindow(config)` | Membuat window dan logo. Mengembalikan `Window`. |
| `DLibrary:Notify(config)` | Notifikasi di window aktif. |
| `DLibrary:RegisterTheme(name, overrides)` | Mendaftarkan tema baru berdasarkan Dark. |
| `DLibrary.Themes` | Tabel tema yang tersedia (`Dark`, `Light`, dan yang didaftarkan). |
| `DLibrary.Version` | Versi library. |

### Opsi `CreateWindow`

| Opsi | Tipe | Default | Keterangan |
|---|---|---|---|
| `Title` | string | `"DLibrary"` | Judul di title bar. |
| `Subtitle` | string | `"UI Library"` | Teks kecil di bawah judul. |
| `Theme` | string atau table | `"Dark"` | Nama tema, atau table `{ Base = "Dark", Accent = Color3... }`. |
| `ToggleKey` | `Enum.KeyCode` | `nil` | Tombol keyboard untuk membuka atau menutup. |
| `LogoImage` | string atau number | `nil` | Ikon logo (lihat "Ikon" di bawah). Kosong berarti logo D. |
| `Size` | `Vector2` | `780 x 500` | Ukuran dasar window (menyesuaikan layar). |
| `Open` | boolean | `false` | Buka window saat dibuat. |

### Window

| Metode | Keterangan |
|---|---|
| `AddTab({ Title, Icon })` | Menambah tab. Mengembalikan `Tab`. |
| `Show()`, `Hide()`, `Toggle()`, `IsOpen()` | Mengatur tampilan window. |
| `Minimize()`, `Restore()` | Mengecilkan ke title bar atau mengembalikan. |
| `SetTitle(text)`, `SetSubtitle(text)` | Mengubah teks di title bar. |
| `SetTheme(theme)` | Mengganti tema saat runtime. |
| `Notify(config)` | Notifikasi. |
| `Dialog(config)` | Dialog konfirmasi. Mengembalikan objek dengan `Close()`. |
| `GetFlag(name)`, `SetFlag(name, value, silent)` | Membaca atau mengatur nilai widget yang punya `Flag`. |
| `GetFlags()` | Snapshot semua flag sebagai table. |
| `Destroy()` | Menghapus UI. Aman dipanggil berkali-kali. |

### Tab dan Section

- `Tab:AddSection(title)` atau `Tab:AddSection({ Title = "..." })` mengembalikan `Section`.
- `Tab:Select()` membuat tab ini aktif.

### Widget (di `Section`)

Semua widget menerima `Title` dan `Description` (opsional). Widget yang menyimpan nilai juga menerima `Flag` dan `Callback`.

| Widget | Opsi utama | Metode |
|---|---|---|
| `AddLabel` | `Text` | `SetText`, `GetText` |
| `AddParagraph` | `Title`, `Content` | `SetContent` |
| `AddDivider` | - | - |
| `AddButton` | `Callback` | - |
| `AddToggle` | `Default`, `Callback`, `Flag` | `GetValue`, `SetValue(v, silent)` |
| `AddSlider` | `Min`, `Max`, `Step`, `Default`, `Suffix`, `Callback`, `Flag` | `GetValue`, `SetValue(v, silent)` |
| `AddDropdown` | `Options`, `Default`, `Callback`, `Flag` | `GetValue`, `SetValue(v, silent)` |
| `AddInput` | `Placeholder`, `Default`, `MaxLength`, `Numeric`, `Callback`, `Flag` | `GetValue`, `SetValue(v, silent)` |
| `AddKeybind` | `Default`, `Callback`, `OnChanged`, `Flag` | `GetValue`, `SetValue(v, silent)` |
| `AddColorPicker` | `Default` (Color3), `Callback`, `Flag` | `GetValue`, `SetValue(c, silent)` |

Semua widget punya `Destroy()`.

`silent = true` pada `SetValue` mengubah nilai tanpa memanggil `Callback`.

### Notifikasi

```lua
Window:Notify({
	Type = "success",      -- "info" | "success" | "warning" | "error"
	Title = "Berhasil",
	Content = "Pesan singkat",
	Icon = nil,            -- opsional, lihat "Ikon"
	Duration = 3,          -- detik, maksimum 30
})
```

Maksimum 4 notifikasi tampil bersamaan. Yang paling lama otomatis dihapus.

### Dialog

```lua
Window:Dialog({
	Title = "Lanjutkan?",
	Content = "Penjelasan singkat.",
	ConfirmText = "Lanjut",
	CancelText = "Batal",
	OnConfirm = function() end,
	OnCancel = function() end,
})
```

## Ikon

Roblox hanya bisa memuat gambar dari asset yang sudah di-upload. Format yang didukung:

- `"rbxassetid://123456789"`
- `123456789` (angka saja)
- `"rbxthumb://..."`

URL `http(s)://` tidak didukung. Library akan memberi peringatan dan memakai logo D.

Kalau `Icon` atau `LogoImage` kosong, logo D dengan gradien merah-kuning dipakai.

Cara mendapatkan ID: upload gambar di Roblox (Creator Dashboard atau Studio), lalu salin ID-nya.

## Tema

Tema bawaan: `Dark`, `Light`.

Tema kustom cukup menyebutkan token yang ingin diubah. Token yang tersedia:

`Background`, `Surface`, `SurfaceRaised`, `Border`, `TextPrimary`, `TextSecondary`, `Accent`, `OnAccent`, `Danger`, `Success`, `Warning`, `Info`, `Knob`.

```lua
DLibrary:RegisterTheme("Ocean", {
	Accent = Color3.fromRGB(64, 196, 255),
	OnAccent = Color3.fromRGB(4, 22, 36),
})

Window:SetTheme("Ocean")
```

## Flags

Flag memudahkan membaca dan mengatur nilai widget dari bagian lain kode.

```lua
Section:AddSlider({ Title = "Kecepatan", Min = 0, Max = 100, Default = 40, Flag = "speed" })

print(Window:GetFlag("speed"))
Window:SetFlag("speed", 75)
```

Nama flag harus unik dalam satu window. Flag yang sama dua kali akan menimbulkan error.

## Perilaku di layar sentuh dan portrait

- Di layar lebar (landscape atau desktop), tab tampil di sidebar kiri.
- Di layar sempit atau portrait, tab tampil sebagai baris horizontal di atas.
- Window bisa di-drag lewat title bar dan tidak bisa keluar sepenuhnya dari layar.
- Saat slider digeser, scroll halaman dikunci sementara.

## Catatan

- Library ini hanya berjalan di client. Memanggilnya dari server akan menimbulkan error.
- Hanya satu window utama yang aktif. Membuat window baru akan menghancurkan window sebelumnya dan memberi peringatan.
- Tab yang tidak aktif tidak menampilkan efek hover, karena background-nya transparan.

## Struktur file

| File | Isi |
|---|---|
| `DLibrary_v2.lua` | Library (ModuleScript) |
| `DLibraryDemo_v2.lua` | Demo lengkap (LocalScript) |
| `README.md` | Dokumentasi ini |
| `LICENSE` | Lisensi Apache 2.0 |

## Lisensi

Dilisensikan di bawah **Apache License 2.0**. Lihat file [LICENSE](LICENSE).

Copyright 2026 Aspan.
