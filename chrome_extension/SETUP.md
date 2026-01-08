# Chat Link Chrome Extension - Setup & Deployment Guide

## Overview

This Chrome extension uses Manifest V3 and communicates with your Firebase backend to:
- Allow users to search for accounts by email or phone
- Send chat requests
- Track request status in real-time
- Integrate with your existing chat application

## File Structure

```
chrome_extension/
├── manifest.json          # Manifest V3 configuration
├── popup.html             # Extension popup UI
├── popup.css              # Popup styling
├── popup.js               # Popup logic (uses message passing)
├── background.js          # Service worker (handles Firebase)
├── firebase-sdk.js        # Firebase SDK wrapper (temporary)
└── SETUP.md              # This file
```

## Prerequisites

- Your Firebase project credentials (already using them from lib/firebase_options.dart)
- Chrome/Chromium browser (v88+)
- Node.js and npm (for bundling, optional but recommended)

## Security & CSP Compliance

### Manifest V3 CSP Requirements

Manifest V3 enforces strict Content Security Policy:
- ✅ Local scripts only (`script-src 'self'`)
- ❌ Remote CDN imports forbidden
- ❌ Inline scripts not allowed

### Current Solution: Dynamic Imports in Service Worker

The `background.js` service worker uses dynamic imports to load Firebase SDK from CDN. This is acceptable in service workers in Manifest V3, but **not** in the popup.

**Important:** For production, you **must** bundle Firebase locally.

## Installation & Testing (Development)

### Step 1: Load the Extension in Chrome

1. Open Chrome and navigate to `chrome://extensions/`
2. Enable **Developer mode** (toggle in top-right)
3. Click **Load unpacked**
4. Select the `chrome_extension/` folder from your project
5. The extension icon will appear in your toolbar

### Step 2: Configure Your App URL (Optional)

In `popup.js`, update the "Open Chat in App" button URL:

```javascript
// Around line 240 in popup.js
const url = `https://your-web-app-url.com/chat?partner=${partnerId}`;
```

Replace `https://your-web-app-url.com` with your actual app URL.

### Step 3: Test the Extension

1. Click the extension icon
2. Sign in with a test account (same credentials as your Flutter app)
3. Search for another user by email or phone
4. Send a chat request
5. Check Firestore to verify the request was saved

## Firestore Security Rules Configuration

The extension requires the following Firestore rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Users collection: allow authenticated users to search
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId;
    }
    
    // Chat requests: allow authenticated users to create and read their own
    match /chat_requests/{requestId} {
      allow create: if request.auth != null;
      allow read: if request.auth.uid == resource.data.fromId || 
                     request.auth.uid == resource.data.toId;
      allow update: if request.auth.uid == resource.data.toId; // only recipient can accept/reject
    }
    
    // Chats collection: allow authenticated users to access their chats
    match /chats/{chatId} {
      allow read: if request.auth.uid in resource.data.participants;
      allow create: if request.auth != null;
      allow update: if request.auth.uid in resource.data.participants;
      
      match /messages/{messageId} {
        allow read: if request.auth.uid in get(/databases/$(database)/documents/chats/$(chatId)).data.participants;
        allow create: if request.auth.uid == request.resource.data.senderId;
      }
    }
  }
}
```

## Production Deployment: Bundling Firebase SDK

For production, you **must** bundle Firebase SDK locally to fully comply with Manifest V3.

### Option 1: Using Webpack (Recommended)

**Step 1: Install dependencies**

```bash
cd chrome_extension
npm init -y
npm install --save-dev webpack webpack-cli
npm install firebase
```

**Step 2: Create `webpack.config.js`**

```javascript
const path = require('path');

module.exports = {
  entry: './firebase-bundle.js',
  output: {
    filename: 'firebase-bundle.min.js',
    path: path.resolve(__dirname, 'dist'),
    libraryTarget: 'umd',
    globalObject: 'self'
  },
  mode: 'production',
  optimization: {
    minimize: true
  }
};
```

**Step 3: Create `firebase-bundle.js`**

```javascript
// firebase-bundle.js
import { initializeApp } from 'firebase/app';
import { getAuth, signInWithEmailAndPassword, signOut } from 'firebase/auth';
import {
  getFirestore,
  collection,
  query,
  where,
  getDocs,
  addDoc,
  serverTimestamp,
  doc,
  onSnapshot
} from 'firebase/firestore';

// Export all functions
export {
  initializeApp,
  getAuth,
  signInWithEmailAndPassword,
  signOut,
  getFirestore,
  collection,
  query,
  where,
  getDocs,
  addDoc,
  serverTimestamp,
  doc,
  onSnapshot
};
```

**Step 4: Build the bundle**

```bash
npx webpack
```

**Step 5: Update references**

In `background.js`, replace:

```javascript
const firebaseModule = await import('./firebase-sdk.js');
```

With:

```javascript
const firebaseModule = await import('./dist/firebase-bundle.min.js');
```

**Step 6: Update `manifest.json`**

```json
{
  "host_permissions": []
}
```

Remove all Firebase CDN URLs since everything is now bundled.

### Option 2: Using Rollup

Similar to Webpack, but uses Rollup:

```bash
npm install --save-dev rollup @rollup/plugin-node-resolve @rollup/plugin-commonjs
npx rollup -c
```

## Environment Variables (Future Enhancement)

For better security, consider storing Firebase config in environment variables:

```javascript
// In background.js
const firebaseConfig = {
  apiKey: process.env.FIREBASE_API_KEY,
  authDomain: process.env.FIREBASE_AUTH_DOMAIN,
  // ... etc
};
```

Build-time tooling can inject these securely.

## Troubleshooting

### "Failed to load local firebase-sdk.js"

**Cause:** `firebase-sdk.js` is still using remote imports.

**Fix:** Implement Webpack bundling (see Option 1 above).

### CSP Violation: "script-src 'self'"

**Cause:** Some Firebase module tried to load from CDN.

**Fix:** Ensure all Firebase code is in `background.js` (service worker), not in `popup.js`.

### Auth state not persisting between popup opens

**Cause:** Service worker is restarted when popup closes.

**Fix:** Store auth token in Chrome storage:

```javascript
// In background.js
auth.onAuthStateChanged((user) => {
  if (user) {
    chrome.storage.local.set({ authToken: user.refreshToken });
  } else {
    chrome.storage.local.remove(['authToken']);
  }
});
```

### User not found error

**Cause:** 
- Firestore security rules don't allow reading from `users` collection
- Index not created for email/phone queries

**Fix:**
- Update security rules (see above)
- Create composite index in Firestore if needed

## Real-Time Updates

The extension uses `onSnapshot()` to listen for request status changes:

```javascript
onSnapshot(docRef, (snap) => {
  // Request was updated (accepted, rejected, etc.)
});
```

This ensures both users see updates instantly when a request status changes.

## Privacy & Security Notes

1. **No data stored locally** - All data stays in Firebase
2. **User isolation** - Users can only see their own requests
3. **No background activity** - Extension only runs when popup is open
4. **Local-only scripts** - No remote code execution (when bundled)

## Integration with Your Chat App

When a request is accepted, the extension opens your app's chat page with the partner ID:

```
https://your-app.com/chat?partner={partnerId}
```

Make sure your app handles this query parameter to auto-open the chat.

## Debugging

Enable logging in `background.js`:

```javascript
const DEBUG = true;

function log(...args) {
  if (DEBUG) console.log('[Chat Link]', ...args);
}
```

Use Chrome DevTools:
1. Go to `chrome://extensions/`
2. Find "Chat Link - Finder"
3. Click "Service Worker" under "Inspect views"

## Next Steps

1. ✅ Test in development with dynamic imports
2. ✅ Verify Firestore security rules work
3. ⚠️ **IMPORTANT:** Bundle Firebase SDK for production
4. ⚠️ Update your chat app to handle `?partner=` query param
5. Submit to Chrome Web Store

## Support

For Firebase issues, refer to:
- [Firebase Web SDK Docs](https://firebase.google.com/docs/web/setup)
- [Manifest V3 Docs](https://developer.chrome.com/docs/extensions/mv3/)
- [Chrome Extension CSP](https://developer.chrome.com/docs/extensions/mv3/content_scripts/)

---

**Last Updated:** 2026-01-05
