const initial = { friends: [], requests: { incoming: [], outgoing: [] } };

export function socialReducer(state = initial, action) {
  switch (action.type) {
    case 'social/friendAdded':
      return { ...state, friends: [...state.friends, { id: action.payload.id }] };
    case 'social/friendRemoved':
      return { ...state, friends: state.friends.filter((f) => f.id !== action.payload.id) };
    case 'social/requestIncomingAdded':
      return {
        ...state,
        requests: { ...state.requests, incoming: [...state.requests.incoming, { id: action.payload.id }] },
      };
    case 'social/requestIncomingRemoved':
      return {
        ...state,
        requests: { ...state.requests, incoming: state.requests.incoming.filter((r) => r.id !== action.payload.id) },
      };
    case 'social/requestOutgoingAdded':
      return {
        ...state,
        requests: { ...state.requests, outgoing: [...state.requests.outgoing, { id: action.payload.id }] },
      };
    case 'social/requestOutgoingRemoved':
      return {
        ...state,
        requests: { ...state.requests, outgoing: state.requests.outgoing.filter((r) => r.id !== action.payload.id) },
      };
    default:
      return state;
  }
}
