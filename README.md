# Claude Dictation Hotkey

**One key to start and stop dictation in the Claude desktop app on macOS.**

![Press F5, speak, press F5 again: the text lands in Claude's prompt box](docs/demo.gif)

The Claude app has built-in dictation (the microphone in the prompt box), but no keyboard shortcut for it. This [Hammerspoon](https://www.hammerspoon.org/) Spoon adds one:

- **Press F5** (the 🎙 dictation key on Apple keyboards) → same as clicking the microphone. Press again to stop.
- **Works in both the Chat and Code tabs.**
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
cd.showKeyPress = true                                 -- demo mode: show "🎙 F5" on screen when pressed
-- cd.f5KeyCodes = { [97] = true }                     -- use another single key instead (97 = F6)

cd:start()
```

| Setting | Default | What it does |
|---|---|---|
| `useF5` | `true` | Use F5 as the toggle key while Claude is frontmost. |
| `f5KeyCodes` | `{[176]=true,[96]=true}` | Key codes treated as the toggle key. Apple's 🎙 key sends 176; F5 in "standard function keys" mode or on many external keyboards sends 96. |
| `bindHotkeys{toggle=…}` | none | An additional chord hotkey, active only in Claude. |
| `language` | `nil` (follow macOS) | Alert language. By default it follows the first language in System Settings → General → Language & Region: Chinese shows Chinese alerts, anything else English. Set `"en"` or `"zh"` to force one. |
| `targets` | see source | Which controls start / stop dictation (role + label). Edit if Claude renames them. |
| `showKeyPress` | `false` | Demo mode: flashes the key ("🎙 F5") over Claude's prompt box on every press, so screen recordings show what was pressed. |
| `logFile` | `~/.hammerspoon/claude_dictation.log` | Log path, or `nil`. |
| `verifyDelay` | `1.5` | Seconds before checking that the microphone actually toggled. |

## Recording a demo

Turn on `spoon.ClaudeDictation.showKeyPress = true` and reload. Each press flashes a small "🎙 F5" badge just above Claude's prompt box for about a second, so it lands inside a ⌘⇧5 "Record Selected Portion" capture of the Claude window. Turn it off again afterwards.

## How it works

1. Claude's desktop app is built on Electron, which hides its web content from macOS accessibility until asked. The Spoon sets `AXManualAccessibility` on the app.
2. It looks in the focused Claude window for the dictation control and sends it `AXPress`. That's exactly a click: no mouse movement, no coordinates.

   | Tab | Idle | While recording (pressed to stop) |
   |---|---|---|
   | Code | checkbox "Press and hold to record" | checkbox "Stop dictation" |
   | Chat | button "Dictate" | button "Finish dictation" (keeps the text; "Cancel dictation" is never pressed) |

   Buttons are matched by their exact label, so transcript buttons that merely mention "dictation" and the separate "Use voice mode" button are never pressed.
3. It checks the control again afterwards. If nothing changed, you get an alert.
4. F5 is caught with an event tap and swallowed only while Claude is frontmost, so macOS's own dictation doesn't pop up as well. Chord hotkeys wait for you to release the modifiers first, because Ctrl+click is a right-click on macOS.

## Troubleshooting

| Alert | Meaning |
|---|---|
| *Claude is busy; the microphone is hidden* | While Claude is replying, the Stop button replaces the microphone. Wait or press Stop. |
| *Couldn't find Claude's microphone button* | The UI changed, or Claude is in a language other than English. Run `spoon.ClaudeDictation:dump()` in the Hammerspoon Console, find the microphone's label, and add it to `spoon.ClaudeDictation.targets` (see below). |
| *Pressed the microphone but nothing changed* | The button exists but didn't react. Try clicking it with the mouse; if that works, please open an issue. |
| *Hammerspoon has no Accessibility permission* | See install step 2. |
| Nothing at all | Check that the 🔨 is in the menu bar and the config reloaded. F5 doing macOS dictation inside Claude means the event tap isn't running; reload the config. |

## After a Claude update

You don't need to reconfigure anything: Hammerspoon and its permission are untouched by Claude updates. What can happen:

1. **Most updates don't touch the prompt box.** Everything keeps working.
2. **Claude renames or restructures the microphone.** F5 shows *Couldn't find Claude's microphone button* instead of silently doing nothing. Fix:
   - Check this repo for a newer version (`git pull` in your clone), or
   - Fix it yourself: run `spoon.ClaudeDictation:dump()` in the Hammerspoon Console (menu bar 🔨 → Console), find the new label, and add it in `init.lua` before `:start()`:
     ```lua
     table.insert(spoon.ClaudeDictation.targets, 1, { role = "AXButton", exact = "start dictation" })
     ```
     Use `exact` for buttons (whole label, lower-case), `contains` for a substring.
3. **The button is there but doesn't react.** You get *Pressed the microphone but nothing changed*. Please open an issue.
4. **Claude ships its own dictation shortcut.** Then you don't need this any more: quit and uninstall Hammerspoon.

**After a Hammerspoon update**, macOS sometimes stops honouring its Accessibility permission. If you get *no Accessibility permission*, toggle Hammerspoon off and on again in System Settings → Privacy & Security → Accessibility.

Tested on macOS 14 (Sonoma), Apple Silicon MacBook Pro, Claude desktop app as of December 2026.

## License

MIT. See [LICENSE](LICENSE).

---

## 中文说明

**在 Claude 桌面 app 里按一个键，开始 / 停止听写。**

Claude 自带听写（输入框里的麦克风），但没有快捷键。这个 Hammerspoon Spoon 补上：

- **按 F5**（苹果键盘上带 🎙 的听写键）= 用鼠标点麦克风，再按一次停止。
- **Chat 和 Code 两个界面都能用。**
- **只在 Claude 在前台时生效**，其他 app 里 F5 照旧是系统听写。
- **不会静默失败**：Claude 更新后找不到按钮或按了没反应，会弹提示。
- 可以加一个组合键（比如 ⌃⌥D），提示语言跟随系统语言。

安装：按上面 Install 1–5 步做。提示语言默认跟随系统（系统设置 → 通用 → 语言与地区里排第一的语言）：中文显示中文提示，其他显示英文。想固定中文，在 `:start()` 前加 `spoon.ClaudeDictation.language = "zh"`。

Claude 回复时麦克风会被 Stop 按钮替换，这时按键只会提示「麦克风按钮暂时隐藏」。

**录 demo**：在 `:start()` 前加 `spoon.ClaudeDictation.showKeyPress = true` 打开演示模式，每次按键会在输入框上方闪一下「🎙 F5」，录屏时观众能看到按了什么。录完改回 `false`。

**Claude 更新后**：不用重新配置，Hammerspoon 和权限都不受影响。
- 大多数更新不动输入框，照常能用。
- 如果 Claude 改了麦克风按钮的名字或结构，按 F5 会弹「找不到 Claude 的麦克风按钮」，不会没反应。先看这个 repo 有没有新版本（`git pull`）；或者在 Hammerspoon Console 运行 `spoon.ClaudeDictation:dump()` 找到新标签，按上面 "After a Claude update" 的写法加进 `targets`。Claude 界面不是英文时也是这样处理。
- 如果 Claude 自己加了听写快捷键，这个工具就可以卸掉了。

**Hammerspoon 更新后**，macOS 有时会让辅助功能权限失效：弹「没有辅助功能权限」时，到系统设置 → 隐私与安全性 → 辅助功能里把 Hammerspoon 关掉再打开。

非官方工具，与 Anthropic 无关。
