# Windows 桌面小精靈製作器

用自己的寵物照片，讓 AI Agent 一步一步製作可拖曳、會看滑鼠、會跑跳、會撿球的 Windows 桌面小精靈。

## 兩種做法

1. **網頁版**：不用安裝 Claude Code 或 Codex。先照頁面上的指令，請 ChatGPT 把寵物畫成動作圖，再把圖放進[網頁版製作器](https://www.coolkidlab.com/workflows/windows-desktop-pet-builder.html)。去背和切圖都在瀏覽器裡完成，最後下載一個 zip，裡面有切好的圖和播放程式。網頁版做出來的桌寵不會撿球。播放程式的原始碼在 [desktop-pet-player](https://github.com/Coolkidlab-Yin/desktop-pet-player)。
2. **這裡的教學**：想要包含撿球在內的完整功能，或想自己修改細節，就照這個 repository 的教學，請 Claude Code 或 Codex 從頭製作。

這個 repository 提供：

- 完整繁體中文教學
- 可直接貼給 Codex、Claude Code 或其他程式型 AI Agent 的主提示詞
- 可安裝的 `windows-desktop-pet-builder` Skill
- Windows 環境檢查與專案初始化腳本
- 素材、物理動畫與驗收規格

不包含任何私人寵物照片，也不要求關閉 Windows 安全功能。

## 你需要什麼

| 要準備的 | 說明 |
|---|---|
| Windows 10 或 11 | .NET Framework 的 C# 編譯器與 WPF 是系統內建的，第 2 步的環境檢查會確認這兩項。走純程式碼（code-behind）的做法就不必另外安裝 .NET SDK；**但如果你的 AI 選擇用 XAML 描述介面，編譯 XAML 需要 MSBuild，那就得裝 SDK 或 Visual Studio Build Tools**（環境檢查不會檢查 MSBuild，這條要自己留意） |
| 8–20 張寵物照片 | 正面、左側、右側、坐、趴、表情特寫各幾張。角度越齊，做出來越像牠 |
| 一個 AI Agent | Codex、Claude Code 或其他程式型 agent，用來讀 Skill 帶你做 |
| 能生圖的地方 | 建議 ChatGPT 網頁版。**不需要 API key、不需要串接**——Agent 會把 prompt 寫好給你，你貼過去生圖，再把圖帶回來。但「不用 API key」不等於免費：一隻完整的小精靈大約要 8–12 張過稿的圖，加上重生的次數，免費額度通常撐不完，實務上要有付費方案 |

生圖有一個關鍵作法：**同一張圖裡一次要多個角度**，不要一個姿勢生一次。
分開生的每一次，AI 都會把嘴長、眼距、毛色斑紋重新想像一遍，拼起來就會有那種
模糊、像黏起來的感覺。作法與可直接用的 prompt 範本在
[素材規格](skill/windows-desktop-pet-builder/references/asset-spec.md)。

## 快速開始

### 1. 下載

建議用 Git，直接可以跑：

```powershell
git clone https://github.com/Coolkidlab-Yin/windows-desktop-pet-builder.git
cd windows-desktop-pet-builder
```

也可以在 GitHub 頁面選擇 **Code → Download ZIP** 解壓縮，但**多兩個步驟**：

第一，解壓出來的資料夾會多一截尾巴，叫 `windows-desktop-pet-builder-main`，
後面的指令要 `cd` 進去。

第二，用檔案總管解壓出來的檔案會被標記為「來自網際網路」，而下一步指令用的
`RemoteSigned` 執行原則不給跑「來自網際網路又沒有數位簽章」的 `.ps1`。
解壓後先在該資料夾跑一次解除封鎖：

```powershell
Get-ChildItem -Recurse -File | Unblock-File
```

沒跑這行的話，下一步的環境檢查會被擋下來，訊息長這樣（實測）：

```text
File ...\check-prerequisites.ps1 cannot be loaded. The file ... is not
digitally signed. You cannot run this script on the current system.
    + FullyQualifiedErrorId : UnauthorizedAccess
```

（中文版 Windows 會顯示對應的「未經數位簽署」字樣。）
不是你電腦有問題，也不是腳本有毒，是那個標記造成的。
用 `git clone` 取得的檔案不會有這個標記——git 不走 Windows 的附件安全機制，
所以上面推薦 clone。

### 2. 檢查 Windows 環境

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File `
  ".\skill\windows-desktop-pet-builder\scripts\check-prerequisites.ps1" `
  -PhotoFolder "D:\你的寵物照片"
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
使用 $windows-desktop-pet-builder，參考 D:\我的寵物照片，製作半寫實 2.5D Windows 桌面小精靈。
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
