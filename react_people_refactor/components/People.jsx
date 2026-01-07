import React, { useMemo, useState, useEffect } from 'react';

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
  friends.sort(byName); requests.sort(byName); suggestions.sort(byName);
  return { friends, requests, suggestions };
}

export default function People({ users = [], onAddFriend, onAcceptRequest, onRejectRequest }) {
  const { friends, requests, suggestions } = useMemo(() => partitionUsers(users), [users]);
  const [isDesktop, setIsDesktop] = useState(false);
  const [activeTab, setActiveTab] = useState('friends'); // friends | suggestions | requests

  // Responsive breakpoint for desktop grid vs mobile tabs
  useEffect(() => {
    const checkWidth = () => setIsDesktop(window.innerWidth >= 1024);
    checkWidth();
    window.addEventListener('resize', checkWidth);
    return () => window.removeEventListener('resize', checkWidth);
  }, []);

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
      {friends.length === 0 ? <div className="empty">No friends yet</div> : friends.map((u) => (
        <UserItem key={u.id} user={u} action={<span className="tag">Friend</span>} />
      ))}
    </div>
  );

  const SuggestionsList = () => (
    <div className="panel">
      <SectionHeader title="Suggestions" />
      {suggestions.length === 0 ? <div className="empty">No suggestions</div> : suggestions.map((u) => (
        <UserItem
          key={u.id}
          user={u}
          action={
            <button className="btn primary" onClick={() => onAddFriend?.(u)} aria-label={`Add ${u.fullName} as friend`}>
              Add Friend
            </button>
          }
        />
      ))}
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
                  <button className="btn success" onClick={() => onAcceptRequest?.(u)} aria-label={`Accept ${u.fullName}'s request`}>
                    Accept
                  </button>
                  <button className="btn subtle" onClick={() => onRejectRequest?.(u)} aria-label={`Reject ${u.fullName}'s request`}>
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
