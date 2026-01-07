# React People Refactor Package

This folder contains a ready-to-drop-in People page refactor for your React app.

## Contents
- components/People.jsx — People UI with Friends/Suggestions/Requests, desktop grid + mobile tabs
- components/PeopleContainer.jsx — store-connected container computing `isFriend`/`isPending`
- components/BottomNav.jsx — bottom navigation without Notifications
- router/AppRouter.jsx — routes using PeopleContainer; Notifications removed
- selectors/socialSelectors.js — selectors for users/friends/requests
- store/socialActions.js — optimistic thunks for send/accept/reject with duplicate prevention
- store/socialReducer.js — minimal reducer to support optimistic updates
- store/rootReducer.js — combine users + social (replace usersReducer with yours)
- store/configureStore.js — thunk middleware wired with `api` extra argument
- styles/people.css — minimal styling using tokens
- tests/partitionUsers.test.js — sample unit test

## Integration Steps
1. Copy these files into your React project under similar folders.
2. Replace the placeholder `usersReducer` in `store/rootReducer.js` with your existing users reducer.
3. Ensure your API layer is exported at `api` with methods:
   - `sendFriendRequest(userId)`
   - `acceptFriendRequest(userId)`
   - `rejectFriendRequest(userId)`
4. Use `PeopleContainer` in your `/people` route and remove any Notifications routes/components/state.
5. Import `styles/people.css` in your global styles or People page.

## Notes
- No new routes added; Notifications removed.
- UI is minimal and reuses existing design tokens.
- `partitionUsers()` is unit-test friendly; see tests.
