export const selectUsers = (state) => state.users.items || [];

export const selectFriendIds = (state) =>
  new Set((state.social?.friends || []).map((f) => f.id));

export const selectIncomingRequestIds = (state) =>
  new Set((state.social?.requests?.incoming || []).map((r) => r.id));

export const selectOutgoingRequestIds = (state) =>
  new Set((state.social?.requests?.outgoing || []).map((r) => r.id));
