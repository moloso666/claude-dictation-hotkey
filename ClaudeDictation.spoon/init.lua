--- === ClaudeDictation ===
---
--- Toggle dictation in the Claude desktop app with one key.
---
--- Pressing the hotkey does exactly what clicking the microphone in Claude's
--- prompt box does: first press starts dictation, second press stops it.
--- Works in both the Chat and Code tabs.
---
--- * Only active while Claude is the frontmost app; everywhere else the key
---   passes through untouched (F5 keeps its normal macOS behaviour).
--- * Never fails silently: if the microphone button can't be found or doesn't
---   react (e.g. after a Claude update changed the UI), you get an on-screen
---   alert and a notification.
---
--- Unofficial; not affiliated with Anthropic.
---
--- Download: https://github.com/moloso666/claude-dictation-hotkey

local obj = {}
obj.__index = obj

obj.name = "ClaudeDictation"
obj.version = "0.3.0"
obj.author = "Yue L"
obj.homepage = "https://github.com/moloso666/claude-dictation-hotkey"
obj.license = "MIT - https://opensource.org/licenses/MIT"

--- ClaudeDictation.bundleID
--- Variable
--- Bundle ID of the Claude desktop app.
obj.bundleID = "com.anthropic.claudefordesktop"

--- ClaudeDictation.targets
--- Variable
--- The controls that start / stop dictation, tried in order. Each entry has an
--- accessibility `role`, and either `exact` (the whole label, lower-case) or
--- `contains` (a lower-case substring). Current Claude UI (Dec 2026):
---
--- * Code tab: a checkbox "Press and hold to record", "Stop dictation" while recording.
--- * Chat tab: a "Dictate" button; while recording it is replaced by
---   "Cancel dictation" and "Finish dictation" (we press Finish, which keeps the text).
---
--- Buttons must match exactly: transcript buttons can contain words like
--- "dictation", and the Chat composer has a separate "Use voice mode" button.
--- If a Claude update renames a control, run `spoon.ClaudeDictation:dump()` in
--- the Hammerspoon Console and add the new label here.
obj.targets = {
  { role = "AXCheckBox", contains = "press and hold to record" }, -- Code, idle
  { role = "AXCheckBox", contains = "stop dictation" },           -- Code, recording
  { role = "AXButton",   exact = "dictate" },                     -- Chat, idle
  { role = "AXButton",   exact = "finish dictation" },            -- Chat, recording
  { role = "AXCheckBox", contains = "dictat" },                   -- fallbacks for small wording changes
  { role = "AXCheckBox", contains = "record" },
}

--- ClaudeDictation.useF5
--- Variable
--- If true (default), F5 toggles dictation while Claude is frontmost.
--- On Apple keyboards F5 is the dictation (microphone) key, which sends
--- keyCode 176; with "Use F1, F2… as standard function keys" or on many
--- external keyboards it sends 96. Both are handled.
obj.useF5 = true

--- ClaudeDictation.f5KeyCodes
--- Variable
--- Key codes treated as "F5". Change this to use a different single key.
obj.f5KeyCodes = { [176] = true, [96] = true }

--- ClaudeDictation.language
--- Variable
--- Alert language: "en", "zh", or nil (default) to follow the first
--- language in macOS System Settings → General → Language & Region.
--- Any system language without a translation falls back to English.
obj.language = nil

--- ClaudeDictation.logFile
--- Variable
--- Path of a log file, or nil to disable logging.
obj.logFile = os.getenv("HOME") .. "/.hammerspoon/claude_dictation.log"

--- ClaudeDictation.verifyDelay
--- Variable
--- Seconds to wait before checking that the microphone actually toggled
--- (it normally flips in ~0.3 s).
obj.verifyDelay = 1.5

--- ClaudeDictation.showKeyPress
--- Variable
--- Demo mode. If true, every press flashes the key (e.g. "🎙 F5") over the
--- Claude window, so viewers of a screen recording can see what was pressed.
--- Off by default.
obj.showKeyPress = false

local MESSAGES = {
  en = {
    title = "Claude dictation hotkey",
    noAX = "Hammerspoon has no Accessibility permission",
    noAXd = "System Settings → Privacy & Security → Accessibility → enable Hammerspoon",
    notRunning = "Claude is not running",
    noWindow = "Claude has no open window",
    busy = "Claude is busy; the microphone is hidden",
    busyd = "Wait for the reply to finish (or press Stop), then try again",
    notFound = "Couldn't find Claude's microphone button",
    notFoundd = "A Claude update may have changed the UI. Run spoon.ClaudeDictation:dump() in the Hammerspoon Console and add the new label to ClaudeDictation.targets",
    pressFail = "Clicking the microphone failed",
    noFlip = "Pressed the microphone but nothing changed",
    noFlipd = "A Claude update may have changed how the button works; try clicking it with the mouse",
  },
  zh = {
    title = "Claude 听写快捷键",
    noAX = "Hammerspoon 没有辅助功能权限",
    noAXd = "系统设置 → 隐私与安全性 → 辅助功能 → 打开 Hammerspoon",
    notRunning = "Claude 没在运行",
    noWindow = "Claude 没有打开的窗口",
    busy = "Claude 正在运行，麦克风按钮暂时隐藏",
    busyd = "等这一轮结束或先点 Stop 再按",
    notFound = "找不到 Claude 的麦克风按钮",
    notFoundd = "可能 Claude 更新后改了界面或文案。Hammerspoon Console 运行 spoon.ClaudeDictation:dump() 看按钮列表，把新标签加进 ClaudeDictation.targets",
    pressFail = "点麦克风按钮失败",
    noFlip = "按了麦克风但状态没变",
    noFlipd = "可能 Claude 更新后改了按钮行为；用鼠标点一次确认是否还正常",
  },
}

local ax = hs.axuielement

function obj:_lang()
  if self.language then return self.language end
  local ok, langs = pcall(hs.host.locale.preferredLanguages)
  local first = (ok and langs and langs[1] or "en"):lower()
  local code = first:match("^(%a+)") or "en"
  return MESSAGES[code] and code or "en"
end

function obj:_t(key)
  local m = MESSAGES[self:_lang()] or MESSAGES.en
  return m[key] or MESSAGES.en[key] or key
end

function obj:_log(msg)
  if not self.logFile then return end
  local f = io.open(self.logFile, "a")
  if f then f:write(os.date("%F %T  ") .. msg .. "\n"); f:close() end
end

function obj:_warn(titleKey, detailKey, detailText)
  local title = self:_t(titleKey)
  local detail = detailText or (detailKey and self:_t(detailKey)) or ""
  hs.alert.show("🎙 " .. title, 3)
  hs.notify.new({ title = self:_t("title"), subTitle = title, informativeText = detail }):send()
  self:_log(title .. (detail ~= "" and (" — " .. detail) or ""))
end

local function label(e)
  local d = e:attributeValue("AXDescription") or ""
  if d == "" then d = e:attributeValue("AXTitle") or "" end
  return d
end

function obj:_matches(e)
  local role = e:attributeValue("AXRole") or ""
  local l = label(e):lower()
  if l == "" then return false end
  for _, t in ipairs(self.targets) do
    if t.role == role and ((t.exact and l == t.exact) or (t.contains and l:find(t.contains, 1, true))) then
      return true
    end
  end
  return false
end

-- While Claude is replying, a Stop button replaces the microphone.
local function isStopButton(e)
  if e:attributeValue("AXRole") ~= "AXButton" then return false end
  local l = label(e):lower()
  return l == "stop" or l == "stop response" or l == "stop generating"
end

-- Depth-first search for the dictation control; also notes whether Claude is busy.
function obj:_search(root)
  local busy, visited = false, 0
  local function walk(e, depth)
    if depth > 70 or visited > 20000 then return nil end
    visited = visited + 1
    if self:_matches(e) then return e end
    if isStopButton(e) then busy = true end
    for _, c in ipairs(e:attributeValue("AXChildren") or {}) do
      local r = walk(c, depth + 1)
      if r then return r end
    end
    return nil
  end
  return walk(root, 0), busy, visited
end

local function enableAX(app)
  -- Electron only exposes its web content to accessibility when asked.
  pcall(function() ax.applicationElement(app):setAttributeValue("AXManualAccessibility", true) end)
end

function obj:_window(app)
  local appEl = ax.applicationElement(app)
  return appEl:attributeValue("AXFocusedWindow") or appEl:attributeValue("AXMainWindow")
end

function obj:_find(app)
  if self._cached and self._cached:isValid() and self:_matches(self._cached) then return self._cached end
  self._cached = nil
  local win = self:_window(app)
  if not win then return nil, false, 0, "no-window" end
  local btn, busy, visited = self:_search(win)
  self._cached = btn
  return btn, busy, visited
end

-- Label + value: changes when dictation starts or stops, in both Code
-- (checkbox value and label flip) and Chat (Dictate -> Finish dictation).
local function signature(e)
  return label(e):lower() .. "|" .. tostring(e:attributeValue("AXValue"))
end

--- ClaudeDictation:toggle()
--- Method
--- Start or stop dictation in the frontmost Claude window.
function obj:toggle()
  if not hs.accessibilityState() then return self:_warn("noAX", "noAXd") end
  local app = hs.application.get(self.bundleID)
  if not app then return self:_warn("notRunning") end
  enableAX(app)

  local btn, busy, visited, why = self:_find(app)
  if not btn and why ~= "no-window" and visited < 100 then
    -- The accessibility tree may still be filling in right after enabling it.
    hs.timer.usleep(400000)
    btn, busy, visited, why = self:_find(app)
  end
  if not btn then
    if why == "no-window" then return self:_warn("noWindow") end
    if busy then return self:_warn("busy", "busyd") end
    return self:_warn("notFound", "notFoundd")
  end

  local before = signature(btn)
  self:_log("press \"" .. label(btn) .. "\"")
  local ok, ret = pcall(function() return btn:performAction("AXPress") end)
  if not ok or not ret then
    self._cached = nil
    return self:_warn("pressFail", nil, tostring(ret))
  end
  -- Verify the state actually changed, so a broken update never fails silently.
  hs.timer.doAfter(self.verifyDelay, function()
    self._cached = nil
    local now = self:_find(app)
    if now and signature(now) == before then
      self._cached = nil
      self:_warn("noFlip", "noFlipd")
    end
  end)
end

--- ClaudeDictation:dump()
--- Method
--- Print every labelled button / checkbox in the frontmost Claude window to
--- the Hammerspoon Console. Use it to find the new label after a Claude update.
function obj:dump()
  local app = hs.application.get(self.bundleID)
  if not app then print("Claude is not running") return end
  enableAX(app)
  local win = self:_window(app)
  local n = 0
  local function walk(e, d)
    if d > 70 then return end
    local r = e:attributeValue("AXRole") or ""
    if (r == "AXButton" or r == "AXCheckBox" or r == "AXPopUpButton") and label(e) ~= "" then
      n = n + 1
      print(string.format("%-14s %-40s value=%s", r, label(e), tostring(e:attributeValue("AXValue"))))
    end
    for _, c in ipairs(e:attributeValue("AXChildren") or {}) do walk(c, d + 1) end
  end
  if win then walk(win, 0) end
  print(n .. " labelled controls")
end

local function frontIsClaude(self, app)
  app = app or hs.application.frontmostApplication()
  return app and app:bundleID() == self.bundleID
end

-- Chord hotkeys fire while modifiers are still down, and Ctrl+click is a
-- right-click on macOS, which Claude ignores. Wait until they're released.
local function whenModifiersReleased(fn)
  local tries = 0
  local t
  t = hs.timer.doEvery(0.03, function()
    tries = tries + 1
    local m = hs.eventtap.checkKeyboardModifiers()
    if not (m.ctrl or m.alt or m.cmd or m.shift or m.fn) or tries > 60 then
      t:stop()
      fn()
    end
  end)
end

local MOD_SYMBOLS = { ctrl = "⌃", control = "⌃", alt = "⌥", option = "⌥", cmd = "⌘", command = "⌘", shift = "⇧", fn = "fn " }

-- Demo mode: a key badge near the bottom of the Claude window (over the prompt
-- box), so it lands inside a "record selected portion" capture of that window.
function obj:_flashKey(text)
  if not self.showKeyPress then return end
  local win = hs.window.focusedWindow()
  local f = (win and win:application() and win:application():bundleID() == self.bundleID) and win:frame()
    or hs.screen.mainScreen():frame()
  local w, h = 190, 64
  local c = hs.canvas.new({ x = f.x + (f.w - w) / 2, y = f.y + f.h - h - 150, w = w, h = h })
  c:appendElements(
    { type = "rectangle", action = "fill", roundedRectRadii = { xRadius = 16, yRadius = 16 },
      fillColor = { white = 0.08, alpha = 0.85 } },
    { type = "text", text = text, textSize = 30, textColor = { white = 1 },
      textAlignment = "center", frame = { x = 0, y = 11, w = w, h = h } }
  )
  c:level(hs.canvas.windowLevels.overlay):show()
  self:_log(string.format("demo badge %q at %d,%d", text, c:frame().x, c:frame().y))
  if self._badge then self._badge:delete() end
  self._badge = c
  hs.timer.doAfter(0.9, function()
    c:hide(0.25)
    hs.timer.doAfter(0.3, function() c:delete(); if self._badge == c then self._badge = nil end end)
  end)
end

--- ClaudeDictation:bindHotkeys(mapping)
--- Method
--- Bind an extra chord hotkey, e.g.
--- `spoon.ClaudeDictation:bindHotkeys({ toggle = { {"ctrl","alt"}, "d" } })`.
--- The hotkey is enabled only while Claude is frontmost.
function obj:bindHotkeys(mapping)
  if self._hotkey then self._hotkey:delete() end
  local spec = mapping and mapping.toggle
  if not spec then return self end
  self._hotkey = hs.hotkey.new(spec[1], spec[2], function()
    local keyText = "🎙 "
    for _, m in ipairs(spec[1]) do keyText = keyText .. (MOD_SYMBOLS[m] or m) end
    keyText = keyText .. spec[2]:upper()
    self:_flashKey(keyText)
    whenModifiersReleased(function() self:toggle() end)
  end)
  if self._running and frontIsClaude(self) then self._hotkey:enable() end
  return self
end

--- ClaudeDictation:start()
--- Method
--- Start watching for Claude becoming frontmost and (if enabled) F5.
function obj:start()
  self._running = true
  local function sync(app)
    if frontIsClaude(self, app) then
      local a = hs.application.get(self.bundleID)
      if a then enableAX(a) end
      if self._hotkey then self._hotkey:enable() end
    elseif self._hotkey then
      self._hotkey:disable()
    end
  end
  self._watcher = hs.application.watcher.new(function(_, event, app)
    if event == hs.application.watcher.activated then sync(app) end
  end):start()
  sync()

  if self.useF5 then
    local types = hs.eventtap.event.types
    local lastFire = 0
    self._tap = hs.eventtap.new({ types.keyDown, types.keyUp }, function(e)
      if not self.f5KeyCodes[e:getKeyCode()] then return false end
      if not frontIsClaude(self) then return false end
      if e:getType() == types.keyDown then
        local now = hs.timer.secondsSinceEpoch()
        if now - lastFire > 0.35 then -- one press of the dictation key arrives as two keyDowns
          lastFire = now
          hs.timer.doAfter(0, function() self:_flashKey("🎙 F5"); self:toggle() end)
        end
      end
      return true -- swallow, so macOS's own dictation doesn't also pop up
    end):start()
    -- macOS disables event taps that time out; re-enable if that happens.
    self._watchdog = hs.timer.doEvery(5, function()
      if self._tap and not self._tap:isEnabled() then
        self:_log("event tap was disabled, restarting")
        self._tap:start()
      end
    end)
  end
  return self
end

--- ClaudeDictation:stop()
--- Method
--- Stop everything started by start().
function obj:stop()
  self._running = false
  if self._watcher then self._watcher:stop(); self._watcher = nil end
  if self._tap then self._tap:stop(); self._tap = nil end
  if self._watchdog then self._watchdog:stop(); self._watchdog = nil end
  if self._hotkey then self._hotkey:disable() end
  return self
end

return obj
