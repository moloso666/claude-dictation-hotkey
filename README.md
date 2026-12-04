# Claude Dictation Hotkey

**One key to start and stop dictation in the Claude desktop app on macOS.**

The Claude app has built-in dictation (the microphone in the prompt box), but no keyboard shortcut for it. This [Hammerspoon](https://www.hammerspoon.org/) Spoon adds one:

- **Press F5** (the 🎙 dictation key on Apple keyboards) → same as clicking the microphone. Press again to stop.
- **Only while Claude is in front.** In every other app, F5 and any extra hotkey keep their normal behaviour.
- **Never fails silently.** If a Claude update moves or renames the button, you get an on-screen alert and a notification saying so.
- Optional extra chord hotkey (e.g. ⌃⌥D). Alerts follow your macOS language (English or Chinese). Everything configurable.

> Unofficial community tool. Not affiliated with or endorsed by Anthropic.

[中文说明在下面 ↓](#中文说明)

## Install

1. Install Hammerspoon: `brew install --cask hammerspoon` (or download it from hammerspoon.org) and open it.
2. Give it Accessibility permission: **System Settings → Privacy & Security → Accessibility → Hammerspoon on**.
3. Put `ClaudeDictation.spoon` in `~/.hammerspoon/Spoons/`:
   ```bash
   git clone https://github.com/moloso666/claude-dictation-hotkey.git
   mkdir -p ~/.hammerspoon/Spoons
   ln -s "$PWD/claude-dictation-hotkey/ClaudeDictation.spoon" ~/.hammerspoon/Spoons/
   ```
4. Add to `~/.hammerspoon/init.lua`:
   ```lua
   hs.loadSpoon("ClaudeDictation")
   spoon.ClaudeDictation:start()
   ```
5. Menu bar 🔨 → **Reload Config**. Switch to Claude and press F5.

Optional: `hs.autoLaunch(true)` in `init.lua` starts Hammerspoon at login.

## Configure

All settings go before `:start()`:

```lua
hs.loadSpoon("ClaudeDictation")
local cd = spoon.ClaudeDictation

cd.useF5 = true                                        -- F5 / dictation key (default true)
cd:bindHotkeys({ toggle = { { "ctrl", "alt" }, "d" } }) -- extra chord hotkey (optional)
cd.language = "zh"                                     -- force alert language; default follows macOS
cd.logFile = nil                                       -- disable the log file
-- cd.f5KeyCodes = { [97] = true }                     -- use another single key instead (97 = F6)

cd:start()
```

| Setting | Default | What it does |
|---|---|---|
| `useF5` | `true` | Use F5 as the toggle key while Claude is frontmost. |
| `f5KeyCodes` | `{[176]=true,[96]=true}` | Key codes treated as the toggle key. Apple's 🎙 key sends 176; F5 in "standard function keys" mode or on many external keyboards sends 96. |
| `bindHotkeys{toggle=…}` | none | An additional chord hotkey, active only in Claude. |
| `language` | `nil` (follow macOS) | Alert language. By default it follows the first language in System Settings → General → Language & Region: Chinese shows Chinese alerts, anything else English. Set `"en"` or `"zh"` to force one. |
| `labels` | see source | Accessibility labels that identify the microphone. Edit if Claude renames it. |
| `logFile` | `~/.hammerspoon/claude_dictation.log` | Log path, or `nil`. |
| `verifyDelay` | `1.5` | Seconds before checking that the microphone actually toggled. |

## How it works

1. Claude's desktop app is built on Electron, which hides its web content from macOS accessibility until asked. The Spoon sets `AXManualAccessibility` on the app.
2. It looks in the focused Claude window for a **checkbox** whose accessibility label is "Press and hold to record" (or "Stop dictation" while recording), and sends it `AXPress`. That's exactly a click: no mouse movement, no coordinates.
3. It reads the checkbox value afterwards. If it didn't flip, you get an alert.
4. F5 is caught with an event tap and swallowed only while Claude is frontmost, so macOS's own dictation doesn't pop up as well. Chord hotkeys wait for you to release the modifiers first, because Ctrl+click is a right-click on macOS.

## Troubleshooting

| Alert | Meaning |
|---|---|
| *Claude is busy; the microphone is hidden* | While Claude is replying, the Stop button replaces the microphone. Wait or press Stop. |
| *Couldn't find Claude's microphone button* | The UI changed, or Claude is in a language other than English. Run `spoon.ClaudeDictation:dump()` in the Hammerspoon Console, find the microphone's label, and add it (lower-case) to `spoon.ClaudeDictation.labels`. |
| *Pressed the microphone but nothing changed* | The button exists but didn't react. Try clicking it with the mouse; if that works, please open an issue. |
| *Hammerspoon has no Accessibility permission* | See install step 2. |
| Nothing at all | Check that the 🔨 is in the menu bar and the config reloaded. F5 doing macOS dictation inside Claude means the event tap isn't running; reload the config. |

Tested on macOS 14 (Sonoma), Apple Silicon MacBook Pro, Claude desktop app as of December 2026.

## License

MIT. See [LICENSE](LICENSE).

---

## 中文说明

**在 Claude 桌面 app 里按一个键，开始 / 停止听写。**

Claude 自带听写（输入框里的麦克风），但没有快捷键。这个 Hammerspoon Spoon 补上：

- **按 F5**（苹果键盘上带 🎙 的听写键）= 用鼠标点麦克风，再按一次停止。
- **只在 Claude 在前台时生效**，其他 app 里 F5 照旧是系统听写。
- **不会静默失败**：Claude 更新后找不到按钮或按了没反应，会弹提示。
- 可以加一个组合键（比如 ⌃⌥D），提示语言跟随系统语言。

安装：按上面 Install 1–5 步做。提示语言默认跟随系统（系统设置 → 通用 → 语言与地区里排第一的语言）：中文显示中文提示，其他显示英文。想固定中文，在 `:start()` 前加 `spoon.ClaudeDictation.language = "zh"`。

Claude 回复时麦克风会被 Stop 按钮替换，这时按键只会提示「麦克风按钮暂时隐藏」。Claude 界面不是英文时，标签会不同：在 Hammerspoon Console 运行 `spoon.ClaudeDictation:dump()` 找到麦克风的标签，加进 `labels`。

非官方工具，与 Anthropic 无关。
