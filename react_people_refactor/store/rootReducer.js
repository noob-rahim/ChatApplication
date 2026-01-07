import { combineReducers } from '@reduxjs/toolkit';
import { socialReducer } from './socialReducer';
// Replace with your existing users reducer import
// import usersReducer from './usersReducer';

const usersReducer = (state = { items: [] }, action) => state; // placeholder

export default combineReducers({ users: usersReducer, social: socialReducer });
