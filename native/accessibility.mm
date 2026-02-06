#import <Foundation/Foundation.h>
#import <ApplicationServices/ApplicationServices.h>
#import <AppKit/AppKit.h>
#include <napi.h>

// Check if accessibility is enabled
Napi::Value IsAccessibilityEnabled(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    Boolean enabled = AXIsProcessTrusted();
    return Napi::Boolean::New(env, enabled);
}

// Request accessibility permissions
Napi::Value RequestAccessibilityPermission(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    NSDictionary* options = @{(__bridge id)kAXTrustedCheckOptionPrompt: @YES};
    Boolean enabled = AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options);
    
    return Napi::Boolean::New(env, enabled);
}

// Get the focused UI element
Napi::Value GetFocusedElement(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (!AXIsProcessTrusted()) {
        Napi::Error::New(env, "Accessibility not enabled").ThrowAsJavaScriptException();
        return env.Null();
    }
    
    AXUIElementRef systemWide = AXUIElementCreateSystemWide();
    AXUIElementRef focusedElement = NULL;
    
    AXError error = AXUIElementCopyAttributeValue(
        systemWide,
        kAXFocusedUIElementAttribute,
        (CFTypeRef*)&focusedElement
    );
    
    CFRelease(systemWide);
    
    if (error != kAXErrorSuccess || !focusedElement) {
        return env.Null();
    }
    
    // Get element properties
    Napi::Object result = Napi::Object::New(env);
    
    // Get role
    CFStringRef role = NULL;
    if (AXUIElementCopyAttributeValue(focusedElement, kAXRoleAttribute, (CFTypeRef*)&role) == kAXErrorSuccess) {
        NSString* roleStr = (__bridge_transfer NSString*)role;
        result.Set("role", Napi::String::New(env, [roleStr UTF8String]));
    }
    
    // Get title
    CFStringRef title = NULL;
    if (AXUIElementCopyAttributeValue(focusedElement, kAXTitleAttribute, (CFTypeRef*)&title) == kAXErrorSuccess) {
        NSString* titleStr = (__bridge_transfer NSString*)title;
        result.Set("title", Napi::String::New(env, [titleStr UTF8String]));
    }
    
    // Get value
    CFTypeRef value = NULL;
    if (AXUIElementCopyAttributeValue(focusedElement, kAXValueAttribute, (CFTypeRef*)&value) == kAXErrorSuccess) {
        if (value) {
            NSString* valueStr = [(__bridge id)value description];
            result.Set("value", Napi::String::New(env, [valueStr UTF8String]));
            CFRelease(value);
        }
    }
    
    CFRelease(focusedElement);
    
    return result;
}

// Get frontmost application
Napi::Value GetFrontmostApp(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    NSRunningApplication* app = [[NSWorkspace sharedWorkspace] frontmostApplication];
    
    Napi::Object result = Napi::Object::New(env);
    result.Set("name", Napi::String::New(env, [app.localizedName UTF8String]));
    result.Set("bundleId", Napi::String::New(env, [app.bundleIdentifier UTF8String]));
    result.Set("pid", Napi::Number::New(env, app.processIdentifier));
    
    return result;
}

// Click at screen coordinates
Napi::Value ClickAtPoint(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (info.Length() < 2) {
        Napi::TypeError::New(env, "Expected x and y coordinates").ThrowAsJavaScriptException();
        return env.Undefined();
    }
    
    double x = info[0].As<Napi::Number>().DoubleValue();
    double y = info[1].As<Napi::Number>().DoubleValue();
    
    CGPoint point = CGPointMake(x, y);
    
    // Mouse down
    CGEventRef mouseDown = CGEventCreateMouseEvent(NULL, kCGEventLeftMouseDown, point, kCGMouseButtonLeft);
    CGEventPost(kCGHIDEventTap, mouseDown);
    CFRelease(mouseDown);
    
    // Mouse up
    CGEventRef mouseUp = CGEventCreateMouseEvent(NULL, kCGEventLeftMouseUp, point, kCGMouseButtonLeft);
    CGEventPost(kCGHIDEventTap, mouseUp);
    CFRelease(mouseUp);
    
    return Napi::Boolean::New(env, true);
}

// Type text
Napi::Value TypeText(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (info.Length() < 1) {
        Napi::TypeError::New(env, "Expected text string").ThrowAsJavaScriptException();
        return env.Undefined();
    }
    
    std::string text = info[0].As<Napi::String>().Utf8Value();
    NSString* nsText = [NSString stringWithUTF8String:text.c_str()];
    
    for (NSUInteger i = 0; i < nsText.length; i++) {
        unichar character = [nsText characterAtIndex:i];
        
        CGEventRef keyDown = CGEventCreateKeyboardEvent(NULL, 0, true);
        CGEventKeyboardSetUnicodeString(keyDown, 1, &character);
        CGEventPost(kCGHIDEventTap, keyDown);
        CFRelease(keyDown);
        
        CGEventRef keyUp = CGEventCreateKeyboardEvent(NULL, 0, false);
        CGEventKeyboardSetUnicodeString(keyUp, 1, &character);
        CGEventPost(kCGHIDEventTap, keyUp);
        CFRelease(keyUp);
    }
    
    return Napi::Boolean::New(env, true);
}

// Get application UI element by PID
Napi::Value GetAppElement(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (!AXIsProcessTrusted()) {
        Napi::Error::New(env, "Accessibility not enabled").ThrowAsJavaScriptException();
        return env.Null();
    }
    
    if (info.Length() < 1) {
        Napi::TypeError::New(env, "Expected PID").ThrowAsJavaScriptException();
        return env.Undefined();
    }
    
    pid_t pid = info[0].As<Napi::Number>().Int32Value();
    AXUIElementRef app = AXUIElementCreateApplication(pid);
    
    if (!app) {
        return env.Null();
    }
    
    // Return a handle that can be used for further queries
    // For now, just return the PID
    Napi::Object result = Napi::Object::New(env);
    result.Set("pid", Napi::Number::New(env, pid));
    
    CFRelease(app);
    return result;
}

// Get children of UI element
Napi::Value GetChildren(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (!AXIsProcessTrusted()) {
        Napi::Error::New(env, "Accessibility not enabled").ThrowAsJavaScriptException();
        return env.Null();
    }
    
    if (info.Length() < 1) {
        Napi::TypeError::New(env, "Expected PID").ThrowAsJavaScriptException();
        return env.Undefined();
    }
    
    pid_t pid = info[0].As<Napi::Number>().Int32Value();
    AXUIElementRef app = AXUIElementCreateApplication(pid);
    
    if (!app) {
        return env.Null();
    }
    
    // Get windows
    CFArrayRef windows = NULL;
    AXError error = AXUIElementCopyAttributeValue(app, kAXWindowsAttribute, (CFTypeRef*)&windows);
    
    Napi::Array result = Napi::Array::New(env);
    
    if (error == kAXErrorSuccess && windows) {
        CFIndex count = CFArrayGetCount(windows);
        
        for (CFIndex i = 0; i < count; i++) {
            AXUIElementRef window = (AXUIElementRef)CFArrayGetValueAtIndex(windows, i);
            
            Napi::Object windowObj = Napi::Object::New(env);
            windowObj.Set("index", Napi::Number::New(env, i));
            
            // Get window title
            CFStringRef title = NULL;
            if (AXUIElementCopyAttributeValue(window, kAXTitleAttribute, (CFTypeRef*)&title) == kAXErrorSuccess) {
                NSString* titleStr = (__bridge NSString*)title;
                windowObj.Set("title", Napi::String::New(env, [titleStr UTF8String]));
                CFRelease(title);
            }
            
            // Get window role
            CFStringRef role = NULL;
            if (AXUIElementCopyAttributeValue(window, kAXRoleAttribute, (CFTypeRef*)&role) == kAXErrorSuccess) {
                NSString* roleStr = (__bridge NSString*)role;
                windowObj.Set("role", Napi::String::New(env, [roleStr UTF8String]));
                CFRelease(role);
            }
            
            result.Set(i, windowObj);
        }
        
        CFRelease(windows);
    }
    
    CFRelease(app);
    return result;
}

// Find elements by role (e.g., "AXButton")
Napi::Value FindElementsByRole(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (!AXIsProcessTrusted()) {
        Napi::Error::New(env, "Accessibility not enabled").ThrowAsJavaScriptException();
        return env.Null();
    }
    
    if (info.Length() < 2) {
        Napi::TypeError::New(env, "Expected PID and role").ThrowAsJavaScriptException();
        return env.Undefined();
    }
    
    pid_t pid = info[0].As<Napi::Number>().Int32Value();
    std::string targetRole = info[1].As<Napi::String>().Utf8Value();
    
    AXUIElementRef app = AXUIElementCreateApplication(pid);
    if (!app) {
        return Napi::Array::New(env);
    }
    
    Napi::Array result = Napi::Array::New(env);
    int resultIndex = 0;
    
    // Helper lambda to recursively search for elements
    std::function<void(AXUIElementRef)> searchElement = [&](AXUIElementRef element) {
        // Get role
        CFStringRef role = NULL;
        if (AXUIElementCopyAttributeValue(element, kAXRoleAttribute, (CFTypeRef*)&role) == kAXErrorSuccess) {
            NSString* roleStr = (__bridge NSString*)role;
            
            if ([roleStr isEqualToString:[NSString stringWithUTF8String:targetRole.c_str()]]) {
                Napi::Object obj = Napi::Object::New(env);
                obj.Set("role", Napi::String::New(env, [roleStr UTF8String]));
                
                // Get title
                CFStringRef title = NULL;
                if (AXUIElementCopyAttributeValue(element, kAXTitleAttribute, (CFTypeRef*)&title) == kAXErrorSuccess) {
                    NSString* titleStr = (__bridge NSString*)title;
                    obj.Set("title", Napi::String::New(env, [titleStr UTF8String]));
                    CFRelease(title);
                }
                
                // Get description
                CFStringRef desc = NULL;
                if (AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute, (CFTypeRef*)&desc) == kAXErrorSuccess) {
                    NSString* descStr = (__bridge NSString*)desc;
                    obj.Set("description", Napi::String::New(env, [descStr UTF8String]));
                    CFRelease(desc);
                }
                
                // Get position
                CFTypeRef position = NULL;
                if (AXUIElementCopyAttributeValue(element, kAXPositionAttribute, (CFTypeRef*)&position) == kAXErrorSuccess) {
                    CGPoint point;
                    if (AXValueGetValue((AXValueRef)position, (AXValueType)kAXValueCGPointType, &point)) {
                        obj.Set("x", Napi::Number::New(env, point.x));
                        obj.Set("y", Napi::Number::New(env, point.y));
                    }
                    CFRelease(position);
                }
                
                result.Set(resultIndex++, obj);
            }
            
            CFRelease(role);
        }
        
        // Get children and recurse
        CFArrayRef children = NULL;
        if (AXUIElementCopyAttributeValue(element, kAXChildrenAttribute, (CFTypeRef*)&children) == kAXErrorSuccess) {
            CFIndex count = CFArrayGetCount(children);
            for (CFIndex i = 0; i < count && resultIndex < 100; i++) {  // Limit to 100 results
                AXUIElementRef child = (AXUIElementRef)CFArrayGetValueAtIndex(children, i);
                searchElement(child);
            }
            CFRelease(children);
        }
    };
    
    searchElement(app);
    CFRelease(app);
    
    return result;
}

// Press key combination
Napi::Value PressKey(const Napi::CallbackInfo& info) {
    Napi::Env env = info.Env();
    
    if (info.Length() < 1) {
        Napi::TypeError::New(env, "Expected key code").ThrowAsJavaScriptException();
        return env.Undefined();
    }
    
    int keyCode = info[0].As<Napi::Number>().Int32Value();
    CGKeyCode key = (CGKeyCode)keyCode;
    
    // Check for modifiers
    CGEventFlags flags = 0;
    if (info.Length() > 1 && info[1].IsObject()) {
        Napi::Object modifiers = info[1].As<Napi::Object>();
        
        if (modifiers.Has("command") && modifiers.Get("command").As<Napi::Boolean>().Value()) {
            flags |= kCGEventFlagMaskCommand;
        }
        if (modifiers.Has("shift") && modifiers.Get("shift").As<Napi::Boolean>().Value()) {
            flags |= kCGEventFlagMaskShift;
        }
        if (modifiers.Has("option") && modifiers.Get("option").As<Napi::Boolean>().Value()) {
            flags |= kCGEventFlagMaskAlternate;
        }
        if (modifiers.Has("control") && modifiers.Get("control").As<Napi::Boolean>().Value()) {
            flags |= kCGEventFlagMaskControl;
        }
    }
    
    CGEventRef keyDown = CGEventCreateKeyboardEvent(NULL, key, true);
    CGEventSetFlags(keyDown, flags);
    CGEventPost(kCGHIDEventTap, keyDown);
    CFRelease(keyDown);
    
    CGEventRef keyUp = CGEventCreateKeyboardEvent(NULL, key, false);
    CGEventPost(kCGHIDEventTap, keyUp);
    CFRelease(keyUp);
    
    return Napi::Boolean::New(env, true);
}

// Initialize the addon
Napi::Object Init(Napi::Env env, Napi::Object exports) {
    exports.Set("isAccessibilityEnabled", Napi::Function::New(env, IsAccessibilityEnabled));
    exports.Set("requestAccessibilityPermission", Napi::Function::New(env, RequestAccessibilityPermission));
    exports.Set("getFocusedElement", Napi::Function::New(env, GetFocusedElement));
    exports.Set("getFrontmostApp", Napi::Function::New(env, GetFrontmostApp));
    exports.Set("clickAtPoint", Napi::Function::New(env, ClickAtPoint));
    exports.Set("typeText", Napi::Function::New(env, TypeText));
    exports.Set("pressKey", Napi::Function::New(env, PressKey));
    exports.Set("getAppElement", Napi::Function::New(env, GetAppElement));
    exports.Set("getChildren", Napi::Function::New(env, GetChildren));
    exports.Set("findElementsByRole", Napi::Function::New(env, FindElementsByRole));
    
    return exports;
}

NODE_API_MODULE(accessibility, Init)
