# API лавлах

Үндсэн хаяг: `/api/v1/`
Интерактив баримт: `/api/docs/` (Swagger), `/api/redoc/`

## Нэвтрэлт

JWT. Нэвтэрсний дараа `Authorization: Bearer <access>` толгой илгээнэ.

| Метод | Зам | Тайлбар |
|---|---|---|
| POST | `/auth/register/` | Бүртгүүлэх → хэрэглэгч + токен |
| POST | `/auth/login/` | `email`, `password` → `access`, `refresh` |
| POST | `/auth/token/refresh/` | `refresh` → шинэ `access` |
| POST | `/auth/logout/` | `refresh`-ийг хар жагсаалтад оруулна |
| GET/PATCH | `/auth/me/` | Өөрийн профайл |
| POST | `/auth/me/password/` | Нууц үг солих |

Access токен 60 минут, refresh 30 хоног. Refresh ашиглах бүрт шинэчлэгдэнэ
(rotation), хуучин нь хүчингүй болно.

## Газрууд

| Метод | Зам | Тайлбар |
|---|---|---|
| GET | `/places/` | Жагсаалт — шүүлтүүр, хуудаслалттай |
| GET | `/places/{slug}/` | Дэлгэрэнгүй (үзэлт бүртгэнэ) |
| POST | `/places/` | Шинэ газар санал болгох (нэвтэрсэн) |
| GET | `/places/nearby/?lat=&lng=&radius_km=` | Ойролцоох, зайгаар эрэмбэлсэн |
| GET | `/places/featured/` | Онцлох 10 |
| GET | `/places/categories/` | Ангилалууд |
| GET | `/places/cuisines/` | Хоолны төрлүүд |
| GET | `/places/amenities/` | Үйлчилгээний онцлогууд |

### Шүүлтүүр

```
?category=restoran          Ангиллын slug
&cuisine=mongol,koreon      Таслалаар — аль нэг нь таарвал (OR)
&amenity=wi-fi,terras       Таслалаар — бүгд байх ёстой (AND)
&district=Сүхбаатар
&price_min=1&price_max=3    Үнийн түвшин 1–4
&check_max=25000            Дундаж чек дээд хязгаар
&rating_min=4.0
&open_now=true              Яг одоо нээлттэй
&date_spot=true             Болзоонд тохиромжтой
&ordering=-ranking_score    Эрэмбэ
&search=кофе                Чөлөөт текст
&page=2&page_size=20
```

Эрэмбийн утгууд: `-ranking_score`, `-rating_avg`, `-rating_count`,
`-favorite_count`, `-created_at`, `average_check` (урдах `-` нь буурахыг заана).

`lat` ба `lng` дамжуулбал үр дүн бүрт `distance_km` нэмэгдэнэ.

## Үнэлгээ

| Метод | Зам | Тайлбар |
|---|---|---|
| GET | `/reviews/?place={slug}` | Газрын үнэлгээнүүд |
| POST | `/reviews/` | Шинэ үнэлгээ (нэг газарт нэг удаа) |
| PATCH/DELETE | `/reviews/{uuid}/` | Зөвхөн зохиогч |
| GET | `/reviews/mine/` | Миний үнэлгээнүүд |
| POST/DELETE | `/reviews/{uuid}/helpful/` | "Хэрэгтэй" санал |
| POST | `/reviews/{uuid}/report/` | Гомдол мэдүүлэх |

Үнэлгээ үүсэх/өөрчлөгдөх бүрт тухайн газрын `rating_avg`, `rating_count`,
`ranking_score` шууд дахин бодогдоно (signal).

## Хадгалсан

| Метод | Зам | Тайлбар |
|---|---|---|
| GET | `/favorites/` | Миний хадгалсан газрууд |
| POST | `/favorites/toggle/{slug}/` | Хадгалах/хасах → `{favorited, favorite_count}` |
| GET/POST | `/favorites/collections/` | Жагсаалтууд |
| POST | `/favorites/collections/{uuid}/items/` | Жагсаалтад газар нэмэх |
| DELETE | `/favorites/collections/{uuid}/items/{slug}/` | Хасах |

## Рэнкинг

| Метод | Зам | Тайлбар |
|---|---|---|
| GET | `/ranking/top/?category=&limit=` | Шилдэг — `rank` талбартай |
| GET | `/ranking/trending/?days=7` | Сүүлийн үеийн идэвхээр |
| GET | `/ranking/leaderboard/` | Ангилал бүрээр топ 5 |
| GET | `/ranking/history/{slug}/` | Байрлалын түүх (график) |

## Хайлт

| Метод | Зам | Тайлбар |
|---|---|---|
| GET | `/search/?q=` | Trigram хайлт — бичгийн алдаа тэвчинэ |
| GET | `/search/autocomplete/?q=` | Бичих үед гарах санал |

---

## Алдааны формат

Бүх алдаа ижил бүтэцтэй ирнэ:

```json
{
  "error": {
    "code": "validation_error",
    "message": "Оруулсан мэдээлэл буруу байна.",
    "details": {
      "email": ["Энэ и-мэйл бүртгэлтэй байна."]
    }
  }
}
```

`details` нь талбарын нэр → алдааны жагсаалт. Формд шууд харуулахад тохиромжтой.
Flutter тал дээр `AppException.errorFor('email')`-ээр авна.

## Хуудаслалт

```json
{
  "count": 142,
  "page": 2,
  "pages": 8,
  "page_size": 20,
  "next": "http://localhost:8000/api/v1/places/?page=3",
  "previous": "http://localhost:8000/api/v1/places/?page=1",
  "results": [ ... ]
}
```

## Хязгаарлалт (throttle)

- Нэвтрээгүй: 120 хүсэлт / минут
- Нэвтэрсэн: 600 хүсэлт / минут
