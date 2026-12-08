# Yuhiihve (Юу хийх вэ?)

Монголын ресторан, кафе, болзооны газруудыг нээх, үнэлэх, эрэмбэлэх апп.

- **Mobile** — Flutter (Android / iOS / Web)
- **Backend** — Django + Django REST Framework
- **Database** — PostgreSQL

---

## Төслийн бүтэц

```
yuhiihve/
├── backend/                  Django API
│   ├── config/               Тохиргоо, URL, Celery
│   │   └── settings/         base / dev / prod / test
│   ├── apps/
│   │   ├── common/           Хуваалцсан суурь код (model, geo, pagination)
│   │   ├── accounts/         Хэрэглэгч, JWT нэвтрэлт
│   │   ├── places/           Газар, ангилал, цагийн хуваарь, зураг
│   │   ├── reviews/          Үнэлгээ, сэтгэгдэл, гомдол
│   │   ├── favorites/        Хадгалсан газар, жагсаалтууд
│   │   ├── ranking/          Рэнкийн тооцоолол, trending
│   │   └── search/           PostgreSQL trigram хайлт
│   ├── requirements/         base / dev / prod
│   └── tests/
│
├── mobile/                   Flutter апп
│   └── lib/
│       ├── core/             config, network, theme, router, storage
│       └── features/         auth, places, reviews, favorites,
│                             ranking, search, map, profile
│
├── backend/seed_assets/      Демо зураг (Unsplash, OFL-гүй, чөлөөт)
├── docs/                     API болон архитектурын баримт
└── scripts/                  Суурилуулах скриптүүд
```

Feature бүр `data/` (модель, repository) ба `presentation/` (дэлгэц, provider)
гэж хуваагддаг. Шинэ боломж нэмэхдээ `features/` дор шинэ хавтас үүсгэнэ.

---

## Эхлүүлэх

### 1. Урьдчилсан шаардлага

| Хэрэгсэл | Хувилбар |
|---|---|
| Python | 3.11+ |
| PostgreSQL | 14+ |
| Flutter | 3.24+ |

### 2. Backend

```bash
cd backend

# Виртуал орчин
python -m venv .venv
.venv\Scripts\activate          # Windows
# source .venv/bin/activate     # macOS / Linux

pip install -r requirements/dev.txt

# Тохиргоо
cp .env.example .env            # дараа нь .env-ээ засна

# Өгөгдлийн сан үүсгэх
createdb -U postgres yuhiihve

# Хүснэгтүүд
python manage.py migrate

# Админ хэрэглэгч
python manage.py createsuperuser

# Демо өгөгдөл (сонголттой)
python manage.py seed_data --places 40 --reviews
python manage.py seed_photos          # газруудад зураг хавсаргана

python manage.py runserver
```

> **Windows тэмдэглэл:** консол анхдагчаар cp1252 кодчлолтой тул кирилл үсэг
> хэвлэхэд унадаг. `manage.py` үүнийг автоматаар UTF-8 болгодог. Хэрэв өөрийн
> скрипт бичиж байгаа бол `PYTHONIOENCODING=utf-8` тохируулна уу.

Нээгдэх хаягууд:

| Хаяг | Юу вэ |
|---|---|
| http://localhost:8000/admin/ | Админ самбар |
| http://localhost:8000/api/docs/ | Swagger баримт |
| http://localhost:8000/api/v1/places/ | Газруудын API |
| http://localhost:8000/health/ | Эрүүл мэндийн шалгалт |

### 3. Mobile

```bash
cd mobile
flutter pub get
flutter run
```

**Чухал:** Андройд эмулятор `localhost` руу хандаж чаддаггүй. `lib/core/config/api_config.dart`
нь эмулятор дээр автоматаар `10.0.2.2` ашиглана. Бодит төхөөрөмж дээр
компьютерийнхээ IP-г дамжуулна:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.50:8000/api/v1
```

---

## Рэнк хэрхэн тооцогддог вэ

`backend/apps/ranking/services.py` дотор. Гурван хэсгээс бүрдэнэ:

1. **Үнэлгээний чанар (55%)** — Bayesian дундаж. Нэг л 5 одтой газар
   100 үнэлгээтэй 4.7-гийн дээр гарахгүй.
2. **Нэр хүнд (25%)** — үнэлгээ, хадгалалт, үзэлтийн логарифм.
   1000 үзэлт нь 100 үзэлтээс 10 дахин илүү жин авахгүй.
3. **Шинэлэг байдал (20%)** — сүүлийн идэвхээс хойших экспоненциал задрал
   (хагас задралын хугацаа 45 хоног).

Баталгаажсан газарт жижиг **нэмэгдэл** (`VERIFIED_BONUS`, анхдагчаар 1.0 оноо)
өгнө — үржүүлэгч биш. Тэнцүү үед ялгахаас бус бодит үнэлгээний зөрүүг дарахгүй.

**`is_featured` нь оноонд огт нөлөөлөхгүй.** Онцлох бол редакцийн байршуулалт:
нүүр хуудсанд өөрийн гэсэн хэсэгтэй, картан дээр тэмдэгтэй. Үүнийг оноонд
оруулбал 3.0★ газар 4.3★ газрыг давж, шилдгийн жагсаалт худал болно.
Үүнийг `tests/test_places_api.py` дотор тестээр хамгаалсан.

Жинг `settings.RANKING`-оос тохируулна. Оноо 6 цаг тутам Celery-гээр,
мөн үнэлгээ нэмэгдэх бүрт тухайн газрынх нь шууд дахин бодогдоно.

---

## Тест

```bash
cd backend && pytest              # Backend
cd mobile && flutter test         # Mobile
```

## Код шалгах

```bash
cd backend && ruff check . && black --check .
cd mobile && flutter analyze
```

---

## Дараагийн алхмууд

- [ ] Газар санал болгох форм (апп дотроос)
- [ ] Зураг байршуулах урсгал
- [ ] Push мэдэгдэл (FCM)
- [ ] Сошиал нэвтрэлт (Google / Facebook)
- [ ] Ширээ захиалах интеграц
- [ ] Монгол хэлний stemming-тай хайлт сайжруулах


---

## Дизайн

Өнгөний систем (`mobile/lib/core/theme/app_theme.dart`):

| Үүрэг | Гэрэл | Хар | Хаана |
|---|---|---|---|
| Үндсэн | `#0070DC` | `#6FB1F7` | товч, таб, холбоос |
| Төлөв | `#0F7F3B` | `#5FC98A` | "Нээлттэй" тэмдэг |
| Онцлох | `#FFC213` | `#FFC213` | од, "Онцлох", #1 медаль |
| Дэвсгэр | `#FAF7F2` | `#15131A` | дулаан саармаг |

**Шар өнгийг текстэд хэрэглэхгүй** — цагаан дээр 1.62:1 бөгөөд уншигдахгүй.
Зөвхөн дүүргэлт, дээр нь `onAmber` (`#1A1A1A`, 10.76:1). Үүнийг
`AppTheme._Pill`-д `onColor` параметрээр албадсан.

Фонт: **Manrope** (OFL). Кирилл Ө/Ү болон ₮ тэмдэгтэй. Variable фонтоос
тогтмол 5 жин гаргаж `mobile/assets/fonts/`-д байршуулсан — ажиллах үед
интернэт шаардахгүй.

Демо зургууд: Unsplash (Unsplash License — үнэгүй, арилжаанд ашиглаж болно).
Эдгээр нь **демо** зураг; бодит газруудын зургийг админаас оруулна.
