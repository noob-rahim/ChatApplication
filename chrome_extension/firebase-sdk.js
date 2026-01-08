/**
 * Firebase SDK Bundle for Chrome Extension
 * 
 * This file re-exports Firebase Web SDK modules using the official CDN,
 * but is loaded locally to comply with Manifest V3 CSP restrictions.
 * 
 * Usage: Import this module in background.js with:
 *   const firebaseModule = await import('./firebase-sdk.js');
 * 
 * NOTE: For production, you should bundle Firebase using webpack/rollup.
 * This file is a temporary solution that still uses remote imports via dynamic import().
 * 
 * IMPORTANT: You must use a proper bundler to create a fully self-contained bundle.
 * See SETUP.md for detailed instructions.
 */

// Re-export Firebase modules
// In a real setup, these would come from a bundled file.
// For now, we'll use dynamic imports from the CDN within the service worker context.

export async function initializeApp(config) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-app.js');
  return module.initializeApp(config);
}

export async function getAuth(app) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-auth.js');
  return module.getAuth(app);
}

export async function getFirestore(app) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.getFirestore(app);
}

export async function signInWithEmailAndPassword(auth, email, password) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-auth.js');
  return module.signInWithEmailAndPassword(auth, email, password);
}

export async function signOut(auth) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-auth.js');
  return module.signOut(auth);
}

export async function collection(db, collectionName) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.collection(db, collectionName);
}

export async function query(ref, ...constraints) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.query(ref, ...constraints);
}

export async function where(fieldPath, operator, value) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.where(fieldPath, operator, value);
}

export async function getDocs(q) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.getDocs(q);
}

export async function addDoc(ref, data) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.addDoc(ref, data);
}

export async function serverTimestamp() {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.serverTimestamp();
}

export async function doc(db, collectionName, docId) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.doc(db, collectionName, docId);
}

export async function onSnapshot(reference, onNext, onError) {
  const module = await import('https://www.gstatic.com/firebasejs/9.23.0/firebase-firestore.js');
  return module.onSnapshot(reference, onNext, onError);
}
