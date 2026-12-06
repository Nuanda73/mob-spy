function test_backdrop_styles()
	assertEq(MobSpy.Window.BackdropFor("none"), nil)
	assertEq(MobSpy.Window.BackdropFor("tooltip").edgeFile, "Interface\\Tooltips\\UI-Tooltip-Border")
	assertEq(MobSpy.Window.BackdropFor("dialog").bgFile, "Interface\\DialogFrame\\UI-DialogBox-Background")
	assertEq(MobSpy.Window.BackdropFor("solid").bgFile, "Interface\\Buttons\\WHITE8X8")
	assertEq(MobSpy.Window.BackdropFor("bogus").edgeFile, "Interface\\Tooltips\\UI-Tooltip-Border")
end

function test_footer_text()
	assertEq(MobSpy.Window.FooterText(nil, 5, 5), nil)
	assertEq(MobSpy.Window.FooterText(nil, 8, 5), "+3")
	assertEq(MobSpy.Window.FooterText("warn", 8, 5), "warn  +3")
	assertEq(MobSpy.Window.FooterText("warn", 2, 5), "warn")
end
