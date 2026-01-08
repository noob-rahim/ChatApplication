/**
 * Firebase SDK Bundle Entry Point
 * 
 * This file imports all necessary Firebase modules and exports them.
 * Use with webpack to bundle into a single file for the service worker.
 * 
 * Usage:
 *   npx webpack
 * 
 * Output: dist/firebase-bundle.min.js
 */

// Import Firebase modules
import { initializeApp } from 'firebase/app';
import {
  getAuth,
  signInWithEmailAndPassword,
  signOut,
  onAuthStateChanged
} from 'firebase/auth';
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

// Export all functions for use in background.js
export {
  initializeApp,
  getAuth,
  signInWithEmailAndPassword,
  signOut,
  onAuthStateChanged,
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
