// Checks firestore.rules against a local Firestore emulator.
import { test, before, after } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, deleteDoc, collection, getDocs } from 'firebase/firestore';

let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-bravetalk', firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
after(() => env.cleanup());

const own = (db) => doc(db, 'users/alice/vivas/1');

test('a user can write, read, list and delete own data', async () => {
  const db = env.authenticatedContext('alice').firestore();
  await assertSucceeds(setDoc(own(db), { data: 'x' }));
  await assertSucceeds(getDoc(own(db)));
  await assertSucceeds(getDocs(collection(db, 'users/alice/vivas')));
  await assertSucceeds(deleteDoc(own(db)));
});

test('another user cannot read, list or write it', async () => {
  const db = env.authenticatedContext('mallory').firestore();
  await assertFails(getDoc(own(db)));
  await assertFails(getDocs(collection(db, 'users/alice/vivas')));
  await assertFails(setDoc(own(db), { data: 'bad' }));
});

test('a visitor who is not signed in cannot read or write', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(own(db)));
  await assertFails(setDoc(own(db), { data: 'bad' }));
});

test('nothing outside the users folder can be used', async () => {
  const db = env.authenticatedContext('alice').firestore();
  await assertFails(setDoc(doc(db, 'other/1'), { data: 'x' }));
});
