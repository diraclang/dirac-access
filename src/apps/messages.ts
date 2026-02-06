/**
 * High-level API for macOS Messages app
 * Abstracts away accessibility element details
 */

import { AccessibilityAPI } from '../index.js';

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

export class MessagesAPI {
  private pid: number | null = null;

  /**
   * Get the Messages app process ID
   */
  private async getPID(): Promise<number> {
    if (this.pid) return this.pid;
    
    // This would need to be implemented to find Messages.app
    // For now, return a placeholder
    throw new Error('Not implemented: Use system commands to find Messages PID');
  }

  /**
   * Get list of all conversation channels/groups
   */
  async getChannels(): Promise<MessageChannel[]> {
    const pid = await this.getPID();
    const result = AccessibilityAPI.findElementsByRole(pid, 'AXStaticText');
    
    // Parse the conversation list from AXStaticText elements
    // Format: "Name, preview text, timestamp"
    // Timestamp can be: "Yesterday", "Wednesday", "12:09", etc.
    const channels: MessageChannel[] = [];
    
    for (const elem of result) {
      if (elem.description) {
        // Match format: "Name, preview, timestamp" where timestamp can contain : or be a word
        const match = elem.description.match(/^([^,]+),\s*(.+),\s*([\w:]+)$/);
        if (match) {
          channels.push({
            name: match[1].trim(),
            preview: match[2].trim(),
            timestamp: match[3].trim(),
            position: { x: elem.x || 0, y: elem.y || 0 }
          });
        }
      }
    }
    
    return channels;
  }

  /**
   * Get messages for a specific channel
   * @param channelName - Name of the contact or group
   */
  async getMessages(channelName: string): Promise<Message[]> {
    const pid = await this.getPID();
    
    // First, make sure the channel is selected
    await this.selectChannel(channelName);
    
    // Get all message groups
    const result = AccessibilityAPI.findElementsByRole(pid, 'AXGroup');
    const messages: Message[] = [];
    
    for (const elem of result) {
      if (elem.description) {
        // Parse message format: "Sender, Message content, timestamp"
        // or "Your iMessage, Message content, timestamp"
        const match = elem.description.match(/^([^,]+),\s*(.+),\s*([\d:]+)$/);
        if (match) {
          const sender = match[1].trim();
          messages.push({
            sender,
            content: match[2].trim(),
            timestamp: match[3].trim(),
            isOutgoing: sender === 'Your iMessage'
          });
        }
      }
    }
    
    return messages;
  }

  /**
   * Select a channel to make it visible/active
   * Uses Messages search if channel is not visible in the list
   * @param channelName - Name of the contact or group
   */
  async selectChannel(channelName: string): Promise<boolean> {
    // IMPORTANT: Activate Messages app first so clicks work
    const { exec } = await import('child_process');
    await new Promise<void>((resolve, reject) => {
      exec('osascript -e \'tell application "Messages" to activate\'', (error) => {
        if (error) reject(error);
        else resolve();
      });
    });
    
    // Wait for activation
    await new Promise(resolve => setTimeout(resolve, 500));
    
    // First try to find the channel in the visible list
    const channels = await this.getChannels();
    
    // Try exact match first
    let channel = channels.find(c => c.name === channelName);
    
    // If no exact match, try the first one that starts with the name
    if (!channel) {
      channel = channels.find(c => c.name.startsWith(channelName));
    }
    
    if (channel) {
      // Channel is visible, click it directly
      console.log(`Selecting visible channel: "${channel.name}" at position (${channel.position.x}, ${channel.position.y})`);
      AccessibilityAPI.clickAtPoint(channel.position.x, channel.position.y);
      await new Promise(resolve => setTimeout(resolve, 800));
      return true;
    }
    
    // Channel not visible - use Messages search feature
    console.log(`Channel "${channelName}" not visible, using search...`);
    
    // Press Cmd+F to open search (or Cmd+Option+F for conversation search)
    AccessibilityAPI.pressKey(3, { command: true }); // F key with Cmd
    await new Promise(resolve => setTimeout(resolve, 300));
    
    // Type the channel name in search
    AccessibilityAPI.typeText(channelName);
    await new Promise(resolve => setTimeout(resolve, 500));
    
    // Press Enter to select first result
    AccessibilityAPI.pressKey(36, {}); // Return key
    await new Promise(resolve => setTimeout(resolve, 800));
    
    // Press Escape to close search
    AccessibilityAPI.pressKey(53, {}); // Escape key
    await new Promise(resolve => setTimeout(resolve, 300));
    
    return true;
  }

  /**
   * Type a message in the currently selected channel
   * @param message - Message text to type
   */
  async typeMessage(message: string): Promise<void> {
    const pid = await this.getPID();
    
    // Find the text input field (usually AXTextArea)
    const result = AccessibilityAPI.findElementsByRole(pid, 'AXTextArea');
    
    if (result.length === 0) {
      throw new Error('No text input field found');
    }
    
    const inputField = result[0];
    
    // Click to focus the input field
    if (inputField.x && inputField.y) {
      AccessibilityAPI.clickAtPoint(inputField.x, inputField.y);
      await new Promise(resolve => setTimeout(resolve, 200));
    }
    
    // Type the message
    AccessibilityAPI.typeText(message);
  }

  /**
   * Send the currently typed message (press Enter)
   */
  async sendMessage(): Promise<void> {
    AccessibilityAPI.pressKey(36, {}); // 36 is the key code for Return/Enter
    await new Promise(resolve => setTimeout(resolve, 300));
  }

  /**
   * Complete flow: select channel, type message, and send
   * @param channelName - Name of the contact or group
   * @param message - Message text to send
   */
  async sendMessageToChannel(channelName: string, message: string): Promise<void> {
    await this.selectChannel(channelName);
    await this.typeMessage(message);
    await this.sendMessage();
  }

  /**
   * Set the Messages app PID manually
   */
  setPID(pid: number): void {
    this.pid = pid;
  }
}
