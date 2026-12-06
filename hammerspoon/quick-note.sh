#!/bin/bash

# Raycast script command: toggle Emacs' floating quick-note frame
# (`dom/quick-note-toggle' in config/dom-org.el) on the monitor with
# focus. Needs Emacs running; Hammerspoon for the monitor.

# @raycast.schemaVersion 1
# @raycast.title Quick Note
# @raycast.mode silent
# @raycast.packageName Emacs
# @raycast.icon 📝

# The app in front now, brought back when the note closes.
app=$(lsappinfo info -only name "$(lsappinfo front)" | sed -E 's/.*"=("(.*)")?$/\2/')
app=${app//\\/\\\\}
app=${app//\"/\\\"}

# Emacs hidden (⌘H)? Focusing the note would unhide its main frame too.
hidden=nil
lsappinfo list | grep -q '"Emacs" ASN:.*(hidden)' && hidden=t

# The monitor with focus: the focused window's, or the mouse's with no
# window. Asked of Hammerspoon, whose coordinates match Emacs'. Without an
# answer within a second, Emacs places the note itself.
area=$(/usr/bin/perl -e 'alarm 1; exec @ARGV' /opt/homebrew/bin/hs -q -t 1 -c '
  local win = hs.window.focusedWindow()
  local f = (win and win:screen() or hs.mouse.getCurrentScreen()):frame()
  return string.format("AREA %.0f %.0f %.0f %.0f", f.x, f.y, f.w, f.h)' \
  </dev/null 2>/dev/null | sed -n 's/^AREA //p')
area_arg=nil
[ -n "$area" ] && area_arg="'($area)"

/opt/homebrew/bin/emacsclient -n -e "(dom/quick-note-toggle \"$app\" $hidden $area_arg)" >/dev/null

# Focus the note with Hammerspoon: it makes the note Emacs' main window
# before activating Emacs, so only the note comes forward, not the main
# frame too. Emacs leaves this to us when it got the area. Closing the
# note leaves no "Quick note" window, so nothing happens then.
[ -n "$area" ] && /usr/bin/perl -e 'alarm 1; exec @ARGV' /opt/homebrew/bin/hs -q -t 1 -c '
  local emacs = hs.application.get("Emacs")
  local note = emacs and hs.fnutils.find(emacs:allWindows(),
    function(w) return w:title() == "Quick note" end)
  if note then note:focus() end' </dev/null >/dev/null 2>&1
