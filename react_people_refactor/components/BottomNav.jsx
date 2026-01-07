import React from 'react';
import { NavLink } from 'react-router-dom';

export default function BottomNav() {
  return (
    <nav className="bottom-nav">
      <NavLink to="/home" className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`} aria-label="Home">Home</NavLink>
      <NavLink to="/people" className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`} aria-label="People">People</NavLink>
      <NavLink to="/profile" className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`} aria-label="Profile">Profile</NavLink>
    </nav>
  );
}
