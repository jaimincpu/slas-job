const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

exports.sendNotification = functions.firestore
    .document('post/{postId}')
    .onCreate(async (snap) => {
      const postData = snap.data() || {};
      const usersSnapshot = await admin.firestore().collection('users').get();

      const tokens = [];
      usersSnapshot.forEach((doc) => {
        const token = doc.data().fcmToken;
        if (typeof token === 'string' && token.trim().length > 0) {
          tokens.push(token.trim());
        }
      });

      if (tokens.length === 0) {
        console.log('No FCM tokens registered; skipping notification.');
        return null;
      }

      const title = postData.companyName || 'New Job Opening';
      const body =
          postData.companyDescription || 'Tap to view the latest opportunity.';

      // FCM sendEachForMulticast supports up to 500 tokens per batch.
      const chunkSize = 500;
      let successCount = 0;
      let failureCount = 0;

      for (let i = 0; i < tokens.length; i += chunkSize) {
        const chunk = tokens.slice(i, i + chunkSize);
        const response = await admin.messaging().sendEachForMulticast({
          tokens: chunk,
          notification: {title, body},
        });
        successCount += response.successCount;
        failureCount += response.failureCount;
      }

      console.log(
          `Notifications sent: ${successCount} succeeded, ${failureCount} failed.`,
      );
      return null;
    });
