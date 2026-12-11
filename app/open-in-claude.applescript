-- "Open in Claude": double-click to work on this folder with Claude. It opens a new Claude session
-- (in the Claude desktop app) on the folder this app sits in, with a first message ready to send.
-- Copy it into any other folder of software to do the same there.
-- Built into "Open in Claude.app" by app/build-opener.sh; the real work is in open-claude.sh.

on run
	set appPath to POSIX path of (path to me)
	set folderPath to do shell script "dirname " & quoted form of appPath
	set opener to POSIX path of (path to resource "open-claude.sh")
	try
		do shell script "/bin/bash " & quoted form of opener & " " & quoted form of folderPath
	on error errText number errNum
		if errNum is 3 then
			set choice to button returned of (display dialog "To use this, you need the Claude desktop app." & return & return & "Install it from claude.ai/download, then double-click this again." buttons {"Cancel", "Get Claude"} default button "Get Claude" with title "Open in Claude")
			if choice is "Get Claude" then open location "https://claude.ai/download"
		else
			display dialog "Couldn't open Claude: " & errText buttons {"OK"} default button "OK" with title "Open in Claude"
		end if
	end try
end run
