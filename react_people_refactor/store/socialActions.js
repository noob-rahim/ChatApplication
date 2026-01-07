// Thunks expect an `api` with sendFriendRequest/acceptFriendRequest/rejectFriendRequest.
export const sendFriendRequest = (userId) => async (dispatch, getState, api) => {
  const { social } = getState();
  const isFriend = (social.friends || []).some((f) => f.id === userId);
  const isPending =
    (social.requests?.incoming || []).some((r) => r.id === userId) ||
    (social.requests?.outgoing || []).some((r) => r.id === userId);
  if (isFriend || isPending) return; // prevent duplicates

  // Optimistically add to outgoing requests (Suggestions -> Requests)
  dispatch({ type: 'social/requestOutgoingAdded', payload: { id: userId } });
  try {
    await api.sendFriendRequest(userId);
  } catch (e) {
    // Rollback on error
    dispatch({ type: 'social/requestOutgoingRemoved', payload: { id: userId } });
    throw e;
  }
};

export const acceptFriendRequest = (userId) => async (dispatch, getState, api) => {
  const isIncoming = (getState().social.requests?.incoming || []).some((r) => r.id === userId);
  if (!isIncoming) return;

  // Optimistically move: Requests -> Friends
  dispatch({ type: 'social/requestIncomingRemoved', payload: { id: userId } });
  dispatch({ type: 'social/friendAdded', payload: { id: userId } });
  try {
    await api.acceptFriendRequest(userId);
  } catch (e) {
    // Rollback
    dispatch({ type: 'social/friendRemoved', payload: { id: userId } });
    dispatch({ type: 'social/requestIncomingAdded', payload: { id: userId } });
    throw e;
  }
};

export const rejectFriendRequest = (userId) => async (dispatch, getState, api) => {
  const isIncoming = (getState().social.requests?.incoming || []).some((r) => r.id === userId);
  if (!isIncoming) return;

  dispatch({ type: 'social/requestIncomingRemoved', payload: { id: userId } });
  try {
    await api.rejectFriendRequest(userId);
  } catch (e) {
    // Rollback
    dispatch({ type: 'social/requestIncomingAdded', payload: { id: userId } });
    throw e;
  }
};
