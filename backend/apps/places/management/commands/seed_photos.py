"""
Демо газруудад зураг хавсаргана.

    python manage.py seed_photos
    python manage.py seed_photos --reset

Зургууд нь `backend/seed_assets/places/` дотор. Эх сурвалж: Unsplash
(Unsplash License — үнэгүй, арилжааны зориулалтаар ашиглаж болно).

ЖИЧ: эдгээр нь ДЕМО зураг. Бодит газруудын зургийг эзэд нь эсвэл
админ оруулна.
"""

import random
from pathlib import Path

from django.conf import settings
from django.core.files import File
from django.core.management.base import BaseCommand, CommandError
from django.db import transaction

from apps.places.models import Place, PlacePhoto

ASSETS = Path(settings.BASE_DIR) / "seed_assets" / "places"

# Ангилал бүрт тохирох зургууд — файлын нэрээр биш, АГУУЛГААР нь ангилсан.
# (Жишээ нь coffee-4 нь виски тул баарт хамаарна.)
BY_CATEGORY = {
    "ресторан": [
        "restoran-1",
        "restoran-2",
        "restoran-3",
        "restoran-5",
        "restoran-6",
        "dessert-1",
        "food-2",
        "steak-1",
    ],
    "кафе": [
        "cafe-1",
        "cafe-3",
        "cafe-5",
        "bar-1",
        "bar-3",
        "coffee-5",
        "coffee-1",
        "coffee-2",
    ],
    "баар-паб": ["bar-2", "coffee-4", "restoran-5", "bar-3"],
    "болзооны-газар": ["cafe-2", "coffee-2", "coffee-5", "dessert-1", "restoran-2"],
    "шарлагын-газар": ["grill-2", "steak-1", "grill-1", "date-1"],
    "амттаны-газар": ["dessert-2", "bakery-1", "coffee-3", "coffee-5"],
}

# Хоолны ойрын зураг — хоёр дахь/гурав дахь зурагт тохиромжтой
FOOD_SHOTS = ["food-1", "food-3", "salad-1", "cafe-4", "date-1", "food-2"]

CAPTIONS = [
    "Доторх орчин",
    "Ширээний засал",
    "Онцлох хоол",
    "Нэвтрэх хэсэг",
    "Тухтай булан",
]


class Command(BaseCommand):
    help = "Демо газруудад зураг хавсаргана"

    def add_arguments(self, parser):
        parser.add_argument("--reset", action="store_true", help="Хуучин зургуудыг эхлээд устгах")

    @transaction.atomic
    def handle(self, *args, **options):
        if not ASSETS.exists():
            raise CommandError(f"Зургийн хавтас олдсонгүй: {ASSETS}")

        available = {p.stem: p for p in ASSETS.glob("*.jpg")}
        if not available:
            raise CommandError(f"{ASSETS} дотор зураг алга")

        if options["reset"]:
            count = PlacePhoto.objects.count()
            PlacePhoto.objects.all().delete()
            self.stdout.write(self.style.WARNING(f"{count} зураг устлаа."))

        places = Place.objects.select_related("category").all()
        if not places:
            raise CommandError("Газар алга. Эхлээд seed_data ажиллуулна уу.")

        attached = 0
        skipped = 0

        for place in places:
            if place.photos.exists():
                skipped += 1
                continue

            names = self._pick_for(place, available)
            for order, name in enumerate(names):
                path = available[name]
                with path.open("rb") as fh:
                    photo = PlacePhoto(
                        place=place,
                        caption=CAPTIONS[order % len(CAPTIONS)],
                        is_cover=(order == 0),
                        order=order,
                    )
                    # Файлын нэрийг газар тутамд давтагдахгүй болгоно
                    photo.image.save(f"{place.slug}-{order}.jpg", File(fh), save=True)
                attached += 1

        self.stdout.write(
            self.style.SUCCESS(
                f"Бэлэн! {attached} зураг хавсаргалаа"
                + (f", {skipped} газар аль хэдийн зурагтай." if skipped else ".")
            )
        )

    def _pick_for(self, place, available):
        """Ангилалд тохирох 2–4 зураг сонгоно. Эхнийх нь нүүр зураг."""
        slug = place.category.slug if place.category else ""
        pool = [n for n in BY_CATEGORY.get(slug, []) if n in available]

        if not pool:  # ангилал тохирохгүй бол бүх зургаас
            pool = list(available)

        random.shuffle(pool)
        chosen = pool[: random.randint(1, min(3, len(pool)))]

        # Хоолны ойрын зураг нэмж, галерейг амьд болгоно
        extras = [n for n in FOOD_SHOTS if n in available and n not in chosen]
        random.shuffle(extras)
        chosen += extras[: random.randint(0, 2)]

        return chosen
