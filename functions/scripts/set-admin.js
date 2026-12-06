
const admin = require('firebase-admin');
const crypto = require('node:crypto');
const databaseURL =
  process.env.DATABASE_URL ||
  'https://shopora-e20d7-default-rtdb.firebaseio.com';

const args = process.argv.slice(2);
const generatePassword = args.includes('--generate-password');
const positionalArgs = args.filter((arg) => arg !== '--generate-password');
const [email, suppliedPassword] = positionalArgs;
if (!email) {
  console.error(
    'Usage: node scripts/set-admin.js <email> [password] [--generate-password]',
  );
  process.exit(1);
}
admin.initializeApp({ databaseURL });

(async () => {
  let user;
  let generatedPassword;
  try {
    user = await admin.auth().getUserByEmail(email);
    console.log('Found existing user', user.uid);
    if (generatePassword) {
      generatedPassword = crypto.randomBytes(24).toString('base64url');
      user = await admin.auth().updateUser(user.uid, {
        password: generatedPassword,
      });
    }
  } catch (e) {
    if (e.code !== 'auth/user-not-found') throw e;
    const password = generatePassword
      ? (generatedPassword = crypto.randomBytes(24).toString('base64url'))
      : suppliedPassword;
    if (!password || password.length < 8) {
      throw new Error(
        'User does not exist: provide a password (min 8 characters) or use --generate-password.',
      );
    }
    user = await admin.auth().createUser({
      email,
      password,
      emailVerified: true,
      displayName: 'Shopora Admin',
    });
    console.log('Created user', user.uid);
  }

  if (!user.emailVerified) await admin.auth().updateUser(user.uid, { emailVerified: true });
  await admin.auth().setCustomUserClaims(user.uid, { ...(user.customClaims || {}), admin: true });

  const db = admin.database();
  const profile = await db.ref(`users/${user.uid}`).once('value');
  const updates = { [`admins/${user.uid}`]: true };
  if (!profile.exists()) {
    Object.assign(updates, {
      [`users/${user.uid}`]: {
        uid: user.uid, name: user.displayName || 'Shopora Admin', email,
        phone: '', address: '', profileImage: '',
        role: 'admin', accountStatus: 'active',
        createdAt: Date.now(), updatedAt: Date.now(),
      },
    });
  } else {
    updates[`users/${user.uid}/role`] = 'admin';
  }
  await db.ref().update(updates);

  console.log(`\n✔ ${email} is now an admin. Sign out and sign in again in the app to receive the new claim.`);
  if (generatedPassword) {
    console.log(`Generated password (shown once): ${generatedPassword}`);
    console.log('Save it in a password manager. It is not stored in Realtime Database or this project.');
  }
  process.exit(0);
})().catch((e) => {
  console.error('Failed:', e.message);
  process.exit(1);
});
