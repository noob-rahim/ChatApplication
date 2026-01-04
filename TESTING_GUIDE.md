╔════════════════════════════════════════════════════════════════════════════════╗
║                        TESTING GUIDE: HOW TO VERIFY THE FIX                   ║
║                        (Step-by-Step Instructions)                            ║
╚════════════════════════════════════════════════════════════════════════════════╝

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
SETUP: Create Test Accounts
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

You'll need 4 test accounts to verify all scenarios:

TEST ACCOUNT 1: John
  Email: john@test.com
  Password: test123456
  Full Name: John Doe
  Username: john_doe

TEST ACCOUNT 2: Jane
  Email: jane@test.com
  Password: test123456
  Full Name: Jane Smith
  Username: jane_smith

TEST ACCOUNT 3: Bob
  Email: bob@test.com
  Password: test123456
  Full Name: Bob Johnson
  Username: bob_johnson

TEST ACCOUNT 4: Alice
  Email: alice@test.com
  Password: test123456
  Full Name: Alice Wonder
  Username: alice_wonder

Sign them all up before running tests.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 1: BASIC BIDIRECTIONAL CONTACT ADDITION
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Verify that adding a contact works in BOTH directions

STEPS:

1. Log in as John (john@test.com)
   □ Enter email and password
   □ Tap "Login"
   □ Wait for home screen

2. Navigate to Add Contacts screen
   □ Find "Add Contact" or "Find Friends" button
   □ Tap it
   □ You should see a search bar

3. Search for Jane
   □ Type "jane" in search field
   □ Tap search icon or press Enter
   □ Results should show "Jane Smith" (@jane_smith)

4. Add Jane as contact
   □ Find "Jane Smith" in results
   □ Tap "Add" button next to her name
   □ Green snackbar appears: "Jane Smith added to your contacts"
   □ "Add" button changes to "Remove" or button disappears
   □ Loading indicator appears briefly

5. Verify John's contact list
   □ Go to "My Contacts" section
   □ Jane Smith should appear in the list
   □ ✅ PASS if Jane appears

6. Now log out and log in as Jane
   □ Go to Settings or Account menu
   □ Tap "Logout"
   □ Log in with jane@test.com / test123456
   □ Wait for home screen

7. Check Jane's contact list
   □ Go to "My Contacts"
   □ John Doe should appear in the list automatically
   □ ✅ PASS if John appears (bidirectional!)
   
   ✗ FAIL if John doesn't appear
   ✗ FAIL if Jane's contacts list is empty

EXPECTED RESULT:
  Both John and Jane see each other in their contacts lists

WHAT COULD GO WRONG:
  ❌ Jane doesn't see John → Bidirectional write failed
  ❌ Loading never stops → Async error
  ❌ Error message instead → Repository validation failed
  ❌ App crashes → Null reference or data type error

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 2: DUPLICATE CONTACT PREVENTION
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Verify that adding the same contact twice shows error

STEPS:

1. Log in as John
   □ john@test.com / test123456

2. Go to Add Contacts

3. Search for Jane again
   □ Type "jane"
   □ Search

4. Try to add Jane again
   □ Tap "Add" button
   □ Red snackbar appears: "This user is already in your contacts"
   □ Jane is NOT added twice
   □ App doesn't crash

5. Check John's contacts
   □ Still only 1 entry for Jane (not duplicated)
   □ ✅ PASS if only one Jane entry

EXPECTED RESULT:
  User gets clear error: "This user is already in your contacts"
  Contact is not added twice

WHAT COULD GO WRONG:
  ❌ Contact added twice → Duplicate prevention failed
  ❌ Silent failure (no error) → Exception not thrown
  ❌ App crashes → Error handling broken

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 3: SELF-ADD PREVENTION
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Verify that users cannot add themselves

STEPS:

1. Log in as John

2. Go to Add Contacts

3. Search for yourself
   □ Type "john" in search
   □ Your own profile might show (john_doe)

4. Try to add yourself (if visible)
   □ Tap "Add"
   □ Red snackbar: "Cannot add yourself as contact"

5. Check contacts
   □ You don't appear in your own contacts
   □ ✅ PASS if you can't add yourself

NOTE: Many apps hide the user's own profile from search results.
If that's the case, this test is automatically passing.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 4: BLOCKED USER VALIDATION (USER BLOCKS YOU)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Verify you can't add someone who blocked you

PREREQUISITE:
  Bob must have John in his blockedUsers list

SETUP:
  1. Create test data:
     - Log in as Bob
     - Go to Account Settings / Blocked Users
     - Block John
     - Log back out

STEPS:

1. Log in as John

2. Go to Add Contacts

3. Search for Bob
   □ Type "bob"
   □ Search

4. Try to add Bob
   □ Tap "Add"
   □ Red snackbar: "Cannot add this user. They may have blocked you..."
   □ Bob is NOT added to John's contacts

5. Check John's contacts
   □ Bob doesn't appear
   □ ✅ PASS if Bob can't be added

EXPECTED RESULT:
  John gets clear message that Bob blocked him
  Contact is not created in either direction

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 5: BLOCKED USER VALIDATION (YOU BLOCK THEM)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Verify you can't add someone you blocked

PREREQUISITE:
  John must have Alice in his blockedUsers list

SETUP:
  1. As John, go to Settings/Block Users
  2. Block Alice
  3. Navigate to Add Contacts

STEPS:

1. Logged in as John

2. Go to Add Contacts

3. Search for Alice
   □ Type "alice"
   □ Search

4. Try to add Alice
   □ Tap "Add"
   □ Red snackbar: "Cannot add a blocked user"
   □ Alice is NOT added

5. Check John's contacts
   □ Alice doesn't appear
   □ ✅ PASS if Alice can't be added

EXPECTED RESULT:
  John gets message "Cannot add a blocked user"
  Contact is not created

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 6: LOADING INDICATOR
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Verify loading feedback works

STEPS:

1. Log in as John

2. Go to Add Contacts

3. Search for a new user (someone not yet added)
   □ Type name
   □ Search

4. Tap "Add" button
   □ Notice loading indicator appears (spinner or progress bar)
   □ Button becomes disabled or greyed out
   □ User can't tap multiple times

5. Wait for completion
   □ Loading disappears
   □ Snackbar appears (success or error)
   □ Button becomes enabled again

EXPECTED RESULT:
  User sees visual feedback during async operation

WHAT'S WRONG IF:
  ❌ No loading indicator → UX poor, no feedback
  ❌ Loading stays forever → Async operation hung
  ❌ Can tap button multiple times → No UI blocking

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 7: ERROR MESSAGE ACCURACY
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Verify users get the right error for the right situation

STEPS:

Test each error scenario and note the message shown:

□ SELF-ADD:
  Search for yourself, add yourself
  Error message should be: "Cannot add yourself as contact"

□ DUPLICATE:
  Add someone, then add them again
  Error message should be: "This user is already in your contacts"

□ YOU BLOCKED THEM:
  Block someone, try to add them
  Error message should be: "Cannot add a blocked user"

□ THEY BLOCKED YOU:
  Have someone block you, try to add them
  Error message should contain: "blocked you" or "restricted"

EXPECTED RESULT:
  Each error situation produces a specific, helpful message

WHAT'S WRONG IF:
  ❌ All errors say "Failed to add contact: Exception"
  ❌ No error message shown at all
  ❌ Wrong message for the scenario

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 8: CONTACT LIST UPDATE
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Verify that contact appears in list immediately after adding

STEPS:

1. Log in as John

2. Go to Add Contacts screen

3. Search for someone new (not in contacts yet)
   □ Type name
   □ Results show

4. Add them
   □ Green snackbar appears

5. Navigate away from Add Contacts to Contacts list
   □ New contact should appear at top of list
   □ ✅ PASS if they appear immediately

6. Verify contact data is correct
   □ Name is correct
   □ Username is correct
   □ Avatar/profile picture shows

EXPECTED RESULT:
  Contact appears in list immediately with correct data

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TEST 9: FIRESTORE DATA VERIFICATION
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

GOAL: Manually verify Firestore has the correct data

STEPS:

1. Open Firebase Console
   □ Go to console.firebase.google.com
   □ Select your project
   □ Go to Firestore Database

2. Navigate to users collection
   □ Click "users"
   □ Find john's user document (uid: user123 or similar)

3. Expand contacts subcollection
   □ Click "contacts"
   □ You should see jane's ID as a document
   □ Verify contents:
     ✓ name: "Jane Smith"
     ✓ username: "jane_smith"
     ✓ avatar: (her profile photo URL)
     ✓ lastMessage: null
     ✓ lastMessageTime: null
     ✓ unreadCount: 0

4. Go back and find jane's user document
   □ Click "users"
   □ Find jane's document

5. Expand jane's contacts subcollection
   □ Click "contacts"
   □ You should see john's ID as a document
   □ Verify contents:
     ✓ name: "John Doe"
     ✓ username: "john_doe"
     ✓ avatar: (his profile photo URL)
     ✓ lastMessage: null
     ✓ lastMessageTime: null
     ✓ unreadCount: 0

EXPECTED RESULT:
  Both directions exist in Firestore:
  ✓ users/{john_id}/contacts/{jane_id}
  ✓ users/{jane_id}/contacts/{john_id}

WHAT'S WRONG IF:
  ❌ Only one direction exists → Bidirectional write failed
  ❌ Data is incomplete → Missing field mapping
  ❌ Data is wrong → Wrong user info stored

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
AUTOMATED TEST CHECKLIST
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Run all tests and mark results:

┌─────────────────────────────────────────┬─────────┬─────────┐
│ Test Case                               │ Status  │ Notes   │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 1. Bidirectional contact addition       │ □ PASS  │         │
│    - Contact appears for both users     │ □ FAIL  │         │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 2. Duplicate contact prevention         │ □ PASS  │         │
│    - Error shown on duplicate attempt   │ □ FAIL  │         │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 3. Self-add prevention                  │ □ PASS  │         │
│    - Can't add yourself                 │ □ FAIL  │         │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 4. Blocked by target validation         │ □ PASS  │         │
│    - Can't add if they blocked you      │ □ FAIL  │         │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 5. You blocked target validation        │ □ PASS  │         │
│    - Can't add if you blocked them      │ □ FAIL  │         │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 6. Loading indicator                    │ □ PASS  │         │
│    - Shows during async operation       │ □ FAIL  │         │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 7. Error messages                       │ □ PASS  │         │
│    - Specific message for each error    │ □ FAIL  │         │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 8. Contact list update                  │ □ PASS  │         │
│    - New contact appears in list        │ □ FAIL  │         │
├─────────────────────────────────────────┼─────────┼─────────┤
│ 9. Firestore verification               │ □ PASS  │         │
│    - Both contact documents exist       │ □ FAIL  │         │
└─────────────────────────────────────────┴─────────┴─────────┘

OVERALL RESULT:
  □ ALL TESTS PASSED ✅ Production Ready
  □ SOME TESTS FAILED ❌ Needs Debug
  □ MOST TESTS FAILED ❌ Major Issue

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TROUBLESHOOTING
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

If Test 1 Fails (Bidirectional not working):

1. Check Firestore directly in Firebase Console
   □ Does users/{john_id}/contacts/{jane_id} exist?
   □ Does users/{jane_id}/contacts/{john_id} exist?
   
2. Check the code in contacts_firestore_repository.dart
   □ Is batch.set() being called twice?
   □ Is batch.commit() being called?
   
3. Check for exceptions in console/logs
   □ Is batch operation throwing an error?
   □ Look for "Firestore batch error" in logs

4. Verify repository method signature
   □ Does it accept ownerData parameter?
   □ Is it being passed from the controller?

---

If Test 2 Fails (Duplicate allowed):

1. Check the validation in repository
   □ Does it check if contact exists?
   □ Does it throw Exception or return?
   
2. Check for error handling in controller
   □ Is the exception being caught?
   □ Is snackbar being shown?

3. Check Firestore
   □ Are there multiple documents with same ID?

---

If Test 4-5 Fails (Blocking not enforced):

1. Check that ownerData is being passed
   □ Is ProfileRepository.getUserProfile() being called in screen?
   □ Is currentUserData being passed to controller?
   □ Is ownerData being passed to repository?

2. Check the validation code
   □ Does repository check blockedUsers list?
   □ Is the check in the right place (before writes)?

3. Verify test setup
   □ Is the user actually blocked in Firestore?
   □ Check users/{uid}.blockedUsers array

---

If Test 6 Fails (No loading indicator):

1. Check screen code
   □ setState(() => _loading = true) at start?
   □ setState(() => _loading = false) at end?
   □ Is LinearProgressIndicator in build()?

2. Verify finally block exists
   □ Should set _loading = false in finally

---

If Tests Pass but performance is slow:

1. Profile with Flutter DevTools
   □ Are Firestore operations taking too long?
   □ Is it network latency or code?

2. Consider:
   □ Is batch.commit() slow?
   □ Does profiles need to load first?
   □ Can data be cached better?

