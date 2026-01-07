import React, { useMemo, useState, useEffect } from 'react';
import { useDispatch, useSelector } from 'react-redux';
import api from '../api';

// Inline selectors: adapt paths to your store if needed
const selectUsers = (state) => state.users?.items || [];
const selectFriendIds = (state) => new Set((state.social?.friends || []).map((f) => f.id));
const selectIncomingRequestIds = (state) =>
  new Set((state.social?.requests?.incoming || []).map((r) => r.id));
const selectOutgoingRequestIds = (state) =>
  new Set((state.social?.requests?.outgoing || []).map((r) => r.id));

// Reusable partition function (unit-test friendly)
export function partitionUsers(users = []) {
  const friends = [];
  const requests = [];
  const suggestions = [];
  for (const u of users) {
    if (u.isFriend) friends.push(u);
    else if (u.isPending) requests.push(u);
    else suggestions.push(u);
  }
  const byName = (a, b) => a.fullName.localeCompare(b.fullName);
  friends.sort(byName);
  requests.sort(byName);
  suggestions.sort(byName);
  return { friends, requests, suggestions };
}

// Inject minimal CSS for grid/tabs; reuses design tokens if present
function usePeopleStyles() {
  useEffect(() => {
    const STYLE_ID = 'people-css';
    let styleEl = document.getElementById(STYLE_ID);
    if (!styleEl) {
      styleEl = document.createElement('style');
      styleEl.id = STYLE_ID;
      styleEl.textContent = `
        .people-container.grid-3 {
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: var(--space-16, 16px);
          padding: var(--space-16, 16px);
        }
        .people-container.tabs .tab-bar {
          display: flex;
          gap: var(--space-8, 8px);
          padding: var(--space-8, 8px);
          border-bottom: 1px solid var(--color-border, #e5e7eb);
        }
        .tab { background: transparent; border: none; padding: 8px 12px; color: var(--color-text, #111827); cursor: pointer; }
        .tab.active { border-bottom: 2px solid var(--color-primary, #2563eb); font-weight: 600; }
        .panel .user-item { display: flex; align-items: center; justify-content: space-between; padding: 8px 0; }
        .user-meta { display: flex; align-items: center; gap: 12px; }
        .avatar { width: 40px; height: 40px; border-radius: 50%; object-fit: cover; }
        .row.gap-8 { display: flex; gap: 8px; }
        .btn { padding: 6px 10px; border-radius: 8px; border: 1px solid transparent; cursor: pointer; }
        .btn.primary { background: var(--color-primary, #2563eb); color: white; }
        .btn.success { background: var(--color-success, #10b981); color: white; }
        .btn.subtle { background: transparent; border-color: var(--color-border, #e5e7eb); color: var(--color-text, #111827); }
        .tag { color: var(--color-muted, #6b7280); }
        .empty { color: var(--color-muted, #6b7280); padding: 8px 0; }
        .section-title { font-size: 16px; font-weight: 600; }
      `;
      document.head.appendChild(styleEl);
    }
  }, []);
}

export default function People() {
  usePeopleStyles();

  const dispatch = useDispatch();

  // Derive data from store
  const users = useSelector(selectUsers);
  const friendIds = useSelector(selectFriendIds);
  const incomingIds = useSelector(selectIncomingRequestIds);
  const outgoingIds = useSelector(selectOutgoingRequestIds);

  // Compute flags for each user
  const usersWithFlags = useMemo(
    () =>
      users.map((u) => ({
        ...u,
        isFriend: friendIds.has(u.id),
        isPending: incomingIds.has(u.id) || outgoingIds.has(u.id),
        pendingType: incomingIds.has(u.id)
          ? 'incoming'
          : outgoingIds.has(u.id)
          ? 'outgoing'
          : null,
      })),
    [users, friendIds, incomingIds, outgoingIds]
  );

  const { friends, requests, suggestions } = useMemo(
    () => partitionUsers(usersWithFlags),
    [usersWithFlags]
  );

  // Responsive: desktop grid vs mobile tabs
  const [isDesktop, setIsDesktop] = useState(false);
  const [activeTab, setActiveTab] = useState('friends');

  useEffect(() => {
    const checkWidth = () => setIsDesktop(window.innerWidth >= 1024);
    checkWidth();
    window.addEventListener('resize', checkWidth);
    return () => window.removeEventListener('resize', checkWidth);
  }, []);

  // Optimistic action handlers (duplicate prevention + rollback)
  const onAddFriend = async (user) => {
    const userId = user.id;
    if (friendIds.has(userId) || incomingIds.has(userId) || outgoingIds.has(userId)) return;

    dispatch({ type: 'social/requestOutgoingAdded', payload: { id: userId } });
    try {
      await api.sendFriendRequest(userId);
    } catch (e) {
      dispatch({ type: 'social/requestOutgoingRemoved', payload: { id: userId } });
    }
  };

  const onAcceptRequest = async (user) => {
    const userId = user.id;
    if (!incomingIds.has(userId)) return;

    dispatch({ type: 'social/requestIncomingRemoved', payload: { id: userId } });
    dispatch({ type: 'social/friendAdded', payload: { id: userId } });
    try {
      await api.acceptFriendRequest(userId);
    } catch (e) {
      dispatch({ type: 'social/friendRemoved', payload: { id: userId } });
      dispatch({ type: 'social/requestIncomingAdded', payload: { id: userId } });
    }
  };

  const onRejectRequest = async (user) => {
    const userId = user.id;
    if (!incomingIds.has(userId)) return;

    dispatch({ type: 'social/requestIncomingRemoved', payload: { id: userId } });
    try {
      await api.rejectFriendRequest(userId);
    } catch (e) {
      dispatch({ type: 'social/requestIncomingAdded', payload: { id: userId } });
    }
  };

  const SectionHeader = ({ title }) => (
    <div className="section-header"><h3 className="section-title">{title}</h3></div>
  );

  const UserItem = ({ user, action }) => (
    <div className="user-item">
      <div className="user-meta">
        <img src={user.avatarUrl || '/assets/default-avatar.png'} alt={user.fullName} className="avatar" />
        <div className="names">
          <div className="full-name">{user.fullName}</div>
          <div className="username">@{user.username}</div>
        </div>
      </div>
      {action}
    </div>
  );

  const FriendsList = () => (
    <div className="panel">
      <SectionHeader title="Friends" />
      {friends.length === 0 ? (
        <div className="empty">No friends yet</div>
      ) : (
        friends.map((u) => (
          <UserItem key={u.id} user={u} action={<span className="tag">Friend</span>} />
        ))
      )}
    </div>
  );

  const SuggestionsList = () => (
    <div className="panel">
      <SectionHeader title="Suggestions" />
      {suggestions.length === 0 ? (
        <div className="empty">No suggestions</div>
      ) : (
        suggestions.map((u) => (
          <UserItem
            key={u.id}
            user={u}
            action={
              <button className="btn primary" onClick={() => onAddFriend(u)} aria-label={`Add ${u.fullName} as friend`}>
                Add Friend
              </button>
            }
          />
        ))
      )}
    </div>
  );

  const RequestsList = () => (
    <div className="panel">
      <SectionHeader title="Friend Requests" />
      {requests.length === 0 ? (
        <div className="empty">No requests</div>
      ) : (
        requests.map((u) => (
          <UserItem
            key={u.id}
            user={u}
            action={
              u.pendingType === 'incoming' ? (
                <div className="row gap-8">
                  <button className="btn success" onClick={() => onAcceptRequest(u)} aria-label={`Accept ${u.fullName}'s request`}>
                    Accept
                  </button>
                  <button className="btn subtle" onClick={() => onRejectRequest(u)} aria-label={`Reject ${u.fullName}'s request`}>
                    Reject
                  </button>
                </div>
              ) : (
                <span className="tag">Requested</span>
              )
            }
          />
        ))
      )}
    </div>
  );

  if (isDesktop) {
    return (
      <div className="people-container grid-3">
        <FriendsList />
        <SuggestionsList />
        <RequestsList />
      </div>
    );
  }

  return (
    <div className="people-container tabs">
      <div className="tab-bar">
        <button className={`tab ${activeTab === 'friends' ? 'active' : ''}`} onClick={() => setActiveTab('friends')}>Friends</button>
        <button className={`tab ${activeTab === 'suggestions' ? 'active' : ''}`} onClick={() => setActiveTab('suggestions')}>Suggestions</button>
        <button className={`tab ${activeTab === 'requests' ? 'active' : ''}`} onClick={() => setActiveTab('requests')}>Friend Requests</button>
      </div>
      <div className="tab-content">
        {activeTab === 'friends' && <FriendsList />}
        {activeTab === 'suggestions' && <SuggestionsList />}
        {activeTab === 'requests' && <RequestsList />}
      </div>
    </div>
  );
}
