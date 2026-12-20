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

Security Rules-ийн гол санаа:

- `isAdmin()` = `get(/users/$(request.auth.uid)).data.role == 'admin'`
- `users/{uid}`: зөвхөн өөрөө эсвэл админ уншина. Хэрэглэгч өөрийн `role`-ийг `user`-ээс өөр болгож чадахгүй.
- `shipments`: хэрэглэгч зөвхөн `ownerUid == request.auth.uid` бичлэгээ уншина. Үүсгэхдээ `status == 'registered'`, `weightKg == null` байх ёстой. Засах, устгахыг зөвхөн `registered` төлөвт зөвшөөрнө.
- Жин, үнэ, төлөвийг зөвхөн админ өөрчилнө.
- `history`: хэрэглэгч уншина, зөвхөн админ бичнэ.
