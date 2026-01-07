import { Routes, Route, Navigate } from 'react-router-dom';
import BottomNav from '../components/BottomNav';
import PeopleContainer from '../components/PeopleContainer';
// Replace with your existing components
const Chats = () => <div>Chats</div>;
const Profile = () => <div>Profile</div>;

export default function AppRouter() {
  return (
    <>
      <Routes>
        <Route path="/home" element={<Chats />} />
        <Route path="/people" element={<PeopleContainer />} />
        <Route path="/profile" element={<Profile />} />
        <Route path="/" element={<Navigate to="/home" replace />} />
        {/* Notifications route removed */}
      </Routes>
      <BottomNav />
    </>
  );
}
