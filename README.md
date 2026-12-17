# DLibrary

UI library Roblox berbasis Luau untuk developer yang dijalankan di **client**. Dilengkapi dengan logo mengambang (*floating button*), dukungan layout responsif (desktop & mobile/compact), sistem tema, notifikasi, dialog, dan pembersihan resource otomatis (*janitor*).

- **Versi:** `1.0.0`
- **Lingkungan:** Client (`LocalScript` atau modul yang dipanggil dari client)
- **Komponen Utama:** `Window` → `Tab` → `Section` → Widgets

---

## Fitur Utama

- **Logo Mengambang:** Selalu tampil di layar; ketuk logo untuk membuka atau menutup window.
- **Responsif (Desktop & Mobile):** Otomatis berpindah dari layout sidebar vertikal ke tab bar horizontal saat lebar layar `< 640px` atau mode portrait.
- **Drag & Drop + Clamping:** Window dapat digeser melalui title bar dan posisinya otomatis dijaga agar tidak keluar dari viewport.
- **Dukungan ToggleKey:** Buka/tutup window dengan shortcut keyboard (`Enum.KeyCode`).
- **Safe Callbacks:** Setiap callback user dijalankan dengan `pcall` agar error pada callback tidak merusak UI.
- **Notifikasi & Dialog:** Notifikasi stack otomatis (maksimal 4 aktif, durasi maksimal 30 detik) dan modal dialog konfirmasi.
- **Manajemen Memori:** Koneksi, instance, dan tween dibersihkan otomatis saat `Destroy()` dipanggil.

---

## Pemasangan

1. Masukkan file library sebagai **ModuleScript** bernama `DLibrary` di dalam **`ReplicatedStorage`**.
2. Panggil modul dari **LocalScript** (misalnya di `StarterPlayerScripts` atau `StarterGui`).

---

## Contoh Pemakaian Cepat

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DLibrary = require(ReplicatedStorage:WaitForChild("DLibrary"))

-- Membuat Window
local Window = DLibrary:CreateWindow({
	Title = "DLibrary",
	Subtitle = "UI Library",
	Theme = "Dark",
	ToggleKey = Enum.KeyCode.RightControl,
	Open = true, -- opsional, langsung buka saat dibuat
})

-- Menambahkan Tab & Section
local Tab = Window:AddTab({
	Title = "General",
	Icon = "home", -- bisa teks (huruf pertama dipakai) atau rbxassetid://...
})

local Section = Tab:AddSection("Example Controls")

-- Menambahkan Widget
Section:AddLabel({ Text = "Selamat datang di DLibrary!" })

Section:AddButton({
	Title = "Tampilkan Notifikasi",
	Description = "Menampilkan pesan toast di pojok layar.",
	Callback = function()
		Window:Notify({
			Title = "Berhasil",
			Content = "Tombol berhasil diklik!",
			Duration = 3,
		})
	end,
})

Section:AddToggle({
	Title = "Example Toggle",
	Description = "Aktifkan atau nonaktifkan fitur.",
	Default = false,
	Callback = function(value)
		print("Toggle:", value)
	end,
})

Section:AddSlider({
	Title = "WalkSpeed",
	Min = 16,
	Max = 100,
	Step = 1,
	Default = 16,
	Callback = function(value)
		print("Slider:", value)
	end,
})

Section:AddDropdown({
	Title = "Pilih Mode",
	Options = { "Normal", "Cepat", "Lambat" },
	Default = "Normal",
	Callback = function(selected)
		print("Dropdown:", selected)
	end,
})

Section:AddInput({
	Title = "Nama",
	Placeholder = "Ketik sesuatu...",
	Default = "",
	MaxLength = 32,
	Numeric = false,
	Callback = function(text)
		print("Input:", text)
	end,
})

Section:AddKeybind({
	Title = "Aksi Cepat",
	Default = Enum.KeyCode.E,
	Callback = function(key)
		print("Keybind ditekan:", key.Name)
	end,
	OnChanged = function(newKey)
		print("Keybind diubah ke:", newKey and newKey.Name or "None")
	end,
})

Section:AddColorPicker({
	Title = "Warna Aksen",
	Default = Color3.fromRGB(255, 182, 41),
	Callback = function(color)
		print("Color:", color)
	end,
})
```

---

## Referensi API

### `DLibrary`

| Method / Properti | Deskripsi |
| :--- | :--- |
| `DLibrary.Version` | String versi library (`"1.0.0"`). |
| `DLibrary.Themes` | Tabel tema yang tersedia (saat ini: `Dark`). |
| `DLibrary:CreateWindow(config)` | Membuat window baru dan mengembalikan objek `Window`. |
| `DLibrary:Notify(config)` | Mengirim notifikasi ke window aktif saat ini (shortcut dari `Window:Notify`). |

#### Konfigurasi `DLibrary:CreateWindow(config)`
| Key | Tipe | Default | Keterangan |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `"DLibrary"` | Judul utama window. |
| `Subtitle` | `string` | `"UI Library"` | Subjudul di bawah judul utama. |
| `Theme` | `string` | `"Dark"` | Nama tema dari `DLibrary.Themes`. |
| `ToggleKey` | `Enum.KeyCode?` | `nil` | Tombol keyboard untuk buka/tutup window. |
| `LogoImage` | `string?` | `nil` | `rbxassetid://...` untuk mengganti ikon logo default. |
| `Size` | `Vector2` | `Vector2.new(760, 480)` | Ukuran dasar window (menyesuaikan viewport). |
| `Open` | `boolean` | `false` | Jika `true`, window langsung ditampilkan saat dibuat. |

---

### `Window`

| Method | Deskripsi |
| :--- | :--- |
| `Window:Show()` | Menampilkan window dengan animasi scale. |
| `Window:Hide()` | Menyembunyikan window. |
| `Window:Toggle()` | Membuka jika tertutup, menutup jika terbuka. |
| `Window:IsOpen()` | Mengembalikan `boolean` status visibilitas window. |
| `Window:Minimize()` | Melipat window sehingga hanya title bar yang terlihat. |
| `Window:Restore()` | Mengembalikan ukuran window dari mode minimize. |
| `Window:SetTheme(name)` | Mengganti tema window yang sedang aktif. |
| `Window:AddTab(config)` | Menambahkan tab baru (`Title` wajib, `Icon` opsional). |
| `Window:Notify(config)` | Menampilkan notifikasi (`Title`, `Content`, `Duration`). |
| `Window:Dialog(config)` | Menampilkan dialog modal (`Title`, `Content`, `ConfirmText`, `CancelText`, `OnConfirm`, `OnCancel`). |
| `Window:Destroy()` | Menghancurkan window dan membersihkan semua koneksi/tween. |

---

### `Tab` & `Section`

| Method | Deskripsi |
| :--- | :--- |
| `Tab:Select()` | Mengaktifkan tab tersebut. |
| `Tab:AddSection(config)` | Menerima `string` judul atau tabel `{ Title = "..." }`. |

---

### Widgets (`Section`)

Semua widget (kecuali `AddDivider`) mengembalikan objek yang memiliki method `:Destroy()`. Widget yang menyimpan nilai (`Label`, `Paragraph`, `Toggle`, `Slider`, `Dropdown`, `Input`, `Keybind`, `ColorPicker`) juga menyediakan method getter/setter:

- **`AddLabel({ Text })`** → `:SetText(text)`, `:GetText()`, `:Destroy()`
- **`AddParagraph({ Title?, Content })`** → `:SetContent(text)`, `:Destroy()`
- **`AddDivider()`** → `:Destroy()`
- **`AddButton({ Title, Description?, Callback? })`** → `:Destroy()`
- **`AddToggle({ Title?, Description?, Default?, Callback? })`** → `:GetValue()`, `:SetValue(bool, silent?)`, `:Destroy()`
- **`AddSlider({ Title?, Min?, Max?, Step?, Default?, Callback? })`** → `:GetValue()`, `:SetValue(number, silent?)`, `:Destroy()`
- **`AddDropdown({ Title?, Description?, Options, Default?, Callback? })`** → `:GetValue()`, `:SetValue(string, silent?)`, `:Destroy()`
- **`AddInput({ Title?, Description?, Placeholder?, Default?, MaxLength?, Numeric?, Callback? })`** → `:GetValue()`, `:SetValue(string, silent?)`, `:Destroy()`
- **`AddKeybind({ Title?, Description?, Default?, Callback?, OnChanged? })`** → `:GetValue()`, `:SetValue(KeyCode?, silent?)`, `:Destroy()`
- **`AddColorPicker({ Title?, Description?, Default?, Callback? })`** → `:GetValue()`, `:SetValue(Color3, silent?)`, `:Destroy()`

> **Catatan:** Parameter `silent = true` pada `:SetValue(value, silent)` memperbarui tampilan UI tanpa memicu `Callback`.

---

## Tema (`DLibrary.Themes`)

Saat ini tersedia tema **`Dark`**. Kamu bisa menambahkan tema kustom ke dalam `DLibrary.Themes` dengan properti warna:
`Background`, `Surface`, `SurfaceRaised`, `Border`, `TextPrimary`, `TextSecondary`, `Accent`, `OnAccent`, `Danger`, dan `Knob`.