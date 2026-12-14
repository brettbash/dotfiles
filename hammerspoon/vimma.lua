-- Option+n/e/i/u are dead keys on the US layout, so Vimma never sees a key
-- for them. In Vimma only, resend them as shift+option, which types the
-- accent directly (˜ ´ ˆ ¨) and matches the workspace jumps in config.toml.
local bundleID = "dev.vimma.browser"

local hotkeys = {}
for _, key in ipairs({ "n", "e", "i", "u" }) do
	local hotkey
	hotkey = hs.hotkey.new({ "alt" }, key, function()
		hotkey:disable()
		hs.eventtap.keyStroke({ "alt", "shift" }, key, 0)
		hotkey:enable()
	end)
	table.insert(hotkeys, hotkey)
end

local function setEnabled(enabled)
	for _, hotkey in ipairs(hotkeys) do
		if enabled then
			hotkey:enable()
		else
			hotkey:disable()
		end
	end
end

local front = hs.application.frontmostApplication()
setEnabled(front ~= nil and front:bundleID() == bundleID)

VimmaWatcher = hs.application.watcher.new(function(_, event, app)
	if event == hs.application.watcher.activated then
		setEnabled(app ~= nil and app:bundleID() == bundleID)
	end
end)
VimmaWatcher:start()
