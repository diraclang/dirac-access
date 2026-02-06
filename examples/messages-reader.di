<!-- Example: Read Messages app conversations and content (low-level) -->
<dirac>
  <!-- Get Messages app PID and list conversations -->
  <output>=== Conversations List ===</output>
  <system>MESSAGES_PID=$(ps aux | grep 'Messages.app/Contents/MacOS/Messages' | grep -v grep | awk '{print $2}'); echo "Messages PID: $MESSAGES_PID"; curl -s "http://localhost:3030/api/app/$MESSAGES_PID/elements/AXStaticText"</system>
  
  <!-- Get message content (groups contain the actual messages) -->
  <output>

=== Message Content (Tommy Wang) ===</output>
  <system>MESSAGES_PID=$(ps aux | grep 'Messages.app/Contents/MacOS/Messages' | grep -v grep | awk '{print $2}'); curl -s "http://localhost:3030/api/app/$MESSAGES_PID/elements/AXGroup" | python3 -c "import sys, json; data = json.load(sys.stdin); [print(f\"{elem['description']}\") for elem in data.get('elements', []) if 'description' in elem and ('iMessage' in elem['description'] or 'Tommy Wang' in elem['description'])]"</system>
</dirac>
