#!/bin/sh
# Needs Java 11+, node and `npm i firebase-tools @firebase/rules-unit-testing firebase` in ~/rt.
set -e
cd "$(dirname "$0")/../.."
flutter test tool/dump_payloads_test.dart
cp tool/rules_test/rules.test.mjs ~/rt/rules.test.mjs
sed -i "s#new URL('../../firestore.rules', import.meta.url)#'$PWD/firestore.rules'#" ~/rt/rules.test.mjs
cd ~/rt
printf %s '{"emulators":{"firestore":{"port":8189}}}' > firebase.json
npx firebase emulators:exec --only firestore --project san3a-rules "node rules.test.mjs"
