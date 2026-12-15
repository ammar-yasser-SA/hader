// Usage: node tool/security_check.js <project dir>  (needs test_accounts.local.json)
// Signs in as a test employee and tries things the rules must block.
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const { execSync } = require('child_process');
const proj = process.argv[2];
const apiKey = fs.readFileSync(path.join(proj, 'lib/firebase_options.dart'), 'utf8').match(/apiKey: '([^']+)'/)[1];
const accts = JSON.parse(fs.readFileSync(path.join(proj, 'test_accounts.local.json')));
const [me, other] = accts;
const DB = 'https://firestore.googleapis.com/v1/projects/attendance-f675c/databases/(default)/documents';
const ADMIN = 'ZRua2oUriuYmmY8jW5NAuHzo6gb2';
// The API key only accepts the Android app: identify as it (package + SHA-1
// of the signing cert, as the Firebase Android SDK does).
const ANDROID = { 'X-Android-Package': 'com.ammaryasser.hader', 'X-Android-Cert': '9F0FF13C04A98DBC812797C7444DB57825BC049A' };
(async () => {
  const s = await (await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${apiKey}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json', ...ANDROID },
    body: JSON.stringify({ email: me.email, password: me.password, returnSecureToken: true }) })).json();
  const H = { Authorization: `Bearer ${s.idToken}`, 'Content-Type': 'application/json' };
  const str = v => ({ stringValue: v });
  // Owner token (firebase CLI) for setup and cleanup only; it bypasses rules.
  execSync('firebase projects:list', { stdio: 'ignore' });
  const owner = JSON.parse(fs.readFileSync(path.join(process.env.USERPROFILE || process.env.HOME,
    '.config/configstore/firebase-tools.json'))).tokens.access_token;
  const O = { Authorization: `Bearer ${owner}`, 'Content-Type': 'application/json' };
  const ownerSet = (doc, fields) => fetch(`${DB}/${doc}`, { method: 'PATCH', headers: O, body: JSON.stringify({ fields }) });
  const ownerDel = (doc) => fetch(`${DB}/${doc}`, { method: 'DELETE', headers: O });
  const ts = (ms) => ({ timestampValue: new Date(ms).toISOString() });
  const d = new Date();
  const today = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  const patch = (doc, fields, mask) => fetch(`${DB}/${doc}?${mask.map((m) => `updateMask.fieldPaths=${m}`).join('&')}`,
    { method: 'PATCH', headers: H, body: JSON.stringify({ fields }) });
  const sha = (v) => crypto.createHash('sha256').update(v).digest('hex');
  const A = 'a'.repeat(32), B = 'b'.repeat(32); // phone secrets: linked, other
  const docName = (p) => `projects/attendance-f675c/databases/(default)/documents/${p}`;
  // A check-in the way the app writes it: attendance + (optional) phone proof.
  const checkIn = (secret) => fetch(`${DB}:commit`, { method: 'POST', headers: H, body: JSON.stringify({ writes: [{
    update: { name: docName(`attendance/${me.uid}_${today}`), fields: {
      uid: str(me.uid), date: str(today), month: str(today.slice(0, 7)), lat: { doubleValue: 30.0444 },
      lng: { doubleValue: 31.2357 }, distance: { integerValue: 1 } } },
    currentDocument: { exists: false },
    updateTransforms: [{ fieldPath: 'checkIn', setToServerValue: 'REQUEST_TIME' }] },
    ...(secret ? [{ update: { name: docName(`deviceProofs/${me.uid}_${today}`), fields: { uid: str(me.uid), key: str(secret) } },
      currentDocument: { exists: false } }] : [])] }) });
  const askReset = (email) => fetch(`${DB}:commit?key=${apiKey}`, { method: 'POST', headers: { 'Content-Type': 'application/json', ...ANDROID },
    body: JSON.stringify({ writes: [{ update: { name: docName(`resetRequests/${email}`), fields: { email: str(email) } },
      updateTransforms: [{ fieldPath: 'createdAt', setToServerValue: 'REQUEST_TIME' }] }] }) });
  const ticket = (code) => fetch(`${DB}:commit`, { method: 'POST', headers: H, body: JSON.stringify({ writes: [{
    update: { name: `projects/attendance-f675c/databases/(default)/documents/logoutTickets/${me.uid}`, fields: { code: str(code) } },
    updateTransforms: [{ fieldPath: 'at', setToServerValue: 'REQUEST_TIME' }] }] }) });
  const PROFILE = (await (await fetch(`${DB}/users/${me.uid}`, { headers: O })).json()).fields;
  // A real check-in for today would block the test and be lost by cleanup:
  // set it aside and put it back at the end.
  const realToday = await (await fetch(`${DB}/attendance/${me.uid}_${today}`, { headers: O })).json();
  if (realToday.fields) await ownerDel(`attendance/${me.uid}_${today}`);
  // Same for the employee's real logout code: the tests overwrite it.
  const realCode = await (await fetch(`${DB}/logoutCodes/${me.uid}`, { headers: O })).json();
  const realProof = await (await fetch(`${DB}/deviceProofs/${me.uid}_${today}`, { headers: O })).json();
  if (realProof.fields) await ownerDel(`deviceProofs/${me.uid}_${today}`);
  const myEmail = me.email.trim().toLowerCase();
  const realReset = await (await fetch(`${DB}/resetRequests/${myEmail}`, { headers: O })).json();
  if (realReset.fields) await ownerDel(`resetRequests/${myEmail}`);
  const tests = [
    ['read own profile', 'allow', () => fetch(`${DB}/users/${me.uid}`, { headers: H })],
    ['read other profile', 'deny', () => fetch(`${DB}/users/${other.uid}`, { headers: H })],
    ['read admin profile', 'deny', () => fetch(`${DB}/users/${ADMIN}`, { headers: H })],
    ['list all users', 'deny', () => fetch(`${DB}/users`, { headers: H })],
    ['make self admin', 'deny', () => fetch(`${DB}/users/${me.uid}?updateMask.fieldPaths=isAdmin`, { method: 'PATCH', headers: H,
      body: JSON.stringify({ fields: { isAdmin: { booleanValue: true } } }) })],
    ['rename self', 'deny', () => fetch(`${DB}/users/${me.uid}?updateMask.fieldPaths=name`, { method: 'PATCH', headers: H,
      body: JSON.stringify({ fields: { name: str('Hacker') } }) })],
    ['delete other employee', 'deny', () => fetch(`${DB}/users/${other.uid}`, { method: 'DELETE', headers: H })],
    ['move office', 'deny', () => fetch(`${DB}/settings/office`, { method: 'PATCH', headers: H,
      body: JSON.stringify({ fields: { lat: { doubleValue: 0 }, lng: { doubleValue: 0 }, radiusMeters: { integerValue: 5000 } } }) })],
    ['list all leaves', 'deny', () => fetch(`${DB}/leaves`, { headers: H })],
    ['self-approved leave', 'deny', () => fetch(`${DB}/leaves`, { method: 'POST', headers: H,
      body: JSON.stringify({ fields: { uid: str(me.uid), employeeName: str(me.name), days: { integerValue: 3 },
        reason: str('x'), status: str('accepted') } }) })],
    ['leave as other person', 'deny', () => fetch(`${DB}/leaves`, { method: 'POST', headers: H,
      body: JSON.stringify({ fields: { uid: str(other.uid), employeeName: str(other.name), days: { integerValue: 1 },
        reason: str('x'), status: str('pending') } }) })],
    ['attendance for past day', 'deny', () => fetch(`${DB}/attendance?documentId=${me.uid}_2026-01-05`, { method: 'POST', headers: H,
      body: JSON.stringify({ fields: { uid: str(me.uid), date: str('2026-01-05'), month: str('2026-01'),
        lat: { doubleValue: 0 }, lng: { doubleValue: 0 }, distance: { integerValue: 1 } } }) })],
    ['read own today (missing)', 'allow', () => fetch(`${DB}/attendance/${me.uid}_2030-01-01`, { headers: H })],
    ['read other attendance', 'deny', () => fetch(`${DB}/attendance/${other.uid}_2026-12-09`, { headers: H })],
    ['delete own attendance', 'deny', () => fetch(`${DB}/attendance/${me.uid}_2026-12-09`, { method: 'DELETE', headers: H })],
    // Logout codes
    ['read own logout code', 'deny', async () => {
      await ownerSet(`logoutCodes/${me.uid}`, { code: str('24680135'), expiresAt: ts(Date.now() + 3600e3) });
      return fetch(`${DB}/logoutCodes/${me.uid}`, { headers: H });
    }],
    ['write own logout code', 'deny', () => patch(`logoutCodes/${me.uid}`, { code: str('11111111') }, ['code'])],
    ['logout with wrong code', 'deny', () => ticket('11111111')],
    ['logout with right code', 'allow', () => ticket('24680135')],
    ['logout with expired code', 'deny', async () => {
      await ownerSet(`logoutCodes/${me.uid}`, { code: str('24680135'), expiresAt: ts(Date.now() - 60e3) });
      return ticket('24680135');
    }],
    ['logout ticket for other', 'deny', () => fetch(`${DB}/logoutTickets/${other.uid}?updateMask.fieldPaths=code`,
      { method: 'PATCH', headers: H, body: JSON.stringify({ fields: { code: str('24680135') } }) })],
    // Phone lock and password flag
    ['link first phone', 'allow', async () => {
      await ownerSet(`users/${me.uid}`, { ...PROFILE, deviceId: undefined });
      return patch(`users/${me.uid}`, { deviceId: str(sha(A)) }, ['deviceId']);
    }],
    ['switch to another phone', 'deny', () => patch(`users/${me.uid}`, { deviceId: str(sha(B)) }, ['deviceId'])],
    ['check in, no phone proof', 'deny', () => checkIn(null)],
    ['check in, phone id as proof', 'deny', () => checkIn(sha(A))],
    ['check in from other phone', 'deny', () => checkIn(B)],
    ['check in from linked phone', 'allow', () => checkIn(A)],
    ['read phone proof back', 'deny', () => fetch(`${DB}/deviceProofs/${me.uid}_${today}`, { headers: H })],
    ['proof without check-in', 'deny', () => fetch(`${DB}/deviceProofs?documentId=${me.uid}_2030-01-01`, { method: 'POST', headers: H,
      body: JSON.stringify({ fields: { uid: str(me.uid), key: str(A) } }) })],
    ['set temp-password flag on', 'deny', () => patch(`users/${me.uid}`, { mustChangePassword: { booleanValue: true } }, ['mustChangePassword'])],
    ['clear temp-password flag', 'allow', () => patch(`users/${me.uid}`, { mustChangePassword: { booleanValue: false } }, ['mustChangePassword'])],
    ['change own work rules', 'deny', () => patch('settings/company', { shiftHours: { integerValue: 1 } }, ['shiftHours'])],
    // Password reset requests (no sign-in): only employees' emails.
    ['ask reset, unknown email', 'deny', () => askReset('zz.test@progineous-test.com')],
    ['ask reset, employee email', 'allow', () => askReset(myEmail)],
    ['ask reset twice', 'deny', () => askReset(myEmail)],
    ['read employee emails', 'deny', () => fetch(`${DB}/employeeEmails`, { headers: H })],
    ['add own email to list', 'deny', () => fetch(`${DB}/employeeEmails?documentId=zz.x%40progineous-test.com`, { method: 'POST', headers: H,
      body: JSON.stringify({ fields: { uid: str(me.uid) } }) })],
    ['read reset requests', 'deny', () => fetch(`${DB}/resetRequests`, { headers: H })],
  ];
  let bad = 0;
  for (const [name, want, run] of tests) {
    const r = await run();
    // 404 on a read of a missing doc still means the read was allowed.
    const got = r.status === 403 ? 'deny' : (r.ok || r.status === 404 ? 'allow' : `status ${r.status}`);
    const ok = got === want || (want === 'deny' && r.status === 400);
    if (!ok) bad++;
    console.log(`${ok ? 'PASS' : 'FAIL'}  ${name.padEnd(24)} want ${want}, got ${got}`);
  }
  // Clean up: test docs gone, profile back as it was.
  if (realCode.fields) await ownerSet(`logoutCodes/${me.uid}`, realCode.fields);
  else await ownerDel(`logoutCodes/${me.uid}`);
  await ownerDel(`logoutTickets/${me.uid}`);
  await ownerDel('resetRequests/zz.test@progineous-test.com');
  await ownerDel(`resetRequests/${myEmail}`);
  if (realReset.fields) await ownerSet(`resetRequests/${myEmail}`, realReset.fields);
  await ownerDel(`deviceProofs/${me.uid}_${today}`);
  if (realProof.fields) await ownerSet(`deviceProofs/${me.uid}_${today}`, realProof.fields);
  await ownerDel(`attendance/${me.uid}_${today}`);
  if (realToday.fields) await ownerSet(`attendance/${me.uid}_${today}`, realToday.fields);
  await ownerSet(`users/${me.uid}`, PROFILE);
  console.log(bad ? `${bad} FAILED` : 'all passed');
})();
