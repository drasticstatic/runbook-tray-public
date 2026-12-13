-- tray.applescript: the menu-bar runbook tray. It only draws; runbook-tray.py decides what is shown.
--
-- Compiled by build.sh with osacompile, which is part of macOS. The six properties below that sit between @ signs
-- are filled in by `runbook-tray.py stamp` at build time. Nothing here is outside code: AppleScript, Foundation, AppKit.
--
-- What it does: keeps one item in the menu bar; every few seconds asks the helper to run the status command and
-- write menu.json; draws that file as the menu; when an entry is chosen, asks the helper to do it.
-- What it never does: decide anything, read the config, or run a command of its own.
--
-- Before you edit: AppleScript does not tell upper case from lower, and a variable shares one set of names with
-- the AppKit methods called here. A variable named subMenu turned the call submenu() into subMenu() and broke it.
-- Words AppleScript or its standard additions already own cannot be variables either: kind, note, it, name.
-- The self-test with --with-applet draws every menu and reports the first such mistake by name.
--
-- Self-test (no helper is started, nothing is opened):
--   "<app>/Contents/MacOS/applet" --selftest <folder of menu.json files> <report file>
-- Drawing test with nothing on screen (no menu-bar item, no window; pictures of the bar and the wide board are saved):
--   osacompile -o tray.scpt <stamped source>; osascript tray.scpt --drawtest <folder of menu.json files> <report file>
--
-- The wide layout (menu.json version 2, "layout": "wide"): a menu has one column, so the two columns are one item
-- whose view is built here from plain controls (labels, buttons, pictures), laid out by hand. A group on the board
-- opens its rows as a menu of their own; an entry on the board is a button. Below the board, "Every row, in one
-- column" holds the classic menu, for the keyboard. If the board cannot be built, or is taller than the screen, the
-- classic menu is drawn instead and the log says why. An entry that carries "confirm" is asked about first.
--
-- Version 3 (Dec 11, 2026). The button is drawn in parts when menu.json carries bar.segments (the inactivity clocks
-- with their count, the left side's picture and state, a thin rule, then today's picture; the last count stays the
-- button's own words). On the board every title is a label in the system's own label colour, and one button with no
-- title and no border lies over each whole row that can be chosen, so a click on the picture, the words or the space
-- between them all count. An entry's title is semibold, a group ends in a chevron, a note is plain text. An entry
-- that carries "notice" is told and never run; one that carries "offer" is asked about once, unasked, after a
-- render and never while the menu is open, with no answer on the Return key.
--
-- panel.applescript is joined to the end of this file before it is stamped (build.sh, the self-test). It holds the
-- tray's own panel, and this file calls it at six places: panelSync, panelRefresh, panelOpenGroup, panelAsk,
-- panelClose, panelDrawTest. Each answers false when the panel did not take the job, and then the menu does it.
-- When menu.json says "board": "panel", the panel has the button: a click opens the board in a panel that stays, and
-- this menu becomes the one column, reached with a right click (panelInCharge says which).
--
-- Version 5 (Dec 12, 2026). An entry that carries "pick" shows its group's rows to tick, in a card of the panel
-- (panelPick), and gives the rows ticked to the core in one act. Where the panel does not have the button, the entry
-- runs as it always did. The one-column drawer titled "Inactivity clocks" lists its rows soonest first, always
-- (soonestFirst), and in files of version 3 and up, where its rows are quiet, each row keeps its state's picture in
-- colour in place of the coloured dot: macOS fades the words of a row that is off, the dot among them, but not its
-- picture.
use AppleScript version "2.5"
use scripting additions
use framework "Foundation"
use framework "AppKit"

property pythonPath : "@@PYTHON@@"
property helperPath : "@@HELPER@@"
property configPath : "@@CONFIG@@"
property stateDir : "@@STATE@@"
property trayName : "@@NAME@@"
property everyText : "@@EVERY@@"

property statusItem : missing value
property trayMenu : missing value
property model : missing value
property ticker : missing value
property napToken : missing value
property helpers : missing value -- process id (text) -> {what it is, the task}
property renderStarted : 0
property renderAgain : false
property testing : false
property testReport : ""
property boardMenus : missing value -- "group:N" -> the menu a group on the board opens
property copyText : "" -- the line the confirmation's Copy button puts on the clipboard
property pretendDark : false -- the drawing test's dark samples: there is no menu bar to ask
property menuOpen : false -- true while the tray's own menu is showing
property offerPending : false -- an offer came while the menu was open; it is made when the menu closes
property offerShowing : false -- an offer is on screen now
property offersAsked : missing value -- the keys offered since the tray started, in case the file of keys cannot be written
property offersPath : "" -- the file that keeps the key of every offer ever answered, one a line
property barParts : "" -- what the button's picture was last drawn from, part by part (the tests read it)
property detailLines : 3 -- how many lines a row's detail may take before it is cut (a long card asks for fewer)

-- ---------- starting and stopping ----------

on run
	if statusItem is not missing value then return
	try
		set argv to (current application's NSProcessInfo's processInfo()'s arguments()) as list
		set testDir to missing value
		set testOut to missing value
		set drawOnly to false
		repeat with i from 1 to (count of argv)
			if ((item i of argv) as text) is in {"--selftest", "--drawtest"} and (i + 2) ≤ (count of argv) then
				set drawOnly to (((item i of argv) as text) is "--drawtest")
				set testDir to (item (i + 1) of argv) as text
				set testOut to (item (i + 2) of argv) as text
			end if
		end repeat
		set helpers to current application's NSMutableDictionary's dictionary()
		set boardMenus to current application's NSMutableDictionary's dictionary()
		set offersAsked to {}
		set menuOpen to false
		set offerPending to false
		set offerShowing to false
		set offersPath to stateDir & "/offers.seen"
		if drawOnly then
			set testing to true
			set offersPath to testOut & ".offers.seen" -- the test's own file, beside its report
			my runDrawTest(testDir, testOut)
			return
		end if
		if testDir is not missing value then
			set testing to true
			my makeItem()
			my runSelfTest(testDir, testOut)
			return
		end if
		current application's NSFileManager's defaultManager()'s createDirectoryAtPath:stateDir withIntermediateDirectories:true attributes:(missing value) |error|:(missing value)
		my makeItem()
		my logLine("started")
		my loadModel(stateDir & "/menu.json")
		my paintBar()
		my rebuildMenu()
		my panelRefresh()
		my kickRender()
		set secs to 60
		try
			set secs to everyText as integer
		end try
		if secs < 15 then set secs to 15
		set ticker to current application's NSTimer's scheduledTimerWithTimeInterval:secs target:me selector:"tick:" userInfo:(missing value) repeats:true
		ticker's setTolerance:(secs / 10)
		-- 16777215 is NSActivityUserInitiatedAllowingIdleSystemSleep: the timer keeps its time, the Mac may still sleep.
		set napToken to current application's NSProcessInfo's processInfo()'s beginActivityWithOptions:16777215 reason:"watching scheduled jobs"
		current application's NSWorkspace's sharedWorkspace()'s notificationCenter()'s addObserver:me selector:"didWake:" |name|:"NSWorkspaceDidWakeNotification" object:(missing value)
		-- a button with a coloured part is drawn in black or white ink to match the menu bar, so it is drawn again when the look changes
		current application's NSDistributedNotificationCenter's defaultCenter()'s addObserver:me selector:"themeChanged:" |name|:"AppleInterfaceThemeChangedNotification" object:(missing value)
	on error msg number n
		my logLine("start failed: " & msg & " (" & n & ")")
	end try
end run

on makeItem()
	set statusItem to current application's NSStatusBar's systemStatusBar()'s statusItemWithLength:-1.0
	statusItem's setAutosaveName:trayName
	set trayMenu to current application's NSMenu's alloc()'s initWithTitle:trayName
	trayMenu's setAutoenablesItems:false
	trayMenu's setDelegate:me
	statusItem's setMenu:trayMenu
	my paintBar()
	my rebuildMenu()
	my panelSync()
end makeItem

on shutDown()
	try
		my panelClose()
	end try
	try
		my logLine("stopped")
		if ticker is not missing value then ticker's invalidate()
		if napToken is not missing value then current application's NSProcessInfo's processInfo()'s endActivity:napToken
		current application's NSWorkspace's sharedWorkspace()'s notificationCenter()'s removeObserver:me
		current application's NSNotificationCenter's defaultCenter()'s removeObserver:me
		current application's NSDistributedNotificationCenter's defaultCenter()'s removeObserver:me
		if statusItem is not missing value then current application's NSStatusBar's systemStatusBar()'s removeStatusItem:statusItem
	end try
	set statusItem to missing value
	set trayMenu to missing value
	set model to missing value
	set ticker to missing value
	set napToken to missing value
	set helpers to missing value
end shutDown

on quitTray:sender
	my shutDown()
	current application's NSApp's terminate:(missing value)
end quitTray:

on quit
	my shutDown()
	continue quit
end quit

-- ---------- the helper ----------

on kickRender()
	set nowSecs to (current application's NSDate's |date|()'s timeIntervalSince1970()) as real
	if renderStarted > 0 and (nowSecs - renderStarted) < 120 then
		set renderAgain to true
		return
	end if
	set renderStarted to nowSecs
	set renderAgain to false
	if not (my startHelper({"render"}, "render")) then set renderStarted to 0
end kickRender

on startHelper(extraArgs, what)
	set allArgs to {"-I", helperPath} & extraArgs & {"--config", configPath, "--state", stateDir}
	if testing then
		set saved to AppleScript's text item delimiters
		set AppleScript's text item delimiters to " "
		set testReport to testReport & "would run: " & (allArgs as text) & linefeed
		set AppleScript's text item delimiters to saved
		return false
	end if
	try
		set aTask to current application's NSTask's alloc()'s init()
		aTask's setLaunchPath:pythonPath
		aTask's setArguments:allArgs
		set nowhere to current application's NSFileHandle's fileHandleWithNullDevice()
		aTask's setStandardInput:nowhere
		aTask's setStandardOutput:nowhere
		aTask's setStandardError:nowhere
		current application's NSNotificationCenter's defaultCenter()'s addObserver:me selector:"helperDone:" |name|:"NSTaskDidTerminateNotification" object:aTask
		aTask's |launch|()
		helpers's setObject:{what, aTask} forKey:((aTask's processIdentifier()) as text)
		return true
	on error msg number n
		my logLine("could not start the helper (" & what & "): " & msg & " (" & n & ")")
		return false
	end try
end startHelper

on helperDone:aNote
	try
		set aTask to aNote's object()
		current application's NSNotificationCenter's defaultCenter()'s removeObserver:me |name|:"NSTaskDidTerminateNotification" object:aTask
		set pidKey to (aTask's processIdentifier()) as text
		set what to "render"
		set pair to helpers's objectForKey:pidKey
		if pair is not missing value then
			set what to (pair's objectAtIndex:0) as text
			helpers's removeObjectForKey:pidKey
		end if
		if what is "render" then
			set renderStarted to 0
			my loadModel(stateDir & "/menu.json")
			my paintBar()
			my panelRefresh()
			if renderAgain then my kickRender()
			my offerOnce()
		else
			my kickRender()
		end if
	on error msg number n
		my logLine("helperDone failed: " & msg & " (" & n & ")")
	end try
end helperDone:

on tick:aTimer
	try
		my paintBar()
		my kickRender()
	end try
end tick:

on renderSoon:aTimer
	try
		my kickRender()
	end try
end renderSoon:

on didWake:aNote
	try
		my kickRender()
	end try
end didWake:

-- The Mac went light or dark. The menu bar takes a moment to follow, so the button is painted a moment later.
on themeChanged:aNote
	try
		current application's NSTimer's scheduledTimerWithTimeInterval:0.6 target:me selector:"repaintSoon:" userInfo:(missing value) repeats:false
	end try
end themeChanged:

on repaintSoon:aTimer
	try
		my paintBar()
	end try
end repaintSoon:

-- ---------- reading what the helper wrote ----------

on loadModel(aPath)
	try
		set theData to current application's NSData's dataWithContentsOfFile:aPath
		if theData is missing value then return false
		set parsed to current application's NSJSONSerialization's JSONObjectWithData:theData options:0 |error|:(missing value)
		if parsed is missing value then return false
		if not ((parsed's isKindOfClass:(current application's NSDictionary)) as boolean) then return false
		set model to parsed
		return true
	on error
		return false
	end try
end loadModel

on textOf(aDict, aKey, fallback)
	set v to aDict's objectForKey:aKey
	if v is missing value then return fallback
	try
		return v as text
	on error
		return fallback
	end try
end textOf

on numberOf(aDict, aKey, fallback)
	set v to aDict's objectForKey:aKey
	if v is missing value then return fallback
	try
		return (v's doubleValue()) as real
	on error
		return fallback
	end try
end numberOf

on asText(v)
	if v is missing value then return ""
	try
		return v as text
	on error
		return ""
	end try
end asText

-- Seconds since the helper last finished a check, or -1 when it is fresh enough (or there is nothing yet).
on staleFor()
	if model is missing value or testing then return -1
	set epoch to my numberOf(model, "epoch", 0)
	set limit to my numberOf(model, "stale_after", 300)
	if epoch ≤ 0 then return -1
	set age to ((current application's NSDate's |date|()'s timeIntervalSince1970()) as real) - epoch
	if age > limit then return age
	return -1
end staleFor

on ageText(secs)
	if secs < 5400 then return ((secs div 60) as integer as text) & " min"
	return ((secs div 3600) as integer as text) & " h"
end ageText

-- ---------- drawing ----------

on tintColour(tint)
	if tint is "green" then return current application's NSColor's systemGreenColor()
	if tint is "amber" then return current application's NSColor's systemOrangeColor()
	if tint is "red" then return current application's NSColor's systemRedColor()
	if tint is "grey" then return current application's NSColor's systemGrayColor()
	return missing value
end tintColour

-- A system symbol in one colour, or as a template picture (which follows the menu bar's own colour) when tint is none.
on symbolImage(symName, tint, spoken)
	try
		set img to current application's NSImage's imageWithSystemSymbolName:symName accessibilityDescription:spoken
		if img is missing value then return missing value
		set colour to my tintColour(tint)
		if colour is missing value then
			img's setTemplate:true
			return img
		end if
		-- A filled mark has two layers: the sign inside is drawn white and the shape takes the colour.
		if symName ends with ".fill" then
			set cfg to current application's NSImageSymbolConfiguration's configurationWithPaletteColors:{current application's NSColor's whiteColor(), colour}
		else
			set cfg to current application's NSImageSymbolConfiguration's configurationWithPaletteColors:{colour}
		end if
		set tinted to img's imageWithSymbolConfiguration:cfg
		if tinted is missing value then return img
		return tinted
	on error
		return missing value
	end try
end symbolImage

-- The colour of a drawn meter. Blue is "no alarm"; amber and red are kept for state; grey ranks without judging.
on meterColour(tint)
	if tint is "amber" then return current application's NSColor's systemOrangeColor()
	if tint is "red" then return current application's NSColor's systemRedColor()
	if tint is "grey" then return current application's NSColor's systemGrayColor()
	if tint is "green" then return current application's NSColor's systemGreenColor()
	return current application's NSColor's systemBlueColor()
end meterColour

on capsule(x, y, w, h, r)
	return current application's NSBezierPath's bezierPathWithRoundedRect:(current application's NSMakeRect(x, y, w, h)) xRadius:r yRadius:r
end capsule

on blankImage()
	return current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(48, 12))
end blankImage

-- Is the menu dark? Colours that tell parts apart have one step for each ground.
on menuIsDark()
	if statusItem is missing value then return pretendDark -- the drawing test has no app to ask
	try
		set best to current application's NSApp's effectiveAppearance()'s bestMatchFromAppearancesWithNames:{"NSAppearanceNameAqua", "NSAppearanceNameDarkAqua"}
		return (best as text) is "NSAppearanceNameDarkAqua"
	on error
		return false
	end try
end menuIsDark

-- A colour written as #rrggbb, or grey when it cannot be read.
on colourFromHex(hexText)
	try
		set digits to "0123456789abcdef"
		set parts to {}
		repeat with i from 0 to 2
			set pairText to text (2 + i * 2) thru (3 + i * 2) of hexText
			set hi to (offset of (character 1 of pairText) in digits) - 1
			set lo to (offset of (character 2 of pairText) in digits) - 1
			if hi < 0 or lo < 0 then error "not a colour"
			set end of parts to (hi * 16 + lo) / 255
		end repeat
		return current application's NSColor's colorWithSRGBRed:(item 1 of parts) green:(item 2 of parts) blue:(item 3 of parts) alpha:1.0
	on error
		return current application's NSColor's systemGrayColor()
	end try
end colourFromHex

on partColour(entry)
	if my menuIsDark() then return my colourFromHex(my textOf(entry, "dark", "#808080"))
	return my colourFromHex(my textOf(entry, "light", "#808080"))
end partColour

-- One whole split into its parts: a thin bar with round ends, a gap of the ground between parts, widths in
-- proportion, nothing drawn for a part too small to see.
on partsImage(arr, w, h)
	set img to missing value
	try
		if arr is missing value then return missing value
		set n to (arr's |count|()) as integer
		if n < 1 then return missing value
		set img to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(w, h + 4))
		img's lockFocus()
		(my capsule(0, 2, w, h, h / 2))'s addClip()
		-- the whole of memory, faintly, so that what the parts do not account for still shows as part of the bar
		((current application's NSColor's systemGrayColor())'s colorWithAlphaComponent:0.18)'s setFill()
		(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(0, 2, w, h)))'s |fill|()
		set x to 0.0
		repeat with i from 0 to (n - 1)
			set part to (arr's objectAtIndex:i)
			set partW to w * (my numberOf(part, "value", 0))
			if partW ≥ 1.5 then
				(my partColour(part))'s setFill()
				((current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(x, 2, partW - 1.5, h)))'s |fill|())
			end if
			set x to x + partW
		end repeat
		img's unlockFocus()
		return img
	on error
		try
			if img is not missing value then img's unlockFocus()
		end try
		return missing value
	end try
end partsImage

-- The small square beside a part's name, in that part's colour.
on swatchImage(entry)
	set img to missing value
	try
		set img to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(12, 12))
		img's lockFocus()
		(my partColour(entry))'s setFill()
		(my capsule(1, 1, 10, 10, 3))'s |fill|()
		img's unlockFocus()
		return img
	on error
		try
			if img is not missing value then img's unlockFocus()
		end try
		return missing value
	end try
end swatchImage

-- A meter: a thin bar with round ends, its track a lighter step of the same colour, so the state reads along the whole bar.
on barImage(fraction, tint)
	set img to missing value
	try
		set barH to 6
		set img to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(48, 12))
		img's lockFocus()
		set colour to my meterColour(tint)
		(colour's colorWithAlphaComponent:0.25)'s setFill()
		(my capsule(0, 3, 48, barH, 3))'s |fill|()
		if fraction > 0 then
			set fillW to 48 * fraction
			if fillW < barH then set fillW to barH
			colour's setFill()
			(my capsule(0, 3, fillW, barH, 3))'s |fill|()
		end if
		img's unlockFocus()
		return img
	on error
		try
			if img is not missing value then img's unlockFocus()
		end try
		return missing value
	end try
end barImage

-- The last hour as one thin grey line, with the newest point marked in colour. The scale is the line's own range,
-- but never tighter than two points of the whole, so a flat hour looks flat.
on sparkImage(arr, tint)
	set img to missing value
	try
		if arr is missing value then return missing value
		set n to (arr's |count|()) as integer
		if n < 2 then return missing value
		set lowest to 2.0
		set highest to -1.0
		repeat with i from 0 to (n - 1)
			set v to ((arr's objectAtIndex:i)'s doubleValue()) as real
			if v < lowest then set lowest to v
			if v > highest then set highest to v
		end repeat
		if (highest - lowest) < 0.02 then
			set centre to (highest + lowest) / 2
			set lowest to centre - 0.01
			set highest to centre + 0.01
		end if
		set img to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(48, 14))
		img's lockFocus()
		set linePath to current application's NSBezierPath's bezierPath()
		linePath's setLineWidth:1.5
		linePath's setLineJoinStyle:1
		linePath's setLineCapStyle:1
		set px to 0
		set py to 0
		repeat with i from 0 to (n - 1)
			set v to ((arr's objectAtIndex:i)'s doubleValue()) as real
			set px to 2 + 42 * i / (n - 1)
			set py to 3 + 8 * (v - lowest) / (highest - lowest)
			if i is 0 then
				(linePath's moveToPoint:(current application's NSMakePoint(px, py)))
			else
				(linePath's lineToPoint:(current application's NSMakePoint(px, py)))
			end if
		end repeat
		(current application's NSColor's systemGrayColor())'s setStroke()
		linePath's stroke()
		(my meterColour(tint))'s setFill()
		(current application's NSBezierPath's bezierPathWithOvalInRect:(current application's NSMakeRect(px - 2.5, py - 2.5, 5, 5)))'s |fill|()
		img's unlockFocus()
		return img
	on error
		try
			if img is not missing value then img's unlockFocus()
		end try
		return missing value
	end try
end sparkImage

-- The menu bar's picture with a small upright gauge beside it. With no tint it is a template picture, which the
-- menu bar colours itself; the gauge's empty part is then the same ink, fainter.
on gaugeImage(symName, tint, fraction)
	set img to missing value
	try
		set glyph to my symbolImage(symName, tint, trayName)
		if glyph is missing value then return missing value
		set glyphSize to glyph's |size|()
		set gw to (width of glyphSize) as real
		set gh to (height of glyphSize) as real
		set h to 18.0
		if gh > h then set h to gh
		set barH to 14.0
		set y0 to (h - barH) / 2
		set img to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(gw + 8, h))
		img's lockFocus()
		glyph's drawInRect:(current application's NSMakeRect(0, (h - gh) / 2, gw, gh))
		set colour to my tintColour(tint)
		set isPlain to (colour is missing value)
		if isPlain then set colour to current application's NSColor's blackColor()
		(colour's colorWithAlphaComponent:0.3)'s setFill()
		(my capsule(gw + 3, y0, 5, barH, 2))'s |fill|()
		set fillH to barH * fraction
		if fillH < 3 then set fillH to 3
		if fillH > barH then set fillH to barH
		colour's setFill()
		(my capsule(gw + 3, y0, 5, fillH, 2))'s |fill|()
		img's unlockFocus()
		if isPlain then img's setTemplate:true
		return img
	on error
		try
			if img is not missing value then img's unlockFocus()
		end try
		return missing value
	end try
end gaugeImage

-- What the menu-bar button shows: {picture or missing value, the words beside it, its tooltip}. Worked out without the
-- button itself, so the drawing test can ask for it with nothing in the menu bar.
on barLook()
	set symName to "checklist"
	set tint to "none"
	set shown to ""
	set gauge to -1
	set tip to trayName & ": waiting for the first check"
	set leftText to ""
	set leftSym to ""
	set segs to missing value
	set age to -1
	if model is not missing value then
		set bar to model's objectForKey:"bar"
		if bar is not missing value then
			set symName to my textOf(bar, "symbol", "checklist")
			set tint to my textOf(bar, "tint", "none")
			set shown to my textOf(bar, "text", "")
			set tip to my textOf(bar, "tooltip", trayName)
			set gauge to my numberOf(bar, "gauge", -1)
			-- the wide layout: the left side's own text (its state) before the picture and the count
			set leftPart to bar's objectForKey:"left"
			if leftPart is not missing value and my isWide() then
				set leftText to my textOf(leftPart, "text", "")
				set leftSym to my textOf(leftPart, "symbol", "")
			end if
			-- version 3: the button in parts
			if my isWide() then set segs to bar's objectForKey:"segments"
		end if
		set age to my staleFor()
		if age > 0 then
			set tint to "none"
			set shown to "?"
			set gauge to -1
			set leftText to "" -- it is as old as the rest
			set segs to missing value
			set tip to trayName & ": not refreshed for " & my ageText(age)
		end if
	end if
	set img to missing value
	set barParts to ""
	if segs is not missing value then
		-- every part but the last carries its own count in the picture; the last part's count is the button's own words
		set segLook to my segmentsBarImage(segs)
		if segLook is not missing value then
			set img to item 1 of segLook
			set shown to item 2 of segLook
		end if
	end if
	if img is missing value and leftText is not "" then set img to my wideBarImage(leftSym, leftText, symName, tint, gauge)
	if img is missing value and gauge ≥ 0 then set img to my gaugeImage(symName, tint, gauge)
	if img is missing value then set img to my symbolImage(symName, tint, trayName)
	if img is missing value then
		if shown is "" then
			set shown to trayName
		else
			set shown to trayName & " " & shown
		end if
	end if
	return {img, shown, tip}
end barLook

on paintBar()
	if statusItem is missing value then return
	set btn to statusItem's button()
	set look to my barLook()
	set img to item 1 of look
	set shown to item 2 of look
	btn's setImage:img
	if shown is "" then
		btn's setImagePosition:1 -- the picture alone
	else
		btn's setImagePosition:2 -- the picture to the left of the count
	end if
	btn's setTitle:shown
	btn's setToolTip:(item 3 of look)
end paintBar

on isWide()
	if model is missing value then return false
	return (my textOf(model, "layout", "classic")) is "wide"
end isWide

-- Is the menu bar dark? Its button knows; with no button (the drawing test) it is taken as light.
on barIsDark()
	try
		if statusItem is missing value then return pretendDark
		set best to statusItem's button()'s effectiveAppearance()'s bestMatchFromAppearancesWithNames:{"NSAppearanceNameAqua", "NSAppearanceNameDarkAqua"}
		return (best as text) is "NSAppearanceNameDarkAqua"
	on error
		return false
	end try
end barIsDark

-- A system symbol in one given colour.
on inkSymbol(symName, colour)
	try
		set img to current application's NSImage's imageWithSystemSymbolName:symName accessibilityDescription:""
		if img is missing value then return missing value
		set tinted to img's imageWithSymbolConfiguration:(current application's NSImageSymbolConfiguration's configurationWithPaletteColors:{colour})
		if tinted is missing value then return img
		return tinted
	on error
		return missing value
	end try
end inkSymbol

-- The wide button's picture, one picture for one button: the left side's symbol and text (its state), a thin
-- rule, then today's picture with its gauge. The count stays the button's own words, to the right of it all.
-- When nothing needs a colour the whole picture is a template, so the menu bar inks it as it inks every item; when the
-- check needs amber or red, the left part is drawn in black or white to match the menu bar's own appearance.
on wideBarImage(leftSym, leftText, symName, tint, fraction)
	set img to missing value
	try
		set colour to my tintColour(tint)
		set isPlain to (colour is missing value)
		set ink to current application's NSColor's blackColor()
		if not isPlain and my barIsDark() then set ink to current application's NSColor's whiteColor()
		set sysPic to missing value
		if fraction ≥ 0 then set sysPic to my gaugeImage(symName, tint, fraction)
		if sysPic is missing value then set sysPic to my symbolImage(symName, tint, trayName)
		if sysPic is missing value then return missing value
		set leftPic to missing value
		if leftSym is not "" then set leftPic to my inkSymbol(leftSym, ink)
		set textLook to current application's NSDictionary's dictionaryWithObjects:{current application's NSFont's menuBarFontOfSize:0, ink} forKeys:{"NSFont", "NSColor"}
		set leftWords to current application's NSString's stringWithString:leftText
		set textSize to leftWords's sizeWithAttributes:textLook
		set textW to (width of textSize) as real
		set textH to (height of textSize) as real
		set sysSize to sysPic's |size|()
		set sysW to (width of sysSize) as real
		set sysH to (height of sysSize) as real
		set leftW to 0.0
		set leftH to 0.0
		if leftPic is not missing value then
			set leftSize to leftPic's |size|()
			set leftW to ((width of leftSize) as real) + 4
			set leftH to (height of leftSize) as real
		end if
		set h to 18.0
		if sysH > h then set h to sysH
		set img to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(leftW + textW + 15 + sysW, h))
		img's lockFocus()
		if leftPic is not missing value then leftPic's drawInRect:(current application's NSMakeRect(0, (h - leftH) / 2, leftW - 4, leftH))
		leftWords's drawAtPoint:(current application's NSMakePoint(leftW, (h - textH) / 2)) withAttributes:textLook
		(ink's colorWithAlphaComponent:0.35)'s setFill()
		(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(leftW + textW + 7, 3, 1, h - 6)))'s |fill|()
		sysPic's drawInRect:(current application's NSMakeRect(leftW + textW + 15, (h - sysH) / 2, sysW, sysH))
		img's unlockFocus()
		if isPlain then img's setTemplate:true
		return img
	on error msg number n
		try
			if img is not missing value then img's unlockFocus()
		end try
		my logLine("the wide button could not be drawn: " & msg & " (" & n & ")")
		return missing value
	end try
end wideBarImage

-- One part's picture for the button in parts: the symbol in the part's colour, or in the given ink when it has none,
-- with the small upright gauge beside it when the part carries one. Never a template: the whole button is made one
-- afterwards, when no part has a colour.
on partPicture(symName, tint, fraction, ink)
	set img to missing value
	try
		set colour to my tintColour(tint)
		set glyph to missing value
		if colour is missing value then
			set glyph to my inkSymbol(symName, ink)
			set colour to ink
		else
			set glyph to my symbolImage(symName, tint, "")
		end if
		if glyph is missing value then return missing value
		if fraction < 0 then return glyph
		set glyphSize to glyph's |size|()
		set gw to (width of glyphSize) as real
		set gh to (height of glyphSize) as real
		set h to 18.0
		if gh > h then set h to gh
		set barH to 14.0
		set y0 to (h - barH) / 2
		set img to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(gw + 8, h))
		img's lockFocus()
		glyph's drawInRect:(current application's NSMakeRect(0, (h - gh) / 2, gw, gh))
		(colour's colorWithAlphaComponent:0.3)'s setFill()
		(my capsule(gw + 3, y0, 5, barH, 2))'s |fill|()
		set fillH to barH * fraction
		if fillH < 3 then set fillH to 3
		if fillH > barH then set fillH to barH
		colour's setFill()
		(my capsule(gw + 3, y0, 5, fillH, 2))'s |fill|()
		img's unlockFocus()
		return img
	on error
		try
			if img is not missing value then img's unlockFocus()
		end try
		return missing value
	end try
end partPicture

-- The button in parts (menu.json version 3, bar.segments), one picture for one button: each part is its symbol and
-- its own count or text, left to right, with a thin rule before the last. The last part's count is not drawn: it
-- stays the button's own words, to the right of the picture, as before. Answers {the picture, those words}, or
-- missing value when it cannot be drawn (the version 2 picture is drawn then).
-- When no part has a colour the picture is a template, so the menu bar inks it as it inks every item. When one has,
-- the parts without a colour are drawn in black or white, whichever the menu bar wears now.
on segmentsBarImage(segs)
	set img to missing value
	try
		set n to (segs's |count|()) as integer
		if n < 1 then return missing value
		set isPlain to true
		repeat with i from 0 to (n - 1)
			if (my tintColour(my textOf((segs's objectAtIndex:i), "tint", "none"))) is not missing value then set isPlain to false
		end repeat
		set ink to current application's NSColor's blackColor()
		if not isPlain and my barIsDark() then set ink to current application's NSColor's whiteColor()
		set textLook to current application's NSDictionary's dictionaryWithObjects:{current application's NSFont's menuBarFontOfSize:0, ink} forKeys:{"NSFont", "NSColor"}
		set pieces to {}
		set described to ""
		set lastText to ""
		set h to 18.0
		repeat with i from 0 to (n - 1)
			set seg to (segs's objectAtIndex:i)
			set symName to my textOf(seg, "symbol", "")
			set tint to my textOf(seg, "tint", "none")
			set segText to my textOf(seg, "text", "")
			set segPicture to missing value
			if symName is not "" then set segPicture to my partPicture(symName, tint, my numberOf(seg, "gauge", -1), ink)
			set picW to 0.0
			set picH to 0.0
			if segPicture is not missing value then
				set picSize to segPicture's |size|()
				set picW to (width of picSize) as real
				set picH to (height of picSize) as real
				if picH > h then set h to picH
			end if
			set drawnText to segText
			if i is (n - 1) then
				set lastText to segText
				set drawnText to ""
			end if
			set wordsW to 0.0
			set wordsH to 0.0
			set segWords to missing value
			if drawnText is not "" then
				set segWords to current application's NSString's stringWithString:drawnText
				set wordsSize to segWords's sizeWithAttributes:textLook
				set wordsW to (width of wordsSize) as real
				set wordsH to (height of wordsSize) as real
			end if
			if segPicture is not missing value or segWords is not missing value then
				set end of pieces to {pcPic:segPicture, pcPicW:picW, pcPicH:picH, pcWords:segWords, pcWordsW:wordsW, pcWordsH:wordsH, pcLast:(i is (n - 1))}
			end if
			set described to described & " [" & (my textOf(seg, "key", "")) & "|" & symName & "|" & tint & "|" & segText & "]"
		end repeat
		set pieceCount to count of pieces
		if pieceCount is 0 then return missing value
		-- how wide: 3 between a picture and its words, 9 between parts, and 7, a rule of 1, 7 before the last part
		set fullW to 0.0
		repeat with j from 1 to pieceCount
			set piece to item j of pieces
			if j > 1 then
				if (pcLast of piece) then
					set fullW to fullW + 15
				else
					set fullW to fullW + 9
				end if
			end if
			set fullW to fullW + (pcPicW of piece) + (pcWordsW of piece)
			if (pcPic of piece) is not missing value and (pcWords of piece) is not missing value then set fullW to fullW + 3
		end repeat
		set img to current application's NSImage's alloc()'s initWithSize:(current application's NSMakeSize(fullW, h))
		img's lockFocus()
		set x to 0.0
		repeat with j from 1 to pieceCount
			set piece to item j of pieces
			if j > 1 then
				if (pcLast of piece) then
					(ink's colorWithAlphaComponent:0.35)'s setFill()
					(current application's NSBezierPath's bezierPathWithRect:(current application's NSMakeRect(x + 7, 3, 1, h - 6)))'s |fill|()
					set x to x + 15
				else
					set x to x + 9
				end if
			end if
			if (pcPic of piece) is not missing value then
				((pcPic of piece)'s drawInRect:(current application's NSMakeRect(x, (h - (pcPicH of piece)) / 2, pcPicW of piece, pcPicH of piece)))
				set x to x + (pcPicW of piece)
				if (pcWords of piece) is not missing value then set x to x + 3
			end if
			if (pcWords of piece) is not missing value then
				((pcWords of piece)'s drawAtPoint:(current application's NSMakePoint(x, (h - (pcWordsH of piece)) / 2)) withAttributes:textLook)
				set x to x + (pcWordsW of piece)
			end if
		end repeat
		img's unlockFocus()
		if isPlain then img's setTemplate:true
		set barParts to ((n as integer) as text) & " parts:" & described
		return {img, lastText}
	on error msg number errNum
		try
			if img is not missing value then img's unlockFocus()
		end try
		my logLine("the button in parts could not be drawn: " & msg & " (" & errNum & ")")
		return missing value
	end try
end segmentsBarImage

on rebuildMenu()
	if trayMenu is missing value then return
	trayMenu's removeAllItems()
	if model is missing value then
		my addInfo(trayMenu, "Waiting for the first check", "", "questionmark.circle", "grey", "?")
	else
		set age to my staleFor()
		if age > 0 then
			my addInfo(trayMenu, "Not refreshed for " & my ageText(age), "what follows is the last check that finished", "exclamationmark.triangle.fill", "amber", "!")
		end if
		set ver to my numberOf(model, "version", 1)
		if ver > 5 then
			-- a menu from a newer core: drawing what it does not know could run an entry without asking first
			my addInfo(trayMenu, "This menu is newer than this tray (version " & ((ver as integer) as text) & ")", "build the tray again from its folder: shells/applescript/build.sh", "exclamationmark.triangle.fill", "amber", "!")
		else if my isWide() and not (my panelInCharge()) then
			-- (when the tray's own panel has the button, this menu is the one column: the panel is the board)
			try
				my fillWide(trayMenu, model's objectForKey:"items")
			on error msg number n
				my logLine("the wide menu could not be drawn, so it is one column: " & msg & " (" & n & ")")
				trayMenu's removeAllItems()
				if age > 0 then
					my addInfo(trayMenu, "Not refreshed for " & my ageText(age), "what follows is the last check that finished", "exclamationmark.triangle.fill", "amber", "!")
				end if
				my addInfo(trayMenu, "Drawn in one column", my trimmed(msg, 200), "info.circle", "none", "i")
				my fillMenu(trayMenu, model's objectForKey:"items")
			end try
		else
			my fillMenu(trayMenu, model's objectForKey:"items")
		end if
	end if
	-- These two are always here, whatever the helper wrote, so there is always a way to refresh and a way out.
	trayMenu's addItem:(current application's NSMenuItem's separatorItem())
	set refreshItem to current application's NSMenuItem's alloc()'s initWithTitle:"Refresh now" action:"menuAction:" keyEquivalent:""
	refreshItem's setTarget:me
	refreshItem's setRepresentedObject:"_refresh"
	my setPicture(refreshItem, "arrow.clockwise")
	trayMenu's addItem:refreshItem
	set quitItem to current application's NSMenuItem's alloc()'s initWithTitle:("Quit " & trayName) action:"quitTray:" keyEquivalent:""
	quitItem's setTarget:me
	my setPicture(quitItem, "power")
	trayMenu's addItem:quitItem
end rebuildMenu

-- Every kind of row the helper can ask for. A group becomes a submenu, filled the same way.
on fillMenu(aMenu, arr)
	if arr is missing value then return
	-- The clocks' drawer is soonest first, always: whatever order the check printed, whatever order the panel's card
	-- remembers (Dec 12, 2026).
	if (aMenu's |title|() as text) is "Inactivity clocks" then
		set laid to {}
		repeat with i from 0 to (((arr's |count|()) as integer) - 1)
			set end of laid to (arr's objectAtIndex:i)
		end repeat
		set arr to current application's NSArray's arrayWithArray:(my soonestFirst(laid))
	end if
	set n to (arr's |count|()) as integer
	repeat with i from 0 to (n - 1)
		set entry to (arr's objectAtIndex:i)
		set entryKind to my textOf(entry, "kind", "info")
		if entryKind is "separator" then
			(aMenu's addItem:(current application's NSMenuItem's separatorItem()))
		else if entryKind is "header" then
			set headTitle to my textOf(entry, "title", "")
			set rows to my rowsUnder(arr, i, n)
			if rows > 0 then set headTitle to headTitle & " · " & rows
			my addHeader(aMenu, headTitle)
		else if entryKind is "action" then
			my addAction(aMenu, entry)
		else if entryKind is "meter" then
			my quietRow(my addPicture(aMenu, entry, my barImage(my numberOf(entry, "value", 0), my textOf(entry, "tint", "blue"))))
		else if entryKind is "spark" then
			my quietRow(my addPicture(aMenu, entry, my sparkImage(entry's objectForKey:"values", my textOf(entry, "tint", "blue"))))
		else if entryKind is "parts" then
			my quietRow(my addPicture(aMenu, entry, my partsImage(entry's objectForKey:"parts", 220, 10)))
		else if entryKind is "swatch" then
			my quietRow(my addPicture(aMenu, entry, my swatchImage(entry)))
		else if entryKind is "group" then
			-- a folded group of rows carries the mark of its worst row; memory's parts carry their own small bar
			set groupPicture to missing value
			set groupSymbol to my textOf(entry, "symbol", "")
			if groupSymbol is not "" then set groupPicture to my symbolImage(groupSymbol, my textOf(entry, "tint", "none"), "")
			if groupPicture is missing value then set groupPicture to my partsImage(entry's objectForKey:"parts", 48, 6)
			if groupPicture is missing value then set groupPicture to my blankImage()
			set groupItem to my addPicture(aMenu, entry, groupPicture)
			set childMenu to (current application's NSMenu's alloc()'s initWithTitle:(my textOf(entry, "title", "")))
			(childMenu's setAutoenablesItems:false)
			my fillMenu(childMenu, entry's objectForKey:"items")
			(groupItem's setSubmenu:childMenu)
		else
			my addInfo(aMenu, my textOf(entry, "title", ""), my textOf(entry, "subtitle", ""), my textOf(entry, "symbol", ""), my textOf(entry, "tint", "none"), my textOf(entry, "mark", ""))
		end if
	end repeat
end fillMenu

-- ---------- the wide layout ----------

-- The wide menu: the board (both columns, one item), then every row in one column for the keyboard. The always-there
-- Refresh now and Quit follow, added by rebuildMenu.
on fillWide(aMenu, arr)
	if arr is missing value then error "the menu has no items"
	set leftItems to {}
	set rightItems to {}
	set n to (arr's |count|()) as integer
	repeat with i from 0 to (n - 1)
		set entry to (arr's objectAtIndex:i)
		if (my textOf(entry, "side", "right")) is "left" then
			set end of leftItems to entry
		else
			set end of rightItems to entry
		end if
	end repeat
	set leftTitle to ""
	set bar to model's objectForKey:"bar"
	if bar is not missing value then
		set leftPart to bar's objectForKey:"left"
		if leftPart is not missing value then
			set leftTitle to my textOf(leftPart, "title", "")
			set leftText to my textOf(leftPart, "text", "")
			if leftText is not "" then set leftTitle to leftTitle & " · " & leftText
		end if
	end if
	boardMenus's removeAllObjects()
	set board to my boardView(leftTitle, leftItems, rightItems)
	set boardItem to current application's NSMenuItem's alloc()'s initWithTitle:"" action:(missing value) keyEquivalent:""
	boardItem's setView:board
	aMenu's addItem:boardItem
	aMenu's addItem:(current application's NSMenuItem's separatorItem())
	set allItem to current application's NSMenuItem's alloc()'s initWithTitle:"Every row, in one column" action:(missing value) keyEquivalent:""
	my setSub(allItem, "Every row, in one column", "the menu as before, for the keyboard")
	my setPicture(allItem, "list.bullet")
	set allMenu to current application's NSMenu's alloc()'s initWithTitle:"Every row, in one column"
	allMenu's setAutoenablesItems:false
	my fillMenu(allMenu, arr)
	allItem's setSubmenu:allMenu
	aMenu's addItem:allItem
end fillWide

-- Two columns side by side in one view, laid out by hand from the top: each row is a picture, a title (a button for an
-- entry or a group, a label otherwise) and its detail, wrapped to at most three lines with the whole of it as tooltip.
on boardView(leftTitle, leftItems, rightItems)
	set colW to 300
	set gutter to 24
	set pad to 14
	set leftRows to my columnRows(leftItems, colW, leftTitle, "L")
	set rightRows to my columnRows(rightItems, colW, "", "R")
	set leftH to my rowsHeight(leftRows)
	set rightH to my rowsHeight(rightRows)
	set h to leftH
	if rightH > h then set h to rightH
	set h to h + 10
	set fullW to pad + colW + gutter + colW + pad
	-- taller than the screen would hide its lower rows, which a menu cannot scroll inside one item
	set screenH to 0
	try
		set vf to current application's NSScreen's mainScreen()'s visibleFrame()
		try
			set screenH to (height of |size| of vf) as real
		on error
			set screenH to (item 2 of item 2 of vf) as real
		end try
	end try
	if screenH > 0 and h > screenH - 140 then error "two columns are " & ((h as integer) as text) & " points tall, more than this screen shows"
	set board to current application's NSView's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, fullW, h))
	my placeRows(board, leftRows, pad, h - 4)
	my placeRows(board, rightRows, pad + colW + gutter, h - 4)
	set rule to current application's NSBox's alloc()'s initWithFrame:(current application's NSMakeRect(pad + colW + (gutter / 2), 6, 1, h - 12))
	rule's setBoxType:2
	board's addSubview:rule
	return board
end boardView

on rowsHeight(rows)
	set total to 0
	repeat with r in rows
		set total to total + (rowH of r)
	end repeat
	return total
end rowsHeight

-- Puts each part of each row in the board: x from the column's left, y counted down from topY.
on placeRows(board, rows, x0, topY)
	set y to topY
	repeat with r in rows
		repeat with p in (parts of r)
			set v to (partView of p)
			(v's setFrame:(current application's NSMakeRect(x0 + (partX of p), y - (partY of p) - (partH of p), partW of p, partH of p)))
			(board's addSubview:v)
		end repeat
		set y to y - (rowH of r)
	end repeat
end placeRows

on boardLabel(theText, fontSize, isBold, colour)
	set lbl to current application's NSTextField's labelWithString:theText
	if isBold then
		lbl's setFont:(current application's NSFont's boldSystemFontOfSize:fontSize)
	else
		lbl's setFont:(current application's NSFont's systemFontOfSize:fontSize)
	end if
	lbl's setTextColor:colour
	lbl's setLineBreakMode:4 -- cut at the end, with the whole text as tooltip
	return lbl
end boardLabel

-- A label in one of the system font's weights: 0 is regular, 0.3 semibold.
on boardLabelWeighted(theText, fontSize, fontWeight, colour)
	set lbl to current application's NSTextField's labelWithString:theText
	lbl's setFont:(current application's NSFont's systemFontOfSize:fontSize weight:fontWeight)
	lbl's setTextColor:colour
	lbl's setLineBreakMode:4 -- cut at the end, with the whole text as tooltip
	return lbl
end boardLabelWeighted

-- One column's rows, as records {rowH, parts}; a part is {partView, partX, partY, partW, partH}, partY from the row's top.
on columnRows(arr, colW, heading, side)
	set rows to {}
	set ink to current application's NSColor's labelColor()
	set faint to current application's NSColor's secondaryLabelColor()
	if heading is not "" then
		set lbl to my boardLabel(heading, 12, true, ink)
		lbl's setToolTip:heading
		set end of rows to {rowH:24, parts:{{partView:lbl, partX:0, partY:4, partW:colW, partH:17}}}
	end if
	-- the widest picture in the column sets where every title starts, as a menu does
	set picCol to 16
	set n to count of arr
	repeat with i from 1 to n
		if (my textOf((item i of arr), "kind", "info")) is in {"meter", "spark"} then set picCol to 48
	end repeat
	set textX to picCol + 6
	set lastWasRule to true -- no rule at the top of a column, none twice
	repeat with i from 1 to n
		set entry to item i of arr
		set k to my textOf(entry, "kind", "info")
		if k is "separator" then
			if not lastWasRule and i < n then
				set rule to current application's NSBox's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, colW, 1))
				rule's setBoxType:2
				set end of rows to {rowH:11, parts:{{partView:rule, partX:0, partY:5, partW:colW, partH:1}}}
				set lastWasRule to true
			end if
		else if k is "header" then
			set headTitle to my textOf(entry, "title", "")
			set c to my columnRowsUnder(arr, i, n)
			if c > 0 then set headTitle to headTitle & " · " & c
			set lbl to my boardLabel(headTitle, 11, true, faint)
			set end of rows to {rowH:22, parts:{{partView:lbl, partX:0, partY:6, partW:colW, partH:15}}}
			set lastWasRule to false
		else
			set end of rows to my contentRow(entry, k, colW, textX, picCol, side & (i as text))
			set lastWasRule to false
		end if
	end repeat
	return rows
end columnRows

-- columnRows' own count of the state rows under a header (the column is a list, not the helper's array).
on columnRowsUnder(arr, i, n)
	set c to 0
	repeat with j from (i + 1) to n
		set k to my textOf((item j of arr), "kind", "info")
		if k is "header" or k is "separator" then exit repeat
		if k is not "info" then return 0
		set c to c + 1
	end repeat
	return c
end columnRowsUnder

-- One row of the board. Every word on it is a label in the system's own label colour, so it reads on a light and on a
-- dark menu alike. A row that can be chosen (an entry, a group) gets one button with no title and no border, added
-- last and lying over the whole row: it carries the row's name for the click, whether it can be chosen, and the
-- tooltip. Its pictures and labels are named "of:" and the button's own name, so a test can see that they lie inside
-- it. An entry's title is semibold; a group ends in a chevron; a note is plain text that may run to a second line;
-- a row of the check is plain text beside its mark.
on contentRow(entry, k, colW, textX, picCol, slotKey)
	set theTitle to my textOf(entry, "title", "")
	set theSub to my textOf(entry, "subtitle", "")
	set parts to {}
	set coverKey to ""
	if k is "action" then set coverKey to "entry:" & my textOf(entry, "id", "")
	if k is "group" then set coverKey to "group:" & slotKey
	set canChoose to true
	if k is "action" then
		set v to entry's objectForKey:"enabled"
		if v is not missing value then
			try
				set canChoose to (v's boolValue()) as boolean
			end try
		end if
	end if
	-- the picture, as the classic menu draws it
	set pic to missing value
	if k is "meter" then
		set pic to my barImage(my numberOf(entry, "value", 0), my textOf(entry, "tint", "blue"))
	else if k is "spark" then
		set pic to my sparkImage(entry's objectForKey:"values", my textOf(entry, "tint", "blue"))
	else if k is "swatch" then
		set pic to my swatchImage(entry)
	else if k is "parts" then
		set pic to my partsImage(entry's objectForKey:"parts", 48, 6)
	else if k is "action" then
		set symName to my textOf(entry, "symbol", "")
		if symName is not "" then set pic to my symbolImage(symName, "none", "")
	else
		set symName to my textOf(entry, "symbol", "")
		if symName is not "" then set pic to my symbolImage(symName, my textOf(entry, "tint", "none"), "")
		if pic is missing value and k is "group" then set pic to my partsImage(entry's objectForKey:"parts", 48, 6)
	end if
	if pic is not missing value then
		set picSize to pic's |size|()
		set pw to (width of picSize) as real
		set ph to (height of picSize) as real
		if pw > picCol then set pw to picCol
		if ph > 18 then set ph to 18
		set picView to current application's NSImageView's imageViewWithImage:pic
		-- an entry's picture wears the accent colour: it is what can be done here
		if k is "action" and canChoose then picView's setContentTintColor:(current application's NSColor's controlAccentColor())
		if coverKey is not "" then picView's setIdentifier:("of:" & coverKey)
		set end of parts to {partView:picView, partX:(picCol - pw) / 2, partY:(18 - ph) / 2, partW:pw, partH:ph}
	end if
	-- the title: always a label
	set titleW to colW - textX
	if k is "group" then set titleW to titleW - 16 -- room for the chevron
	set mark to my textOf(entry, "mark", "")
	set shown to theTitle
	if pic is missing value and mark is not "" then set shown to mark & " " & theTitle
	set titleInk to current application's NSColor's labelColor()
	if not canChoose then set titleInk to current application's NSColor's tertiaryLabelColor() -- it is running: not now
	set titleH to 18
	if k is "action" then
		set titleView to my boardLabelWeighted(shown, 13, 0.3, titleInk)
	else if k is "note" then
		-- a line to read: plain, and whole, on up to two lines
		set titleView to current application's NSTextField's wrappingLabelWithString:shown
		titleView's setFont:(current application's NSFont's systemFontOfSize:13)
		titleView's setTextColor:titleInk
		titleView's setSelectable:false
		titleView's setPreferredMaxLayoutWidth:titleW
		set fittedTitle to (titleView's cell()'s cellSizeForBounds:(current application's NSMakeRect(0, 0, titleW, 10000)))
		set titleH to (height of fittedTitle) as real
		if titleH > 34 then
			set titleH to 34
			titleView's setMaximumNumberOfLines:2
			(titleView's cell())'s setTruncatesLastVisibleLine:true
		end if
		if titleH < 18 then set titleH to 18
	else
		set titleView to my boardLabel(shown, 13, false, titleInk)
	end if
	set tipText to theTitle
	if theSub is not "" then set tipText to theTitle & linefeed & theSub
	titleView's setToolTip:tipText
	if coverKey is not "" then titleView's setIdentifier:("of:" & coverKey)
	set end of parts to {partView:titleView, partX:textX, partY:0, partW:titleW, partH:titleH}
	if k is "group" then
		-- a group opens to its rows: a chevron at the row's right end says so
		set chevPic to my symbolImage("chevron.right", "none", "")
		if chevPic is not missing value then
			set chevView to current application's NSImageView's imageViewWithImage:chevPic
			chevView's setContentTintColor:(current application's NSColor's secondaryLabelColor())
			chevView's setIdentifier:("of:" & coverKey)
			set end of parts to {partView:chevView, partX:colW - 11, partY:3, partW:9, partH:12}
		end if
	end if
	set rowHeight to titleH + 4
	if theSub is not "" then
		set detail to current application's NSTextField's wrappingLabelWithString:theSub
		detail's setFont:(current application's NSFont's systemFontOfSize:11)
		detail's setTextColor:(current application's NSColor's secondaryLabelColor())
		detail's setSelectable:false
		detail's setPreferredMaxLayoutWidth:titleW
		set fitted to (detail's cell()'s cellSizeForBounds:(current application's NSMakeRect(0, 0, titleW, 10000)))
		set dh to (height of fitted) as real
		set most to detailLines * 14 + 2
		if dh > most then
			set dh to most
			detail's setMaximumNumberOfLines:detailLines
			(detail's cell())'s setTruncatesLastVisibleLine:true
		end if
		detail's setToolTip:theSub
		if coverKey is not "" then detail's setIdentifier:("of:" & coverKey)
		set end of parts to {partView:detail, partX:textX, partY:titleH, partW:titleW, partH:dh}
		set rowHeight to titleH + dh + 6
	end if
	if coverKey is not "" then
		-- the one thing on the row that takes a click: over the picture, the words and the space between them
		set cover to current application's NSButton's buttonWithTitle:"" target:me action:"boardAction:"
		cover's setBordered:false
		cover's setTitle:""
		cover's setIdentifier:coverKey
		cover's setEnabled:canChoose
		cover's setToolTip:tipText
		cover's setAccessibilityLabel:theTitle
		set end of parts to {partView:cover, partX:0, partY:0, partW:colW, partH:rowHeight - 2}
		if k is "group" then
			set childMenu to (current application's NSMenu's alloc()'s initWithTitle:theTitle)
			(childMenu's setAutoenablesItems:false)
			my fillMenu(childMenu, entry's objectForKey:"items")
			(boardMenus's setObject:childMenu forKey:coverKey)
		end if
	end if
	return {rowH:rowHeight, parts:parts}
end contentRow

-- A button on the board was pressed. The menu closes first; what was chosen happens a moment later, outside the menu.
on boardAction:sender
	try
		set choiceKey to (sender's identifier()) as text
		if testing then
			my boardChoose(choiceKey)
			return
		end if
		if trayMenu is not missing value then trayMenu's cancelTracking()
		current application's NSTimer's scheduledTimerWithTimeInterval:0.05 target:me selector:"boardLater:" userInfo:choiceKey repeats:false
	on error msg number n
		my logLine("boardAction failed: " & msg & " (" & n & ")")
	end try
end boardAction:

on boardLater:aTimer
	try
		my boardChoose((aTimer's userInfo()) as text)
	on error msg number n
		my logLine("boardLater failed: " & msg & " (" & n & ")")
	end try
end boardLater:

on boardChoose(choiceKey)
	if choiceKey starts with "group:" then
		set childMenu to boardMenus's objectForKey:choiceKey
		if childMenu is missing value then return
		if testing then
			set testReport to testReport & "would open: [" & ((childMenu's |title|()) as text) & "] with " & (((childMenu's numberOfItems()) as integer) as text) & " rows" & linefeed
			return
		end if
		if my panelOpenGroup(choiceKey) then return
		childMenu's popUpMenuPositioningItem:(missing value) atLocation:(current application's NSEvent's mouseLocation()) inView:(missing value)
	else if choiceKey starts with "entry:" then
		my chooseEntry(text 7 thru -1 of choiceKey)
	end if
end boardChoose

-- ---------- asking before an entry runs ----------

-- An entry was chosen, from the menu or the board. One that carries a notice is told and never run. One that
-- carries pick (version 5) shows its group's rows to tick, where the panel has the button; elsewhere it runs as
-- before. One that carries a question is asked first, and runs only on yes.
on chooseEntry(chosen)
	set entry to my actionFor(chosen)
	set tellSpec to missing value
	set conf to missing value
	set pickSpec to missing value
	if entry is not missing value then
		set tellSpec to entry's objectForKey:"notice"
		set conf to entry's objectForKey:"confirm"
		set pickSpec to entry's objectForKey:"pick"
	end if
	if tellSpec is not missing value then
		my logLine("told, not run: " & chosen)
		if my panelAsk(chosen, "notice", tellSpec) then return -- the panel tells it
		my showAlert("notice", tellSpec)
		return
	end if
	if pickSpec is not missing value then
		if my panelPick(chosen, pickSpec) then return -- the panel shows the rows to tick, and asks before anything runs
	end if
	if conf is not missing value then
		if my panelAsk(chosen, "question", conf) then return -- the panel asks, and calls chooseConfirmed on yes
		if not (my showAlert("question", conf)) then
			my logLine("not run, the answer was no: " & chosen)
			return
		end if
	end if
	my chooseConfirmed(chosen)
end chooseEntry

-- The entry runs: it had no question, or the answer was yes. The panel calls this after its own question.
on chooseConfirmed(chosen)
	my logLine("entry chosen: " & chosen)
	if my startHelper({"act", chosen}, "act") then
		current application's NSTimer's scheduledTimerWithTimeInterval:1.0 target:me selector:"renderSoon:" userInfo:(missing value) repeats:false
	end if
end chooseConfirmed

-- The entry of the menu with this id, as menu.json wrote it, or missing value.
on actionFor(chosen)
	if model is missing value then return missing value
	set arr to model's objectForKey:"items"
	if arr is missing value then return missing value
	repeat with i from 0 to (((arr's |count|()) as integer) - 1)
		set entry to (arr's objectAtIndex:i)
		if (my textOf(entry, "kind", "")) is "action" and (my textOf(entry, "id", "")) is chosen then return entry
	end repeat
	return missing value
end actionFor

on confirmFor(chosen)
	set entry to my actionFor(chosen)
	if entry is missing value then return missing value
	return entry's objectForKey:"confirm"
end confirmFor

-- One alert for the three things the tray says before or instead of running an entry:
--   "question"  the entry's confirm: its yes word and Cancel. Return is yes, Escape is Cancel.
--   "notice"    the entry's notice: one button. Nothing runs afterwards.
--   "offer"     the entry's offer, asked unasked: its yes word and its no word. Return answers nothing, so a key
--               pressed for something else cannot say yes; Escape is the no word, which changes nothing.
-- Answers {the alert, title, yes word, no word, how many lines, the line to copy}. The alert is built, not shown.
on alertFor(askKind, spec)
	set askTitle to my textOf(spec, "title", "Go ahead?")
	set yesWord to my textOf(spec, "button", "Go ahead")
	set noWord to "Cancel"
	set lineToCopy to my textOf(spec, "copy", "")
	if askKind is "notice" then
		set yesWord to my textOf(spec, "button", "OK")
		set noWord to ""
	else if askKind is "offer" then
		set yesWord to my textOf(spec, "button", "Yes")
		set noWord to my textOf(spec, "decline", "Not now")
		set lineToCopy to ""
	end if
	set lineList to {}
	set arr to spec's objectForKey:"lines"
	if arr is not missing value then
		repeat with i from 0 to (((arr's |count|()) as integer) - 1)
			set end of lineList to "• " & ((arr's objectAtIndex:i) as text)
		end repeat
	end if
	set saved to AppleScript's text item delimiters
	set AppleScript's text item delimiters to linefeed
	set bodyText to lineList as text
	set AppleScript's text item delimiters to saved
	set askBox to current application's NSAlert's alloc()'s init()
	askBox's setMessageText:askTitle
	askBox's setInformativeText:bodyText
	set yesButton to askBox's addButtonWithTitle:yesWord
	if noWord is not "" then
		set noButton to askBox's addButtonWithTitle:noWord
		if askKind is "offer" then
			yesButton's setKeyEquivalent:""
			noButton's setKeyEquivalent:(character id 27)
		end if
	end if
	if lineToCopy is not "" then askBox's setAccessoryView:(my copyView(lineToCopy))
	return {askBox, askTitle, yesWord, noWord, count of lineList, lineToCopy}
end alertFor

-- Which button of an alert the Return key presses, and which the Escape key, as the alert itself holds them.
on alertKeys(askBox)
	set returnWord to "none"
	set escapeWord to "none"
	try
		set alertButtons to askBox's buttons()
		repeat with i from 0 to (((alertButtons's |count|()) as integer) - 1)
			set oneButton to (alertButtons's objectAtIndex:i)
			set keyText to (oneButton's keyEquivalent()) as text
			if keyText is (character id 13) then set returnWord to (oneButton's |title|()) as text
			if keyText is (character id 27) then set escapeWord to (oneButton's |title|()) as text
		end repeat
	end try
	return " return=[" & returnWord & "] escape=[" & escapeWord & "]"
end alertKeys

-- Shows the alert and answers true for yes. In a test nothing is shown: the alert is built, what it would say is
-- written down, and a question is answered yes (so the test sees what would run), a notice and an offer no.
on showAlert(askKind, spec)
	set made to my alertFor(askKind, spec)
	set askBox to item 1 of made
	if testing then
		set saidOf to "[" & (item 2 of made) & "]"
		if askKind is "question" then
			set testReport to testReport & "would ask: " & saidOf & " yes=[" & (item 3 of made) & "] lines=" & ((item 5 of made) as text) & " copy=[" & (item 6 of made) & "]" & (my alertKeys(askBox)) & linefeed
			return true
		else if askKind is "notice" then
			set testReport to testReport & "would tell: " & saidOf & " button=[" & (item 3 of made) & "] lines=" & ((item 5 of made) as text) & " copy=[" & (item 6 of made) & "]" & (my alertKeys(askBox)) & linefeed
			return false
		end if
		set testReport to testReport & "would offer: " & saidOf & " yes=[" & (item 3 of made) & "] no=[" & (item 4 of made) & "] lines=" & ((item 5 of made) as text) & " key=[" & (my textOf(spec, "key", "")) & "]" & (my alertKeys(askBox)) & linefeed
		return false
	end if
	current application's NSApp's activateIgnoringOtherApps:true
	set pressed to (askBox's runModal()) as integer
	return pressed is 1000 -- the first button, the yes
end showAlert

-- ---------- the offer: asked once, unasked ----------

-- After a render: if an entry carries an offer whose key was never answered, ask it. Never while the menu is open
-- (it waits for the menu to close), never two at once, and never from a menu that is stale.
on offerOnce()
	try
		if model is missing value or offerShowing then return
		if menuOpen then
			set offerPending to true
			return
		end if
		set offerPending to false
		if (my numberOf(model, "version", 1)) > 5 then return
		if (my staleFor()) > 0 then return
		set arr to model's objectForKey:"items"
		if arr is missing value then return
		repeat with i from 0 to (((arr's |count|()) as integer) - 1)
			set entry to (arr's objectAtIndex:i)
			if (my textOf(entry, "kind", "")) is "action" then
				set offerSpec to entry's objectForKey:"offer"
				if offerSpec is not missing value and (entry's objectForKey:"notice") is missing value then
					set offerKey to my textOf(offerSpec, "key", "")
					set chosen to my textOf(entry, "id", "")
					set isFresh to (offerKey is not "" and chosen is not "")
					if isFresh and not testing and offersAsked contains offerKey then set isFresh to false
					if isFresh and my offerSeen(offerKey) then set isFresh to false
					if isFresh then
						set end of offersAsked to offerKey
						set offerShowing to true
						if my panelAsk(chosen, "offer", offerSpec) then return -- the panel asks, and calls offerAnswered
						set saidYes to my showAlert("offer", offerSpec)
						my offerAnswered(chosen, offerKey, saidYes)
						return -- one offer at a time
					end if
				end if
			end if
		end repeat
	on error msg number n
		set offerShowing to false
		my logLine("offerOnce failed: " & msg & " (" & n & ")")
	end try
end offerOnce

-- The offer was answered, by the alert or by the panel. Either answer is written down, so it is not asked again.
on offerAnswered(chosen, offerKey, saidYes)
	set offerShowing to false
	my markOffer(offerKey)
	if saidYes then
		my logLine("offer taken: " & chosen & " (" & offerKey & ")")
		my chooseConfirmed(chosen)
	else
		my logLine("offer declined: " & chosen & " (" & offerKey & ")")
	end if
end offerAnswered

on offerSeen(offerKey)
	try
		set seenText to current application's NSString's stringWithContentsOfFile:offersPath encoding:4 |error|:(missing value)
		if seenText is missing value then return false
		return ((seenText's componentsSeparatedByString:linefeed)'s containsObject:offerKey) as boolean
	on error
		return false
	end try
end offerSeen

on markOffer(offerKey)
	try
		if my offerSeen(offerKey) then return -- already written down
		set had to ""
		set seenText to current application's NSString's stringWithContentsOfFile:offersPath encoding:4 |error|:(missing value)
		if seenText is not missing value then set had to seenText as text
		(current application's NSString's stringWithString:(had & offerKey & linefeed))'s writeToFile:offersPath atomically:true encoding:4 |error|:(missing value)
	on error msg number n
		my logLine("the offer's key could not be written down: " & msg & " (" & n & ")")
	end try
end markOffer

on offerLater:aTimer
	my offerOnce()
end offerLater:

-- The tray's own menu opens and closes: an offer waits for it to close.
on menuWillOpen:aMenu
	set menuOpen to true
end menuWillOpen:

on menuDidClose:aMenu
	set menuOpen to false
	try
		if offerPending then current application's NSTimer's scheduledTimerWithTimeInterval:0.4 target:me selector:"offerLater:" userInfo:(missing value) repeats:false
	end try
end menuDidClose:

-- The line to copy, as the person will paste it, and a button that puts it on the clipboard without closing the question.
on copyView(lineToCopy)
	set copyText to lineToCopy
	set holder to current application's NSView's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, 440, 28))
	set lineField to current application's NSTextField's labelWithString:lineToCopy
	lineField's setSelectable:true
	lineField's setFont:(current application's NSFont's monospacedSystemFontOfSize:11 weight:0)
	lineField's setLineBreakMode:5 -- cut in the middle, if ever too long
	lineField's setToolTip:lineToCopy
	lineField's setFrame:(current application's NSMakeRect(0, 6, 350, 16))
	holder's addSubview:lineField
	set btn to current application's NSButton's buttonWithTitle:"Copy" target:me action:"copyTheLine:"
	btn's setFrame:(current application's NSMakeRect(356, 0, 84, 28))
	holder's addSubview:btn
	return holder
end copyView

on copyTheLine:sender
	try
		set pb to current application's NSPasteboard's generalPasteboard()
		pb's clearContents()
		pb's setString:copyText forType:(current application's NSPasteboardTypeString)
		sender's setTitle:"Copied"
	on error msg number n
		my logLine("copy failed: " & msg & " (" & n & ")")
	end try
end copyTheLine:

-- How many state rows sit under a header, up to the next header or divider; 0 when the section is meters or buttons.
on rowsUnder(arr, i, n)
	set c to 0
	repeat with j from (i + 1) to (n - 1)
		set k to my textOf((arr's objectAtIndex:j), "kind", "info")
		if k is "header" or k is "separator" then exit repeat
		if k is not "info" then return 0
		set c to c + 1
	end repeat
	return c
end rowsUnder

-- A row's detail is its subtitle (a dim second line, macOS 14 and later), trimmed to about 80 characters.
-- Where it was trimmed, the full detail is that row's tooltip; a row that fits has none (Dec 5: "where truncated, tooltips").
on trimmed(theText, limit)
	if (count of theText) ≤ limit then return theText
	return (text 1 thru (limit - 1) of theText) & "…"
end trimmed

on setSub(mi, shown, theSub)
	if theSub is "" then return
	set shortText to my trimmed(theSub, 80)
	if (mi's respondsToSelector:"setSubtitle:") as boolean then
		mi's setSubtitle:shortText
	else
		mi's setTitle:(shown & ": " & shortText)
	end if
	if shortText is not theSub then mi's setToolTip:theSub
end setSub

on addInfo(aMenu, theTitle, theSub, symName, tint, mark)
	set img to missing value
	if symName is not "" then set img to my symbolImage(symName, tint, "")
	-- The Inactivity clocks rows read "● 3d · An account · trade by Mon Dec 7", the dot in the state's colour.
	-- The restText of the detail stays the subtitle; where the name was shortened, the full text is the tooltip.
	set dotColour to missing value
	set fullTip to ""
	if (aMenu's |title|() as text) is "Inactivity clocks" then
		set headText to theSub
		set restText to ""
		set cut to offset of " · " in theSub
		if cut > 1 then
			set headText to text 1 thru (cut - 1) of theSub
			set restText to text (cut + 3) thru -1 of theSub
		end if
		set shortName to theTitle
		set pc to offset of " (" in theTitle
		if pc > 1 then set shortName to text 1 thru (pc - 1) of theTitle
		set leadText to "no date"
		set whenText to ""
		if headText starts with "trade by " then
			set bodyText to text 10 thru -1 of headText
			set commaAt to offset of ", " in bodyText
			if commaAt > 1 then
				set whenText to "trade by " & (text 1 thru (commaAt - 1) of bodyText)
				set leadText to (word 1 of (text (commaAt + 2) thru -1 of bodyText)) & "d"
			end if
		else if headText starts with "trade TODAY" then
			set leadText to "today"
			set whenText to "trade today"
		else if headText starts with "missed" then
			set leadText to "late"
			set whenText to headText
		else if headText starts with "no date" then
			set whenText to ""
		else if headText is not "" then
			set whenText to headText
		end if
		set newTitle to leadText & " · " & shortName
		if whenText is not "" then set newTitle to newTitle & " · " & whenText
		if theSub is not "" or newTitle does not contain theTitle then set fullTip to theTitle & " · " & theSub
		set theTitle to newTitle
		set theSub to restText
		-- The row will be off where rows are quiet (quietRow), and macOS fades the words of a row that is off, a
		-- coloured dot among them too, but not its picture. So there the row keeps its state's own picture in colour,
		-- as every other drawer's rows do (Dec 12, 2026: the clocks lost their colour on Dec 11).
		if not (my rowsAreQuiet()) then
			set dotColour to my meterColour(tint)
			set img to missing value
		end if
	end if
	set shown to theTitle
	if img is missing value and mark is not "" then set shown to mark & " " & theTitle
	set mi to current application's NSMenuItem's alloc()'s initWithTitle:shown action:(missing value) keyEquivalent:""
	if dotColour is not missing value then my dotTitle(mi, theTitle, dotColour)
	my setSub(mi, shown, theSub)
	if fullTip is not "" and theSub is "" then mi's setToolTip:fullTip
	if img is not missing value then mi's setImage:img
	mi's setEnabled:true
	my quietRow(mi)
	aMenu's addItem:mi
end addInfo

-- A row that only tells (a state, a meter, a note) does not light up under the pointer as if it could be chosen:
-- in a menu that means it is not enabled. Its words keep the menu's own ink, so they stay as readable as before.
-- Only for files of version 3 and up (Dec 11, 2026); older files draw exactly as they did.
on quietRow(mi)
	try
		if not (my rowsAreQuiet()) then return
		mi's setEnabled:false
		set wholeText to my asText(mi's |title|())
		if (mi's attributedTitle()) is missing value or ((mi's attributedTitle()'s |length|()) as integer) is 0 then
			set attr to current application's NSMutableAttributedString's alloc()'s initWithString:wholeText
			attr's addAttribute:(current application's NSForegroundColorAttributeName) value:(current application's NSColor's labelColor()) range:{location:0, |length|:(count of wholeText)}
			attr's addAttribute:(current application's NSFontAttributeName) value:(current application's NSFont's menuFontOfSize:0) range:{location:0, |length|:(count of wholeText)}
			mi's setAttributedTitle:attr
		else
			set attr to current application's NSMutableAttributedString's alloc()'s initWithAttributedString:(mi's attributedTitle())
			attr's addAttribute:(current application's NSForegroundColorAttributeName) value:(current application's NSColor's labelColor()) range:{location:2, |length|:((attr's |length|()) as integer) - 2}
			mi's setAttributedTitle:attr
		end if
	end try
end quietRow

on rowsAreQuiet()
	if model is missing value then return false
	return (my numberOf(model, "version", 1)) ≥ 3
end rowsAreQuiet

-- How many days a row of the clocks says are left: -1 when its day was missed, 0 for today, the number in "N days
-- left", and a very large number when the row says nothing of the kind (no date yet), so it sorts last.
on daysLeft(theItem)
	set said to my textOf(theItem, "subtitle", "")
	if said starts with "missed" then return -1
	if said starts with "trade TODAY" then return 0
	if said starts with "trade by " then
		set commaAt to offset of ", " in said
		if commaAt > 0 then
			try
				return (word 1 of (text (commaAt + 2) thru -1 of said)) as integer
			end try
		end if
	end if
	return 1000000
end daysLeft

-- The rows soonest first: missed, today, the fewest days left, and the rows with no date last. Rows of the same
-- number keep the order they were laid out in.
on soonestFirst(laid)
	set sorted to {}
	repeat with i from 1 to (count of laid)
		set oneRow to item i of laid
		set oneDays to my daysLeft(oneRow)
		set placeAt to (count of sorted) + 1
		repeat with j from 1 to (count of sorted)
			if (my daysLeft(item j of sorted)) > oneDays then
				set placeAt to j
				exit repeat
			end if
		end repeat
		if placeAt > (count of sorted) then
			set end of sorted to oneRow
		else if placeAt is 1 then
			set sorted to {oneRow} & sorted
		else
			set sorted to (items 1 thru (placeAt - 1) of sorted) & {oneRow} & (items placeAt thru -1 of sorted)
		end if
	end repeat
	return sorted
end soonestFirst

-- A title with a coloured dot in front: "● 3d · name · trade by Mon Dec 7" (an attributed title; the dot alone is coloured).
on dotTitle(mi, theTitle, dotColour)
	set wholeText to "● " & theTitle
	set attr to current application's NSMutableAttributedString's alloc()'s initWithString:wholeText
	attr's addAttribute:(current application's NSForegroundColorAttributeName) value:dotColour range:{location:0, |length|:1}
	attr's addAttribute:(current application's NSFontAttributeName) value:(current application's NSFont's menuFontOfSize:0) range:{location:0, |length|:(count of wholeText)}
	mi's setAttributedTitle:attr
end dotTitle

-- A row whose picture is drawn here: a meter, the line of the last hour, or a blank that keeps the words in line.
on addPicture(aMenu, entry, img)
	set shown to my textOf(entry, "title", "")
	set mi to current application's NSMenuItem's alloc()'s initWithTitle:shown action:(missing value) keyEquivalent:""
	my setSub(mi, shown, my textOf(entry, "subtitle", ""))
	if img is not missing value then mi's setImage:img
	mi's setEnabled:true
	aMenu's addItem:mi
	return mi
end addPicture

on addHeader(aMenu, theTitle)
	if (current application's NSMenuItem's respondsToSelector:"sectionHeaderWithTitle:") as boolean then
		aMenu's addItem:(current application's NSMenuItem's sectionHeaderWithTitle:theTitle)
	else
		set mi to current application's NSMenuItem's alloc()'s initWithTitle:theTitle action:(missing value) keyEquivalent:""
		mi's setEnabled:false
		aMenu's addItem:mi
	end if
end addHeader

-- A plain picture in the menu's own ink, so that the words of every row start in the same place.
on setPicture(mi, symName)
	if symName is "" then return
	set img to my symbolImage(symName, "none", "")
	if img is not missing value then mi's setImage:img
end setPicture

on addAction(aMenu, entry)
	set shown to my textOf(entry, "title", "")
	set mi to current application's NSMenuItem's alloc()'s initWithTitle:shown action:"menuAction:" keyEquivalent:""
	mi's setTarget:me
	mi's setRepresentedObject:(my textOf(entry, "id", ""))
	my setSub(mi, shown, my textOf(entry, "subtitle", ""))
	my setPicture(mi, my textOf(entry, "symbol", ""))
	set canChoose to true
	set v to entry's objectForKey:"enabled"
	if v is not missing value then
		try
			set canChoose to (v's boolValue()) as boolean
		end try
	end if
	mi's setEnabled:canChoose
	aMenu's addItem:mi
end addAction

-- ---------- what the menu calls ----------

on menuNeedsUpdate:aMenu
	try
		if not testing then my loadModel(stateDir & "/menu.json")
		my paintBar()
		my rebuildMenu()
		if not testing then my kickRender()
	on error msg number n
		my logLine("menu update failed: " & msg & " (" & n & ")")
	end try
end menuNeedsUpdate:

on menuAction:sender
	try
		set chosen to my asText(sender's representedObject())
		if chosen is "" then return
		if chosen is "_refresh" then
			my kickRender()
			return
		end if
		my chooseEntry(chosen)
	on error msg number n
		my logLine("menuAction failed: " & msg & " (" & n & ")")
	end try
end menuAction:

-- ---------- the log ----------

on logLine(what)
	if testing then
		set testReport to testReport & "log: " & what & linefeed
		return
	end if
	try
		set fmt to current application's NSDateFormatter's alloc()'s init()
		fmt's setDateFormat:"yyyy-MM-dd HH:mm:ss"
		set stamp to (fmt's stringFromDate:(current application's NSDate's |date|())) as text
		set entryText to current application's NSString's stringWithString:(stamp & "  " & what & linefeed)
		set logPath to stateDir & "/tray.log"
		set fh to current application's NSFileHandle's fileHandleForWritingAtPath:logPath
		if fh is missing value then
			entryText's writeToFile:logPath atomically:true encoding:4 |error|:(missing value)
		else
			fh's seekToEndOfFile()
			fh's writeData:(entryText's dataUsingEncoding:4)
			fh's closeFile()
		end if
	end try
end logLine

-- ---------- the self-test ----------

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
				end repeat
			else
				set dumpText to dumpText & my dumpClocks(mi's submenu(), depth + 1)
			end if
		end if
	end repeat
	return dumpText
end dumpClocks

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

-- A label's colour by the system's own name for it, or OTHER: a colour that is not one of these would not follow
-- the menu from light to dark.
on inkName(colour)
	try
		if colour is missing value then return "none"
		if (colour's isEqual:(current application's NSColor's labelColor())) as boolean then return "labelColor"
		if (colour's isEqual:(current application's NSColor's secondaryLabelColor())) as boolean then return "secondaryLabelColor"
		if (colour's isEqual:(current application's NSColor's tertiaryLabelColor())) as boolean then return "tertiaryLabelColor"
	end try
	return "OTHER"
end inkName

-- A rectangle as AppleScript gets it is a record {origin, size} on recent systems and a list on older ones.
on sizeOf(aRect)
	try
		return {(width of |size| of aRect) as real, (height of |size| of aRect) as real}
	on error
		return {(item 1 of item 2 of aRect) as real, (item 2 of item 2 of aRect) as real}
	end try
end sizeOf

on originOf(aRect)
	try
		return {(x of origin of aRect) as real, (y of origin of aRect) as real}
	on error
		return {(item 1 of item 1 of aRect) as real, (item 2 of item 1 of aRect) as real}
	end try
end originOf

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
