```mermaid
erDiagram
    users ||--o{ shipments : "эзэмшинэ"
    shipments ||--|{ status_history : "түүхтэй"

    users {
        INTEGER id PK
        TEXT name
        TEXT phone UK
        TEXT password_hash
        TEXT salt
        TEXT role "user | admin"
        TEXT created_at
    }
    shipments {
        INTEGER id PK
        INTEGER owner_id FK
        TEXT tracking_code UK
        TEXT description
        REAL weight_kg "NULL = жинлээгүй"
        INTEGER price_mnt "NULL = жинлээгүй"
        TEXT status
        TEXT created_at
        TEXT updated_at
        INTEGER synced "1 = Firestore-д байгаа"
    }
    status_history {
        INTEGER id PK
        INTEGER shipment_id FK
        TEXT status
        TEXT changed_at
    }
```

## Төлөвийн утгууд (`status`)

Дараалал тогтмол: ачаа зөвхөн дараагийн төлөв рүү шилжинэ.

| # | `status` утга | Дэлгэц дээрх нэр |
|---|---|---|
| 1 | `registered` | Бүртгүүлсэн |
| 2 | `at_warehouse` | Агуулахад ирсэн |
| 3 | `in_transit` | Тээвэрлэж байна |
| 4 | `arrived_ub` | УБ-д ирсэн |
| 5 | `delivered` | Олгосон |

Огноонууд ISO-8601 TEXT хэлбэрээр хадгалагдана. `weight_kg`, `price_mnt` нь админ жинлэх хүртэл `NULL` байна.

## Моделиуд (`lib/domain/models/`)

| Хүснэгт | Dart модель |
|---|---|
| `users` | `AppUser` + `UserRole` |
| `shipments` | `Shipment` |
| `status_history` | `StatusHistory` |
| — | `ShipmentStatus` (enum, `next`) |

## SQLite CHECK дүрмүүд (даалгаврын 4-р хэсгээс)

| Багана | Дүрэм |
|---|---|
| `users.phone` | UNIQUE (давхардахгүй) |
| `users.role` | `user` эсвэл `admin` |
| `shipments.tracking_code` | UNIQUE, 8–20 тэмдэгт (латин үсэг/тоо, том үсгийг Dart validator шалгана) |
| `shipments.weight_kg` | `0 < жин ≤ 1000` эсвэл `NULL` |
| `shipments.price_mnt` | `≥ 3000` эсвэл `NULL` |
| `status` | Дээрх 5 утгын аль нэг |

Төлөвийн дараалал, «жинг зөвхөн Агуулахад ирсэн төлөвт» гэх мэт дүрмийг `lib/domain/shipment_rules.dart` шалгана.
Төлөв солих болон түүх бичих үйлдэл нэг transaction дотор хийгдэнэ.

## Firebase (Cloud Firestore)

SQLite нь төхөөрөмж дээрх өгөгдөл, Firestore нь серверийн хуулбар. Ролийг Security Rules хамгаална.

```
users/{uid}                          ← Firebase Auth uid
    name, phone, role, createdAt
shipments/{trackingCode}             ← трак код UNIQUE тул doc id болно
    ownerUid, ownerName, ownerPhone,
    description, weightKg, priceMnt,
    status, createdAt, updatedAt
shipments/{trackingCode}/history/{autoId}
    status, changedAt
```

Security Rules: [`firestore.rules`](../../firestore.rules) (deploy: `firebase deploy --only firestore:rules`).

- Роль `users/{uid}.role`-оос уншигдана. Хэрэглэгч зөвхөн `role: 'user'`-тэй баримт үүсгэнэ; `admin`-ийг зөвхөн `99000000@silkroad.app` авна. Роль хэзээ ч өөрчлөгдөхгүй.
- `shipments`: хэрэглэгч зөвхөн өөрийнхөө (`ownerUid`)-г уншина, `registered`, жингүй үүсгэнэ, зөвхөн `registered` төлөвт тайлбар засна, устгана.
- Админ: жин, үнэ, төлөв. Төлөв зөвхөн нэг алхам урагш; жин зөвхөн `at_warehouse` төлөвт (0 < жин ≤ 1000, үнэ ≥ 3000); жингүй ачаа `in_transit` болохгүй.
- `history`: өөрчлөгдөхгүй; админ бичнэ, хэрэглэгч зөвхөн анхны `registered` бичлэгийг ачаатайгаа хамт бичнэ.

### SQLite ↔ Firestore синк (`SyncedShipmentRepository`)

| Үйлдэл | Дараалал |
|---|---|
| Нэмэх, засах, жинлэх, төлөв солих | SQLite (эрх, дүрэм, ойлгомжтой алдаа) → Firestore (Rules). Сервер татгалзвал SQLite-ийг серверийн утгаар сэргээнэ. |
| Устгах | Firestore → SQLite (татгалзвал юу ч өөрчлөгдөхгүй). |
| Жагсаалт | Серверээс татаж SQLite-д буулгана (`synced = 1`), SQLite-аас харуулна. |
| Интернетгүй | SQLite-ийн хуулбар харагдана. Бичих хүсэлтийг Firestore SDK хадгалж, холболт сэргэхэд илгээнэ. |

- Сервер дээр байхгүй мөр: `synced = 1` бол өөр төхөөрөмжөөс устгагдсан → SQLite-аас устгана; `synced = 0` бол хараахан илгээгдээгүй → илгээнэ.
- Интернетгүй үед SQLite-аар нэвтэрсэн (Firebase-гүй) бол шинэ ачаа дараа илгээгдэнэ; сервер дээрх ачааг засах, устгах, админы үйлдэл хийх боломжгүй.
- Админы төхөөрөмж дээр эзэмшигчийн `users` мөр байхгүй бол нэр, утастай (hash-гүй) мөр нэмэгдэнэ.
- Серверээс кэш биш, заавал серверээс уншина (`Source.server`): дутуу кэшээр «устсан» гэж дүгнэхгүй.

Нэвтрэлт: Firebase Auth (Email/Password), утас → `99112233@silkroad.app`. Амжилттай нэвтрэх бүрт SQLite `users` мөр (`firebase_uid`, шинэ hash) шинэчлэгдэнэ; интернетгүй үед SQLite-аар нэвтэрнэ.
