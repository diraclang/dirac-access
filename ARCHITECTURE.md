# Architecture: App-Specific High-Level APIs

## Overview

The `dirac-access` package is designed with a **two-layer architecture**:

1. **Low-Level Layer**: Generic accessibility primitives
2. **High-Level Layer**: App-specific abstractions

## Why High-Level APIs?

### Without High-Level APIs (Low-Level Only)
```javascript
// Complex, requires knowing accessibility internals
const elements = findElementsByRole(pid, 'AXStaticText');
for (const elem of elements) {
  if (elem.description.includes('Tommy Wang')) {
    clickAtPoint(elem.x, elem.y);
    // Wait for UI update
    // Find text field
    // Click text field
    // Type message
    // Press enter
  }
}
```

### With High-Level APIs (App-Specific)
```javascript
// Simple, semantic, self-documenting
await messagesAPI.sendMessageToChannel('Tommy Wang', 'Hello!');
```

## Architecture Design

```
┌─────────────────────────────────────────────────────────────┐
│                     Application Layer                        │
│                  (Dirac Scripts, REST Clients)               │
└──────────────────────────┬──────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────┐
│              High-Level App-Specific APIs                    │
│                                                              │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐         │
│  │ MessagesAPI │  │  SafariAPI  │  │  FinderAPI  │  ...    │
│  └─────────────┘  └─────────────┘  └─────────────┘         │
│                                                              │
│  • getChannels()        • getTabs()       • listFiles()     │
│  • getMessages()        • navigate()      • moveFile()      │
│  • sendMessage()        • execute()       • search()        │
└──────────────────────────┬──────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────┐
│           Low-Level Accessibility Primitives                 │
│                                                              │
│  • findElementsByRole()  • clickAtPoint()                   │
│  • typeText()            • pressKey()                       │
│  • getFrontmostApp()     • getWindows()                     │
└──────────────────────────┬──────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────┐
│              Native macOS Accessibility API                  │
│        (ApplicationServices, AppKit, Foundation)             │
└─────────────────────────────────────────────────────────────┘
```

## File Structure

```
dirac-access/
├── native/
│   └── accessibility.mm          # Native Objective-C++ bridge
├── src/
│   ├── index.ts                  # Low-level TypeScript wrapper
│   ├── server.ts                 # REST API server
│   └── apps/                     # High-level app APIs
│       ├── index.ts              # App API exports
│       ├── messages.ts           # Messages app API
│       ├── safari.ts             # (Future) Safari API
│       ├── mail.ts               # (Future) Mail API
│       └── finder.ts             # (Future) Finder API
└── examples/
    ├── messages-api-demo.di      # Messages API usage
    └── find-buttons.di           # Low-level usage
```

## Implementation: Messages API

### 1. Define Domain Models
```typescript
export interface MessageChannel {
  name: string;
  preview: string;
  timestamp: string;
  position: { x: number; y: number };
}

export interface Message {
  sender: string;
  content: string;
  timestamp: string;
  isOutgoing: boolean;
}
```

### 2. Implement Business Logic
```typescript
export class MessagesAPI {
  async getChannels(): Promise<MessageChannel[]> {
    // Use low-level API to find AXStaticText elements
    // Parse and structure the data
  }
  
  async sendMessageToChannel(channel: string, message: string) {
    await this.selectChannel(channel);
    await this.typeMessage(message);
    await this.sendMessage();
  }
}
```

### 3. Expose via REST API
```typescript
app.get('/api/messages/:pid/channels', async (req, res) => {
  const messagesAPI = new MessagesAPI();
  const channels = await messagesAPI.getChannels();
  res.json({ channels });
});

app.post('/api/messages/:pid/send-to', async (req, res) => {
  const { channelName, message } = req.body;
  await messagesAPI.sendMessageToChannel(channelName, message);
  res.json({ success: true });
});
```

## Benefits

### For Messages API Users
✅ **Simple**: `sendMessage(channel, text)` vs. complex element finding  
✅ **Semantic**: Methods match domain concepts (channels, messages)  
✅ **Robust**: Handles timing, retries, UI variations internally  
✅ **Type-Safe**: TypeScript interfaces for all operations  
✅ **Documented**: Clear API with examples  

### For Dirac Integration
```xml
<dirac>
  <!-- High-level: readable and maintainable -->
  <execute command="curl -X POST http://localhost:3030/api/messages/12345/send-to \
    -d '{&quot;channelName&quot;:&quot;Tommy&quot;, &quot;message&quot;:&quot;Hi!&quot;}'">
  </execute>
</dirac>
```

## Planned App APIs

### Priority Apps
1. ✅ **Messages** - Send/receive iMessages
2. 🔄 **Safari** - Navigate, execute JavaScript, get page content
3. 🔄 **Mail** - Read inbox, send emails, search
4. 🔄 **Finder** - File operations, search, navigation
5. 🔄 **Notes** - Create/read notes, search
6. 🔄 **Calendar** - Read/create events

### Each App API Should Provide
- **List/Query**: Get items (channels, tabs, files, etc.)
- **Read**: Get detailed content
- **Write**: Create/modify content
- **Navigate**: Switch between items/views
- **Search**: Find specific content

## Testing Strategy

Each app API should have:
1. **Unit tests**: Test business logic separately
2. **Integration tests**: Test against real apps
3. **Dirac examples**: Demonstrate usage in Dirac scripts

## Extension Pattern

To add a new app API:

1. Create `src/apps/yourapp.ts`:
```typescript
export class YourAppAPI {
  private pid: number | null = null;
  
  setPID(pid: number): void {
    this.pid = pid;
  }
  
  async yourMethod(): Promise<Result> {
    // Use AccessibilityAPI low-level primitives
    const elements = AccessibilityAPI.findElementsByRole(this.pid, 'AXRole');
    // Parse and return structured data
  }
}
```

2. Add REST endpoints in `src/server.ts`:
```typescript
app.get('/api/yourapp/:pid/endpoint', async (req, res) => {
  const api = new YourAppAPI();
  api.setPID(parseInt(req.params.pid));
  const result = await api.yourMethod();
  res.json(result);
});
```

3. Export from `src/apps/index.ts`:
```typescript
export { YourAppAPI } from './yourapp.js';
```

4. Document in README.md and create examples

## Conclusion

This two-layer architecture provides:
- **Flexibility**: Low-level API for custom automation
- **Simplicity**: High-level APIs for common tasks
- **Scalability**: Easy to add new app APIs
- **Maintainability**: Clear separation of concerns
