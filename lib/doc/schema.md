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
