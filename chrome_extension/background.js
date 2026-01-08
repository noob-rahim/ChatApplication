/**
 * Background Service Worker for Chat Link Finder Extension
 * Handles Firebase initialization and all Firestore/Auth operations.
 * Communicates with popup.js via Chrome message passing API.
 * 
 * This approach ensures all remote Firebase SDK imports are isolated
 * to the service worker context, keeping popup CSP clean (script-src 'self').
 */

// Firebase Web SDK will be injected via content script or bundled locally.
// NOTE: You must bundle Firebase SDK locally. See SETUP.md for bundling instructions.

// For now, we'll create a fallback that uses an iframe with relaxed CSP,
// or we can use dynamic import with proper error handling.

let firebaseApp = null;
let auth = null;
let db = null;
let currentUser = null;

/**
 * Initialize Firebase when the service worker starts.
 * Uses a dynamic approach to load Firebase SDK from local bundled files.
 */
async function initFirebase() {
  try {
    // Firebase config from your Flutter project
    const firebaseConfig = {
      apiKey: 'AIzaSyAr5LAqnPgIYCsOzySmC8rYsWtAkVZEbFc',
      authDomain: 'chat-link-messenger-app.firebaseapp.com',
      projectId: 'chat-link-messenger-app',
      storageBucket: 'chat-link-messenger-app.firebasestorage.app',
      messagingSenderId: '649975497974',
      appId: '1:649975497974:web:1c75d3813e80b730dd58d7'
    };

    // Import Firebase SDK (assumes bundled locally in firebase-sdk.js)
    // See SETUP.md for instructions on creating this bundle.
    const firebaseModule = await import('./firebase-sdk.js').catch(err => {
      console.error('Failed to load local firebase-sdk.js:', err);
      return null;
    });

    if (!firebaseModule) {
      throw new Error('Firebase SDK not found. See SETUP.md for bundling instructions.');
    }

    const { initializeApp, getAuth, getFirestore } = firebaseModule;

    firebaseApp = initializeApp(firebaseConfig);
    auth = getAuth(firebaseApp);
    db = getFirestore(firebaseApp);

    console.log('Firebase initialized in service worker');

    // Track auth state changes
    auth.onAuthStateChanged((user) => {
      currentUser = user;
      // Notify popup of auth state change
      chrome.runtime.sendMessage({
        type: 'AUTH_STATE_CHANGED',
        user: user ? { uid: user.uid, email: user.email } : null
      }).catch(() => {
        // Popup might be closed, ignore error
      });
    });

  } catch (error) {
    console.error('Firebase initialization failed:', error);
  }
}

// Initialize Firebase on service worker startup
initFirebase();

/**
 * Message listener: handles all requests from popup.js
 */
chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
  (async () => {
    try {
      switch (request.type) {
        case 'SIGN_IN':
          await handleSignIn(request.email, request.password, sendResponse);
          break;

        case 'SIGN_OUT':
          await handleSignOut(sendResponse);
          break;

        case 'GET_CURRENT_USER':
          sendResponse({ success: true, user: currentUser ? { uid: currentUser.uid, email: currentUser.email } : null });
          break;

        case 'SEARCH_USER':
          await handleSearchUser(request.query, sendResponse);
          break;

        case 'CHECK_REQUEST':
          await handleCheckRequest(request.fromId, request.toId, sendResponse);
          break;

        case 'SEND_REQUEST':
          await handleSendRequest(request.fromId, request.toId, sendResponse);
          break;

        case 'WATCH_REQUEST':
          await handleWatchRequest(request.requestId, sendResponse);
          break;

        default:
          sendResponse({ success: false, error: 'Unknown request type' });
      }
    } catch (error) {
      console.error('Message handler error:', error);
      sendResponse({ success: false, error: error.message });
    }
  })();

  // Return true to indicate async response
  return true;
});

/**
 * Sign in with email and password
 */
async function handleSignIn(email, password, sendResponse) {
  try {
    const { signInWithEmailAndPassword } = await import('./firebase-sdk.js');
    const userCred = await signInWithEmailAndPassword(auth, email, password);
    sendResponse({
      success: true,
      user: { uid: userCred.user.uid, email: userCred.user.email }
    });
  } catch (error) {
    sendResponse({ success: false, error: error.message });
  }
}

/**
 * Sign out
 */
async function handleSignOut(sendResponse) {
  try {
    const { signOut } = await import('./firebase-sdk.js');
    await signOut(auth);
    sendResponse({ success: true });
  } catch (error) {
    sendResponse({ success: false, error: error.message });
  }
}

/**
 * Search for a user by email or phone in Firestore
 */
async function handleSearchUser(query, sendResponse) {
  try {
    const { collection, query: firestoreQuery, where, getDocs } = await import('./firebase-sdk.js');
    const usersCol = collection(db, 'users');
    const isEmail = query.includes('@');
    const q = isEmail
      ? firestoreQuery(usersCol, where('email', '==', query))
      : firestoreQuery(usersCol, where('phone', '==', query));

    const snap = await getDocs(q);
    if (snap.empty) {
      sendResponse({ success: true, found: false });
    } else {
      const userData = { id: snap.docs[0].id, ...snap.docs[0].data() };
      sendResponse({ success: true, found: true, user: userData });
    }
  } catch (error) {
    sendResponse({ success: false, error: error.message });
  }
}

/**
 * Check if a chat request exists between two users
 */
async function handleCheckRequest(fromId, toId, sendResponse) {
  try {
    const { collection, query: firestoreQuery, where, getDocs } = await import('./firebase-sdk.js');
    const requestsCol = collection(db, 'chat_requests');

    const q1 = firestoreQuery(requestsCol, where('fromId', '==', fromId), where('toId', '==', toId));
    const q2 = firestoreQuery(requestsCol, where('fromId', '==', toId), where('toId', '==', fromId));

    const [snap1, snap2] = await Promise.all([getDocs(q1), getDocs(q2)]);

    if (!snap1.empty) {
      sendResponse({ success: true, exists: true, requestId: snap1.docs[0].id, request: snap1.docs[0].data() });
    } else if (!snap2.empty) {
      sendResponse({ success: true, exists: true, requestId: snap2.docs[0].id, request: snap2.docs[0].data() });
    } else {
      sendResponse({ success: true, exists: false });
    }
  } catch (error) {
    sendResponse({ success: false, error: error.message });
  }
}

/**
 * Send a new chat request
 */
async function handleSendRequest(fromId, toId, sendResponse) {
  try {
    const { collection, addDoc, serverTimestamp } = await import('./firebase-sdk.js');
    const requestsCol = collection(db, 'chat_requests');
    const docRef = await addDoc(requestsCol, {
      fromId,
      toId,
      status: 'pending',
      createdAt: serverTimestamp()
    });
    sendResponse({ success: true, requestId: docRef.id });
  } catch (error) {
    sendResponse({ success: false, error: error.message });
  }
}

/**
 * Watch a chat request for real-time updates
 * Returns request data and sets up a listener that sends updates to popup
 */
async function handleWatchRequest(requestId, sendResponse) {
  try {
    const { doc, onSnapshot } = await import('./firebase-sdk.js');
    const requestDocRef = doc(db, 'chat_requests', requestId);

    const unsubscribe = onSnapshot(requestDocRef, (snap) => {
      if (snap.exists()) {
        chrome.runtime.sendMessage({
          type: 'REQUEST_UPDATE',
          requestId,
          data: snap.data()
        }).catch(() => {
          // Popup closed
        });
      }
    }, (error) => {
      console.error('Watch error:', error);
    });

    // Keep the listener alive; popup will signal when to stop
    sendResponse({ success: true, watching: true });

    // Store unsubscribe function for cleanup if needed
    // (In a real app, you might manage these in a Map)
  } catch (error) {
    sendResponse({ success: false, error: error.message });
  }
}
