# Hot Restart Session Persistence Fix

## Problem
When a user logs in and performs a hot restart in Flutter, they have to login again instead of maintaining their session.

## Root Cause
The issue occurs because:
1. Flutter's hot restart clears the app state (in-memory variables)
2. The authentication token needs to be restored from persistent storage (SharedPreferences)
3. The `loadPreferences()` method is called during app initialization, which should restore the token

## Solution Implemented

### 1. **Improved Token Persistence** (`setAuthToken()` method)
   - Token is now persisted **immediately** after being set
   - Added debug logging to confirm token is persisted
   - Socket connection is established after persistence

### 2. **Enhanced Token Restoration** (`_applyAuthPreferences()` method)
   - Added debug logging to verify token restoration from storage
   - Clear visibility into whether token was found and restored

### 3. **Better Error Handling** (`_persistAuthToken()` method)
   - Added error logging to diagnose persistence failures
   - Helps identify SharedPreferences issues

### 4. **Improved Startup Flow** (`loadPreferences()` method)
   - `refreshAuthContext()` is called as a background task (not awaited)
   - Ensures UI loads faster while auth context refreshes in background
   - Socket connection is established immediately with restored token

## How It Works on Hot Restart

### Before (Problem):
```
Hot Restart triggered
  ↓
main() called → loadPreferences() attempts to load token
  ↓
Token might not be fully restored before UI renders
  ↓
isLoggedIn check returns false
  ↓
User sees login screen
```

### After (Fixed):
```
Hot Restart triggered
  ↓
main() called → loadPreferences() loads token from SharedPreferences
  ↓
_applyAuthPreferences() restores token and sets _authToken.value
  ↓
isLoggedIn check immediately returns true (token is set)
  ↓
Socket reconnects with token
  ↓
User stays logged in and sees home screen
```

## Testing the Fix

### To verify the fix works:

1. **Build and run the app**
   ```bash
   flutter run
   ```

2. **Login with your credentials**
   - Enter phone number
   - Verify OTP
   - Complete profile if needed

3. **Perform a hot restart**
   - Press `R` in the terminal (or `Ctrl+Shift+S` in IDE)
   - Check the debug output for messages like:
     - `✅ Auth token restored from storage`
     - `✅ Auth token set and persisted`
     - `✅ Auth token persisted successfully`

4. **Expected Result**
   - App should load with splash screen
   - User should be automatically logged in
   - Home screen should appear instead of login screen
   - No need to login again

### Debug Output Example:
```
✅ Auth token restored from storage: eyJhbGciOiJIUzI1NiIsInR5cCI...
✅ Auth token set and persisted
Socket connected with token: eyJhbGciOiJIUzI1NiIsInR5cCI...
✅ Auth context refreshed (jobs, categories loaded)
```

## Files Modified

1. **lib/core/state.dart**
   - `setAuthToken()` - Improved persistence order and logging
   - `_applyAuthPreferences()` - Added restoration logging
   - `_persistAuthToken()` - Added error logging
   - `loadPreferences()` - Changed refreshAuthContext to background task

## Notes

- The token is stored in SharedPreferences with the key `'auth_token'`
- SharedPreferences is persistent across hot restarts
- Hot reload (R) clears app state; hot restart is needed for full reload
- The splash screen (2 seconds) provides time for preferences to load
- Socket reconnection happens automatically after token restoration

## Debugging Tips

If session is still not persisting after hot restart:

1. **Check debug output** for any error messages starting with `❌`
2. **Clear app data** and re-login:
   ```bash
   flutter clean
   flutter run
   ```
3. **Verify SharedPreferences** has the token saved:
   - Add a debug button to print SharedPreferences contents
   - Check if `auth_token` key exists

4. **Check for token expiry**:
   - Tokens might be set to expire
   - Add logic to refresh expired tokens

5. **Verify storage permissions** (Android):
   - Ensure app has persistent storage permissions
   - Check logcat for SharedPreferences errors

