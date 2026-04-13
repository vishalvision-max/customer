# Session Persistence - Quick Testing Guide

## What Was Fixed

### Issue
After hot restart, you had to login again even though your session should persist.

### Root Causes Fixed
1. ✅ Token persistence order - now persisted immediately when set
2. ✅ Token restoration - added debug logging to confirm restoration
3. ✅ Async timing - refreshAuthContext now runs in background
4. ✅ Error handling - added proper error logging for debugging

---

## Quick Test

### Step 1: Build and Run
```bash
cd /home/pc/flutter_project/customer
flutter clean
flutter run
```

### Step 2: Login
- Enter your phone number
- Enter OTP when prompted
- Complete profile if needed
- You should see the home screen with jobs/requests

### Step 3: Perform Hot Restart
**Terminal:**
```bash
Press 'R' (capital R)
```

**OR IDE (Android Studio/VS Code):**
```
Ctrl+Shift+S (or Cmd+Shift+S on Mac)
```

### Step 4: Check Result
- **Expected**: Home screen appears immediately (you're still logged in)
- **Check Debug Console for**:
  ```
  ✅ Auth token restored from storage: eyJhbGc...
  ✅ Auth token set and persisted
  ✅ Auth token persisted successfully
  ```

---

## Debug Output Interpretation

### Good Signs (Session Persisted)
```
D ✅ Auth token restored from storage: eyJhbGciOiJIUzI1NiIsInR5cCI...
D ✅ Auth token set and persisted
D Socket connected with token
D Real-time Status Update: {job_id: ...}
D ✅ Auth context refreshed
```

### Bad Signs (Session Lost)
```
D ❌ No auth token found in storage
```
**Solution**: Token was not saved initially. Check if `setAuthToken()` was called.

```
D ❌ Failed to persist auth token: PlatformException
```
**Solution**: SharedPreferences storage issue. Check device storage permissions.

---

## What Changed in Code

### 1. `setAuthToken()` - Immediate Persistence
```dart
Future<void> setAuthToken(String token) async {
  if (token.trim().isEmpty) return;
  _authToken.value = token;
  await _persistAuthToken(token);  // Persist BEFORE socket connection
  debugPrint('✅ Auth token set and persisted');
  socket.connect(token);
}
```

### 2. `_applyAuthPreferences()` - Restoration with Logging
```dart
void _applyAuthPreferences(SharedPreferences prefs) {
  final token = prefs.getString(_authTokenKey);
  if (token != null && token.trim().isNotEmpty) {
    _authToken.value = token;
    debugPrint('✅ Auth token restored from storage: ${token.substring(0, 20)}...');
  } else {
    debugPrint('❌ No auth token found in storage');
  }
  // ... rest of preferences
}
```

### 3. `loadPreferences()` - Background Refresh
```dart
if (_authToken.value != null) {
  socket.connect(_authToken.value!);
  _initSocketListeners();
  refreshAuthContext();  // Background - not awaited
}
```

### 4. `_persistAuthToken()` - Error Logging
```dart
Future<void> _persistAuthToken(String token) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_authTokenKey, token);
    debugPrint('✅ Auth token persisted successfully');
  } catch (e) {
    debugPrint('❌ Failed to persist auth token: $e');
  }
}
```

---

## Files Modified
- `lib/core/state.dart` - 4 methods improved

---

## Troubleshooting

### Issue: Still prompts for login after hot restart

1. **Check debug output** for `❌` errors
2. **Clear app data**:
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```
3. **Verify SharedPreferences**:
   - Android: Check `/data/data/com.example.customer_app/shared_prefs/`
   - iOS: Check app documents folder
4. **Check token validity**:
   - Token might be expired
   - Try logging out and logging back in

### Issue: Socket not connecting after hot restart

1. **Token is restored** but socket fails
2. **Check for**: `❌ Failed to persist auth token` errors
3. **Fix**: Restart the entire app (full restart, not hot restart)

---

## Expected Behavior Timeline

### On First Login
```
1. Enter phone → Send OTP
2. Enter OTP → Get token from API
3. setAuthToken(token) called
4. Token persisted to SharedPreferences
5. Socket connects with token
6. Home screen shows
```

### On Hot Restart
```
1. main() starts
2. loadPreferences() called
3. Token restored from SharedPreferences (< 100ms)
4. Socket reconnects automatically
5. Home screen shows immediately
6. refreshAuthContext() runs in background
```

---

## Notes

- **Hot Reload** (`r`) = Fast reload but clears state (shows login screen)
- **Hot Restart** (`R`) = Full restart but faster than full rebuild (restores session)
- **Full Restart** = Clean build from scratch
- Token stored at key: `'auth_token'` in SharedPreferences
- Token persisted during: Login (setAuthToken) and App startup (loadPreferences)

