"""
Хөгжүүлэлтийн эхлэлийн өгөгдөл.

    python manage.py seed_data
    python manage.py seed_data --places 50 --reviews

ЖИЧ: газруудын нэр, байршил нь ДЭМО өгөгдөл. Бодит мэдээллийг
админ эсвэл импортын скриптээр оруулна.
"""

import random
from datetime import time

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django.db import transaction

from apps.places.models import Amenity, Category, Cuisine, OpeningHour, Place

User = get_user_model()

CATEGORIES = [
    ("Ресторан", "Restaurant", "restaurant", 10),
    ("Кафе", "Cafe", "local_cafe", 20),
    ("Баар & Паб", "Bar & Pub", "sports_bar", 30),
    ("Болзооны газар", "Date spot", "favorite", 40),
    ("Шарлагын газар", "BBQ & Grill", "outdoor_grill", 50),
    ("Амттаны газар", "Dessert", "cake", 60),
]

CUISINES = [
    ("Монгол", "🇲🇳"),
    ("Солонгос", "🇰🇷"),
    ("Япон", "🇯🇵"),
    ("Хятад", "🇨🇳"),
    ("Итали", "🇮🇹"),
    ("Европ", "🍽"),
    ("Америк", "🍔"),
    ("Энэтхэг", "🇮🇳"),
    ("Вегетариан", "🥗"),
    ("Далайн хоол", "🦐"),
    ("Фьюжн", "✨"),
]

AMENITIES = [
    ("Үнэгүй Wi-Fi", "wifi", False),
    ("Зогсоол", "local_parking", False),
    ("Террас", "deck", True),
    ("Амьд хөгжим", "music_note", True),
    ("Романтик орчин", "favorite_border", True),
    ("Тусгаарлагдсан ширээ", "chair", True),
    ("Хүүхдийн булан", "child_care", False),
    ("Картаар төлөх", "credit_card", False),
    ("Тамхины өрөө", "smoking_rooms", False),
    ("Үзэмжтэй цонх", "landscape", True),
    ("Тэргэнцэрт ээлтэй", "accessible", False),
    ("Гэрээс авч явах", "takeout_dining", False),
]

DISTRICTS = [
    ("Сүхбаатар", 47.9200, 106.9180),
    ("Чингэлтэй", 47.9280, 106.9050),
    ("Баянзүрх", 47.9150, 106.9700),
    ("Хан-Уул", 47.8800, 106.8900),
    ("Баянгол", 47.9100, 106.8600),
    ("Сонгинохайрхан", 47.9000, 106.7800),
]

NAME_PARTS_A = [
    "Модерн",
    "Хүрээ",
    "Алтан",
    "Цэнхэр",
    "Наран",
    "Сарны",
    "Говь",
    "Хангай",
    "Урт",
    "Шинэ",
    "Хас",
    "Тэнгэр",
    "Өргөө",
    "Нуур",
    "Сүлд",
]
NAME_PARTS_B = [
    "Номадс",
    "Гэр",
    "Терраса",
    "Кофе",
    "Хаус",
    "Лаунж",
    "Гарден",
    "Китчен",
    "Бистро",
    "Студио",
    "Клуб",
    "Корнер",
    "Роастерс",
    "Табл",
    "Плаза",
]


class Command(BaseCommand):
    help = "Хөгжүүлэлтийн демо өгөгдөл үүсгэнэ"

    def add_arguments(self, parser):
        parser.add_argument("--places", type=int, default=40, help="Үүсгэх газрын тоо")
        parser.add_argument("--reviews", action="store_true", help="Санамсаргүй үнэлгээ нэмэх")
        parser.add_argument("--flush", action="store_true", help="Хуучин демо өгөгдлийг устгах")

    @transaction.atomic
    def handle(self, *args, **options):
        if options["flush"]:
            Place.objects.all().delete()
            self.stdout.write(self.style.WARNING("Хуучин газрууд устлаа."))

        categories = self._seed_categories()
        cuisines = self._seed_cuisines()
        amenities = self._seed_amenities()
        places = self._seed_places(options["places"], categories, cuisines, amenities)

        if options["reviews"]:
            self._seed_reviews(places)

        self.stdout.write(self.style.SUCCESS(f"Бэлэн! {len(places)} газар үүслээ."))
        self.stdout.write("Админ хэрэглэгч үүсгэх:  python manage.py createsuperuser")

    def _seed_categories(self):
        result = []
        for name, name_en, icon, order in CATEGORIES:
            obj, _ = Category.objects.get_or_create(
                name=name, defaults={"name_en": name_en, "icon": icon, "order": order}
            )
            result.append(obj)
        self.stdout.write(f"  Ангилал: {len(result)}")
        return result

    def _seed_cuisines(self):
        result = []
        for name, emoji in CUISINES:
            obj, _ = Cuisine.objects.get_or_create(name=name, defaults={"emoji": emoji})
            result.append(obj)
        self.stdout.write(f"  Хоолны төрөл: {len(result)}")
        return result

    def _seed_amenities(self):
        result = []
        for name, icon, date_friendly in AMENITIES:
            obj, _ = Amenity.objects.get_or_create(
                name=name, defaults={"icon": icon, "is_date_friendly": date_friendly}
            )
            result.append(obj)
        self.stdout.write(f"  Онцлог: {len(result)}")
        return result

    def _seed_places(self, count, categories, cuisines, amenities):
        places = []
        for i in range(count):
            district, base_lat, base_lng = random.choice(DISTRICTS)
            name = f"{random.choice(NAME_PARTS_A)} {random.choice(NAME_PARTS_B)}"
            if Place.objects.filter(name=name).exists():
                name = f"{name} {i + 1}"

            place = Place.objects.create(
                name=name,
                short_description="Демо өгөгдөл — бодит мэдээллээр солино уу.",
                description=(
                    f"{district} дүүрэгт байрлах {name}. Энэ бол хөгжүүлэлтийн "
                    "туршилтын тайлбар текст."
                ),
                category=random.choice(categories),
                address=f"{district} дүүрэг, {random.randint(1, 20)}-р хороо, "
                f"{random.randint(1, 99)}-р байр",
                district=district,
                latitude=round(base_lat + random.uniform(-0.02, 0.02), 6),
                longitude=round(base_lng + random.uniform(-0.03, 0.03), 6),
                phone=f"+976 {random.randint(8800, 9999)}{random.randint(1000, 9999)}",
                price_level=random.choice([1, 2, 2, 3, 3, 4]),
                average_check=random.choice([8000, 15000, 25000, 40000, 60000, 90000]),
                capacity=random.choice([20, 40, 60, 100, 150]),
                accepts_reservation=random.random() > 0.4,
                has_delivery=random.random() > 0.6,
                status=Place.Status.PUBLISHED,
                is_featured=random.random() > 0.85,
                is_verified=random.random() > 0.7,
            )
            place.cuisines.set(random.sample(cuisines, k=random.randint(1, 3)))

            # Онцлогийг санамсаргүй сугалвал бараг бүх газар болзоонд
            # тохиромжтой болж, шүүлтүүр утгагүй болно. Тиймээс энгийн
            # онцлогийг өгөөмөр, болзооных нь ховор тараана.
            common = [a for a in amenities if not a.is_date_friendly]
            romantic = [a for a in amenities if a.is_date_friendly]
            chosen = random.sample(common, k=min(random.randint(2, 4), len(common)))
            if random.random() < 0.3:  # ~30% нь болзоонд тохиромжтой
                chosen += random.sample(romantic, k=min(random.randint(1, 2), len(romantic)))
            place.amenities.set(chosen)

            for weekday in range(7):
                closed = weekday == 0 and random.random() > 0.8
                OpeningHour.objects.create(
                    place=place,
                    weekday=weekday,
                    is_closed=closed,
                    opens_at=None if closed else time(random.choice([8, 9, 10, 11])),
                    closes_at=None if closed else time(random.choice([21, 22, 23])),
                )
            places.append(place)
        self.stdout.write(f"  Газар: {len(places)}")
        return places

    def _seed_reviews(self, places):
        from apps.reviews.models import Review

        users = list(User.objects.all()[:20])
        if not users:
            for i in range(10):
                users.append(
                    User.objects.create_user(
                        email=f"demo{i}@yuhiihve.mn",
                        password="demo12345",
                        display_name=f"Демо хэрэглэгч {i + 1}",
                    )
                )
            self.stdout.write(f"  Демо хэрэглэгч: {len(users)} (нууц үг: demo12345)")

        created = 0
        for place in places:
            for user in random.sample(users, k=min(random.randint(0, 8), len(users))):
                rating = random.choices([5, 4, 3, 2, 1], weights=[35, 30, 20, 10, 5])[0]
                _, made = Review.objects.get_or_create(
                    place=place,
                    author=user,
                    defaults={
                        "rating": rating,
                        "rating_food": max(1, min(5, rating + random.randint(-1, 1))),
                        "rating_service": max(1, min(5, rating + random.randint(-1, 1))),
                        "rating_ambience": max(1, min(5, rating + random.randint(-1, 1))),
                        "title": random.choice(
                            ["Гоё газар", "Дахиад очно", "Боломжийн", "Санал болгоё", "Муугүй"]
                        ),
                        "body": "Демо сэтгэгдэл — туршилтын өгөгдөл.",
                    },
                )
                created += int(made)
        self.stdout.write(f"  Үнэлгээ: {created}")
