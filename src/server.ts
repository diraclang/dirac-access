import express from 'express';
import cors from 'cors';
import { AccessibilityAPI } from './index.js';
import { MessagesAPI } from './apps/messages.js';

const app = express();
const PORT = process.env.PORT || 3030;

// Middleware
app.use(cors());
app.use(express.json());

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'ok', service: 'dirac-access' });
});

// Check accessibility status
app.get('/api/status', (req, res) => {
  try {
    const enabled = AccessibilityAPI.isEnabled();
    res.json({ 
      enabled,
      message: enabled 
        ? 'Accessibility API is enabled' 
        : 'Accessibility permissions required. Call /api/request-permission to enable.'
    });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Request accessibility permission
app.post('/api/request-permission', (req, res) => {
  try {
    const result = AccessibilityAPI.requestPermission();
    res.json({ 
      success: result,
      message: result 
        ? 'Accessibility enabled' 
        : 'Permission denied or dialog shown - please grant permission in System Settings'
    });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Get focused element
app.get('/api/focused-element', (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const element = AccessibilityAPI.getFocusedElement();
    res.json({ element });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Get frontmost app
app.get('/api/frontmost-app', (req, res) => {
  try {
    const app = AccessibilityAPI.getFrontmostApp();
    res.json({ app });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Click at coordinates
app.post('/api/click', (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const { x, y } = req.body;
    
    if (typeof x !== 'number' || typeof y !== 'number') {
      return res.status(400).json({ error: 'x and y coordinates required as numbers' });
    }
    
    const success = AccessibilityAPI.clickAtPoint(x, y);
    res.json({ success, x, y });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Type text
app.post('/api/type', (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const { text } = req.body;
    
    if (typeof text !== 'string') {
      return res.status(400).json({ error: 'text required as string' });
    }
    
    const success = AccessibilityAPI.typeText(text);
    res.json({ success, text });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Press key
app.post('/api/key', (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const { keyCode, modifiers } = req.body;
    
    if (typeof keyCode !== 'number') {
      return res.status(400).json({ error: 'keyCode required as number' });
    }
    
    const success = AccessibilityAPI.pressKey(keyCode, modifiers);
    res.json({ success, keyCode, modifiers });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Get windows for an app
app.get('/api/app/:pid/windows', (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const pid = parseInt(req.params.pid, 10);
    
    if (isNaN(pid)) {
      return res.status(400).json({ error: 'Invalid PID' });
    }
    
    const windows = AccessibilityAPI.getWindows(pid);
    res.json({ windows });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Find elements by role
app.get('/api/app/:pid/elements/:role', (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const pid = parseInt(req.params.pid, 10);
    const role = req.params.role;
    
    if (isNaN(pid)) {
      return res.status(400).json({ error: 'Invalid PID' });
    }
    
    const elements = AccessibilityAPI.findElementsByRole(pid, role);
    res.json({ elements, count: elements.length });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// ============ Messages App High-Level API ============

// Get list of conversation channels
app.get('/api/messages/:pid/channels', async (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const pid = parseInt(req.params.pid, 10);
    if (isNaN(pid)) {
      return res.status(400).json({ error: 'Invalid PID' });
    }
    
    const messagesAPI = new MessagesAPI();
    messagesAPI.setPID(pid);
    const channels = await messagesAPI.getChannels();
    
    res.json({ channels, count: channels.length });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Get messages for a specific channel
app.get('/api/messages/:pid/channel/:name', async (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const pid = parseInt(req.params.pid, 10);
    const channelName = decodeURIComponent(req.params.name);
    
    if (isNaN(pid)) {
      return res.status(400).json({ error: 'Invalid PID' });
    }
    
    const messagesAPI = new MessagesAPI();
    messagesAPI.setPID(pid);
    const messages = await messagesAPI.getMessages(channelName);
    
    res.json({ channel: channelName, messages, count: messages.length });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Select a channel
app.post('/api/messages/:pid/select', async (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const pid = parseInt(req.params.pid, 10);
    const { channelName } = req.body;
    
    if (isNaN(pid)) {
      return res.status(400).json({ error: 'Invalid PID' });
    }
    
    if (!channelName) {
      return res.status(400).json({ error: 'channelName required in body' });
    }
    
    const messagesAPI = new MessagesAPI();
    messagesAPI.setPID(pid);
    const success = await messagesAPI.selectChannel(channelName);
    
    res.json({ success, channel: channelName });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Type a message
app.post('/api/messages/:pid/type', async (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const pid = parseInt(req.params.pid, 10);
    const { message } = req.body;
    
    if (isNaN(pid)) {
      return res.status(400).json({ error: 'Invalid PID' });
    }
    
    if (!message) {
      return res.status(400).json({ error: 'message required in body' });
    }
    
    const messagesAPI = new MessagesAPI();
    messagesAPI.setPID(pid);
    await messagesAPI.typeMessage(message);
    
    res.json({ success: true, message: 'Message typed' });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Send the typed message
app.post('/api/messages/:pid/send', async (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const pid = parseInt(req.params.pid, 10);
    
    if (isNaN(pid)) {
      return res.status(400).json({ error: 'Invalid PID' });
    }
    
    const messagesAPI = new MessagesAPI();
    messagesAPI.setPID(pid);
    await messagesAPI.sendMessage();
    
    res.json({ success: true, message: 'Message sent' });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Complete flow: send message to channel
app.post('/api/messages/:pid/send-to', async (req, res) => {
  try {
    if (!AccessibilityAPI.isEnabled()) {
      return res.status(403).json({ error: 'Accessibility not enabled' });
    }
    
    const pid = parseInt(req.params.pid, 10);
    const { channelName, message } = req.body;
    
    if (isNaN(pid)) {
      return res.status(400).json({ error: 'Invalid PID' });
    }
    
    if (!channelName || !message) {
      return res.status(400).json({ error: 'channelName and message required in body' });
    }
    
    const messagesAPI = new MessagesAPI();
    messagesAPI.setPID(pid);
    await messagesAPI.sendMessageToChannel(channelName, message);
    
    res.json({ success: true, channel: channelName, message: 'Message sent' });
  } catch (error) {
    res.status(500).json({ error: (error as Error).message });
  }
});

// Start server
app.listen(PORT, () => {
  console.log(`🚀 Dirac Access API server running on http://localhost:${PORT}`);
  console.log(`📡 Endpoints:`);
  console.log(`   GET  /health                - Health check`);
  console.log(`   GET  /api/status            - Check accessibility status`);
  console.log(`   POST /api/request-permission - Request accessibility permission`);
  console.log(`   GET  /api/focused-element   - Get focused UI element`);
  console.log(`   GET  /api/frontmost-app     - Get frontmost application`);
  console.log(`   POST /api/click             - Click at coordinates {x, y}`);
  console.log(`   POST /api/type              - Type text {text}`);
  console.log(`   POST /api/key               - Press key {keyCode, modifiers}`);
  console.log(`   GET  /api/app/:pid/windows  - Get windows for app`);
  console.log(`   GET  /api/app/:pid/elements/:role - Find elements by role (e.g., AXButton)`);
  console.log();
  console.log(`📱 Messages App API:`);
  console.log(`   GET  /api/messages/:pid/channels        - Get conversation list`);
  console.log(`   GET  /api/messages/:pid/channel/:name   - Get messages for a channel`);
  console.log(`   POST /api/messages/:pid/select          - Select a channel {channelName}`);
  console.log(`   POST /api/messages/:pid/type            - Type message {message}`);
  console.log(`   POST /api/messages/:pid/send            - Send the typed message`);
  console.log(`   POST /api/messages/:pid/send-to         - Send to channel {channelName, message}`);
  console.log();
  
  const enabled = AccessibilityAPI.isEnabled();
  if (enabled) {
    console.log(`✅ Accessibility API is enabled`);
  } else {
    console.log(`⚠️  Accessibility permissions required!`);
    console.log(`   Run: curl -X POST http://localhost:${PORT}/api/request-permission`);
    console.log(`   Or enable manually in System Settings > Privacy & Security > Accessibility`);
  }
});
