import { configureStore } from '@reduxjs/toolkit';
import rootReducer from './rootReducer';
import thunk from 'redux-thunk';
import api from '../api'; // ensure this exists in your project

const thunkWithApi = thunk.withExtraArgument(api);
const store = configureStore({ reducer: rootReducer, middleware: [thunkWithApi] });
export default store;
