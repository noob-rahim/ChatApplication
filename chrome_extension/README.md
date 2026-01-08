# Chat Link Finder - Chrome Extension

A Manifest V3 Chrome extension that lets users search for Chat Link accounts and send chat requests directly from the browser.

## Quick Start (Development)

### 1. Load Extension in Chrome

```bash
1. Open chrome://extensions/
2. Enable "Developer mode" (top-right toggle)
3. Click "Load unpacked"
4. Select this chrome_extension/ folder
```

The extension will appear in your Chrome toolbar.

### 2. Test It

- Click the extension icon
- Sign in with your Firebase account
- Search for a user by email or phone
- Send a chat request
- Check Firestore for the saved request

## Files Overview

| File | Purpose |
|------|---------|
| `manifest.json` | Extension configuration (Manifest V3 compliant) |
| `popup.html` | Extension popup UI |
| `popup.css` | Styling |
| `popup.js` | Popup logic (uses message passing) |
| `background.js` | Service worker (Firebase operations) |
| `firebase-sdk.js` | Firebase SDK wrapper (temporary) |
| `firebase-bundle.js` | Entry point for webpack bundling |
| `webpack.config.js` | Webpack build config |
| `SETUP.md` | Detailed setup & deployment guide |

## Key Features

✅ Sign in with email/password
✅ Search users by email or phone
✅ Send chat requests
✅ Real-time request status updates
✅ Manifest V3 CSP compliant (when bundled)
✅ Uses your existing Firebase backend
✅ No changes to main app

## Security

- **CSP Compliant**: Uses only local scripts (`script-src 'self'`)
- **Message Passing**: Popup communicates with service worker via Chrome API
- **Firebase Rules**: Secured by Firestore security rules
- **No Background Activity**: Extension only runs when popup is open

## Production Deployment

⚠️ **Important:** Before publishing, you **must** bundle Firebase SDK locally.

```bash
cd chrome_extension
npm install
npm run build
```

See `SETUP.md` for detailed bundling instructions.

## Architecture

```
popup.html/js → Message Passing → background.js → Firebase
                   (Chrome API)       (Service Worker)
```

The popup sends messages to the service worker, which handles all Firebase operations. This keeps the popup CSP clean while allowing Firebase to work in the service worker context.

## Configuration

### Firebase Config

Uses the same Firebase config from your Flutter app:
- Project ID: `chat-link-messenger-app`
- Config source: `lib/firebase_options.dart`

### Chat App URL

Update in `popup.js` (line ~240):

```javascript
const url = `https://your-app-url.com/chat?partner=${partnerId}`;
```

### Firestore Collections

The extension uses:
- `users` - For searching accounts
- `chat_requests` - For storing requests (status: pending/accepted/rejected)
- `chats` - For existing chats (opened via "Open Chat" button)

## Troubleshooting

### CSP Violation Error
- **Cause**: Remote scripts in popup
- **Fix**: All Firebase code must be in `background.js`

### "User not found"
- **Cause**: Firestore rules don't allow reads
- **Fix**: Update security rules (see SETUP.md)

### Service Worker not responding
- **Cause**: Syntax error in background.js
- **Fix**: Open `chrome://extensions/` → Service Worker → Check console

## Debugging

1. Open `chrome://extensions/`
2. Find "Chat Link - Finder"
3. Under "Inspect views", click **Service Worker**
4. Console will show `[Chat Link]` logs

## Next Steps

1. ✅ Test in dev mode
2. ✅ Configure Firestore security rules
3. ⚠️ Run `npm run build` for production
4. ⚠️ Update your app to handle `?partner=` query param
5. Submit to Chrome Web Store

## Links

- [Manifest V3 Guide](https://developer.chrome.com/docs/extensions/mv3/)
- [Firebase Web SDK](https://firebase.google.com/docs/web)
- [Setup & Deployment](./SETUP.md)

---

**Version**: 1.0.0
**Manifest**: V3
**Firebase SDK**: 9.23.0
