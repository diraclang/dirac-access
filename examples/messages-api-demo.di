<!-- Example: Use high-level Messages API -->
<dirac>
  <!-- Get Messages app PID (with trim to remove whitespace) -->
  <defvar name="messages_pid" trim="">
    <system>ps aux | grep 'Messages.app/Contents/MacOS/Messages' | grep -v grep | awk '{print $2}'</system>
  </defvar>
  
  <output>📱 Messages App (PID: <variable name="messages_pid" />)</output>
  <output>========================================</output>
  
  <!-- 1. Get list of conversation channels -->
  <output>
📋 Available Channels:</output>
  <system>curl -s "http://localhost:3030/api/messages/<variable name="messages_pid" />/channels" | python3 -c "import sys, json; data = json.load(sys.stdin); print('\n'.join([f\"- {c['name']}: {c['preview'][:40]}... ({c['timestamp']})\" for c in data['channels']]))"</system>
  
  <!-- 2. Get messages from a specific channel -->
  <output>

📬 Last 5 messages in 'Tommy Wang':</output>
  <system>curl -s "http://localhost:3030/api/messages/<variable name="messages_pid" />/channel/Tommy%20Wang" | python3 -c "import sys, json; data = json.load(sys.stdin); msgs = data['messages'][-5:]; print('\n'.join([f\"  [{m['timestamp']}] {m['sender']}: {m['content'][:50]}...\" for m in msgs]))"</system>
  
  <output>
========================================
✅ Messages API Demo Complete!

Available API endpoints:
  GET  /api/messages/:pid/channels        - List all conversations
  GET  /api/messages/:pid/channel/:name   - Get messages from a channel
  POST /api/messages/:pid/select          - Select a channel
  POST /api/messages/:pid/type            - Type a message
  POST /api/messages/:pid/send            - Send the typed message
  POST /api/messages/:pid/send-to         - Complete flow: send to channel

Example: Send a message
  curl -X POST http://localhost:3030/api/messages/<variable name="messages_pid" />/send-to \
    -H "Content-Type: application/json" \
    -d '{"channelName":"Tommy Wang", "message":"Hello from Dirac!"}'
  </output>
</dirac>
