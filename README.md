# 🌍 GeoChat

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" />
  <img src="https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white" />
  <img src="https://img.shields.io/badge/Firebase-Powered-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" />
  <img src="https://img.shields.io/badge/License-MIT-green?style=for-the-badge" />
</p>

> **GeoChat** is a geo-based temporary chat application where users can discover and join location-based chat servers within a **5 km radius**. All servers automatically expire after **2 hours**, keeping conversations fresh, local, and ephemeral.

---

## ✨ Features

- 📍 **Location-Based Servers** — Discover chat rooms created by people near you (within 5 km).
- ⏳ **Ephemeral Chats** — Every server auto-expires after 2 hours; no data hoarding.
- 🔐 **Email OTP Authentication** — Secure sign-up and login with OTP-based email verification.
- 💬 **Real-Time Messaging** — Instant messages powered by Firestore with read receipts and reactions.
- 🎮 **In-Server Games** — Play mini-games with other members directly inside a chat server.
- 😀 **Emoji Picker** — Rich emoji support built into the message composer.
- 🖼️ **Image Sharing** — Share images in chat with Firebase Storage.
- 🌗 **Dark / Light Theme** — Fully themed UI with Material 3 and Inter font.
- 📶 **Connectivity Awareness** — Handles offline states gracefully.

---

## 🏗️ Architecture

GeoChat follows a clean, feature-first architecture with BLoC state management.

```
lib/
├── app/                    # Root app widget & routing
├── core/                   # App-wide constants, themes, errors
├── data/
│   ├── models/             # Dart data models (User, Server, Message, Game)
│   ├── repositories/       # AuthRepository, ServerRepository, etc.
│   └── services/           # LocationService, and other platform services
├── features/
│   ├── auth/               # Login, registration, OTP screens + AuthBloc
│   ├── chat/               # Chat screen, message widgets + ChatBloc
│   ├── games/              # In-server games + GamesBloc
│   ├── servers/            # Server discovery/creation + ServersBloc
│   └── settings/           # Theme toggle + ThemeBloc
├── shared/                 # Reusable widgets used across features
├── firebase_options.dart   # Auto-generated Firebase config
└── main.dart               # App entry point
```

**State Management:** [flutter_bloc](https://pub.dev/packages/flutter_bloc)  
**Backend:** Firebase (Auth · Firestore · Storage · Cloud Functions)  
**Location:** Geolocator + GeoHash for proximity queries

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter 3.x (Dart 3.x) |
| State Management | flutter_bloc + Equatable |
| Backend | Firebase (Auth, Firestore, Storage, Functions) |
| Location | Geolocator, Geocoding, dart_geohash |
| UI | Material 3, Google Fonts (Inter), flutter_animate |
| Media | image_picker, cached_network_image |
| Other | shared_preferences, connectivity_plus, uuid, intl |

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) >= 3.x
- [Dart SDK](https://dart.dev/get-dart) >= 3.x
- A [Firebase](https://firebase.google.com/) project with:
  - **Authentication** (Email/Password enabled)
  - **Cloud Firestore**
  - **Firebase Storage**
  - **Cloud Functions**
  - **Trigger Email from Firestore** extension (for OTP emails)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-username/geochat.git
   cd geochat
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**

   Install the Firebase CLI and FlutterFire CLI, then run:
   ```bash
   flutterfire configure
   ```
   This generates `lib/firebase_options.dart` with your project credentials.

4. **Deploy Firestore Rules**
   ```bash
   firebase deploy --only firestore:rules
   ```

5. **Deploy Cloud Functions** *(handles server expiry)*
   ```bash
   cd functions
   npm install
   firebase deploy --only functions
   ```

6. **Run the app**
   ```bash
   flutter run
   ```

---

## 🔒 Security

Security is enforced at the Firestore level via `firestore.rules`:

- Users can only **read/write their own profile**.
- Only authenticated users can **create or join servers**.
- Messages are restricted to **server members only**.
- Server **deletion is handled exclusively by Cloud Functions** (prevents client-side tampering).
- OTP documents in `pending_registrations` are readable pre-auth and cleaned up post-registration.
- Reports are **write-only** for clients; only admins/functions can read them.

---

## 📱 Screenshots

<p align="center">
  <table>
    <tr>
      <td align="center"><b>Sign In</b></td>
      <td align="center"><b>Register</b></td>
      <td align="center"><b>OTP Verification</b></td>
      <td align="center"><b>Create Password</b></td>
      <td align="center"><b>Verification Email</b></td>
    </tr>
    <tr>
      <td><img src="screenshots/sign_in.png" width="160"/></td>
      <td><img src="screenshots/register.png" width="160"/></td>
      <td><img src="screenshots/otp_verify.png" width="160"/></td>
      <td><img src="screenshots/create_password.png" width="160"/></td>
      <td><img src="screenshots/verification_email.png" width="160"/></td>
    </tr>
    <tr>
      <td align="center"><b>Nearby Servers</b></td>
      <td align="center"><b>Join Server</b></td>
      <td align="center"><b>Chat</b></td>
      <td></td>
      <td></td>
    </tr>
    <tr>
      <td><img src="screenshots/nearby_servers.png" width="160"/></td>
      <td><img src="screenshots/join_server.png" width="160"/></td>
      <td><img src="screenshots/chat.png" width="160"/></td>
      <td></td>
      <td></td>
    </tr>
  </table>
</p>

---

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create your feature branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m 'Add some feature'`
4. Push to the branch: `git push origin feature/your-feature`
5. Open a Pull Request

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

---

<p align="center">Made with ❤️ using Flutter & Firebase</p>
