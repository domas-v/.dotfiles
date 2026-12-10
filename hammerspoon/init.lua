require("hs.ipc")  -- lets the `hs` command-line tool talk to Hammerspoon

local mod = "alt"
hs.window.animationDuration = 0

-- AUTORELOAD --

local configFile = hs.fs.pathToAbsolute(hs.configdir .. "/init.lua")
local configDir = configFile:match("(.*/)")

configWatcher = hs.pathwatcher.new(configDir, hs.reload):start()

-- MONITOR MANAGEMENT --

-- Focus the frontmost window on another monitor and move the mouse there.
local function focusScreen(screen)
    -- orderedWindows() is front-to-back, so the first match is the topmost
    -- window on that screen. Skip popups, panels and other non-standard windows.
    local win = hs.fnutils.find(hs.window.orderedWindows(), function(w)
        return w:screen() == screen and w:isStandard() and w:isVisible()
    end)
    -- focus() makes this window the app's main window before activating the
    -- app, so only this window comes forward. Activating the app first would
    -- also raise whichever of its windows was main before, even on another
    -- monitor.
    if win then win:focus() end
    hs.mouse.absolutePosition(screen:frame().center)
end

-- opt-[ / ] : focus the previous / next monitor
hs.hotkey.bind({mod}, "[", function()
    focusScreen(hs.mouse.getCurrentScreen():previous())
end)

hs.hotkey.bind({mod}, "]", function()
    focusScreen(hs.mouse.getCurrentScreen():next())
end)

-- opt-shift-[ / ] : throw focused window to previous / next monitor
local shiftMod = {"shift", "alt"}
hs.hotkey.bind(shiftMod, "]", function()
    local win = hs.window.focusedWindow()
    if win then
        local targetScreen = win:screen():next()
        win:moveToScreen(targetScreen)
    end
end)
hs.hotkey.bind(shiftMod, "[", function()
    local win = hs.window.focusedWindow()
    if win then
        local targetScreen = win:screen():previous()
        win:moveToScreen(targetScreen)
    end
end)


-- APPLICATION SHORTCUTS --

local apps = {
    ["1"] = "org.gnu.Emacs",
    ["2"] = "com.brave.Browser",
    ["3"] = "com.apple.MobileSMS"
}

for key, app in pairs(apps) do
    hs.hotkey.bind({mod}, key, function()
        local frontApp = hs.application.frontmostApplication()
        if frontApp:bundleID() == app then
            frontApp:hide()
        else
            hs.application.launchOrFocusByBundleID(app)
        end
    end)
end

-- quick note
hs.hotkey.bind({mod}, "q", function()
  hs.task.new(configDir .. "/quick-note.sh", nil):start()
end)


-- WINDOW TILING --

-- Frames saved before a fallback move, keyed by window id, so
-- "Return to Previous Size" also works in apps without a Window menu.
local previousFrames = {}

-- Press the menu item at `path` (e.g. {"Window", "Fill"}), skipping disabled
-- items. Move & Resize has disabled section headers with the same titles as
-- real commands ("Quarters"), which selectMenuItem could pick instead.
-- Returns true if an item was pressed.
local function pressMenuItem(app, path)
    local el = hs.axuielement.applicationElement(app):attributeValue("AXMenuBar")
    for i, title in ipairs(path) do
        if i > 1 then
            -- A menu bar item / menu item holds its submenu as an AXMenu child.
            el = (el:attributeValue("AXChildren") or {})[1]
            if not el then return false end
        end
        local found
        for _, child in ipairs(el:attributeValue("AXChildren") or {}) do
            if child:attributeValue("AXTitle") == title
                and child:attributeValue("AXEnabled") then
                found = child
                break
            end
        end
        if not found then return false end
        el = found
    end
    return el:performAction("AXPress") ~= nil
end

-- Trigger one of macOS's built-in tiling commands from the Window menu.
-- Falls back to `fallback` for apps without a standard Window menu.
local function nativeTile(path, fallback)
    return function()
        local app = hs.application.frontmostApplication()
        if not pressMenuItem(app, path) then
            local win = hs.window.focusedWindow()
            if win and fallback then fallback(win) end
        end
    end
end

-- Fallback that remembers the window's frame before running `move`.
local function saveFrameThen(move)
    return function(win)
        previousFrames[win:id()] = win:frame()
        move(win)
    end
end

-- opt-shift-f : fill the screen
hs.hotkey.bind(shiftMod, "f", nativeTile({"Window", "Fill"},
    saveFrameThen(function(win) win:maximize() end)))

-- opt-shift-c : center on the screen
hs.hotkey.bind(shiftMod, "c", nativeTile({"Window", "Centre"},
    saveFrameThen(function(win) win:centerOnScreen() end)))

-- opt-shift-r : return to previous size
hs.hotkey.bind(shiftMod, "r", nativeTile({"Window", "Move & Resize", "Return to Previous Size"},
    function(win)
        local frame = previousFrames[win:id()]
        if frame then
            win:setFrame(frame)
            previousFrames[win:id()] = nil
        end
    end))

-- tile to the left / right half
hs.hotkey.bind(shiftMod, "a", nativeTile({"Window", "Move & Resize", "Left"},
    saveFrameThen(function(win) win:moveToUnit(hs.layout.left50) end)))
hs.hotkey.bind(shiftMod, "d", nativeTile({"Window", "Move & Resize", "Right"},
    saveFrameThen(function(win) win:moveToUnit(hs.layout.right50) end)))

-- tile to the up / bot half
hs.hotkey.bind(shiftMod, "w", nativeTile({"Window", "Move & Resize", "Top"},
    saveFrameThen(function(win) win:moveToUnit({x = 0, y = 0, w = 1, h = 0.5}) end)))
hs.hotkey.bind(shiftMod, "x", nativeTile({"Window", "Move & Resize", "Bottom"},
    saveFrameThen(function(win) win:moveToUnit({x = 0, y = 0.5, w = 1, h = 0.5}) end)))

-- Cycle focus through the windows of the current Space, wrapping at the
-- ends. `axis` is "x" (left to right) or "y" (top to bottom); `step` is -1
-- (left / up) or 1 (right / down). Windows in the same place (e.g. several
-- filling the screen) are ordered by id, so each one is reached and the
-- order stays the same between presses.
local function cycleFocus(axis, step)
    local other = axis == "x" and "y" or "x"
    local win = hs.window.focusedWindow()
    local wins = hs.fnutils.filter(hs.window.orderedWindows(), function(w)
        return w:isStandard()
    end)
    if #wins < 2 then return end
    table.sort(wins, function(a, b)
        local ca, cb = a:frame().center, b:frame().center
        if ca[axis] ~= cb[axis] then return ca[axis] < cb[axis] end
        if ca[other] ~= cb[other] then return ca[other] < cb[other] end
        return a:id() < b:id()
    end)
    local i = win and hs.fnutils.indexOf(wins, win) or 0
    wins[(i - 1 + step) % #wins + 1]:focus()
end

-- focus the window to the left / right / up / down, wrapping at the edges
hs.hotkey.bind({mod}, "a", function() cycleFocus("x", -1) end)
hs.hotkey.bind({mod}, "d", function() cycleFocus("x", 1) end)
hs.hotkey.bind({mod}, "w", function() cycleFocus("y", -1) end)
hs.hotkey.bind({mod}, "s", function() cycleFocus("y", 1) end)


-- CAFFEINATE --

-- Menu bar toggle that keeps the Mac and its display awake. The state is
-- saved in hs.settings so it survives config reloads.
caffeineMenu = hs.menubar.new()

local function setCaffeine(on)
    hs.caffeinate.set("displayIdle", on, true)
    hs.settings.set("caffeine", on)
    caffeineMenu:setTitle(on and "☕" or "💤")
    caffeineMenu:setTooltip(on and "Staying awake (click to allow sleep)"
                                or "Sleep allowed (click to stay awake)")
end

caffeineMenu:setClickCallback(function()
    setCaffeine(not hs.caffeinate.get("displayIdle"))
end)
setCaffeine(hs.settings.get("caffeine") or false)


-- PLUGINS --

hs.loadSpoon("SpoonInstall")
spoon.SpoonInstall.use_syncinstall = true

