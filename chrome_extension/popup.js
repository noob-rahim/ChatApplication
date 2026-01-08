/**
 * Popup script for Chat Link Finder extension (Manifest V3)
 * Uses message passing to communicate with background service worker.
 * All Firebase operations are handled by the service worker.
 */

// DOM Elements
const loginForm = document.getElementById('login-form');
const loginEmail = document.getElementById('login-email');
const loginPassword = document.getElementById('login-password');
const loginBtn = document.getElementById('login-btn');
const authSection = document.getElementById('auth-section');
const authTitle = document.getElementById('auth-title');
const signedInDiv = document.getElementById('signed-in');
const userEmailSpan = document.getElementById('user-email');
const signOutBtn = document.getElementById('sign-out');

const searchSection = document.getElementById('search-section');
const searchInput = document.getElementById('search-input');
const searchBtn = document.getElementById('search-btn');
const resultDiv = document.getElementById('result');
const messageDiv = document.getElementById('message');

let currentUser = null;
let requestWatchers = {}; // Map of requestId -> unwatch function

/**
 * Helper: Send a message to the background service worker
 */
function sendMessage(message) {
  return new Promise((resolve, reject) => {
    chrome.runtime.sendMessage(message, (response) => {
      if (chrome.runtime.lastError) {
        reject(new Error(chrome.runtime.lastError.message));
      } else {
        resolve(response);
      }
    });
  });
}

// Utility: show messages
function showMessage(text, isError = false) {
  messageDiv.textContent = text;
  messageDiv.style.color = isError ? 'crimson' : '#333';
}

// Auth handling
loginForm.addEventListener('submit', async (e) => {
  e.preventDefault();
  loginBtn.disabled = true;
  try {
    const response = await sendMessage({
      type: 'SIGN_IN',
      email: loginEmail.value.trim(),
      password: loginPassword.value
    });
    if (response.success) {
      currentUser = response.user;
      showMessage('Signed in');
    } else {
      showMessage('Sign in failed: ' + (response.error || 'Unknown error'), true);
    }
  } catch (err) {
    console.error('Sign in error', err);
    showMessage('Sign in failed: ' + err.message, true);
  } finally {
    loginBtn.disabled = false;
  }
});

signOutBtn.addEventListener('click', async () => {
  try {
    const response = await sendMessage({ type: 'SIGN_OUT' });
    if (response.success) {
      currentUser = null;
      showMessage('Signed out');
    }
  } catch (err) {
    console.error('Sign out error', err);
    showMessage('Sign out failed: ' + err.message, true);
  }
});

/**
 * Initialize popup: check current auth state from service worker
 */
async function initPopup() {
  try {
    const response = await sendMessage({ type: 'GET_CURRENT_USER' });
    if (response.success && response.user) {
      currentUser = response.user;
      updateAuthUI();
    }
  } catch (err) {
    console.error('Failed to get current user', err);
  }
}

/**
 * Update UI based on auth state
 */
function updateAuthUI() {
  if (currentUser) {
    authTitle.textContent = 'Signed in';
    signedInDiv.style.display = 'block';
    userEmailSpan.textContent = currentUser.email || currentUser.uid;
    loginForm.style.display = 'none';
    searchSection.style.display = 'block';
  } else {
    authTitle.textContent = 'Sign in';
    signedInDiv.style.display = 'none';
    loginForm.style.display = 'block';
    searchSection.style.display = 'none';
  }
}

/**
 * Listen for auth state changes from service worker
 */
chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
  if (request.type === 'AUTH_STATE_CHANGED') {
    currentUser = request.user;
    updateAuthUI();
  } else if (request.type === 'REQUEST_UPDATE') {
    const { requestId, data } = request;
    updateRequestStatus(requestId, data.status);
  }
});

// Search logic: check Firestore users collection for email or phone
searchBtn.addEventListener('click', async () => {
  const q = searchInput.value.trim();
  if (!q) return showMessage('Enter email or phone', true);
  showMessage('Searching...');
  resultDiv.innerHTML = '';

  try {
    const response = await sendMessage({
      type: 'SEARCH_USER',
      query: q
    });

    if (!response.success) {
      showMessage('Search failed: ' + (response.error || 'Unknown error'), true);
      return;
    }

    if (!response.found) {
      showMessage('User not found', true);
      return;
    }

    renderUserResult(response.user);
    showMessage('User found');
  } catch (err) {
    console.error('Search error', err);
    showMessage('Search failed: ' + err.message, true);
  }
});

function renderUserResult(userData) {
  // clear previous result
  resultDiv.innerHTML = '';

  const container = document.createElement('div');
  container.className = 'user';

  const name = document.createElement('div');
  name.textContent = userData.fullName || userData.name || 'Unknown';
  name.style.fontWeight = '600';

  const email = document.createElement('div');
  email.textContent = userData.email ? `Email: ${userData.email}` : '';
  email.className = 'small';

  const phone = document.createElement('div');
  phone.textContent = userData.phone ? `Phone: ${userData.phone}` : '';
  phone.className = 'small';

  const actions = document.createElement('div');
  actions.style.marginTop = '8px';

  const sendBtn = document.createElement('button');
  sendBtn.textContent = 'Send Chat Request';

  actions.appendChild(sendBtn);

  container.appendChild(name);
  container.appendChild(email);
  container.appendChild(phone);
  container.appendChild(actions);

  resultDiv.appendChild(container);

  // check existing request status between currentUser and userData
  if (!currentUser) {
    sendBtn.disabled = true;
    const note = document.createElement('div');
    note.className = 'small';
    note.textContent = 'Sign in required to send request.';
    actions.appendChild(note);
    return;
  }

  checkOrCreateRequest(currentUser.uid, userData.id, sendBtn, container);
}

async function checkOrCreateRequest(fromId, toId, sendBtn, container) {
  // Prevent sending request to self
  if (fromId === toId) {
    sendBtn.disabled = true;
    const note = document.createElement('div');
    note.className = 'small';
    note.textContent = "This is your account.";
    container.appendChild(note);
    return;
  }

  try {
    const response = await sendMessage({
      type: 'CHECK_REQUEST',
      fromId,
      toId
    });

    if (!response.success) {
      showMessage('Error checking request: ' + (response.error || 'Unknown'), true);
      sendBtn.disabled = true;
      return;
    }

    if (response.exists) {
      // Request already exists, watch it
      bindRequestListener(response.requestId, sendBtn, response.request);
    } else {
      // No request yet, enable send button
      sendBtn.disabled = false;
      sendBtn.addEventListener('click', async () => {
        sendBtn.disabled = true;
        showMessage('Sending request...');
        try {
          const sendResponse = await sendMessage({
            type: 'SEND_REQUEST',
            fromId,
            toId
          });
          if (sendResponse.success) {
            bindRequestListener(sendResponse.requestId, sendBtn, { status: 'pending' });
            showMessage('Request sent (pending)');
          } else {
            showMessage('Failed to send request: ' + (sendResponse.error || 'Unknown'), true);
            sendBtn.disabled = false;
          }
        } catch (err) {
          console.error('Send request failed', err);
          showMessage('Failed to send request: ' + err.message, true);
          sendBtn.disabled = false;
        }
      }, { once: true });
    }
  } catch (err) {
    console.error('checkOrCreateRequest error', err);
    showMessage('Error checking requests: ' + err.message, true);
  }
}

function bindRequestListener(requestId, sendBtn, data) {
  // Show current status and watch for updates in real-time
  const status = data.status || 'pending';
  sendBtn.textContent = `Status: ${status}`;
  sendBtn.disabled = true;

  if (status === 'accepted') {
    showMessage('Request accepted — you can now chat.');
    const openChatBtn = document.createElement('button');
    openChatBtn.textContent = 'Open Chat in App';
    openChatBtn.addEventListener('click', () => {
      // Update this URL to match your web app's chat route
      const partnerId = data.toId === currentUser.uid ? data.fromId : data.toId;
      const url = `https://your-web-app-url.com/chat?partner=${partnerId}`;
      window.open(url, '_blank');
    });
    if (!document.querySelector('.open-chat')) {
      openChatBtn.className = 'open-chat';
      sendBtn.parentElement.appendChild(openChatBtn);
    }
  }

  if (status === 'rejected') {
    showMessage('Request rejected');
  }

  // Start watching for updates
  try {
    sendMessage({ type: 'WATCH_REQUEST', requestId });
  } catch (err) {
    console.error('Failed to watch request:', err);
  }
}

/**
 * Update request status when service worker notifies of changes
 */
function updateRequestStatus(requestId, newStatus) {
  const statusBtn = document.querySelector(`button[data-request-id="${requestId}"]`);
  if (statusBtn) {
    statusBtn.textContent = `Status: ${newStatus}`;
    if (newStatus === 'accepted') {
      showMessage('Request accepted!');
    } else if (newStatus === 'rejected') {
      showMessage('Request rejected');
    }
  }
}

// Initialize on popup load
document.addEventListener('DOMContentLoaded', () => {
  initPopup();
});
