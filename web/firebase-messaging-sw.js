importScripts('https://www.gstatic.com/firebasejs/9.0.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.0.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: "AIzaSyDv9GjENm2B09dEt0A-UzSxMfyOnc2MaeE",
  authDomain: "focusmate-1ad71.firebaseapp.com",
  projectId: "focusmate-1ad71",
  storageBucket: "focusmate-1ad71.firebasestorage.app",
  messagingSenderId: "1020543671156",
  appId: "1:1020543671156:web:24652af8b955daf8986a21",
});

const messaging = firebase.messaging();

// Handle background messages
messaging.onBackgroundMessage((payload) => {
  console.log('Background message received:', payload);
  
  const notificationTitle = payload.notification.title || 'FocusMate Reminder';
  const notificationOptions = {
    body: payload.notification.body || '',
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
  };

  return self.registration.showNotification(notificationTitle, notificationOptions);
});
