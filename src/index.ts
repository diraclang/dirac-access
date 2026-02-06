import { createRequire } from 'module';
const require = createRequire(import.meta.url);

// Load native addon
const native = require('../build/Release/accessibility.node');

export interface AccessibilityElement {
  role?: string;
  title?: string;
  value?: string;
}

export interface AppInfo {
  name: string;
  bundleId: string;
  pid: number;
}

export interface KeyModifiers {
  command?: boolean;
  shift?: boolean;
  option?: boolean;
  control?: boolean;
}

export class AccessibilityAPI {
  /**
   * Check if accessibility permissions are enabled
   */
  static isEnabled(): boolean {
    return native.isAccessibilityEnabled();
  }

  /**
   * Request accessibility permissions (shows system dialog)
   */
  static requestPermission(): boolean {
    return native.requestAccessibilityPermission();
  }

  /**
   * Get the currently focused UI element
   */
  static getFocusedElement(): AccessibilityElement | null {
    return native.getFocusedElement();
  }

  /**
   * Get the frontmost application
   */
  static getFrontmostApp(): AppInfo {
    return native.getFrontmostApp();
  }

  /**
   * Click at screen coordinates
   */
  static clickAtPoint(x: number, y: number): boolean {
    return native.clickAtPoint(x, y);
  }

  /**
   * Type text at current cursor position
   */
  static typeText(text: string): boolean {
    return native.typeText(text);
  }

  /**
   * Press a key with optional modifiers
   * Common key codes:
   * - 36: Return
   * - 53: Escape
   * - 48: Tab
   * - 51: Delete
   * - 117: Forward Delete
   * - 123: Left Arrow
   * - 124: Right Arrow
   * - 125: Down Arrow
   * - 126: Up Arrow
   */
  static pressKey(keyCode: number, modifiers?: KeyModifiers): boolean {
    return native.pressKey(keyCode, modifiers || {});
  }

  /**
   * Get windows for an application
   */
  static getWindows(pid: number): Array<{index: number; title?: string; role?: string}> {
    return native.getChildren(pid);
  }

  /**
   * Find UI elements by role in an application
   * Common roles: AXButton, AXTextField, AXStaticText, AXWindow, AXMenuItem, etc.
   */
  static findElementsByRole(pid: number, role: string): Array<{
    role: string;
    title?: string;
    description?: string;
    x?: number;
    y?: number;
  }> {
    return native.findElementsByRole(pid, role);
  }
}

export default AccessibilityAPI;
