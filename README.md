# Dirac Access

macOS Accessibility API bridge for Dirac - exposes system accessibility APIs as a RESTful service.

## Features

- 🔐 Check and request accessibility permissions
- 🎯 Get focused UI element information
- 🖥️ Get frontmost application details
- 🖱️ Click at screen coordinates
- ⌨️ Type text and press keys with modifiers
- 🌐 RESTful HTTP API for easy integration

## Requirements

- macOS 10.15 or later
- Node.js 18+
- Xcode Command Line Tools

## Installation

```bash
npm install
npm run build
```

## Usage

### Start the server

```bash
npm start
```

The server will run on `http://localhost:3030` by default.

### API Endpoints

#### Health Check
```bash
GET /health
```

#### Check Accessibility Status
```bash
GET /api/status

# Response
{
  "enabled": true,
  "message": "Accessibility API is enabled"
}
```

#### Request Accessibility Permission
```bash
POST /api/request-permission

# Response
{
  "success": true,
  "message": "Accessibility enabled"
}
```

#### Get Focused Element
```bash
GET /api/focused-element

# Response
{
  "element": {
    "role": "AXTextField",
    "title": "Search",
    "value": "hello world"
  }
}
```

#### Get Frontmost App
```bash
GET /api/frontmost-app

# Response
{
  "app": {
    "name": "Safari",
    "bundleId": "com.apple.Safari",
    "pid": 12345
  }
}
```

#### Click at Coordinates
```bash
POST /api/click
Content-Type: application/json

{
  "x": 100,
  "y": 200
}
```

#### Type Text
```bash
POST /api/type
Content-Type: application/json

{
  "text": "Hello, World!"
}
```

#### Press Key
```bash
POST /api/key
Content-Type: application/json

{
  "keyCode": 36,
  "modifiers": {
    "command": true,
    "shift": false
  }
}
```

Common key codes:
- `36`: Return/Enter
- `53`: Escape
- `48`: Tab
- `51`: Delete
- `123-126`: Arrow keys (Left, Right, Down, Up)

### From Dirac

You can use the HTTP API from Dirac scripts:

```xml
<dirac>
  <!-- Check accessibility status -->
  <system>curl http://localhost:3030/api/status</system>
  
  <!-- Type some text -->
  <system>curl -X POST http://localhost:3030/api/type \
    -H "Content-Type: application/json" \
    -d '{"text":"Hello from Dirac!"}'</system>
  
  <!-- Press Command+A (select all) -->
  <system>curl -X POST http://localhost:3030/api/key \
    -H "Content-Type: application/json" \
    -d '{"keyCode":0,"modifiers":{"command":true}}'</system>
</dirac>
```

## Permissions

On first use, macOS will prompt for accessibility permissions. You can also:

1. Open **System Settings** > **Privacy & Security** > **Accessibility**
2. Add your Terminal or Node.js app to the allowed list
3. Restart the server

## Development

```bash
# Watch mode
npm run dev

# Build only
npm run build

# Rebuild native addon
npm run install
```

## Architecture

This package has two layers:

### 1. Low-Level Accessibility API

- **Native Layer** (`native/accessibility.mm`): Objective-C++ code interfacing with macOS Accessibility APIs
- **Node.js Binding**: N-API bindings expose native functions to JavaScript
- **TypeScript Wrapper** (`src/index.ts`): Type-safe JavaScript API
- **REST Server** (`src/server.ts`): Express.js HTTP server

### 2. High-Level App-Specific APIs

For major macOS applications, we provide high-level abstractions that hide accessibility complexity:

- **Messages API** (`src/apps/messages.ts`): Send and read iMessages
- More app APIs coming soon (Safari, Mail, Finder, etc.)

#### Messages API

The Messages API provides a clean interface for interacting with macOS Messages:

**Get Conversation List**
```bash
GET /api/messages/:pid/channels

# Response
{
  "channels": [
    {
      "name": "John Doe",
      "preview": "See you tomorrow!",
      "timestamp": "Yesterday",
      "position": { "x": 100, "y": 200 }
    }
  ],
  "count": 1
}
```

**Get Messages from a Channel**
```bash
GET /api/messages/:pid/channel/:name

# Example: GET /api/messages/12345/channel/Tommy%20Wang

# Response
{
  "channel": "Tommy Wang",
  "messages": [
    {
      "sender": "Tommy Wang",
      "content": "Are you coming?",
      "timestamp": "10:30",
      "isOutgoing": false
    },
    {
      "sender": "Your iMessage",
      "content": "Yes, on my way!",
      "timestamp": "10:32",
      "isOutgoing": true
    }
  ],
  "count": 2
}
```

**Send Message to Channel**
```bash
POST /api/messages/:pid/send-to
Content-Type: application/json

{
  "channelName": "Tommy Wang",
  "message": "Hello from Dirac!"
}
```

**Other Messages Operations**
- `POST /api/messages/:pid/select` - Select a channel (body: `{channelName}`)
- `POST /api/messages/:pid/type` - Type message (body: `{message}`)
- `POST /api/messages/:pid/send` - Send typed message

**Usage from Dirac**
```xml
<dirac>
  <!-- Get Messages PID -->
  <defvar name="pid">
    <system>ps aux | grep Messages.app | grep -v grep | awk '{print $2}'</system>
  </defvar>
  
  <!-- Get channels -->
  <system>curl http://localhost:3030/api/messages/<variable name="pid" />/channels</system>
  
  <!-- Send a message -->
  <system>curl -X POST http://localhost:3030/api/messages/<variable name="pid" />/send-to \
    -H 'Content-Type: application/json' \
    -d '{"channelName":"Tommy Wang", "message":"Hi!"}'</system>
</dirac>
```

See `examples/messages-api-demo.di` for a complete example.

## License

MIT
