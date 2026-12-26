# Silk Road Cargo

Ачаа хянах Flutter апп. Хэрэглэгч ачаагаа бүртгэж, хүргэлтийн явцаа хянана.
Админ бүх ачааг харж, жинлэж, үнийг тооцоолж, төлвийг ахиулна.

- **Хэрэглэгч:** ачааны жагсаалт, нэмэх, засах, устгах. Засах, устгах нь зөвхөн «Бүртгүүлсэн» төлөвт.
- **Админ:**
  - бүх ачааны жагсаалт;
  - төлөв ба хугацаагаар шүүх;
  - трак код, утас, нэрээр хайх;
  - жин оруулахад үнэ автоматаар тооцоологдоно;
  - төлвийг нэг алхмаар урагшлуулна.
- **Төлөв:** Бүртгүүлсэн → Агуулахад ирсэн → Тээвэрлэж байна → УБ-д ирсэн → Олгосон.
- **Үнэ:** `max(3,000₮, жин × 3,000₮/кг)`. Тариф = 2,500 + 100 × оюутны кодын сүүлийн цифр (`lib/core/config.dart`).

## Ажиллуулах

```bash
flutter pub get
flutter run
```

Security Rules-ийг Firebase руу илгээх (`firestore.rules` өөрчлөгдөх бүрт):

```bash
firebase deploy --only firestore:rules
```

## APK

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk (~61 MB, arm64 + arm32 + x86_64)

adb install -r build/app/outputs/flutter-apk/app-release.apk
```

- Утсан дээр суулгахдаа «Тодорхойгүй эх сурвалжаас суулгах»-ыг зөвшөөрнө.
- Хэмжээг багасгах бол `flutter build apk --release --split-per-abi`. Ихэнх утсанд `app-arm64-v8a-release.apk` тохирно.
- Release хувилбар одоогоор Flutter-ийн debug түлхүүрээр гарын үсэг зурагдсан (`android/app/build.gradle.kts`). Play Store-д оруулах бол өөрийн keystore үүсгэх шаардлагатай.
- Апп-ын нэр «Silk Road Cargo», package `mn.edu.silk_road`. Утсан дээр интернет шаардлагатай: Firebase-ээр нэвтэрч, ачааг синк хийнэ.

### Туршилтын админ

Өгөгдлийн сан анх үүсэхэд автоматаар нэмэгдэнэ (`lib/core/config.dart`).

| Утас | Нууц үг |
|---|---|
| `99000000` | `admin123` |

- Аппаас бүртгүүлсэн хүн үргэлж «Хэрэглэгч» ролетой байна.
- Админ Firebase Auth-д `99000000@silkroad.app` и-мэйлээр бүртгэлтэй, Firestore-д `users/{uid}.role = 'admin'`.

## Архитектур

UI, төлөв, өгөгдлийн давхарга тусдаа. Дээд давхарга зөвхөн доод давхаргынхаа интерфэйсийг мэднэ.

| Давхарга | Хавтас | Үүрэг |
|---|---|---|
| UI | `lib/ui/` | Дэлгэц, виджет. Өгөгдлийг Provider-оос авна, SQL болон Firestore-ыг мэдэхгүй. |
| Төлөв | `lib/state/` | `ChangeNotifier`: жагсаалт, ачаалж буй / алдаа төлөв, шүүлт. |
| Өгөгдөл | `lib/data/` | Repository: SQLite (`local/`), Firestore (`remote/`), тэдгээрийн синк. |
| Домэйн | `lib/domain/` | Модель, үнэ, төлвийн дүрэм, эрх, шүүлт. Flutter-ээс хамааралгүй цэвэр Dart. |
| Навигаци | `lib/router/` | go_router, ролийн хамгаалалт (`authRedirect`). |

Эрх (`Permissions`) ба дүрмийг (`ShipmentRules`) UI нь товч харуулах эсэхээ шийдэхэд ашиглана. Repository мөн үүнийг дахин шалгадаг, Firestore дээр Security Rules гурав дахь удаагаа шалгана.

Жагсаалт бүр ачаалж буй, алдаа, хоосон, өгөгдөлтэй гэсэн 4 төлөвтэй (`lib/ui/common/`: `LoadingView`, `ErrorView`, `EmptyView`).

## Загвар

UI-г Figma-ийн загвараар хийсэн (360 × 800, 12 дэлгэц, «Загварын сан»). Өнгө, фонт нь `lib/ui/theme/`-д байна.

- **Илгээмжийн дүр** (`assets/mascot/`): Figma-ийн эх зураг, 1024 × 1024, тунгалаг дэвсгэртэй.
  - `wave`: splash, нэвтрэх;
  - `sleep`: хоосон жагсаалт;
  - `confused`: алдаа;
  - `fly`: тээвэрлэж буй ачаа.
- **Апп-ын дүрс** (Figma «Аппын дүрс · Тэмээ»):
  - iOS: `ios/Runner/Assets.xcassets/AppIcon.appiconset/`;
  - Android 8+: adaptive icon, ногоон `#6FD98A` дэвсгэр + тэмээ (`mipmap-anydpi-v26/`, `drawable-*/ic_launcher_foreground.png`);
  - хуучин Android: `mipmap-*/ic_launcher.png`.

## Өгөгдөл: SQLite + Firebase

Схем, синкийн дэлгэрэнгүй: [`lib/doc/schema.md`](lib/doc/schema.md).

- **SQLite (sqflite)** нь төхөөрөмж дээрх хуулбар, интернетгүй үед ч ажиллана. Хэрэглэгч (нууц үгийн hash), ачаа, төлвийн түүхийг хадгална.
- **Firebase Auth** нэвтрэлтийг хариуцна. Утасны дугаарыг `99112233@silkroad.app` хэлбэрийн и-мэйл болгож ашиглана.
- **Cloud Firestore** нь серверийн хуулбар: `users/{uid}`, `shipments/{trackingCode}`, `shipments/{code}/history`.
- **Синк** (`SyncedShipmentRepository`):
  - Бичихэд эхлээд SQLite (эрх ба дүрэм шалгагдаж, ойлгомжтой алдааны мессеж гарна), дараа нь Firestore.
  - Жагсаалт нээх бүрт серверээс татаж SQLite-д буулгана.
  - Интернетгүй үед SQLite-ийн хуулбар харагдана. Firestore SDK бичих хүсэлтүүдийг хадгалж, холболт сэргэмэгц илгээнэ.

### Security Rules (`firestore.rules`)

Роль клиентээс биш, `users/{uid}.role` баримтаас уншигдана.

- Хэрэглэгч `role: 'admin'` баримт үүсгэж чадахгүй, роль хэзээ ч өөрчлөгдөхгүй.
- Хэрэглэгч:
  - зөвхөн өөрийн ачааг уншина;
  - ачааг «Бүртгүүлсэн», жингүй байдлаар үүсгэнэ;
  - зөвхөн «Бүртгүүлсэн» төлөвт тайлбараа засаж, ачаагаа устгана.
- Админ:
  - бүх ачааг уншина;
  - зөвхөн жин, үнэ, төлвийг өөрчилнө;
  - төлөв зөвхөн нэг алхам урагшилна;
  - жинг зөвхөн «Агуулахад ирсэн» төлөвт оруулна;
  - жингүй ачаа «Тээвэрлэж байна» болохгүй.
- Төлвийн түүх өөрчлөгдөхгүй.

## Сангууд ба шалтгаан

Даалгаврын үндсэн шаардлага: Flutter, Dart 3, **provider** (төлөв), **go_router** (навигаци), **sqflite** (SQLite). Бусад сангийн шалтгаан:

| Сан | Шалтгаан |
|---|---|
| `firebase_core`, `firebase_auth`, `cloud_firestore` | Даалгаврын Firebase шаардлага: нэвтрэлт, серверийн өгөгдөл, Security Rules. |
| `material_ui` | Flutter-ийн албан ёсны Material Design сан. Flutter SDK-аас тусдаа багц болж гарсан тул UI виджетүүдийг эндээс импортолно. |
| `shared_preferences` | Нэвтэрсэн хэрэглэгчийн id-г хадгалж, апп дахин нээгдэхэд session-ийг сэргээх. Ганц утгын тулд SQLite хүснэгт шаардлагагүй. |
| `crypto` | Нууц үгийг SQLite-д SHA-256 + salt hash-аар хадгалах, интернетгүй үед нэвтрэх. Нууц үг ил хадгалагдахгүй. |
| `path` | Өгөгдлийн сангийн файлын замыг платформоос үл хамааран угсрах (`join`). sqflite-ийн баримт бичигт зөвлөсөн арга. |
| `cupertino_icons` | Flutter-ийн анхны загвараас үлдсэн, iOS дүрсний фонт. |
| `sqflite_common_ffi` *(dev)* | SQLite-ийг утасгүйгээр, компьютер дээр unit тестэд ажиллуулах (`inMemoryDatabasePath`). |
| `flutter_lints` *(dev)* | `flutter analyze`-ийн зөвлөмжит дүрмүүд. |

Фонтуудыг (Montserrat, Manrope) `assets/fonts/`-д багтаасан тул `google_fonts` хэрэглээгүй. Тэр сан фонтыг интернетээс татдаг тул интернетгүй үед болон тестэд ажиллахгүй.

## Тест

```bash
flutter analyze   # No issues found!
flutter test      # 101 тест
```

| Хэсэг | Файл | Тоо |
|---|---|---|
| Үнэ | `pricing_test.dart` | 5 |
| Төлвийн дүрэм | `shipment_rules_test.dart` | 4 |
| Validator | `validators_test.dart` | 7 |
| Эрхийн шалгалт | `permissions_test.dart` | 4 |
| Router-ийн хамгаалалт | `auth_redirect_test.dart` | 5 |
| SQLite repository (CRUD, жин, төлөв) | `shipment_repository_test.dart` | 20 |
| SQLite ↔ Firestore синк | `synced_shipment_repository_test.dart` | 10 |
| Шүүлт, формат, Firestore хөрвүүлэлт, тохиргоо, hash | бусад | 14 |
| Provider (төлөвийн давхарга): ачаалалт, уралдааны нөхцөл, шүүлт, эрх | `providers_test.dart` | 9 |
| **Widget**: хэрэглэгч, админы бүтэн урсгал | `*_flow_test.dart`, `widget_test.dart` | 11 |
| **Widget**: хүргэлтийн явц | `status_timeline_test.dart` | 1 |
| **Widget**: бүх дэлгэц 320pt өргөн, фонт 1.3× үед давхцалгүй | `layout_test.dart` | 11 |

Синкийн тестүүд хоёр тусдаа SQLite («хоёр утас») болон санах ойн хуурамч Firestore (`test/fakes/fake_shipment_remote.dart`) ашиглана. Хуурамч Firestore нь Rules-ийн гол нөхцлүүдийг дуурайдаг. Харин `firestore.rules` файлыг өөрийг нь эмулятороор тестлээгүй.
