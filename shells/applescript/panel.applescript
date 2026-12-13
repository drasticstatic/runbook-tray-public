-- panel.applescript: the tray's own panel. The board in a window of its own that stays up, cards in the centre of
-- the screen, the arrow keys, and a wash of colour under the pointer.
--
-- This file is joined to the end of tray.applescript before the source is stamped and compiled (build.sh and the
-- self-test both do it: cat tray.applescript panel.applescript). It has no "use" lines of its own and it is never
-- compiled alone. Everything in tray.applescript can be called from here with "my".
--
-- When it is used: menu.json says "board": "panel" in the wide layout (contract version 3 and 4). Then the panel
-- has the menu-bar button. A click opens the board in a panel that takes the keys without making the tray the front
-- app, and stays until a click outside, Escape, or a second click on the button. A right click (or Control and a
-- click) opens the one-column menu. With any other menu.json the six handlers answer false and the menu draws the
-- board as before. "board": "menu" in the config is the one word back.
--
-- What is drawn (Dec 12, 2026: a highlight under the pointer on everything, in a colour for each category):
--   the board   the same rows as in the menu (columnRows and contentRow of tray.applescript), on the drawer's ground
--               and in the drawer's inks. A row that can be chosen has a wash of its category's colour, with a ring,
--               under the pointer and under the keyboard's choice, and the pointing hand. A row that only tells has
--               neither. The five categories: the left side, the clocks (a group with its own part of the
--               button), the system's groups, this Mac, the actions.
--   the keys    Up and Down move the choice, Left and Right change column (in a card: back, and into a family),
--               Return chooses, Escape closes the card, then the board. They are six buttons one point square, with
--               key equivalents, inside each panel: the menu's own keyboard is not there to help.
--   the cards   in the centre of the screen, with the board still up behind: a group's rows (a family opens one
--               level in), a question, a notice, an offer (it waits for an answer and has none on Return), and for
--               a group whose rows an entry serves ("each"): two buttons on each row, "Traded today" and "Another
--               date", then a short question that names the row and the day before anything runs.
--   the order   a card whose rows say how many days are left ("trade by Mon Dec 14, 2 days left", "trade TODAY",
--               "missed") has one button that switches between the order the check printed (for the clocks, the
--               ledger's own order) and soonest first, the rows with no date last. The last one chosen is kept in
--               the tray's state folder (panel.order), so the card opens that way next time.
--   the picker  (contract version 5, Dec 12, 2026: an entry such as "I traded today" need not bring up macOS's
--               own list) an entry that carries "pick" opens a card of its group's rows, soonest first, each with its
--               state and a tick. A click on a row, or Return on it, ticks it. "Traded today" or "Another date" then
--               asks first, naming the rows and the day, with no answer on Return; Cancel goes back with the ticks
--               kept. Yes gives every row ticked to the entry in one act (act ID --row A --row B --date DAY). One
--               row ticked is asked with that row's own question. Where the panel does not have the button, the
--               entry runs as before, and its own command shows macOS's list.
--
-- The seams, called by tray.applescript:
--   panelSync()                      takes the button for the panel, or gives it back to the menu. True when it has it.
--   panelRefresh()                   after every render: sync, and draw an open board and an open group card again.
--   panelOpenGroup(choiceKey)        a group was chosen: true when its rows were shown in a card.
--   panelAsk(chosen, askKind, spec)  "question", "notice" or "offer": true when a card took it. A card that took a
--                                    question calls chooseConfirmed on yes; one that took an offer calls offerAnswered.
--   panelPick(chosen, spec)          an entry that carries "pick": true when the picker took it (version 5).
--   panelClose()                     at shutDown.
--   panelDrawTest(prefix)            the drawing test: builds the board and the cards without showing them, sends keys
--                                    through the panels themselves, and saves pictures.
--   panelInCharge()                  true while the panel has the button (the menu is then the one column).
--
-- Closing without an event monitor (which would need a block): when a panel stops being the key window, a moment
-- later the tray looks at which window is key now. Its own card: the board stays. Its own board: the card closes.
-- Anything else: both close. A click on the button within 0.3 s of that is left alone, or the button could never
-- close the board. While a card is being drawn that look is skipped: the spike of Dec 12 showed that a click on
-- another group of the board, with a card open, could have the look land in the middle of drawing the new card and
-- clear what it had just set (the card still came up, but no longer knew what kind of card it was).
--
-- With "Spike" in the tray's name every step is written to the log (become key, each key, enter and exit, resign
-- key, each click on the button), so a two-minute try on a made-up config says whether real keys and real closing
-- work on this Mac: shells/applescript/spike/run-spike.sh.
--
-- Before you edit, read the note at the top of tray.applescript: one set of names, whatever the case, and no
-- variable named like an AppKit method this script calls.

property panelWin : missing value -- the board's panel
property panelCard : missing value -- the card's panel
property panelOwns : false -- the panel has the menu-bar button
property panelTalk : false -- write every step to the log (the spike)
property panelTrying : false -- the drawing test: build, never show
property panelRows : {} -- the board's rows that can be chosen: {prKey, prWash, prCat, prCol, prY, prCover}
property panelSel : 0
property panelLeft : {}
property panelRight : {}
property panelClosedAt : 0
property cardRows : {}
property cardSel : 0
property cardKind : "" -- group, question, notice, offer, stamp
property cardTitle : ""
property cardSub : ""
property cardCat : "system"
property cardItems : {} -- the rows as the card shows them
property cardLaid : {} -- the same rows in the order the menu has them
property cardOrder : "" -- laid (as the check printed them) or soonest (fewest days left first); "" until it is read
property cardDocH : 0
property cardLines : 3 -- how many lines each row's detail got in the card now showing
property cardEach : missing value
property cardTrail : {} -- the groups opened on the way to this one
property cardChosen : ""
property cardSpec : missing value
property cardRowName : ""
property cardPicker : missing value
property cardSticky : false -- an offer: it waits for an answer
property cardBuilding : false -- a card is being drawn now: the check of who has the keys leaves it alone
property cardPickSpec : missing value -- the picker's own words, as the entry's "pick" carries them
property cardTicked : {} -- the names of the rows ticked in the picker
property cardBoxes : {} -- the picker's tick boxes, one for each row of cardItems (missing value where none)
property cardPickToday : missing value -- the picker's two buttons that ask, on only when something is ticked
property cardPickDate : missing value
property cardSaidLines : {} -- the lines of the picker's last question (the drawing test reads them)

-- ---------- the seams ----------

on panelInCharge()
	return panelOwns
end panelInCharge

on panelWanted()
	if model is missing value then return false
	if (my numberOf(model, "version", 1)) > 5 then return false
	return (my isWide()) and ((my textOf(model, "board", "menu")) is "panel")
end panelWanted

on panelSync()
	try
		set panelTalk to (trayName contains "Spike")
		if testing or statusItem is missing value then return false
		set wanted to my panelWanted()
		if wanted and not panelOwns then
			statusItem's setMenu:(missing value)
			set barButton to statusItem's button()
			barButton's setTarget:me
			barButton's setAction:"panelBarClick:"
			barButton's sendActionOn:20 -- the left and the right mouse button, on the way up
			set panelOwns to true
			my panelNote("the panel has the button")
		else if panelOwns and not wanted then
			my panelCloseAll()
			(statusItem's button())'s setAction:(missing value)
			statusItem's setMenu:trayMenu
			set panelOwns to false
			my panelNote("the menu has the button again")
		end if
	on error msg number n
		my logLine("panelSync failed: " & msg & " (" & n & ")")
	end try
	return panelOwns
end panelSync

on panelRefresh()
	try
		my panelSync()
		if panelWin is not missing value then my panelBuildBoard()
		if panelCard is not missing value and cardKind is "group" and (count of cardTrail) is 0 then
			-- the same group, as the new menu has it
			set arr to model's objectForKey:"items"
			repeat with i from 0 to (((arr's |count|()) as integer) - 1)
				set entry to (arr's objectAtIndex:i)
				if (my textOf(entry, "kind", "")) is "group" and (my textOf(entry, "title", "")) is cardTitle then
					set keep to cardSel
					set cardSub to my textOf(entry, "subtitle", "")
					set cardEach to entry's objectForKey:"each"
					set cardLaid to my panelList(entry's objectForKey:"items")
					set cardItems to my panelOrdered(cardLaid)
					my panelDrawGroupCard()
					my panelLight("card", keep)
					exit repeat
				end if
			end repeat
		end if
	on error msg number n
		my logLine("panelRefresh failed: " & msg & " (" & n & ")")
	end try
	return panelOwns
end panelRefresh

on panelOpenGroup(choiceKey)
	if not (panelOwns or panelTrying) then return false
	try
		set theItem to my panelItemFor(choiceKey)
		if theItem is missing value then return false
		if choiceKey starts with "group:C" then
			set end of cardTrail to {ctItems:cardLaid, ctTitle:cardTitle, ctSub:cardSub, ctEach:cardEach}
		else
			set cardTrail to {}
			set cardCat to my panelCategory(choiceKey)
		end if
		set cardTitle to my textOf(theItem, "title", "")
		set cardSub to my textOf(theItem, "subtitle", "")
		set cardEach to theItem's objectForKey:"each"
		set cardLaid to my panelList(theItem's objectForKey:"items")
		set cardItems to my panelOrdered(cardLaid)
		my panelDrawGroupCard()
		return true
	on error msg number n
		my logLine("the group's card could not be drawn: " & msg & " (" & n & ")")
		return false
	end try
end panelOpenGroup

on panelAsk(chosen, askKind, spec)
	if not (panelOwns or panelTrying) then return false
	if testing and not panelTrying then return false
	try
		set cardChosen to chosen
		set cardSpec to spec
		set lineList to my panelList(spec's objectForKey:"lines")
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
		my panelAskCard(askKind, my textOf(spec, "title", "Go ahead?"), lineList, yesWord, noWord, lineToCopy, false)
		return true
	on error msg number n
		my logLine("the card could not be drawn, so the alert is shown: " & msg & " (" & n & ")")
		return false
	end try
end panelAsk

-- An entry that carries "pick" was chosen: its group's rows (a family's rows among them), soonest first, each with
-- a tick, in a card. False when the panel does not have the button or the group is not in this menu: then the entry
-- runs as before.
on panelPick(chosen, spec)
	if not (panelOwns or panelTrying) or (testing and not panelTrying) then return false
	try
		set theGroup to missing value
		repeat with oneItem in my panelList(model's objectForKey:"items")
			set oneItem to contents of oneItem
			if (my textOf(oneItem, "kind", "")) is "group" and (my textOf(oneItem, "title", "")) is (my textOf(spec, "group", "")) then
				if (oneItem's objectForKey:"each") is not missing value then
					if (my textOf(oneItem's objectForKey:"each", "id", "")) is chosen then set theGroup to oneItem
				end if
			end if
		end repeat
		if theGroup is missing value then return false
		set cardLaid to {}
		repeat with oneItem in my panelList(theGroup's objectForKey:"items")
			set oneItem to contents of oneItem
			if (my textOf(oneItem, "kind", "info")) is "group" then
				set cardLaid to cardLaid & (my panelList(oneItem's objectForKey:"items"))
			else
				set end of cardLaid to oneItem
			end if
		end repeat
		set cardChosen to chosen
		set cardPickSpec to spec
		set cardEach to theGroup's objectForKey:"each"
		set cardTrail to {}
		set cardCat to "clocks"
		set cardItems to my soonestFirst(cardLaid)
		set cardTicked to {}
		my panelDrawPickCard()
		return true
	on error msg number n
		my logLine("the picker could not be drawn, so the entry runs as before: " & msg & " (" & n & ")")
		return false
	end try
end panelPick

on panelClose()
	set cardSticky to false
	my panelCloseAll()
	return false
end panelClose

-- ---------- the look: the drawer's ground and inks, and a colour for each category ----------

on panelDark()
	return my menuIsDark()
end panelDark

-- The drawer's colours (shells/drawer/drawer.css). The quieter ink on the light ground is one step darker than
-- the drawer's, so a detail still reads at 4.5 to 1 on a row's wash.
on panelPaint(what)
	if my panelDark() then
		if what is "ground" then return "#161a23"
		if what is "ink" then return "#e9ecf3"
		if what is "dim" then return "#9aa4b6"
		if what is "faint" then return "#667085"
		if what is "line" then return "#262c39"
		-- the five categories: one checked set of hues, in a fixed order
		if what is "left" then return "#338ced"
		if what is "clocks" then return "#e76624"
		if what is "system" then return "#00a888"
		if what is "mac" then return "#d28e05"
		return "#e24d8b"
	end if
	if what is "ground" then return "#ffffff"
	if what is "ink" then return "#1a1f2b"
	if what is "dim" then return "#5a6478"
	if what is "faint" then return "#98a2b3"
	if what is "line" then return "#e3e7ee"
	if what is "left" then return "#257de0"
	if what is "clocks" then return "#f47230"
	if what is "system" then return "#00b894"
	if what is "mac" then return "#f2a600"
	return "#ee7fac"
end panelPaint

on panelWashAlpha()
	if my panelDark() then return 0.24
	return 0.14
end panelWashAlpha

on panelColour(what)
	return my colourFromHex(my panelPaint(what))
end panelColour

-- Every label of a view in the drawer's inks, in place of the system's label colours.
on panelInk(doc)
	set kids to doc's subviews()
	repeat with i from 0 to (((kids's |count|()) as integer) - 1)
		set v to (kids's objectAtIndex:i)
		if (v's isKindOfClass:(current application's NSTextField)) as boolean then
			set was to my inkName(v's textColor())
			if was is "labelColor" then
				(v's setTextColor:(my panelColour("ink")))
			else if was is "secondaryLabelColor" then
				(v's setTextColor:(my panelColour("dim")))
			else if was is "tertiaryLabelColor" then
				(v's setTextColor:(my panelColour("faint")))
			end if
		end if
	end repeat
end panelInk

-- True when the item carries that word and it is false (a JSON false is a number here, not the text "0").
on panelSaysNo(theItem, theWord)
	try
		set v to theItem's objectForKey:theWord
		if v is missing value then return false
		return not ((v's boolValue()) as boolean)
	on error
		return false
	end try
end panelSaysNo

on panelList(arr)
	set found to {}
	if arr is missing value then return found
	repeat with i from 0 to (((arr's |count|()) as integer) - 1)
		set end of found to (arr's objectAtIndex:i)
	end repeat
	return found
end panelList

-- The item of menu.json behind a row's name: entry:ID, or group:L3 (the third item of the left column), group:R2,
-- group:C4 (the fourth row of the card).
on panelItemFor(theKey)
	try
		if theKey starts with "entry:" then return my actionFor(text 7 thru -1 of theKey)
		if theKey starts with "group:" then
			set slot to text 7 thru -1 of theKey
			set idx to (text 2 thru -1 of slot) as integer
			if slot starts with "L" then return item idx of panelLeft
			if slot starts with "R" then return item idx of panelRight
			if slot starts with "C" then return item idx of cardItems
		end if
	end try
	return missing value
end panelItemFor

on panelHasPart(groupTitle)
	try
		set segs to (model's objectForKey:"bar")'s objectForKey:"segments"
		if segs is missing value then return false
		repeat with i from 0 to (((segs's |count|()) as integer) - 1)
			if (my textOf((segs's objectAtIndex:i), "key", "")) is ("group:" & groupTitle) then return true
		end repeat
	end try
	return false
end panelHasPart

on panelCategory(theKey)
	if theKey starts with "foot:" then return "actions"
	set theItem to my panelItemFor(theKey)
	if theItem is missing value then return "system"
	if theKey starts with "group:" then
		if (theItem's objectForKey:"each") is not missing value then return "clocks"
		if my panelHasPart(my textOf(theItem, "title", "")) then return "clocks"
		if (my textOf(theItem, "side", "right")) is "left" then return "left"
		if (my textOf(theItem, "state", "")) is "" then return "mac"
		return "system"
	end if
	if (my textOf(theItem, "side", "right")) is "left" then return "left"
	return "actions"
end panelCategory

on panelNote(what)
	if testing then
		if panelTrying then set testReport to testReport & "panel: " & what & linefeed
	else if panelTalk then
		my logLine("panel: " & what)
	end if
end panelNote

-- ---------- windows ----------

-- A panel that can be the key window without making the tray the front app: titled (so it may take keys), with
-- its title bar hidden and its content under it, on every desktop and beside a full-screen app.
on panelWindow(w, h, level)
	set win to current application's NSPanel's alloc()'s initWithContentRect:(current application's NSMakeRect(0, 0, w, h)) styleMask:32899 backing:2 defer:true
	win's setTitlebarAppearsTransparent:true
	win's setTitleVisibility:1
	repeat with which from 0 to 2
		set b to (win's standardWindowButton:which)
		if b is not missing value then (b's setHidden:true)
	end repeat
	win's setMovable:false
	win's setFloatingPanel:true
	win's setLevel:level
	win's setCollectionBehavior:257
	win's setHidesOnDeactivate:false
	win's setReleasedWhenClosed:false
	win's setBecomesKeyOnlyIfNeeded:false
	win's setBackgroundColor:(my panelColour("ground"))
	if my panelDark() then
		win's setAppearance:(current application's NSAppearance's appearanceNamed:"NSAppearanceNameDarkAqua")
	else
		win's setAppearance:(current application's NSAppearance's appearanceNamed:"NSAppearanceNameAqua")
	end if
	win's setDelegate:me
	return win
end panelWindow

on panelScreenFrame()
	try
		set theScreen to missing value
		if statusItem is not missing value then set theScreen to (statusItem's button())'s |window|()'s screen()
		if theScreen is missing value then set theScreen to current application's NSScreen's mainScreen()
		set vf to theScreen's visibleFrame()
		return {my originOf(vf), my sizeOf(vf)}
	on error
		return {{0, 0}, {1440, 860}}
	end try
end panelScreenFrame

-- The content of a panel: the document, in a scroller when it is taller than the room, and the key buttons.
-- Answers {the view, its height}.
on panelHolder(doc, w, docH, maxH, keyNames)
	set winH to docH
	if winH > maxH then set winH to maxH
	set holder to current application's NSView's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, w, winH))
	if docH > winH then
		set scroller to current application's NSScrollView's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, w, winH))
		scroller's setHasVerticalScroller:true
		scroller's setDrawsBackground:false
		scroller's setBorderType:0
		scroller's setDocumentView:doc
		doc's scrollPoint:(current application's NSMakePoint(0, docH - winH)) -- the top: the document is not flipped
		holder's addSubview:scroller
	else
		holder's addSubview:doc
	end if
	repeat with keyWord in keyNames
		set keyButton to (current application's NSButton's buttonWithTitle:"" target:me action:"panelKey:")
		(keyButton's setBordered:false)
		(keyButton's setFrame:(current application's NSMakeRect(0, 0, 1, 1)))
		(keyButton's setIdentifier:("key:" & keyWord))
		(keyButton's setKeyEquivalent:(my panelKeyChar(keyWord as text)))
		(keyButton's setKeyEquivalentModifierMask:0)
		(holder's addSubview:keyButton)
	end repeat
	return {holder, winH}
end panelHolder

on panelKeyChar(keyWord)
	if keyWord is "up" then return character id 63232
	if keyWord is "down" then return character id 63233
	if keyWord is "left" then return character id 63234
	if keyWord is "right" then return character id 63235
	if keyWord is "return" then return character id 13
	return character id 27
end panelKeyChar

-- ---------- the board ----------

on panelOpen()
	if not testing then my loadModel(stateDir & "/menu.json")
	if not (my panelWanted()) then return
	my panelBuildBoard()
	if panelWin is missing value or testing then return
	-- under the button, its right edge on the button's right edge, inside the screen
	set room to my panelScreenFrame()
	set winSize to my sizeOf(panelWin's frame())
	set x to (item 1 of item 1 of room) + (item 1 of item 2 of room) - (item 1 of winSize) - 8
	set y to (item 2 of item 1 of room) + (item 2 of item 2 of room) - (item 2 of winSize) - 4
	try
		set bf to (statusItem's button())'s |window|()'s frame()
		set x to (item 1 of (my originOf(bf))) + (item 1 of (my sizeOf(bf))) - (item 1 of winSize)
		set y to (item 2 of (my originOf(bf))) - (item 2 of winSize) - 4
	end try
	if x < (item 1 of item 1 of room) + 8 then set x to (item 1 of item 1 of room) + 8
	panelWin's setFrameOrigin:(current application's NSMakePoint(x, y))
	panelWin's orderFrontRegardless()
	panelWin's makeKeyWindow()
	my kickRender()
end panelOpen

on panelBuildBoard()
	set arr to model's objectForKey:"items"
	if arr is missing value then error "the menu has no items"
	set panelLeft to {}
	set panelRight to {}
	repeat with i from 0 to (((arr's |count|()) as integer) - 1)
		set entry to (arr's objectAtIndex:i)
		if (my textOf(entry, "side", "right")) is "left" then
			set end of panelLeft to entry
		else
			set end of panelRight to entry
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
	set colW to 300
	set gutter to 24
	set pad to 14
	set footH to 38
	set leftRows to my columnRows(panelLeft, colW, leftTitle, "L")
	set rightRows to my columnRows(panelRight, colW, "", "R")
	set bodyH to my rowsHeight(leftRows)
	if (my rowsHeight(rightRows)) > bodyH then set bodyH to my rowsHeight(rightRows)
	set bodyH to bodyH + 14
	set fullW to pad + colW + gutter + colW + pad
	set docH to bodyH + footH
	set doc to current application's NSView's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, fullW, docH))
	my placeRows(doc, leftRows, pad, docH - 8)
	my placeRows(doc, rightRows, pad + colW + gutter, docH - 8)
	doc's addSubview:(my panelRule(pad + colW + (gutter / 2), footH + 6, 1, bodyH - 16))
	doc's addSubview:(my panelRule(pad, footH, fullW - 2 * pad, 1))
	-- the foot: what the menu kept under the board
	my panelFoot(doc, "foot:refresh", "Refresh now", "arrow.clockwise", pad, 200)
	my panelFoot(doc, "foot:classic", "Every row, in one column", "list.bullet", pad + 214, 214)
	my panelFoot(doc, "foot:quit", "Quit " & trayName, "power", pad + 442, 182)
	my panelInk(doc)
	set panelRows to my panelWire(doc, "board", "")
	set room to my panelScreenFrame()
	set made to my panelHolder(doc, fullW, docH, (item 2 of item 2 of room) - 40, {"up", "down", "left", "right", "return", "escape"})
	if panelWin is missing value then
		set panelWin to my panelWindow(fullW, item 2 of made, 25)
	else
		-- keep its top where it is
		set oldSpot to my originOf(panelWin's frame())
		set oldSize to my sizeOf(panelWin's frame())
		panelWin's setContentSize:(current application's NSMakeSize(fullW, item 2 of made))
		set newSize to my sizeOf(panelWin's frame())
		panelWin's setFrameOrigin:(current application's NSMakePoint(item 1 of oldSpot, (item 2 of oldSpot) + (item 2 of oldSize) - (item 2 of newSize)))
	end if
	panelWin's setContentView:(item 1 of made)
	if panelSel > (count of panelRows) then set panelSel to 0
	my panelLight("board", panelSel)
end panelBuildBoard

on panelRule(x, y, w, h)
	set rule to current application's NSBox's alloc()'s initWithFrame:(current application's NSMakeRect(x, y, w, h))
	rule's setBoxType:4
	rule's setTitlePosition:0
	rule's setBorderWidth:0
	rule's setFillColor:(my panelColour("line"))
	return rule
end panelRule

-- One of the three small rows at the foot: a picture, a title, and its cover.
on panelFoot(doc, theKey, theTitle, symName, x, w)
	set pic to my symbolImage(symName, "none", "")
	if pic is not missing value then
		set picView to current application's NSImageView's imageViewWithImage:pic
		picView's setFrame:(current application's NSMakeRect(x + 2, 11, 14, 14))
		doc's addSubview:picView
	end if
	set lbl to my boardLabelWeighted(theTitle, 12, 0.3, current application's NSColor's labelColor())
	lbl's setFrame:(current application's NSMakeRect(x + 22, 9, w - 26, 17))
	doc's addSubview:lbl
	set cover to current application's NSButton's buttonWithTitle:"" target:me action:"panelPress:"
	cover's setBordered:false
	cover's setTitle:""
	cover's setIdentifier:theKey
	cover's setToolTip:theTitle
	cover's setAccessibilityLabel:theTitle
	cover's setFrame:(current application's NSMakeRect(x, 6, w, 24))
	doc's addSubview:cover
end panelFoot

-- Every cover of a document becomes a row of the panel: a wash under it (not seen until the row is lit), a place
-- the pointer is watched, and the panel's own action. Answers the rows in order: the left column from the top,
-- then the right, then the foot.
on panelWire(doc, which, fixedCat)
	set found to {}
	set half to (item 1 of (my sizeOf(doc's frame()))) / 2
	set kids to doc's subviews()
	set idx to 0
	repeat with i from 0 to (((kids's |count|()) as integer) - 1)
		set v to (kids's objectAtIndex:i)
		if (v's isKindOfClass:(current application's NSButton)) as boolean then
			set theKey to my asText(v's identifier())
			if theKey is not "" and theKey does not start with "pill:" and theKey does not start with "card:" and theKey does not start with "key:" then
				set idx to idx + 1
				set f to v's frame()
				set spot to my originOf(f)
				set dims to my sizeOf(f)
				set cat to fixedCat
				if cat is "" then set cat to my panelCategory(theKey)
				set hue to my panelColour(cat)
				set wash to (current application's NSBox's alloc()'s initWithFrame:(current application's NSMakeRect((item 1 of spot) - 6, (item 2 of spot) - 1, (item 1 of dims) + 12, (item 2 of dims) + 2)))
				(wash's setBoxType:4)
				(wash's setTitlePosition:0)
				(wash's setCornerRadius:8)
				(wash's setBorderWidth:1)
				(wash's setFillColor:(hue's colorWithAlphaComponent:(my panelWashAlpha())))
				(wash's setBorderColor:(hue's colorWithAlphaComponent:0.6))
				(wash's setTransparent:true)
				(doc's addSubview:wash positioned:-1 relativeTo:(missing value))
				if (v's isEnabled()) as boolean then
					set area to (current application's NSTrackingArea's alloc()'s initWithRect:f options:129 owner:me userInfo:{rowList:which, rowIndex:idx})
					(doc's addTrackingArea:area)
				end if
				(v's setTarget:me)
				(v's setAction:"panelPress:")
				set col to "L"
				if (item 1 of spot) ≥ half then set col to "R"
				set end of found to {prKey:theKey, prWash:wash, prCat:cat, prCol:col, prY:(item 2 of spot), prCover:v}
			end if
		end if
	end repeat
	return found
end panelWire

-- Lights one row (its wash and ring), and puts out the others. idx 0 lights none.
on panelLight(which, idx)
	set rowList to panelRows
	if which is "card" then set rowList to cardRows
	repeat with j from 1 to (count of rowList)
		((prWash of (item j of rowList))'s setTransparent:(j is not idx))
	end repeat
	if idx > 0 and idx ≤ (count of rowList) then
		try
			set litCover to prCover of (item idx of rowList)
			litCover's scrollRectToVisible:(litCover's |bounds|())
		end try
	end if
	if which is "card" then
		set cardSel to idx
	else
		set panelSel to idx
	end if
end panelLight

on panelLit(which)
	set rowList to panelRows
	set sel to panelSel
	if which is "card" then
		set rowList to cardRows
		set sel to cardSel
	end if
	if sel < 1 or sel > (count of rowList) then return "none"
	return prKey of (item sel of rowList)
end panelLit

-- ---------- the pointer ----------

on mouseEntered:theEvent
	try
		set areaFacts to theEvent's trackingArea()'s userInfo()
		my panelEnterRow((areaFacts's objectForKey:"rowList") as text, ((areaFacts's objectForKey:"rowIndex") as integer))
	end try
end mouseEntered:

on mouseExited:theEvent
	try
		set areaFacts to theEvent's trackingArea()'s userInfo()
		my panelLeaveRow((areaFacts's objectForKey:"rowList") as text, ((areaFacts's objectForKey:"rowIndex") as integer))
	end try
end mouseExited:

on panelEnterRow(which, idx)
	my panelLight(which, idx)
	if not testing then current application's NSCursor's pointingHandCursor()'s |set|()
	my panelNote("enter " & which & " row " & (idx as text) & " [" & (my panelLit(which)) & "]")
end panelEnterRow

on panelLeaveRow(which, idx)
	set sel to panelSel
	if which is "card" then set sel to cardSel
	if sel is idx then my panelLight(which, 0)
	if not testing then current application's NSCursor's arrowCursor()'s |set|()
	my panelNote("exit " & which & " row " & (idx as text))
end panelLeaveRow

-- ---------- choosing ----------

on panelPress:sender
	try
		my panelChoose(my asText(sender's identifier()))
	on error msg number n
		my logLine("panelPress failed: " & msg & " (" & n & ")")
	end try
end panelPress:

on panelChoose(theKey)
	my panelNote("chosen [" & theKey & "]")
	if theKey starts with "entry:" then
		my chooseEntry(text 7 thru -1 of theKey)
	else if theKey starts with "group:" then
		my panelOpenGroup(theKey)
	else if theKey starts with "stamp:today:" then
		my panelAskStamp((text 13 thru -1 of theKey) as integer, false)
	else if theKey starts with "tick:" then
		my panelPickToggle((text 6 thru -1 of theKey) as integer)
	else if theKey is "foot:refresh" then
		my kickRender()
	else if theKey is "foot:quit" then
		if testing then
			set testReport to testReport & "would quit" & linefeed
		else
			my quitTray:(missing value)
		end if
	else if theKey is "foot:classic" then
		if testing then
			set testReport to testReport & "would show the one-column menu" & linefeed
		else
			my rebuildMenu()
			trayMenu's popUpMenuPositioningItem:(missing value) atLocation:(current application's NSEvent's mouseLocation()) inView:(missing value)
		end if
	end if
end panelChoose

on panelPill:sender
	try
		set theKey to my asText(sender's identifier())
		my panelNote("pill [" & theKey & "]")
		if theKey starts with "pill:today:" then
			my panelAskStamp((text 12 thru -1 of theKey) as integer, false)
		else if theKey starts with "pill:date:" then
			my panelAskStamp((text 11 thru -1 of theKey) as integer, true)
		else if theKey is "pill:back" then
			my panelBack()
		else if theKey is "pill:order" then
			my panelSwitchOrder()
		else if theKey is "pill:pick:today" then
			my panelPickAsk(false)
		else if theKey is "pill:pick:date" then
			my panelPickAsk(true)
		else if theKey is "pill:pick:cancel" then
			my panelCloseCard(true)
		else if theKey is "pill:copy" then
			my copyTheLine:sender
		end if
	on error msg number n
		my logLine("panelPill failed: " & msg & " (" & n & ")")
	end try
end panelPill:

-- ---------- the keys ----------

on panelKey:sender
	try
		set which to "board"
		if panelCard is not missing value then set which to "card"
		my panelKeyDo(text 5 thru -1 of (my asText(sender's identifier())), which)
	on error msg number n
		my logLine("panelKey failed: " & msg & " (" & n & ")")
	end try
end panelKey:

on panelKeyDo(keyWord, which)
	my panelNote("key " & keyWord & " in the " & which)
	set rowList to panelRows
	set sel to panelSel
	if which is "card" then
		set rowList to cardRows
		set sel to cardSel
	end if
	set n to count of rowList
	if keyWord is "down" then
		if n > 0 then
			set sel to sel + 1
			if sel > n then set sel to 1
			my panelLight(which, sel)
		end if
	else if keyWord is "up" then
		if n > 0 then
			set sel to sel - 1
			if sel < 1 then set sel to n
			my panelLight(which, sel)
		end if
	else if keyWord is "left" or keyWord is "right" then
		if which is "card" then
			if keyWord is "left" then
				my panelBack()
			else if sel > 0 and sel ≤ n then
				if (prKey of (item sel of rowList)) starts with "group:" then my panelChoose(prKey of (item sel of rowList))
			end if
		else if sel < 1 or sel > n then
			if n > 0 then my panelLight(which, 1)
		else
			-- the row of the other column nearest in height
			set here to item sel of rowList
			set wantCol to "R"
			if keyWord is "left" then set wantCol to "L"
			if (prCol of here) is not wantCol then
				set best to 0
				set bestGap to 1000000
				repeat with j from 1 to n
					set r to item j of rowList
					if (prCol of r) is wantCol then
						set gap to (prY of r) - (prY of here)
						if gap < 0 then set gap to -gap
						if gap < bestGap then
							set bestGap to gap
							set best to j
						end if
					end if
				end repeat
				if best > 0 then my panelLight(which, best)
			end if
		end if
	else if keyWord is "return" then
		if sel > 0 and sel ≤ n then
			set r to item sel of rowList
			if ((prCover of r)'s isEnabled()) as boolean then my panelChoose(prKey of r)
		end if
	else if keyWord is "escape" then
		if which is "card" then
			if cardKind is "group" and (count of cardTrail) > 0 then
				my panelBack()
			else if not cardSticky then
				my panelCloseCard(true)
			end if
		else
			my panelCloseAll()
		end if
	end if
end panelKeyDo

-- ---------- the order of a card's rows ----------

-- How many days a row says are left is daysLeft in tray.applescript, which the one-column drawer uses too.
on panelCanOrder(someItems)
	repeat with j from 1 to (count of someItems)
		if (my daysLeft(item j of someItems)) < 1000000 then return true
	end repeat
	return false
end panelCanOrder

on panelOrderFile()
	if testing then return offersPath & ".order"
	return stateDir & "/panel.order"
end panelOrderFile

-- laid or soonest: the last one chosen, read once from the tray's state folder.
on panelOrderWord()
	if cardOrder is "" then
		set cardOrder to "laid"
		try
			set kept to current application's NSString's stringWithContentsOfFile:(my panelOrderFile()) encoding:4 |error|:(missing value)
			if kept is not missing value then
				if (kept as text) starts with "soonest" then set cardOrder to "soonest"
			end if
		end try
	end if
	return cardOrder
end panelOrderWord

-- The rows in the order chosen. Soonest first (soonestFirst in tray.applescript, which the one-column drawer uses
-- too) keeps rows of the same number in the order they were laid out.
on panelOrdered(laid)
	if (my panelOrderWord()) is not "soonest" or not (my panelCanOrder(laid)) then return laid
	return my soonestFirst(laid)
end panelOrdered

on panelSwitchOrder()
	if (my panelOrderWord()) is "soonest" then
		set cardOrder to "laid"
	else
		set cardOrder to "soonest"
	end if
	try
		(current application's NSString's stringWithString:(cardOrder & linefeed))'s writeToFile:(my panelOrderFile()) atomically:true encoding:4 |error|:(missing value)
	end try
	my panelNote("order: " & cardOrder)
	set cardItems to my panelOrdered(cardLaid)
	my panelDrawGroupCard()
end panelSwitchOrder

-- ---------- the cards ----------

-- A group's rows, in a card. A family among them is a row that opens one level in. When an entry serves the
-- group's rows ("each"), every row gets its two buttons.
on panelDrawGroupCard()
	set cardBuilding to true
	try
		my panelDrawGroupCardNow()
		set cardBuilding to false
	on error msg number n
		set cardBuilding to false
		error msg number n
	end try
end panelDrawGroupCard

on panelDrawGroupCardNow()
	set cardKind to "group"
	set cardSticky to false
	set cardPicker to missing value
	set cardW to 580
	if cardEach is not missing value then set cardW to 720 -- room for each row's two buttons beside two lines of detail
	set pad to 20
	set innerW to cardW - 2 * pad
	set pillsW to 0
	if cardEach is not missing value then set pillsW to 214
	set headH to 58
	set footH to 30
	-- A long card gives each row's detail fewer lines, so that it fits the screen without scrolling when it can:
	-- three lines, then two, then one (the whole detail is still the row's tooltip). Past that, it scrolls.
	set room to my panelScreenFrame()
	set rows to {}
	set bodyH to 0
	repeat with tryLines in {3, 2, 1}
		set detailLines to (tryLines as integer)
		set rows to my columnRows(cardItems, innerW - pillsW, "", "C")
		set bodyH to my rowsHeight(rows)
		if (headH + bodyH + footH) ≤ ((item 2 of item 2 of room) - 120) then exit repeat
	end repeat
	set cardLines to detailLines
	set detailLines to 3
	set canStamp to (cardEach is not missing value) and ((count of rows) is (count of cardItems))
	set docH to headH + bodyH + footH
	set doc to current application's NSView's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, cardW, docH))
	set headLabel to my boardLabelWeighted(cardTitle, 15, 0.3, current application's NSColor's labelColor())
	headLabel's setFrame:(current application's NSMakeRect(pad, docH - 36, innerW - 250, 20))
	doc's addSubview:headLabel
	set subLabel to my boardLabel(cardSub, 12, false, current application's NSColor's secondaryLabelColor())
	subLabel's setFrame:(current application's NSMakeRect(pad, docH - 53, innerW, 16))
	doc's addSubview:subLabel
	set pillX to cardW - pad
	if (count of cardTrail) > 0 then
		set pillX to pillX - 76
		doc's addSubview:(my panelPillButton("‹ Back", "pill:back", pillX, docH - 38, 76))
		set pillX to pillX - 8
	end if
	if my panelCanOrder(cardLaid) then
		-- one click switches the order; the button says the order it would switch to
		set orderWord to "Sort: soonest first"
		if (my panelOrderWord()) is "soonest" then set orderWord to "Sort: as laid out"
		doc's addSubview:(my panelPillButton(orderWord, "pill:order", pillX - 150, docH - 38, 150))
	end if
	doc's addSubview:(my panelRule(pad, docH - headH + 1, innerW, 1))
	my placeRows(doc, rows, pad, docH - headH - 4)
	if canStamp then
		set y to docH - headH - 4
		set todayWord to my textOf(cardEach, "title", "Traded today")
		repeat with i from 1 to (count of rows)
			set rowTall to rowH of (item i of rows)
			set oneRow to item i of cardItems
			set isOffered to ((my textOf(oneRow, "kind", "info")) is "info") and not (my panelSaysNo(oneRow, "each"))
			-- a few words beside the row (when its market closes): small, at the row's right end
			set besideText to my textOf(oneRow, "aside", "")
			if besideText is not "" then
				set besideLabel to my boardLabel(besideText, 11, false, current application's NSColor's secondaryLabelColor())
				besideLabel's sizeToFit()
				set besideW to (item 1 of (my sizeOf(besideLabel's frame())))
				if besideW > 208 then set besideW to 208
				set besideY to y - 19
				if isOffered and rowTall ≥ 38 then set besideY to y - 40
				(besideLabel's setFrame:(current application's NSMakeRect(pad + innerW - besideW, besideY, besideW, 14)))
				(doc's addSubview:besideLabel)
			end if
			if isOffered then
				set cover to (current application's NSButton's buttonWithTitle:"" target:me action:"panelPress:")
				(cover's setBordered:false)
				(cover's setTitle:"")
				(cover's setIdentifier:("stamp:today:" & (i as text)))
				(cover's setAccessibilityLabel:(todayWord & ": " & (my textOf(item i of cardItems, "title", ""))))
				(cover's setFrame:(current application's NSMakeRect(pad, y - rowTall + 2, innerW, rowTall - 2)))
				(doc's addSubview:cover)
				(doc's addSubview:(my panelPillButton(todayWord, "pill:today:" & (i as text), pad + innerW - 208, y - 23, 104)))
				if not (my panelSaysNo(cardEach, "date")) then (doc's addSubview:(my panelPillButton("Another date", "pill:date:" & (i as text), pad + innerW - 100, y - 23, 100)))
			end if
			set y to y - rowTall
		end repeat
	end if
	set hint to "Up and Down move · Return chooses · Esc closes"
	if canStamp then set hint to "Each account has its own two buttons. Nothing is written before you say so."
	set hintLabel to my boardLabel(hint, 11, false, current application's NSColor's secondaryLabelColor())
	hintLabel's setFrame:(current application's NSMakeRect(pad, 8, innerW, 15))
	doc's addSubview:hintLabel
	my panelInk(doc)
	set cardRows to my panelWire(doc, "card", cardCat)
	set cardSel to 0
	set cardKind to "group"
	my panelShowCard(doc, cardW, docH, {"up", "down", "left", "right", "return", "escape"})
end panelDrawGroupCardNow

on panelPillButton(theTitle, theKey, x, y, w)
	set pill to current application's NSButton's buttonWithTitle:theTitle target:me action:"panelPill:"
	pill's setControlSize:1
	pill's setFont:(current application's NSFont's systemFontOfSize:11)
	pill's setIdentifier:theKey
	pill's setFrame:(current application's NSMakeRect(x, y, w, 22))
	return pill
end panelPillButton

on panelBack()
	set n to count of cardTrail
	if n is 0 then return
	set was to item n of cardTrail
	if n is 1 then
		set cardTrail to {}
	else
		set cardTrail to items 1 thru (n - 1) of cardTrail
	end if
	set cardLaid to ctItems of was
	set cardItems to my panelOrdered(cardLaid)
	set cardTitle to ctTitle of was
	set cardSub to ctSub of was
	set cardEach to ctEach of was
	my panelDrawGroupCard()
end panelBack

-- A question, a notice, an offer, or the stamp's question: a title, its lines, one line to copy or a day to
-- choose, and the answers. The answers' own buttons carry the keys:
--   question  Return is yes, Escape is Cancel.        notice  Return and Escape both close it.
--   offer     no answer on Return; Escape is the no word. It waits: a click elsewhere does not close it.
--   stamp     no answer on Return; Escape is Cancel.
on panelAskCard(askKind, askTitle, lineList, yesWord, noWord, lineToCopy, withPicker)
	set cardBuilding to true
	try
		my panelAskCardNow(askKind, askTitle, lineList, yesWord, noWord, lineToCopy, withPicker)
		set cardBuilding to false
	on error msg number n
		set cardBuilding to false
		error msg number n
	end try
end panelAskCard

on panelAskCardNow(askKind, askTitle, lineList, yesWord, noWord, lineToCopy, withPicker)
	set cardKind to askKind
	set cardSticky to (askKind is "offer")
	set cardRows to {}
	set cardSel to 0
	set cardPicker to missing value
	if askKind is not "stamp" then set cardTitle to askTitle
	set cardW to 500
	set pad to 22
	set innerW to cardW - 2 * pad
	set made to {}
	set linesH to 0
	repeat with oneLine in lineList
		set lbl to (current application's NSTextField's wrappingLabelWithString:("• " & (oneLine as text)))
		(lbl's setFont:(current application's NSFont's systemFontOfSize:12.5))
		(lbl's setTextColor:(current application's NSColor's labelColor()))
		(lbl's setSelectable:false)
		(lbl's setPreferredMaxLayoutWidth:innerW)
		set fitted to (lbl's cell()'s cellSizeForBounds:(current application's NSMakeRect(0, 0, innerW, 10000)))
		set lineTall to ((height of fitted) as real) + 5
		set end of made to {alLabel:lbl, alTall:lineTall}
		set linesH to linesH + lineTall
	end repeat
	set extraH to 0
	if lineToCopy is not "" then set extraH to extraH + 36
	if withPicker then set extraH to extraH + 38
	set docH to pad + 24 + 10 + linesH + extraH + 14 + 30 + pad
	set doc to current application's NSView's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, cardW, docH))
	set headLabel to my boardLabelWeighted(askTitle, 15, 0.3, current application's NSColor's labelColor())
	headLabel's setFrame:(current application's NSMakeRect(pad, docH - pad - 22, innerW, 20))
	headLabel's setToolTip:askTitle
	doc's addSubview:headLabel
	set y to docH - pad - 24 - 10
	repeat with one in made
		((alLabel of one)'s setFrame:(current application's NSMakeRect(pad, y - (alTall of one) + 5, innerW, (alTall of one) - 5)))
		(doc's addSubview:(alLabel of one))
		set y to y - (alTall of one)
	end repeat
	if lineToCopy is not "" then
		set copyText to lineToCopy
		set lineField to current application's NSTextField's labelWithString:lineToCopy
		lineField's setSelectable:true
		lineField's setFont:(current application's NSFont's monospacedSystemFontOfSize:11 weight:0)
		lineField's setTextColor:(current application's NSColor's labelColor())
		lineField's setLineBreakMode:5
		lineField's setToolTip:lineToCopy
		lineField's setFrame:(current application's NSMakeRect(pad, y - 28, innerW - 84, 16))
		doc's addSubview:lineField
		doc's addSubview:(my panelPillButton("Copy", "pill:copy", cardW - pad - 76, y - 32, 76))
		set y to y - 36
	end if
	if withPicker then
		set cardPicker to current application's NSDatePicker's alloc()'s initWithFrame:(current application's NSMakeRect(pad, y - 30, 150, 24))
		cardPicker's setDatePickerStyle:0
		cardPicker's setDatePickerElements:224
		cardPicker's setDateValue:(current application's NSDate's |date|())
		cardPicker's setMaxDate:(current application's NSDate's |date|())
		doc's addSubview:cardPicker
		set y to y - 38
	end if
	set yesButton to current application's NSButton's buttonWithTitle:yesWord target:me action:"panelCardButton:"
	yesButton's setIdentifier:"card:yes"
	yesButton's setFrame:(current application's NSMakeRect(cardW - pad - 130, pad - 4, 130, 30))
	yesButton's setKeyEquivalent:""
	if askKind is "question" or askKind is "notice" then yesButton's setKeyEquivalent:(character id 13)
	doc's addSubview:yesButton
	set keyNames to {}
	if noWord is not "" then
		set noButton to current application's NSButton's buttonWithTitle:noWord target:me action:"panelCardButton:"
		noButton's setIdentifier:"card:no"
		noButton's setFrame:(current application's NSMakeRect(cardW - pad - 130 - 126, pad - 4, 120, 30))
		noButton's setKeyEquivalent:(character id 27)
		doc's addSubview:noButton
	else
		set keyNames to {"escape"}
	end if
	my panelInk(doc)
	set cardKind to askKind
	set cardSticky to (askKind is "offer")
	my panelShowCard(doc, cardW, docH, keyNames)
end panelAskCardNow

on panelShowCard(doc, w, docH, keyNames)
	set room to my panelScreenFrame()
	set made to my panelHolder(doc, w, docH, (item 2 of item 2 of room) - 120, keyNames)
	if panelCard is missing value then
		set panelCard to my panelWindow(w, item 2 of made, 26)
	else
		panelCard's setContentSize:(current application's NSMakeSize(w, item 2 of made))
	end if
	panelCard's setContentView:(item 1 of made)
	set cardDocH to docH
	my panelNote("card: " & cardKind & " [" & cardTitle & "] rows=" & ((count of cardRows) as text))
	if testing then return
	set winSize to my sizeOf(panelCard's frame())
	set x to (item 1 of item 1 of room) + ((item 1 of item 2 of room) - (item 1 of winSize)) / 2
	set y to (item 2 of item 1 of room) + ((item 2 of item 2 of room) - (item 2 of winSize)) / 2
	panelCard's setFrameOrigin:(current application's NSMakePoint(x, y))
	panelCard's orderFrontRegardless()
	panelCard's makeKeyWindow()
end panelShowCard

on panelCardButton:sender
	try
		my panelAnswer((my asText(sender's identifier())) is "card:yes")
	on error msg number n
		my logLine("panelCardButton failed: " & msg & " (" & n & ")")
	end try
end panelCardButton:

on panelAnswer(saidYes)
	set k to cardKind
	my panelNote("card answered: " & k & " " & (saidYes as text))
	if k is "stamp" then
		if saidYes then my panelStamp(my panelPickedDay())
		my panelDrawGroupCard() -- back to the group's rows
		return
	end if
	if k is "pickstamp" then
		if saidYes then
			my panelPickStamp(my panelPickedDay())
			my panelCloseCard(true)
		else
			my panelDrawPickCard() -- back to the rows, with the ticks kept
		end if
		return
	end if
	set chosen to cardChosen
	set spec to cardSpec
	my panelCloseCard(true)
	if k is "question" then
		if saidYes then
			my chooseConfirmed(chosen)
		else
			my logLine("not run, the answer was no: " & chosen)
		end if
	else if k is "offer" then
		my offerAnswered(chosen, my textOf(spec, "key", ""), saidYes)
	end if
end panelAnswer

-- ---------- one row of a group, given to its entry ("each") ----------

on panelDay(aDate, dayForm)
	set fmt to current application's NSDateFormatter's alloc()'s init()
	fmt's setDateFormat:dayForm
	return (fmt's stringFromDate:aDate) as text
end panelDay

on panelPickedDay()
	if cardPicker is not missing value then return my panelDay(cardPicker's dateValue(), "yyyy-MM-dd")
	return my panelDay(current application's NSDate's |date|(), "yyyy-MM-dd")
end panelPickedDay

on panelFill(theText, rowName, dayWords)
	set filled to current application's NSString's stringWithString:theText
	set filled to filled's stringByReplacingOccurrencesOfString:"{row}" withString:rowName
	set filled to filled's stringByReplacingOccurrencesOfString:"{date}" withString:dayWords
	return filled as text
end panelFill

-- The short question before a row is given to its entry: it names the row and the day.
on panelAskStamp(idx, withPicker)
	set theItem to item idx of cardItems
	set cardRowName to my textOf(theItem, "title", "")
	set dayWords to my panelDay(current application's NSDate's |date|(), "EEE MMM d, yyyy")
	if withPicker then set dayWords to "the day you choose below"
	set askTitle to "{row}?"
	set yesWord to my textOf(cardEach, "title", "Go ahead")
	set lineList to {"It is done for {date}."}
	set conf to cardEach's objectForKey:"confirm"
	if conf is not missing value then
		set askTitle to my textOf(conf, "title", askTitle)
		set yesWord to my textOf(conf, "button", yesWord)
		set lineList to my panelList(conf's objectForKey:"lines")
	end if
	set filledLines to {}
	repeat with oneLine in lineList
		set end of filledLines to my panelFill(oneLine as text, cardRowName, dayWords)
	end repeat
	my panelAskCard("stamp", my panelFill(askTitle, cardRowName, dayWords), filledLines, yesWord, "Cancel", "", withPicker)
end panelAskStamp

on panelStamp(dayText)
	set eachID to my textOf(cardEach, "id", "")
	my logLine("for one row: " & eachID & " · " & cardRowName & " · " & dayText)
	if my startHelper({"act", eachID, "--row", cardRowName, "--date", dayText}, "act") then
		current application's NSTimer's scheduledTimerWithTimeInterval:1.0 target:me selector:"renderSoon:" userInfo:(missing value) repeats:false
	end if
end panelStamp

-- ---------- the picker: the entry's group's rows, each with a tick ("pick", version 5) ----------

on panelDrawPickCard()
	set cardBuilding to true
	try
		my panelDrawPickCardNow()
		set cardBuilding to false
	on error msg number n
		set cardBuilding to false
		error msg number n
	end try
end panelDrawPickCard

-- The card: the entry's title and its lines, a rule, then every row with its tick (none where the entry is not
-- offered), its state, its name and one line of its words; at the foot a hint, Cancel, Another date and the entry's
-- own word for today, as the panel's small buttons. A cover over each row that can be ticked is that row of the
-- panel: it lights under the pointer and the keys, and a click or Return on it ticks or unticks the row.
on panelDrawPickCardNow()
	set cardKind to "pick"
	set cardSticky to false
	set cardPicker to missing value
	set cardTitle to my textOf(cardPickSpec, "title", "")
	set saved to AppleScript's text item delimiters
	set AppleScript's text item delimiters to " "
	set saidText to (my panelList(cardPickSpec's objectForKey:"lines")) as text
	set AppleScript's text item delimiters to saved
	set detailLines to 1
	set rows to my columnRows(cardItems, 574, "", "P")
	set detailLines to 3
	set docH to 58 + (my rowsHeight(rows)) + 64
	set doc to current application's NSView's alloc()'s initWithFrame:(current application's NSMakeRect(0, 0, 640, docH))
	set headLabel to my boardLabelWeighted(cardTitle, 15, 0.3, current application's NSColor's labelColor())
	headLabel's setFrame:(current application's NSMakeRect(20, docH - 36, 600, 20))
	doc's addSubview:headLabel
	set subLabel to my boardLabel(saidText, 12, false, current application's NSColor's secondaryLabelColor())
	subLabel's setToolTip:saidText
	subLabel's setFrame:(current application's NSMakeRect(20, docH - 53, 600, 16))
	doc's addSubview:subLabel
	doc's addSubview:(my panelRule(20, docH - 57, 600, 1))
	my placeRows(doc, rows, 46, docH - 62)
	set cardBoxes to {}
	set y to docH - 62
	repeat with i from 1 to (count of rows)
		set rowTall to rowH of (item i of rows)
		set rowName to my textOf(item i of cardItems, "title", "")
		set tickBox to missing value
		if not (my panelSaysNo(item i of cardItems, "each")) then
			set tickBox to (current application's NSButton's checkboxWithTitle:"" target:(missing value) action:(missing value))
			(tickBox's setFrame:(current application's NSMakeRect(22, y - 19, 20, 18)))
			if cardTicked contains rowName then (tickBox's setState:1)
			(doc's addSubview:tickBox)
			-- the cover over the whole row, the tick too: a click anywhere on the row ticks it
			set cover to (current application's NSButton's buttonWithTitle:"" target:me action:"panelPress:")
			(cover's setBordered:false)
			(cover's setIdentifier:("tick:" & (i as text)))
			(cover's setAccessibilityLabel:rowName)
			(cover's setFrame:(current application's NSMakeRect(20, y - rowTall + 2, 600, rowTall - 2)))
			(doc's addSubview:cover)
		end if
		set end of cardBoxes to tickBox
		set y to y - rowTall
	end repeat
	doc's addSubview:(my panelRule(20, 58, 600, 1))
	set hintLabel to my boardLabel("Click a row, or Return on it, to tick it. Nothing is written before you say so.", 11, false, current application's NSColor's secondaryLabelColor())
	hintLabel's setFrame:(current application's NSMakeRect(20, 38, 600, 15))
	doc's addSubview:hintLabel
	doc's addSubview:(my panelPillButton("Cancel", "pill:pick:cancel", 20, 10, 90))
	set cardPickToday to my panelPillButton(my textOf(cardEach, "title", "Go ahead"), "pill:pick:today", 500, 10, 120)
	doc's addSubview:cardPickToday
	set cardPickDate to missing value
	if not (my panelSaysNo(cardEach, "date")) then
		set cardPickDate to my panelPillButton("Another date", "pill:pick:date", 390, 10, 104)
		doc's addSubview:cardPickDate
	end if
	my panelPickButtons()
	my panelInk(doc)
	set cardRows to my panelWire(doc, "card", "clocks")
	set cardSel to 0
	my panelShowCard(doc, 640, docH, {"up", "down", "left", "right", "return", "escape"})
end panelDrawPickCardNow

-- The two buttons that ask are on only when a row is ticked.
on panelPickButtons()
	if cardPickToday is not missing value then cardPickToday's setEnabled:((count of cardTicked) > 0)
	if cardPickDate is not missing value then cardPickDate's setEnabled:((count of cardTicked) > 0)
end panelPickButtons

on panelPickToggle(idx)
	if cardKind is not "pick" or idx < 1 or idx > (count of cardBoxes) then return
	set tickBox to item idx of cardBoxes
	if tickBox is missing value then return
	set rowName to my textOf(item idx of cardItems, "title", "")
	if cardTicked contains rowName then
		set kept to {}
		repeat with oneName in cardTicked
			if (contents of oneName) is not rowName then set end of kept to (contents of oneName)
		end repeat
		set cardTicked to kept
	else
		set end of cardTicked to rowName
	end if
	tickBox's setState:((cardTicked contains rowName) as integer)
	my panelPickButtons()
end panelPickToggle

-- The rows ticked, in the order the card shows them.
on panelTickedNames()
	set names to {}
	repeat with oneRow in cardItems
		if cardTicked contains (my textOf(contents of oneRow, "title", "")) then set end of names to (my textOf(contents of oneRow, "title", ""))
	end repeat
	return names
end panelTickedNames

-- Before anything runs: the rows by name and the day. One row is asked with the entry's own question for one row,
-- as that row's own buttons ask it; several with the picker's question ({date} filled in), under the names of every
-- row ticked, so nothing is given to the entry that was not seen.
on panelPickAsk(withPicker)
	set names to my panelTickedNames()
	if (count of names) is 0 then return
	set dayWords to my panelDay(current application's NSDate's |date|(), "EEE MMM d, yyyy")
	if withPicker then set dayWords to "the day you choose below"
	set conf to cardEach's objectForKey:"confirm"
	set yesWord to my textOf(cardEach, "title", "Go ahead")
	if conf is not missing value then set yesWord to my textOf(conf, "button", yesWord)
	set askTitle to "{row}?"
	set lineList to {"It is done for {date}."}
	set cardSaidLines to {}
	if (count of names) > 1 then
		set conf to cardPickSpec's objectForKey:"confirm"
		set askTitle to "These, for {date}?"
		set lineList to {}
		copy names to cardSaidLines
	end if
	if conf is not missing value then
		set askTitle to my textOf(conf, "title", askTitle)
		set yesWord to my textOf(conf, "button", yesWord)
		set lineList to my panelList(conf's objectForKey:"lines")
	end if
	set saved to AppleScript's text item delimiters
	set AppleScript's text item delimiters to ", "
	set allNames to names as text
	set AppleScript's text item delimiters to saved
	repeat with oneLine in lineList
		set end of cardSaidLines to my panelFill(oneLine as text, allNames, dayWords)
	end repeat
	my panelAskCard("pickstamp", my panelFill(askTitle, allNames, dayWords), cardSaidLines, yesWord, "Cancel", "", withPicker)
end panelPickAsk

-- Yes: every row ticked, given to the entry in one act, with the day.
on panelPickStamp(dayText)
	set names to my panelTickedNames()
	if (count of names) is 0 then return
	set actArgs to {"act", my textOf(cardEach, "id", "")}
	repeat with oneName in names
		set actArgs to actArgs & {"--row", contents of oneName}
	end repeat
	my logLine("for " & ((count of names) as text) & " rows: " & (my textOf(cardEach, "id", "")) & " · " & dayText)
	set cardTicked to {}
	if my startHelper(actArgs & {"--date", dayText}, "act") then
		current application's NSTimer's scheduledTimerWithTimeInterval:1.0 target:me selector:"renderSoon:" userInfo:(missing value) repeats:false
	end if
end panelPickStamp

-- ---------- opening, closing, and who has the keys ----------

on panelBarClick:sender
	try
		set ev to current application's NSApp's currentEvent()
		set evType to 0
		set evFlags to 0
		if ev is not missing value then
			set evType to (ev's |type|()) as integer
			set evFlags to (ev's modifierFlags()) as integer
		end if
		-- the right button (down is 3, up is 4), or the left with Control held
		if evType is 3 or evType is 4 or ((evFlags div 262144) mod 2) is 1 then
			my panelNote("bar: a right click, the one-column menu")
			my panelCloseAll()
			my loadModel(stateDir & "/menu.json")
			my panelClassicMenu()
			return
		end if
		if panelWin is not missing value then
			my panelNote("bar: a click, the board closes")
			my panelCloseAll()
			return
		end if
		set nowSecs to (current application's NSDate's |date|()'s timeIntervalSince1970()) as real
		if (nowSecs - panelClosedAt) < 0.3 then
			my panelNote("bar: a click right after the board closed itself, left alone")
			return
		end if
		my panelNote("bar: a click, the board opens")
		try
			my panelOpen()
		on error msg number n
			-- the board could not be built: the one-column menu is still a way in, and a way out
			my logLine("the board could not be opened, so the one-column menu is shown: " & msg & " (" & n & ")")
			my panelCloseAll()
			my panelClassicMenu()
		end try
	on error msg number n
		my logLine("panelBarClick failed: " & msg & " (" & n & ")")
	end try
end panelBarClick:

-- The one-column menu, under the button, while the panel has the button.
on panelClassicMenu()
	my rebuildMenu()
	try
		statusItem's popUpStatusItemMenu:trayMenu
	on error
		trayMenu's popUpMenuPositioningItem:(missing value) atLocation:(current application's NSEvent's mouseLocation()) inView:(missing value)
	end try
end panelClassicMenu

on panelIs(aWindow, which)
	if aWindow is missing value then return false
	if which is "card" then
		if panelCard is missing value then return false
		return (aWindow's isEqual:panelCard) as boolean
	end if
	if panelWin is missing value then return false
	return (aWindow's isEqual:panelWin) as boolean
end panelIs

on windowDidBecomeKey:aNote
	try
		if my panelIs(aNote's object(), "card") then
			my panelNote("the card is the key window")
		else if my panelIs(aNote's object(), "board") then
			my panelNote("the board is the key window")
		end if
	end try
end windowDidBecomeKey:

on windowDidResignKey:aNote
	try
		if my panelIs(aNote's object(), "card") then
			my panelNote("the card is no longer the key window")
		else if my panelIs(aNote's object(), "board") then
			my panelNote("the board is no longer the key window")
		else
			return
		end if
		current application's NSTimer's scheduledTimerWithTimeInterval:0.08 target:me selector:"panelKeyCheck:" userInfo:(missing value) repeats:false
	end try
end windowDidResignKey:

-- A moment after a panel stopped being key: who is key now decides what stays.
on panelKeyCheck:aTimer
	try
		if cardBuilding then return -- a card is being drawn: it takes the keys itself in a moment
		set keyWin to current application's NSApp's keyWindow()
		if my panelIs(keyWin, "card") then return
		if my panelIs(keyWin, "board") then
			my panelNote("the key went to the board")
			if panelCard is not missing value and not cardSticky then my panelCloseCard(false)
			return
		end if
		my panelNote("the key went elsewhere")
		if panelCard is not missing value and not cardSticky then my panelCloseCard(false)
		if panelWin is not missing value then
			my panelCloseBoard()
			set panelClosedAt to (current application's NSDate's |date|()'s timeIntervalSince1970()) as real
		end if
	on error msg number n
		my logLine("panelKeyCheck failed: " & msg & " (" & n & ")")
	end try
end panelKeyCheck:

on panelCloseCard(giveKeysBack)
	if panelCard is missing value then return
	set was to panelCard
	set panelCard to missing value
	if cardKind is "offer" then set offerShowing to false
	set cardKind to ""
	set cardRows to {}
	set cardSel to 0
	set cardTrail to {}
	set cardPicker to missing value
	set cardSticky to false
	try
		was's setDelegate:(missing value)
		was's orderOut:(missing value)
		was's |close|()
	end try
	my panelNote("the card closed")
	if giveKeysBack and panelWin is not missing value and not testing then panelWin's makeKeyWindow()
end panelCloseCard

on panelCloseBoard()
	if panelWin is missing value then return
	set was to panelWin
	set panelWin to missing value
	set panelRows to {}
	set panelSel to 0
	try
		was's setDelegate:(missing value)
		was's orderOut:(missing value)
		was's |close|()
	end try
	my panelNote("the board closed")
end panelCloseBoard

on panelCloseAll()
	try
		if not cardSticky then my panelCloseCard(false)
		my panelCloseBoard()
	end try
end panelCloseAll

-- ---------- the drawing test: nothing is shown ----------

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
