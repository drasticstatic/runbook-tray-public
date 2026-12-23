-- selftest.applescript: the tray's self-test and drawing test, and the panel's part of the drawing test.
--
-- Joined after tray.applescript and panel.applescript only by the self-test (core/runbook-tray.selftest.sh) and by
-- build.sh --with-tests, never into the app a person runs: the app's own source stays well under the compiler's
-- ceiling (shells/applescript/README.md, "The size limit"). Moved here from those two files on Dec 17, 2026,
-- unchanged. Everything in them can be called from here with "my".
--
-- Two marks, because all of it at once no longer fits (Dec 22, 2026): what stands between ">>> applet only" and
-- "<<< applet only" is left out of what the drawing test compiles, and what stands between ">>> drawing test only"
-- and "<<< drawing test only" is left out of the app that build.sh --with-tests makes. The rest is in both.

-- ---------- the self-test ----------

-- >>> applet only
-- Draws every menu.json in a folder, in name order, reads back from AppKit what was drawn, sends each item's action the
-- way a click does, writes the report, and quits. The helper is never started and nothing is opened.
on runSelfTest(testDir, testOut)
	try
		set fm to current application's NSFileManager's defaultManager()
		set names to fm's contentsOfDirectoryAtPath:testDir |error|:(missing value)
		if names is missing value then error "cannot list " & testDir
		set names to names's sortedArrayUsingSelector:"compare:"
		repeat with i from 0 to (((names's |count|()) as integer) - 1)
			set nm to (names's objectAtIndex:i) as text
			if nm ends with ".json" then
				set model to missing value
				set loaded to my loadModel(testDir & "/" & nm)
				set testReport to testReport & "== " & nm & " loaded=" & (loaded as text) & linefeed
				my paintBar()
				my rebuildMenu()
				set testReport to testReport & my dumpAll()
				my saveSheet(testOut & "." & nm & ".png")
				my clickAll()
			end if
		end repeat
		set testReport to testReport & "selftest: done" & linefeed
	on error msg number n
		set testReport to testReport & "SELFTEST ERROR: " & msg & " (" & n & ")" & linefeed
	end try
	(current application's NSString's stringWithString:testReport)'s writeToFile:testOut atomically:true encoding:4 |error|:(missing value)
	current application's NSTimer's scheduledTimerWithTimeInterval:0.3 target:me selector:"endTest:" userInfo:(missing value) repeats:false
end runSelfTest

on endTest:aTimer
	my shutDown()
	current application's NSApp's terminate:(missing value)
end endTest:
-- <<< applet only

on dumpAll()
	set dumpText to ""
	if statusItem is not missing value then
		set btn to statusItem's button()
		set hasImage to ((btn's |image|()) is not missing value)
		set dumpText to dumpText & "bar: title=[" & my asText(btn's |title|()) & "] image=" & (hasImage as text) & " tip=[" & my asText(btn's toolTip()) & "]" & linefeed
	else
		-- the drawing test: no button, so what it would show, with the picture's size
		set look to my barLook()
		set barPic to item 1 of look
		set picText to "none"
		if barPic is not missing value then
			set barSize to barPic's |size|()
			set picText to (((width of barSize) as integer) as text) & "x" & (((height of barSize) as integer) as text) & " template=" & (((barPic's isTemplate()) as boolean) as text)
		end if
		set dumpText to dumpText & "bar: title=[" & (item 2 of look) & "] image=" & picText & " tip=[" & (item 3 of look) & "]" & linefeed
		if barParts is not "" then set dumpText to dumpText & "bar parts: " & barParts & linefeed
	end if
	set n to (trayMenu's numberOfItems()) as integer
	repeat with i from 0 to (n - 1)
		set mi to (trayMenu's itemAtIndex:i)
		if (mi's isSeparatorItem()) as boolean then
			set dumpText to dumpText & "  ---" & linefeed
		else
			set subText to ""
			if (mi's respondsToSelector:"subtitle") as boolean then set subText to my asText(mi's |subtitle|())
			set hasPicture to ((mi's |image|()) is not missing value)
			set isWired to ((mi's |target|()) is not missing value)
			set isHead to false
			if (mi's respondsToSelector:"isSectionHeader") as boolean then set isHead to (mi's isSectionHeader()) as boolean
			set dumpText to dumpText & "  item: [" & my asText(mi's |title|()) & "] sub=[" & subText & "] picture=" & (hasPicture as text) & " enabled=" & ((mi's isEnabled()) as text) & " wired=" & (isWired as text) & " header=" & (isHead as text) & " id=[" & my asText(mi's representedObject()) & "] tip=[" & my asText(mi's toolTip()) & "]" & linefeed
			if (mi's |view|()) is not missing value then set dumpText to dumpText & my dumpBoard(mi's |view|())
			if (mi's hasSubmenu()) as boolean then
				set kids to mi's submenu()
				repeat with k from 0 to (((kids's numberOfItems()) as integer) - 1)
					set kid to (kids's itemAtIndex:k)
					set kidSub to ""
					if (kid's respondsToSelector:"subtitle") as boolean then set kidSub to my asText(kid's |subtitle|())
					set dumpText to dumpText & "    under it: [" & my asText(kid's |title|()) & "] sub=[" & kidSub & "] picture=" & (((kid's |image|()) is not missing value) as text) & " enabled=" & (((kid's isEnabled()) as boolean) as text) & " tip=[" & my asText(kid's toolTip()) & "]" & linefeed
				end repeat
			end if
		end if
	end repeat
	return dumpText
end dumpAll

-- >>> drawing test only
-- Every drawer titled "Inactivity clocks", however deep in the menu, row by row as drawn: the title, whether the
-- row is on, and its picture: none, or one in colour (true) or in the menu's own ink (false: a template).
on dumpClocks(aMenu, depth)
	set dumpText to ""
	repeat with mi in (aMenu's itemArray()) as list
		set mi to contents of mi
		if (mi's hasSubmenu()) as boolean and depth < 3 then
			if (my asText(mi's submenu()'s |title|())) is "Inactivity clocks" then
				repeat with kid in (mi's submenu()'s itemArray()) as list
					set kid to contents of kid
					set pic to "none"
					if (kid's |image|()) is not missing value then set pic to (not ((kid's |image|()'s isTemplate()) as boolean)) as text
					set dumpText to dumpText & "clock: [" & my asText(kid's |title|()) & "] on=" & ((kid's isEnabled()) as boolean) & " colour=" & pic & linefeed
					set flatTip to (current application's NSString's stringWithString:(my asText(kid's toolTip())))'s stringByReplacingOccurrencesOfString:linefeed withString:"¶"
					set dumpText to dumpText & "clock tip [" & my asText(kid's |title|()) & "]: " & (flatTip as text) & linefeed
				end repeat
			else
				set dumpText to dumpText & my dumpClocks(mi's submenu(), depth + 1)
			end if
		end if
	end repeat
	return dumpText
end dumpClocks
-- <<< drawing test only

-- What the board holds, in the order it was built (the left column, then the right): each label with its ink and
-- weight, each picture, and each cover (the one button of a row that can be chosen) with how many of that row's own
-- pictures and labels lie inside it and how many do not.
on dumpBoard(board)
	set boardSize to my sizeOf(board's frame())
	set dumpText to "    board: " & (((item 1 of boardSize) as integer) as text) & "x" & (((item 2 of boardSize) as integer) as text) & linefeed
	set half to (item 1 of boardSize) / 2
	set kids to board's subviews()
	set kidCount to (kids's |count|()) as integer
	repeat with i from 0 to (kidCount - 1)
		set v to (kids's objectAtIndex:i)
		set spot to my originOf(v's frame())
		set col to "R"
		if (item 1 of spot) < half then set col to "L"
		set place to col & " y=" & (((item 2 of spot) as integer) as text)
		if (v's isKindOfClass:(current application's NSButton)) as boolean then
			set coverName to my asText(v's identifier())
			set coverSize to my sizeOf(v's frame())
			set insideCount to 0
			set outsideCount to 0
			repeat with j from 0 to (kidCount - 1)
				set w to (kids's objectAtIndex:j)
				if (my asText(w's identifier())) is ("of:" & coverName) then
					set wSpot to my originOf(w's frame())
					set wSize to my sizeOf(w's frame())
					if (item 1 of wSpot) ≥ ((item 1 of spot) - 0.5) and (item 2 of wSpot) ≥ ((item 2 of spot) - 0.5) and ((item 1 of wSpot) + (item 1 of wSize)) ≤ ((item 1 of spot) + (item 1 of coverSize) + 0.5) and ((item 2 of wSpot) + (item 2 of wSize)) ≤ ((item 2 of spot) + (item 2 of coverSize) + 0.5) then
						set insideCount to insideCount + 1
					else
						set outsideCount to outsideCount + 1
					end if
				end if
			end repeat
			set dumpText to dumpText & "    " & place & " cover: id=[" & coverName & "] enabled=" & (((v's isEnabled()) as boolean) as text) & " title=[" & my asText(v's |title|()) & "] bordered=" & (((v's isBordered()) as boolean) as text) & " inside=" & (insideCount as text) & " outside=" & (outsideCount as text) & " tip=[" & my asText(v's toolTip()) & "]" & linefeed
		else if (v's isKindOfClass:(current application's NSTextField)) as boolean then
			set fontWeight to 0
			try
				set fontWeight to ((current application's NSFontManager's sharedFontManager()'s weightOfFont:(v's |font|())) as integer)
			end try
			set dumpText to dumpText & "    " & place & " label: [" & my asText(v's stringValue()) & "] ink=" & (my inkName(v's textColor())) & " weight=" & (fontWeight as text) & linefeed
		else if (v's isKindOfClass:(current application's NSImageView)) as boolean then
			set dumpText to dumpText & "    " & place & " picture" & linefeed
		else
			set dumpText to dumpText & "    " & place & " rule" & linefeed
		end if
	end repeat
	return dumpText
end dumpBoard


-- >>> drawing test only
-- The drawing test: every menu.json in a folder is drawn with no menu-bar item and nothing on screen (the menu is
-- built, never opened); the report says what was built, and pictures of the button and the board are saved beside it.
-- Every entry and every board button is chosen as a click would; the helper is never started and no question is shown.
on runDrawTest(testDir, testOut)
	try
		set trayMenu to current application's NSMenu's alloc()'s initWithTitle:trayName
		trayMenu's setAutoenablesItems:false
		set fm to current application's NSFileManager's defaultManager()
		set names to fm's contentsOfDirectoryAtPath:testDir |error|:(missing value)
		if names is missing value then error "cannot list " & testDir
		set names to names's sortedArrayUsingSelector:"compare:"
		repeat with i from 0 to (((names's |count|()) as integer) - 1)
			set nm to (names's objectAtIndex:i) as text
			if nm ends with ".json" then
				set model to missing value
				set loaded to my loadModel(testDir & "/" & nm)
				set testReport to testReport & "== " & nm & " loaded=" & (loaded as text) & linefeed
				my rebuildMenu()
				set testReport to testReport & my dumpAll()
				set testReport to testReport & my dumpClocks(trayMenu, 0)
				my savePictures(testOut & "." & nm)
				my chooseAll()
				-- as after a render, twice: an offer is made once, and the second time its key is found written down
				my offerOnce()
				my offerOnce()
				my panelDrawTest(testOut & "." & nm)
			end if
		end repeat
		set testReport to testReport & "drawtest: done" & linefeed
	on error msg number n
		set testReport to testReport & "DRAWTEST ERROR: " & msg & " (" & n & ")" & linefeed
	end try
	(current application's NSString's stringWithString:testReport)'s writeToFile:testOut atomically:true encoding:4 |error|:(missing value)
end runDrawTest

-- Every entry of the menu and every button of the board, chosen the way a click would choose it.
on chooseAll()
	set n to (trayMenu's numberOfItems()) as integer
	repeat with i from 0 to (n - 1)
		set mi to (trayMenu's itemAtIndex:i)
		set chosen to my asText(mi's representedObject())
		if chosen is not "" and ((mi's isEnabled()) as boolean) then
			set testReport to testReport & "click: " & chosen & linefeed
			my menuAction:mi
		end if
		if (mi's |view|()) is not missing value then
			set kids to (mi's |view|())'s subviews()
			repeat with k from 0 to (((kids's |count|()) as integer) - 1)
				set v to (kids's objectAtIndex:k)
				if ((v's isKindOfClass:(current application's NSButton)) as boolean) and ((v's isEnabled()) as boolean) then
					set testReport to testReport & "press: " & my asText(v's identifier()) & linefeed
					v's performClick:(missing value) -- the button's own click: it must reach boardAction: by itself
				end if
			end repeat
		end if
	end repeat
end chooseAll

-- The button's picture and the board, each on a light and a dark ground, as PNG files for a person to look at.
on savePictures(prefix)
	try
		set barPic to item 1 of (my barLook())
		if barPic is not missing value then
			set barSize to barPic's |size|()
			set bw to (width of barSize) as real
			set bh to (height of barSize) as real
			set sheet to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(bw * 2 + 36, bh + 12))
			sheet's lockFocus()
			(current application's NSColor's colorWithWhite:0.93 alpha:1.0)'s setFill()
			(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(0, 0, bw + 18, bh + 12)))'s |fill|()
			(current application's NSColor's colorWithWhite:0.17 alpha:1.0)'s setFill()
			(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(bw + 18, 0, bw + 18, bh + 12)))'s |fill|()
			barPic's drawInRect:(current application's NSMakeRect(9, 6, bw, bh))
			set darkPic to barPic
			if (barPic's isTemplate()) as boolean then set darkPic to my whitened(barPic)
			if not ((barPic's isTemplate()) as boolean) then
				set pretendDark to true
				set darkLook to my barLook()
				set pretendDark to false
				if (item 1 of darkLook) is not missing value then set darkPic to item 1 of darkLook
			end if
			darkPic's drawInRect:(current application's NSMakeRect(bw + 27, 6, bw, bh))
			sheet's unlockFocus()
			my writePNG(sheet, prefix & ".bar.png")
		end if
		set n to (trayMenu's numberOfItems()) as integer
		repeat with i from 0 to (n - 1)
			set board to (trayMenu's itemAtIndex:i)'s |view|()
			if board is not missing value then
				set boardSize to my sizeOf(board's frame())
				set bwide to item 1 of boardSize
				set bhigh to item 2 of boardSize
				set reps to {}
				repeat with appearanceName in {"NSAppearanceNameAqua", "NSAppearanceNameDarkAqua"}
					board's setAppearance:(current application's NSAppearance's appearanceNamed:(appearanceName as text))
					set rep to board's bitmapImageRepForCachingDisplayInRect:(board's |bounds|())
					board's cacheDisplayInRect:(board's |bounds|()) toBitmapImageRep:rep
					set end of reps to rep
				end repeat
				board's setAppearance:(missing value)
				set sheet to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(bwide, bhigh * 2))
				sheet's lockFocus()
				(current application's NSColor's colorWithWhite:0.96 alpha:1.0)'s setFill()
				(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(0, bhigh, bwide, bhigh)))'s |fill|()
				(current application's NSColor's colorWithWhite:0.16 alpha:1.0)'s setFill()
				(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(0, 0, bwide, bhigh)))'s |fill|()
				(item 1 of reps)'s drawInRect:(current application's NSMakeRect(0, bhigh, bwide, bhigh)) fromRect:(current application's NSZeroRect) operation:2 fraction:1.0 respectFlipped:true hints:(missing value)
				(item 2 of reps)'s drawInRect:(current application's NSMakeRect(0, 0, bwide, bhigh)) fromRect:(current application's NSZeroRect) operation:2 fraction:1.0 respectFlipped:true hints:(missing value)
				sheet's unlockFocus()
				my writePNG(sheet, prefix & ".board.png")
			end if
		end repeat
	on error msg number n
		set testReport to testReport & "PICTURE ERROR: " & msg & " (" & n & ")" & linefeed
	end try
end savePictures

on writePNG(img, pngPath)
	set bits to current application's NSBitmapImageRep's imageRepWithData:(img's TIFFRepresentation())
	set png to bits's representationUsingType:4 |properties|:(current application's NSDictionary's dictionary())
	png's writeToFile:pngPath atomically:true
	set testReport to testReport & "picture: " & pngPath & linefeed
end writePNG
-- <<< drawing test only

-- >>> applet only
-- For a person to look at: the menu bar's picture and every row's picture with its words, once on a light ground and
-- once on a dark one. A template picture is drawn white on the dark ground, as the menu bar would draw it.
on saveSheet(pngPath)
	try
		set shots to {}
		set n to (trayMenu's numberOfItems()) as integer
		repeat with i from 0 to (n - 1)
			set mi to (trayMenu's itemAtIndex:i)
			if not ((mi's isSeparatorItem()) as boolean) then
				set end of shots to mi
				if (mi's hasSubmenu()) as boolean then
					set kids to mi's submenu()
					repeat with k from 0 to (((kids's numberOfItems()) as integer) - 1)
						set end of shots to (kids's itemAtIndex:k)
					end repeat
				end if
			end if
		end repeat
		set rowH to 30
		set halfW to 430
		set sheetH to 40 + rowH * (count of shots)
		set sheet to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(halfW * 2, sheetH))
		sheet's lockFocus()
		repeat with half from 0 to 1
			set x0 to half * halfW
			if half is 0 then
				(current application's NSColor's colorWithWhite:0.95 alpha:1.0)'s setFill()
				set ink to current application's NSColor's blackColor()
				set faint to current application's NSColor's colorWithWhite:0.4 alpha:1.0
			else
				(current application's NSColor's colorWithWhite:0.15 alpha:1.0)'s setFill()
				set ink to current application's NSColor's whiteColor()
				set faint to current application's NSColor's colorWithWhite:0.65 alpha:1.0
			end if
			(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(x0, 0, halfW, sheetH)))'s |fill|()
			set titleLook to current application's NSDictionary's dictionaryWithObjects:{current application's NSFont's menuFontOfSize:13, ink} forKeys:{"NSFont", "NSColor"}
			set subLook to current application's NSDictionary's dictionaryWithObjects:{current application's NSFont's menuFontOfSize:10, faint} forKeys:{"NSFont", "NSColor"}
			set btn to statusItem's button()
			set barPicture to btn's |image|()
			if barPicture is not missing value then
				if half is 1 and ((barPicture's isTemplate()) as boolean) then set barPicture to my whitened(barPicture)
				set barSize to barPicture's |size|()
				barPicture's drawInRect:(current application's NSMakeRect(x0 + 12, sheetH - 30, (width of barSize) as real, (height of barSize) as real))
				(current application's NSString's stringWithString:(my asText(btn's |title|()) & "   (the menu bar)"))'s drawAtPoint:(current application's NSMakePoint(x0 + 50, sheetH - 28)) withAttributes:titleLook
			end if
			repeat with r from 1 to (count of shots)
				set mi to item r of shots
				set y to sheetH - 40 - rowH * r
				set pic to mi's |image|()
				set textX to x0 + 14
				if pic is not missing value then
					set picSize to pic's |size|()
					set pw to (width of picSize) as real
					set ph to (height of picSize) as real
					(pic's drawInRect:(current application's NSMakeRect(x0 + 14, y + (rowH - ph) / 2, pw, ph)))
					set textX to x0 + 14 + pw + 8
				end if
				set subText to ""
				if (mi's respondsToSelector:"subtitle") as boolean then set subText to my asText(mi's |subtitle|())
				if subText is "" then
					((current application's NSString's stringWithString:(my asText(mi's |title|())))'s drawAtPoint:(current application's NSMakePoint(textX, y + 7)) withAttributes:titleLook)
				else
					((current application's NSString's stringWithString:(my asText(mi's |title|())))'s drawAtPoint:(current application's NSMakePoint(textX, y + 13)) withAttributes:titleLook)
					((current application's NSString's stringWithString:subText)'s drawAtPoint:(current application's NSMakePoint(textX, y + 1)) withAttributes:subLook)
				end if
			end repeat
		end repeat
		sheet's unlockFocus()
		set bits to current application's NSBitmapImageRep's imageRepWithData:(sheet's TIFFRepresentation())
		set png to bits's representationUsingType:4 |properties|:(current application's NSDictionary's dictionary())
		png's writeToFile:pngPath atomically:true
		set testReport to testReport & "sheet: " & pngPath & linefeed
	on error msg number n
		set testReport to testReport & "SHEET ERROR: " & msg & " (" & n & ")" & linefeed
	end try
end saveSheet
-- <<< applet only

on whitened(pic)
	set picSize to pic's |size|()
	set pw to (width of picSize) as real
	set ph to (height of picSize) as real
	set copyPic to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(pw, ph))
	copyPic's lockFocus()
	pic's drawInRect:(current application's NSMakeRect(0, 0, pw, ph))
	(current application's NSColor's whiteColor())'s setFill()
	current application's NSRectFillUsingOperation(current application's NSMakeRect(0, 0, pw, ph), 3) -- keep the shape, change the ink
	copyPic's unlockFocus()
	return copyPic
end whitened

-- >>> applet only
on clickAll()
	set n to (trayMenu's numberOfItems()) as integer
	repeat with i from 0 to (n - 1)
		set mi to (trayMenu's itemAtIndex:i)
		set chosen to my asText(mi's representedObject())
		if chosen is not "" and ((mi's isEnabled()) as boolean) then
			set testReport to testReport & "click: " & chosen & linefeed
			(current application's NSApp's sendAction:"menuAction:" |to|:(mi's |target|()) |from|:mi)
		end if
	end repeat
end clickAll
-- <<< applet only

-- ---------- the drawing test: nothing is shown ----------
-- >>> drawing test only

on panelSendKey(aWindow, keyWord)
	set keyNumber to 36
	if keyWord is "up" then set keyNumber to 126
	if keyWord is "down" then set keyNumber to 125
	if keyWord is "left" then set keyNumber to 123
	if keyWord is "right" then set keyNumber to 124
	if keyWord is "escape" then set keyNumber to 53
	set ch to my panelKeyChar(keyWord)
	set ev to current application's NSEvent's keyEventWithType:10 location:(current application's NSMakePoint(0, 0)) modifierFlags:0 timestamp:0 windowNumber:0 context:(missing value) |characters|:ch charactersIgnoringModifiers:ch isARepeat:false keyCode:keyNumber
	return (aWindow's performKeyEquivalent:ev) as boolean
end panelSendKey

on panelPicture(aWindow, pngPath)
	set v to aWindow's contentView()
	set dims to my sizeOf(v's frame())
	set rep to v's bitmapImageRepForCachingDisplayInRect:(v's |bounds|())
	v's cacheDisplayInRect:(v's |bounds|()) toBitmapImageRep:rep
	set sheet to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(item 1 of dims, item 2 of dims))
	sheet's lockFocus()
	(my panelColour("ground"))'s setFill()
	(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(0, 0, item 1 of dims, item 2 of dims)))'s |fill|()
	rep's drawInRect:(current application's NSMakeRect(0, 0, item 1 of dims, item 2 of dims)) fromRect:(current application's NSZeroRect) operation:2 fraction:1.0 respectFlipped:true hints:(missing value)
	sheet's unlockFocus()
	my writePNG(sheet, pngPath)
end panelPicture

on panelPalette()
	set saidOf to "ground=" & (my panelPaint("ground")) & " ink=" & (my panelPaint("ink")) & " dim=" & (my panelPaint("dim")) & " wash=" & ((my panelWashAlpha()) as text)
	repeat with cat in {"left", "clocks", "system", "mac", "actions"}
		set saidOf to saidOf & " " & cat & "=" & (my panelPaint(cat as text))
	end repeat
	return saidOf
end panelPalette

on panelNames()
	set saidOf to ""
	repeat with j from 1 to (count of cardItems)
		if saidOf is not "" then set saidOf to saidOf & ", "
		set saidOf to saidOf & (my textOf(item j of cardItems, "title", ""))
	end repeat
	return saidOf
end panelNames

on panelFirst(prefixText)
	repeat with j from 1 to (count of panelRows)
		if (prKey of (item j of panelRows)) starts with prefixText then
			if ((prCover of (item j of panelRows))'s isEnabled()) as boolean then return j
		end if
	end repeat
	return 0
end panelFirst

on panelDrawTest(prefix)
	if not (my panelWanted()) then return false
	set panelTrying to true
	try
		set testReport to testReport & "panel: begin" & linefeed
		-- the look on both grounds, and a picture of the board on each
		repeat with isDark in {false, true}
			set pretendDark to (isDark as boolean)
			set modeWord to "light"
			if pretendDark then set modeWord to "dark"
			set testReport to testReport & "panel palette " & modeWord & ": " & (my panelPalette()) & linefeed
			my panelCloseBoard()
			my panelBuildBoard()
			my panelLight("board", my panelFirst("entry:"))
			my panelPicture(panelWin, prefix & ".panel-" & modeWord & ".png")
			my panelLight("board", 0)
		end repeat
		set boardSize to my sizeOf((panelWin's contentView())'s frame())
		set testReport to testReport & "panel board: " & (((item 1 of boardSize) as integer) as text) & "x" & (((item 2 of boardSize) as integer) as text) & " rows=" & ((count of panelRows) as text) & " keyable=" & (((panelWin's canBecomeKeyWindow()) as boolean) as text) & linefeed
		repeat with j from 1 to (count of panelRows)
			set r to item j of panelRows
			set testReport to testReport & "panel row " & (j as text) & ": [" & (prKey of r) & "] cat=" & (prCat of r) & " col=" & (prCol of r) & linefeed
		end repeat
		set kids to ((panelWin's contentView())'s subviews()'s objectAtIndex:0)'s subviews()
		set odd to 0
		repeat with i from 0 to (((kids's |count|()) as integer) - 1)
			set v to (kids's objectAtIndex:i)
			if (v's isKindOfClass:(current application's NSTextField)) as boolean then
				if (my inkName(v's textColor())) is not "OTHER" then set odd to odd + 1
			end if
		end repeat
		set testReport to testReport & "panel labels left in a system colour: " & (odd as text) & linefeed
		-- the pointer, then the keys, through the panel itself
		my panelEnterRow("board", 2)
		set testReport to testReport & "panel lit after enter: [" & (my panelLit("board")) & "]" & linefeed
		my panelLeaveRow("board", 2)
		set testReport to testReport & "panel lit after exit: [" & (my panelLit("board")) & "]" & linefeed
		repeat with keyWord in {"down", "down", "up", "right", "left"}
			set took to my panelSendKey(panelWin, keyWord as text)
			set testReport to testReport & "panel key " & keyWord & ": taken=" & (took as text) & " lit=[" & (my panelLit("board")) & "]" & linefeed
		end repeat
		-- Return on a group: its card, with the board still there
		set g to my panelFirst("group:")
		if g > 0 then
			my panelLight("board", g)
			set took to my panelSendKey(panelWin, "return")
			set testReport to testReport & "panel key return on a group: taken=" & (took as text) & " card=[" & cardKind & "] title=[" & cardTitle & "] rows=" & ((count of cardRows) as text) & " board=" & ((panelWin is not missing value) as text) & linefeed
			if panelCard is not missing value then
				my panelPicture(panelCard, prefix & ".panel-card.png")
				set took to my panelSendKey(panelCard, "down")
				set testReport to testReport & "card key down: taken=" & (took as text) & " lit=[" & (my panelLit("card")) & "]" & linefeed
				set cardBuilding to true
				my panelKeyCheck:(missing value)
				set cardBuilding to false
				set testReport to testReport & "card while it is being drawn, after the look at who has the keys: open=" & ((panelCard is not missing value) as text) & " kind=[" & cardKind & "] board=" & ((panelWin is not missing value) as text) & linefeed
				set took to my panelSendKey(panelCard, "escape")
				set testReport to testReport & "card key escape: taken=" & (took as text) & " card open=" & ((panelCard is not missing value) as text) & " board=" & ((panelWin is not missing value) as text) & linefeed
			end if
		end if
		-- every entry: one that asks gets a card (Return says yes), one that tells gets a card (nothing runs)
		repeat with j from 1 to (count of panelRows)
			set theKey to prKey of (item j of panelRows)
			if theKey starts with "entry:" then
				set theItem to my panelItemFor(theKey)
				if (theItem's objectForKey:"confirm") is not missing value or (theItem's objectForKey:"notice") is not missing value then
					my panelLight("board", j)
					my panelSendKey(panelWin, "return")
					if panelCard is not missing value then
						set k to cardKind
						if k is "question" then my panelPicture(panelCard, prefix & ".panel-question.png")
						set took to my panelSendKey(panelCard, "return")
						set testReport to testReport & "card " & k & " [" & cardTitle & "] for " & theKey & ": Return taken=" & (took as text) & " card open=" & ((panelCard is not missing value) as text) & linefeed
						if panelCard is not missing value then my panelCloseCard(false)
					end if
				end if
				set offerSpec to theItem's objectForKey:"offer"
				if offerSpec is not missing value then
					my panelAsk(text 7 thru -1 of theKey, "offer", offerSpec)
					set took to my panelSendKey(panelCard, "return")
					set testReport to testReport & "card offer [" & cardTitle & "]: Return taken=" & (took as text) & " card open=" & ((panelCard is not missing value) as text) & linefeed
					set took to my panelSendKey(panelCard, "escape")
					set testReport to testReport & "card offer: Escape taken=" & (took as text) & " card open=" & ((panelCard is not missing value) as text) & linefeed
				end if
			end if
		end repeat
		-- a group whose rows an entry serves: its card, one row's button, the question, and yes
		repeat with j from 1 to (count of panelRows)
			set theKey to prKey of (item j of panelRows)
			if theKey starts with "group:" then
				set theItem to my panelItemFor(theKey)
				if (theItem's objectForKey:"each") is not missing value then
					my panelChoose(theKey)
					set testReport to testReport & "card each [" & cardTitle & "] cat=" & cardCat & " rows=" & ((count of cardRows) as text) & linefeed
					set notOffered to 0
					set withBeside to 0
					repeat with c from 1 to (count of cardItems)
						if my panelSaysNo(item c of cardItems, "each") then set notOffered to notOffered + 1
						if (my textOf(item c of cardItems, "aside", "")) is not "" then set withBeside to withBeside + 1
					end repeat
					set testReport to testReport & "card rows: " & ((count of cardItems) as text) & " shown, " & (notOffered as text) & " not offered, " & (withBeside as text) & " with words beside" & linefeed
					my panelPicture(panelCard, prefix & ".panel-each.png")
					my panelAskStamp(1, false)
					set took to my panelSendKey(panelCard, "return")
					set testReport to testReport & "card stamp for [" & cardRowName & "]: Return taken=" & (took as text) & " still asking=" & ((cardKind is "stamp") as text) & linefeed
					my panelPicture(panelCard, prefix & ".panel-stamp.png")
					my panelAnswer(true)
					set testReport to testReport & "card after the stamp: [" & cardKind & "]" & linefeed
					my panelAskStamp(3, true)
					set testReport to testReport & "card stamp with a day to choose for [" & cardRowName & "]: picker=" & ((cardPicker is not missing value) as text) & linefeed
					my panelSendKey(panelCard, "escape")
					set testReport to testReport & "card after Escape on the stamp: [" & cardKind & "]" & linefeed
					-- the two orders, one click apart, and the last one is remembered
					set testReport to testReport & "card size: " & (((item 1 of (my sizeOf(panelCard's frame()))) as integer) as text) & " wide, " & ((cardDocH as integer) as text) & " tall, shown " & (((item 2 of (my sizeOf((panelCard's contentView())'s frame()))) as integer) as text) & ", " & (cardLines as text) & " lines of detail a row" & linefeed
					set testReport to testReport & "card order " & (my panelOrderWord()) & ": " & (my panelNames()) & linefeed
					my panelSwitchOrder()
					set testReport to testReport & "card order " & (my panelOrderWord()) & ": " & (my panelNames()) & linefeed
					my panelPicture(panelCard, prefix & ".panel-soonest.png")
					my panelCloseCard(false)
					set cardOrder to "" -- as if the tray had started again
					my panelChoose(theKey)
					set testReport to testReport & "card order when opened again: " & (my panelOrderWord()) & ": " & (my panelNames()) & linefeed
					my panelSwitchOrder()
					set testReport to testReport & "card order after one more click: " & (my panelOrderWord()) & linefeed
					my panelCloseCard(false)
				end if
			end if
		end repeat
		my panelDrawTestPick(prefix)
		my panelDrawTestWhole(prefix)
		my panelChoose("foot:classic")
		my panelSendKey(panelWin, "escape")
		set testReport to testReport & "panel after Escape: board=" & ((panelWin is not missing value) as text) & linefeed
		set testReport to testReport & "panel: done" & linefeed
	on error msg number n
		set testReport to testReport & "PANEL ERROR: " & msg & " (" & n & ")" & linefeed
	end try
	set cardSticky to false
	my panelCloseAll()
	set panelTrying to false
	set pretendDark to false
	return true
end panelDrawTest

-- The entry that shows its group's rows to tick (version 5): its card, a tick by the keys and by a click, the
-- question with no answer on Return, Escape back to the ticks, another date, yes, and one act for every row ticked.
-- A handler of its own, with one line of report a step: the joined script is near AppleScript's size limit (README).
on panelDrawTestPick(prefix)
	set theKey to ""
	repeat with oneRow in panelRows
		if (prKey of oneRow) starts with "entry:" then
			if ((my panelItemFor(prKey of oneRow))'s objectForKey:"pick") is not missing value then set theKey to prKey of oneRow
		end if
	end repeat
	if theKey is "" then return
	my panelChoose(theKey)
	my panelPickNote("opened, in the order " & (my panelNames()))
	my panelPickNote("Down " & ((my panelSendKey(panelCard, "down")) as text) & ", Return " & ((my panelSendKey(panelCard, "return")) as text))
	my panelChoose("tick:3")
	my panelPickNote("a click on row 3")
	my panelChoose("tick:3")
	my panelPickNote("a second click on row 3")
	my panelChoose("tick:5")
	my panelPickNote("a click on row 5, which is not offered")
	my panelChoose("tick:2")
	my panelPicture(panelCard, prefix & ".panel-pick.png")
	my panelPill:cardPickToday
	my panelPickNote("Traded today, then Return " & ((my panelSendKey(panelCard, "return")) as text))
	my panelPicture(panelCard, prefix & ".panel-pick-ask.png")
	my panelPickNote("Escape " & ((my panelSendKey(panelCard, "escape")) as text))
	my panelPill:cardPickDate
	my panelPickNote("Another date")
	my panelAnswer(true)
	my panelPickNote("yes")
	my panelChoose(theKey)
	my panelChoose("tick:1")
	my panelPill:cardPickToday
	my panelPickNote("opened again, row 1, Traded today")
	my panelAnswer(false)
	my panelPickNote("Cancel, then Escape " & ((my panelSendKey(panelCard, "escape")) as text))
end panelDrawTestPick

-- The whole line of a clock (Dec 22, 2026), where the group's first row is a long one: its tooltip on the group's card,
-- a click on that row (the picker opens with it shown and not ticked), the keys, Escape back to the group, and the
-- question for that one row. Nothing goes on the clipboard: what Copy would put there is read from copyText.
on panelDrawTestWhole(prefix)
	repeat with oneRow in panelRows
		if (prKey of oneRow) starts with "group:" then
			set theItem to my panelItemFor(prKey of oneRow)
			if (theItem's objectForKey:"each") is not missing value and (count of my textOf((theItem's objectForKey:"items")'s objectAtIndex:0, "subtitle", "")) > 300 then
				if (my panelOrderWord()) is not "laid" then set cardOrder to "laid"
				my panelChoose(prKey of oneRow)
				my panelWholeNote("tip on the card", (prCover of (item 1 of cardRows))'s toolTip())
				my panelChoose("stamp:today:1")
				my panelWholeNote("shown", cardWholeText's |string|())
				my panelWholeNote("copy", copyText)
				my panelWholeNote("name", cardWholeHead's stringValue())
				my panelWholeNote("state", cardKind & " ticked=" & ((count of cardTicked) as text) & " lit=" & (my panelLit("card")) & " selectable=" & (((cardWholeText's isSelectable()) as boolean) as text) & " trail=" & ((count of cardTrail) as text))
				set litCover to prCover of (item cardSel of cardRows)
				my panelWholeNote("tip in the picker", litCover's toolTip())
				set tall to item 2 of (my sizeOf((panelCard's contentView())'s frame()))
				my panelWholeNote("fits", ((tall ≤ (item 2 of item 2 of (my panelScreenFrame())) - 120) as text) & " docH=" & ((cardDocH ≤ tall) as text) & " scrolls=" & (((litCover's enclosingScrollView()) is not missing value) as text))
				my panelPicture(panelCard, prefix & ".panel-whole.png")
				my panelSendKey(panelCard, "down")
				my panelWholeNote("after Down", (my asText(cardWholeHead's stringValue())) & " ticked=" & ((count of cardTicked) as text))
				my panelSendKey(panelCard, "escape")
				my panelWholeNote("after Escape", cardKind & " [" & cardTitle & "] trail=" & ((count of cardTrail) as text))
				my panelAskStamp(1, false)
				my panelWholeNote("question", cardKind & " " & cardRowName & " " & copyText)
				my panelPicture(panelCard, prefix & ".panel-whole-ask.png")
				my panelCloseCard(false)
				my panelChoose("entry:" & my textOf(theItem's objectForKey:"each", "id", ""))
				my panelWholeNote("opened from the entry", (my asText(cardWholeHead's stringValue())) & " lit=" & (my panelLit("card")))
				my panelCloseCard(false)
				exit repeat
			end if
		end if
	end repeat
end panelDrawTestWhole

-- One line of the report: line ends are written as a pilcrow, so a tooltip's own lines can be counted.
on panelWholeNote(stepText, saidText)
	set flat to (current application's NSString's stringWithString:(my asText(saidText)))'s stringByReplacingOccurrencesOfString:linefeed withString:"¶"
	set testReport to testReport & "whole " & stepText & ": " & (flat as text) & linefeed
end panelWholeNote

-- One line of the drawing test's report on the picker: the step, then what the card is now.
on panelPickNote(stepText)
	set saved to AppleScript's text item delimiters
	set AppleScript's text item delimiters to ", "
	set tickedText to (my panelTickedNames()) as text
	set AppleScript's text item delimiters to "|"
	set saidText to cardSaidLines as text
	set AppleScript's text item delimiters to saved
	set onText to "none"
	if cardPickToday is not missing value then set onText to ((cardPickToday's isEnabled()) as boolean) as text
	set testReport to testReport & "pick " & stepText & ": open=" & ((panelCard is not missing value) as text) & " kind=[" & cardKind & "] title=[" & cardTitle & "] ticked=[" & tickedText & "] asks=" & onText & " picker=" & ((cardPicker is not missing value) as text) & " rows=" & ((count of cardRows) as text) & " said=[" & saidText & "]" & linefeed
end panelPickNote
-- <<< drawing test only
