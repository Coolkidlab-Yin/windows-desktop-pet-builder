# Windows 桌面小精靈製作器

用自己的寵物照片，讓 AI Agent 一步一步製作可拖曳、會看滑鼠、會跑動、會撿球，也能在獨立模式跟著鼓點點頭的 Windows 桌面小精靈。

這個 repository 提供：

- 完整繁體中文教學
- 可直接貼給 Codex、Claude Code 或其他程式型 AI Agent 的主提示詞
- 可安裝的 `windows-desktop-pet-builder` Skill
- Windows 環境檢查與專案初始化腳本
- 五幀全身點頭圖切割、去背與對齊腳本
- 素材、物理動畫與驗收規格

不包含任何私人寵物照片，也不要求關閉 Windows 安全功能。

## 快速開始

### 1. 下載

在 GitHub 頁面選擇 **Code → Download ZIP**，解壓縮到任意資料夾。

也可以使用 Git：

```powershell
git clone https://github.com/Coolkidlab-Yin/windows-desktop-pet-builder.git
cd windows-desktop-pet-builder
```

### 2. 檢查 Windows 環境

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File `
  ".\skill\windows-desktop-pet-builder\scripts\check-prerequisites.ps1" `
  -PhotoFolder "D:\你的寵物照片" `
  -RequireLoopbackAudio
```

### 3. 選擇使用方式

- 一般使用者：閱讀[完整教學](docs/完整教學.zh-TW.md)。
- 交給 AI Agent：複製[AI Agent 主提示詞](prompts/AI-Agent-主提示詞.md)。
- Codex 使用者：將 Skill 複製到自己的 skills 目錄。

```powershell
$destination = Join-Path $env:USERPROFILE ".codex\skills\windows-desktop-pet-builder"
Copy-Item ".\skill\windows-desktop-pet-builder" $destination -Recurse
```

安裝後可對 Codex 說：

```text
使用 $windows-desktop-pet-builder，參考 D:\我的寵物照片，製作半寫實 2.5D Windows 桌面小精靈，並加入只偵測鼓點的獨立全身點頭模式。
```

## 隱私與安全

- 只使用你擁有權利的照片與素材。
- `assets/photos/` 預設不提交到 GitHub。
- 不把 API Key、登入資料或私人照片寫入程式碼。
- 若 Windows 阻擋未簽章 EXE，使用原始碼啟動器或正式簽章；不要停用 Smart App Control。

## 文件

- [完整教學](docs/完整教學.zh-TW.md)
- [AI Agent 主提示詞](prompts/AI-Agent-主提示詞.md)
- [Skill 本體](skill/windows-desktop-pet-builder/SKILL.md)

## License

[MIT](LICENSE)
