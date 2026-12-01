# jinanam_property_member

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Mobile authentication

Sign-in uses the Haventria API at `https://api.jinanamproperty.com/api` by
default. To use another API environment, pass its base URL at build/run time:

```sh
flutter run --dart-define=API_BASE_URL=https://api.example.com/api
```

Authentication verifies the email and password, then requires the user to
select one of the returned Admin or Resident profiles. Security/Guard profiles
are intentionally hidden in this app. Admin sign-in is connected, but the
admin workspace has not been added yet.
