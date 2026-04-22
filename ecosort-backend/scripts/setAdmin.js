#!/usr/bin/env node
/**
 * Grants or revokes the `admin: true` custom claim on a Firebase user.
 *
 * Prerequisites:
 *   1. Install firebase-admin:
 *        npm install firebase-admin
 *   2. Download a service-account JSON from Firebase Console
 *        (Project Settings -> Service accounts -> Generate new private key).
 *   3. Point GOOGLE_APPLICATION_CREDENTIALS at that file, e.g.
 *        PowerShell:
 *          $env:GOOGLE_APPLICATION_CREDENTIALS = "C:\path\to\service-account.json"
 *        Bash:
 *          export GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json
 *
 * Usage:
 *   node scripts/setAdmin.js <email> [true|false]
 *
 * Examples:
 *   node scripts/setAdmin.js owner@example.com            # grants admin
 *   node scripts/setAdmin.js owner@example.com true       # grants admin
 *   node scripts/setAdmin.js owner@example.com false      # revokes admin
 *
 * After running, the user must sign out and sign back in (or the app must
 * call getIdToken(true)) before the new claim takes effect on the client.
 */

const admin = require("firebase-admin");

function fail(message) {
  console.error(`ERROR: ${message}`);
  process.exit(1);
}

const [, , emailArg, flagArg = "true"] = process.argv;

if (!emailArg) {
  fail(
    "Missing email. Usage: node scripts/setAdmin.js <email> [true|false]"
  );
}

const shouldGrant = String(flagArg).toLowerCase() !== "false";

if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  fail(
    "GOOGLE_APPLICATION_CREDENTIALS is not set. Point it at your " +
      "Firebase service-account JSON before running this script."
  );
}

admin.initializeApp({
  credential: admin.credential.applicationDefault(),
});

(async () => {
  try {
    const user = await admin.auth().getUserByEmail(emailArg);

    const existingClaims = user.customClaims || {};
    const nextClaims = { ...existingClaims };
    if (shouldGrant) {
      nextClaims.admin = true;
    } else {
      delete nextClaims.admin;
    }

    await admin.auth().setCustomUserClaims(user.uid, nextClaims);

    const verb = shouldGrant ? "granted" : "revoked";
    console.log(
      `Admin role ${verb} for ${user.email} (uid=${user.uid}).\n` +
        "The user must sign out and sign back in (or the app must call " +
        "user.getIdToken(true)) for the change to propagate."
    );
    process.exit(0);
  } catch (error) {
    fail(error.message || String(error));
  }
})();
