import React from 'react';
import { useDispatch, useSelector } from 'react-redux';
import People from './People';
import {
  selectUsers,
  selectFriendIds,
  selectIncomingRequestIds,
  selectOutgoingRequestIds,
} from '../selectors/socialSelectors';
import {
  sendFriendRequest,
  acceptFriendRequest,
  rejectFriendRequest,
} from '../store/socialActions';

export default function PeopleContainer() {
  const dispatch = useDispatch();
  const users = useSelector(selectUsers);
  const friendIds = useSelector(selectFriendIds);
  const incomingIds = useSelector(selectIncomingRequestIds);
  const outgoingIds = useSelector(selectOutgoingRequestIds);

  // Derive flags from a single source of truth
  const usersWithFlags = users.map((u) => ({
    ...u,
    isFriend: friendIds.has(u.id),
    isPending: incomingIds.has(u.id) || outgoingIds.has(u.id),
    pendingType: incomingIds.has(u.id)
      ? 'incoming'
      : outgoingIds.has(u.id)
      ? 'outgoing'
      : null,
  }));

  return (
    <People
      users={usersWithFlags}
      onAddFriend={(user) => dispatch(sendFriendRequest(user.id))}
      onAcceptRequest={(user) => dispatch(acceptFriendRequest(user.id))}
      onRejectRequest={(user) => dispatch(rejectFriendRequest(user.id))}
    />
  );
}
