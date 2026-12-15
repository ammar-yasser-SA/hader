// Usage: node tool/cleanup_accounts.js            (list only)
//        node tool/cleanup_accounts.js --delete   (delete them)
// Lists sign-in accounts that have no users/{uid} profile: people who created
// an account themselves (sign-up must stay open for "Add employee" on the free
// plan) or employees the admin removed. The rules give them no access; this
// just keeps Authentication tidy. Uses your `firebase login` session.
const fs = require('fs'), path = require('path');
const { execSync } = require('child_process');

const PROJECT = 'attendance-f675c';
// Never touch accounts younger than 1 hour (an "Add employee" may be mid-way).
const MIN_AGE_MS = Number(process.env.MIN_AGE_MS ?? 60 * 60 * 1000);
const del = process.argv.includes('--delete');

(async () => {
  execSync('firebase projects:list', { stdio: 'ignore' }); // refreshes the token
  const token = JSON.parse(fs.readFileSync(path.join(process.env.USERPROFILE || process.env.HOME,
    '.config/configstore/firebase-tools.json'))).tokens.access_token;
  const H = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json', 'x-goog-user-project': PROJECT };
  const IT = `https://identitytoolkit.googleapis.com/v1/projects/${PROJECT}`;

  const accounts = [];
  let page = '';
  do {
    const r = await (await fetch(`${IT}/accounts:batchGet?maxResults=500${page ? `&nextPageToken=${page}` : ''}`, { headers: H })).json();
    if (r.error) throw new Error(`${r.error.code} ${r.error.message}`);
    accounts.push(...(r.users || []));
    page = r.nextPageToken || '';
  } while (page);

  const DB = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
  const profiles = new Set();
  page = '';
  do {
    const r = await (await fetch(`${DB}/users?pageSize=300${page ? `&pageToken=${page}` : ''}`, { headers: H })).json();
    if (r.error) throw new Error(`${r.error.code} ${r.error.message}`);
    for (const d of r.documents || []) profiles.add(d.name.split('/').pop());
    page = r.nextPageToken || '';
  } while (page);

  const orphans = accounts.filter((a) => !profiles.has(a.localId)
    && Date.now() - Number(a.createdAt) > MIN_AGE_MS);
  console.log(`${accounts.length} accounts, ${profiles.size} profiles, ${orphans.length} without a profile`);
  for (const a of orphans) {
    const created = new Date(Number(a.createdAt)).toISOString().slice(0, 10);
    if (!del) { console.log(`  ${a.email || a.localId}  (created ${created})`); continue; }
    const r = await fetch(`${IT}/accounts:delete`, { method: 'POST', headers: H, body: JSON.stringify({ localId: a.localId }) });
    console.log(`  ${r.ok ? 'deleted' : `FAILED ${r.status}`}  ${a.email || a.localId}`);
  }
  if (!del && orphans.length) console.log('Run again with --delete to remove them.');
})().catch((e) => { console.error(e.message); process.exit(1); });
