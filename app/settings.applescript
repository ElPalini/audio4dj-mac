-- Audio 4 DJ Settings: pick a latency preset or uninstall. SPDX-License-Identifier: GPL-2.0-or-later
property setupTool : "/usr/local/libexec/audio4dj/a4dj-setup"

on run
	set german to false
	try
		set german to (do shell script "defaults read -g AppleLanguages | grep -o '[a-z][a-z]' | head -1") is "de"
	end try
	if german then
		set presetNames to {"Schnell (ca. 8 ms)", "Normal (ca. 12 ms)", "Sicher (ca. 41 ms)", "Treiber entfernen"}
		set promptText to "Latenz des Audio 4 DJ. Beende vorher deine DJ-Software. Wenn es knackt, geh eine Stufe zurück."
		set okText to "Übernehmen"
		set cancelText to "Abbrechen"
		set doneText to "Fertig. Du kannst deine DJ-Software wieder öffnen."
		set askText to "Den Treiber für das Audio 4 DJ und diese App wirklich entfernen?"
		set removeText to "Entfernen"
		set goneText to "Der Treiber wurde entfernt."
		set failText to "Das hat nicht geklappt: "
	else
		set presetNames to {"Fast (about 8 ms)", "Normal (about 12 ms)", "Safe (about 41 ms)", "Uninstall the driver"}
		set promptText to "Audio 4 DJ latency. Quit your DJ software first. If you hear crackles, go one step back."
		set okText to "Apply"
		set cancelText to "Cancel"
		set doneText to "Done. You can open your DJ software again."
		set askText to "Really remove the Audio 4 DJ driver and this app?"
		set removeText to "Remove"
		set goneText to "The driver has been removed."
		set failText to "That did not work: "
	end if
	set presetKeys to {"fast", "normal", "safe", "uninstall"}

	set currentKey to "normal"
	try
		set currentKey to do shell script "cat /usr/local/libexec/audio4dj/current"
	end try
	set currentName to item 2 of presetNames
	repeat with i from 1 to 3
		if item i of presetKeys is currentKey then set currentName to item i of presetNames
	end repeat

	set picked to choose from list presetNames with title "Audio 4 DJ" with prompt promptText default items {currentName} OK button name okText cancel button name cancelText
	if picked is false then return
	set pickedName to item 1 of picked
	set pickedKey to ""
	repeat with i from 1 to 4
		if item i of presetNames is pickedName then set pickedKey to item i of presetKeys
	end repeat

	try
		if pickedKey is "uninstall" then
			display dialog askText with title "Audio 4 DJ" buttons {cancelText, removeText} default button cancelText cancel button cancelText with icon caution
		end if
		do shell script setupTool & " " & pickedKey with administrator privileges
		if pickedKey is "uninstall" then
			display dialog goneText with title "Audio 4 DJ" buttons {"OK"} default button "OK"
		else
			display dialog doneText with title "Audio 4 DJ" buttons {"OK"} default button "OK"
		end if
	on error errorText number errorNumber
		if errorNumber is not -128 then display dialog failText & errorText with title "Audio 4 DJ" buttons {"OK"} default button "OK" with icon stop
	end try
end run
