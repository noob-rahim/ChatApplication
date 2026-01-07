import { partitionUsers } from '../components/People';

test('partitions users correctly', () => {
  const users = [
    { id: '1', fullName: 'Alice', isFriend: true },
    { id: '2', fullName: 'Bob', isPending: true },
    { id: '3', fullName: 'Cara' },
  ];
  const { friends, requests, suggestions } = partitionUsers(users);
  expect(friends.map(u => u.id)).toEqual(['1']);
  expect(requests.map(u => u.id)).toEqual(['2']);
  expect(suggestions.map(u => u.id)).toEqual(['3']);
});
