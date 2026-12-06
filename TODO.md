# Remora TODO

## Upcoming Features

- [x] **Connected TV Notification with Quick Actions**
  - Show an ongoing notification when connected to a TV displaying the connected device name (e.g., `Connected to Living Room TV`).
  - Add notification action buttons:
    - `Vol -` (`RemoteKey.volumeDown`)
    - `Vol +` (`RemoteKey.volumeUp`)
    - `Disconnect` (closes active `RemoteSession` and clears the notification)
  - Implementation notes:
    - Request `POST_NOTIFICATIONS` on Android 13+ (API 33+) cleanly when connecting, without blocking remote use if denied.
    - Keep notification channel low-importance / silent (`NotificationManager.IMPORTANCE_LOW`) so volume/disconnect controls stay quiet in the shade.
    - Dismiss automatically on disconnect, `Forget device`, or app termination.
    - Consider a lightweight foreground service (`connectedDevice`) if actions should work while the app is backgrounded on Android.
