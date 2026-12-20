// Shows event reminders while the site is closed. The values are the public
// web configuration of the Firebase project.
importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyDHfxs_b9lO0EEuLGhZ0l_DqhtyDGgZTvs',
  appId: '1:1025032994035:web:c45bf41a6d5c5addde4b86',
  messagingSenderId: '1025032994035',
  projectId: 'chatmat-42788',
  authDomain: 'chatmat-42788.firebaseapp.com',
  storageBucket: 'chatmat-42788.firebasestorage.app',
});

// A message with a `notification` part is shown by the browser itself.
firebase.messaging();
