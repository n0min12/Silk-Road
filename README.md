# Silk-Road

A Flutter-based cargo tracking and shipment management application with user authentication, admin controls, status tracking, and automated pricing.

## Туршилтын админ

Өгөгдлийн сан анх үүсэхэд автоматаар нэмэгдэнэ (`lib/core/config.dart`).

| Утас | Нууц үг |
|---|---|
| `99000000` | `admin123` |

Аппаас бүртгүүлсэн хүн үргэлж «Хэрэглэгч» ролетой.
Админ Firebase Auth-д ч мөн бүртгэлтэй (`99000000@silkroad.app`), Firestore-д `users/{uid}.role = 'admin'`.

## Firebase

- Төсөл: `silk-road-1707a`, Firestore (Standard, `asia-east2`), Authentication: Email/Password.
- Security Rules: `firestore.rules` → `firebase deploy --only firestore:rules`
- Нэмэлт сангууд: `firebase_core`, `firebase_auth`, `cloud_firestore` (даалгаврын Firebase шаардлага), `material_ui` (Flutter-ийн Material сан).

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
