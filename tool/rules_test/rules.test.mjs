// Checks the sign-in and registration payloads against firestore.rules.
// Run: tool/rules_test/run.sh
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { readFileSync } from 'node:fs';
import { setDoc, getDoc, doc } from 'firebase/firestore';

const docs = JSON.parse(readFileSync('/tmp/payloads.json', 'utf8')).docs;
const env = await initializeTestEnvironment({
  projectId: 'san3a-rules',
  firestore: { rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8189 },
});
let bad = 0;
async function check(name, p) { try { await p; console.log('ok  ', name); } catch (e) { bad++; console.log('FAIL', name, e.message.split('\n')[0]); } }

const users = Object.entries(docs).filter(([k]) => k.startsWith('users/'));
const userUid = users.find(([, v]) => v.role === 'user')[0].split('/')[1];
const craftUid = users.find(([, v]) => v.role === 'craftsman')[0].split('/')[1];
const u = env.authenticatedContext(userUid).firestore();
const c = env.authenticatedContext(craftUid).firestore();
const k = (p) => doc(u, p);

await check('new user: read own missing users doc', assertSucceeds(getDoc(doc(u, 'users/' + userUid))));
await check('new user: create users doc', assertSucceeds(setDoc(doc(u, 'users/' + userUid), docs['users/' + userUid])));
await check('config/app first-launch seed', assertSucceeds(setDoc(doc(u, 'config/app'), docs['config/app'], { merge: true })));
await check('config/app read', assertSucceeds(getDoc(doc(u, 'config/app'))));
await check('craftsman: create users doc', assertSucceeds(setDoc(doc(c, 'users/' + craftUid), docs['users/' + craftUid])));
await check('craftsman: create craftsmen doc (pending)', assertSucceeds(setDoc(doc(c, 'craftsmen/' + craftUid), docs['craftsmen/' + craftUid], { merge: true })));
await check('user cannot create admin role', assertFails(setDoc(doc(env.authenticatedContext('x').firestore(), 'users/x'), { role: 'admin', phone: '1', createdAt: 1 })));
await env.cleanup();
process.exit(bad ? 1 : 0);
