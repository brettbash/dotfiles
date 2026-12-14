local layout = "org.unknown.keylayout.USBrett"

if hs.keycodes.currentSourceID() ~= layout then
	hs.keycodes.currentSourceID(layout)
end
