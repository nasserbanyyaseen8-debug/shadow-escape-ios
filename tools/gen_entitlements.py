import sys

team = sys.argv[1] if len(sys.argv) > 1 else "TEAMID"
bundle = "com.nasser.shadowescape"
print(f'''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>application-identifier</key>
\t<string>{team}.{bundle}</string>
\t<key>com.apple.developer.team-identifier</key>
\t<string>{team}</string>
\t<key>get-task-allow</key>
\t<false/>
\t<key>keychain-access-groups</key>
\t<array>
\t\t<string>{team}.*</string>
\t</array>
</dict>
</plist>''')
