import { Routes, Route, Navigate } from 'react-router-dom';
import BottomNav from '../components/BottomNav';
import People from '../components/People';
// Replace with your existing components
const Chats = () => <div>Chats</div>;
const Profile = () => <div>Profile</div>;

export default function AppRouter() {
  return (
    <>
      <Routes>
        <Route path="/home" element={<Chats />} />
        <Route path="/people" element={<People />} />
        <Route path="/profile" element={<Profile />} />
        <Route path="/" element={<Navigate to="/home" replace />} />
        {/* Notifications route removed */}
      </Routes>
      <BottomNav />
    </>
  );
}
