<!-- Complete Messages workflow: Read and respond to messages -->
<dirac>
  <!-- Get Messages PID -->
  <execute command="ps aux | grep 'Messages.app/Contents/MacOS/Messages' | grep -v grep | awk '{print $2}'">
    <output variable="messages_pid" />
  </execute>
  
  <output>🤖 Automated Messages Assistant</output>
  <output>================================</output>
  
  <!-- Step 1: Get all channels -->
  <output>📋 Step 1: Fetching conversation list...</output>
  <execute command="curl -s 'http://localhost:3030/api/messages/[messages_pid]/channels'">
    <output variable="channels_json" />
  </execute>
  
  <!-- Parse and display channels -->
  <execute command="echo '[channels_json]' | python3 -c &quot;import sys, json; data = json.load(sys.stdin); print(f&quot;Found {data['count']} conversations:\n&quot;); [print(f&quot;  {i+1}. {c['name']}: '{c['preview'][:30]}...'&quot;) for i, c in enumerate(data['channels'][:5])]&quot;">
    <output variable="channel_list" />
  </execute>
  <output>[channel_list]</output>
  
  <!-- Step 2: Read messages from a specific channel -->
  <output>
📬 Step 2: Reading messages from 'Tommy Wang'...
  </output>
  <execute command="curl -s 'http://localhost:3030/api/messages/[messages_pid]/channel/Tommy%20Wang'">
    <output variable="messages_json" />
  </execute>
  
  <!-- Display recent messages -->
  <execute command="echo '[messages_json]' | python3 -c &quot;import sys, json; data = json.load(sys.stdin); msgs = data['messages'][-3:]; print(f&quot;Last 3 messages:\n&quot;); [print(f&quot;  [{m['timestamp']}] {m['sender']}: {m['content'][:50]}&quot;) for m in msgs]&quot;">
    <output variable="recent_msgs" />
  </execute>
  <output>[recent_msgs]</output>
  
  <!-- Step 3: Demonstrate sending (commented out to avoid actually sending) -->
  <output>
💬 Step 3: How to send a message...
  </output>
  
  <output>
To send a message, use:

  curl -X POST http://localhost:3030/api/messages/[messages_pid]/send-to \
    -H "Content-Type: application/json" \
    -d '{"channelName":"Tommy Wang", "message":"Hello from Dirac!"}'

Or break it into steps:
  1. Select channel:  POST /api/messages/[messages_pid]/select {"channelName":"Tommy Wang"}
  2. Type message:    POST /api/messages/[messages_pid]/type {"message":"Hello!"}
  3. Send:            POST /api/messages/[messages_pid]/send

================================
✅ Messages API workflow complete!
  </output>
</dirac>
