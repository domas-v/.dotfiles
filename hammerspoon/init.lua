require("hs.ipc")  -- lets the `hs` command-line tool talk to Hammerspoon

local modifier = "alt"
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
hs.hotkey.bind({modifier}, "[", function()
    focusScreen(hs.mouse.getCurrentScreen():previous())
end)

hs.hotkey.bind({modifier}, "]", function()
    focusScreen(hs.mouse.getCurrentScreen():next())
end)

-- opt-shift-[ / ] : throw focused window to previous / next monitor
local shiftMod = {"shift", "alt"}
hs.hotkey.bind(shiftMod, "]", function()
    local win = hs.window.focusedWindow()
    local targetScreen = win:screen():next()
    if win then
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
    s = "org.gnu.Emacs",
    d = "com.brave.Browser",
    c = "com.apple.MobileSMS"
}

for key, app in pairs(apps) do
    hs.hotkey.bind({modifier}, key, function()
        local frontApp = hs.application.frontmostApplication()
        if frontApp:bundleID() == app then
            frontApp:hide()
        else
            hs.application.launchOrFocusByBundleID(app)
        end
    end)
end


-- APP SWITCHER? --
hs.hotkey.bind({modifier}, "q", function()
  hs.task.new(configDir .. "/quick-note.sh", nil):start()
end)
