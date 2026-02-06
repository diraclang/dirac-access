<!-- Example: Send a message to a contact using Messages API -->
<dirac>
  <output>📱 Sending message via Messages app</output>
  <output>========================================</output>
  
  <!-- Send message to Zhi Wang using shell variable -->
  <output>
📤 Sending message to Zhi Wang...</output>
  <system>MESSAGES_PID=$(ps aux | grep 'Messages.app/Contents/MacOS/Messages' | grep -v grep | awk '{print $2}'); curl -X POST "http://localhost:3030/api/messages/$MESSAGES_PID/send-to" -H "Content-Type: application/json" -d '{"channelName":"Zhi Wang", "message":"Hello! This is a test message from Dirac automation."}'</system>
  
  <output>
✅ Message sent successfully!</output>
</dirac>
