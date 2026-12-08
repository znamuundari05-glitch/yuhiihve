from decimal import Decimal

from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models
from django.utils.translation import gettext_lazy as _

from apps.common.models import SoftDeleteModel, TimeStampedModel, UUIDModel, unique_slugify


class Category(TimeStampedModel):
    """Ресторан / Кафе / Баар / Болзооны газар гэх мэт."""

    name = models.CharField(_("нэр"), max_length=60, unique=True)
    name_en = models.CharField(_("англи нэр"), max_length=60, blank=True)
    slug = models.SlugField(max_length=70, unique=True, allow_unicode=True)
    icon = models.CharField(_("икон"), max_length=40, blank=True, help_text="Flutter icon нэр")
    description = models.TextField(_("тайлбар"), blank=True)
    order = models.PositiveSmallIntegerField(_("эрэмбэ"), default=100)
    is_active = models.BooleanField(default=True)

    class Meta:
        verbose_name = _("ангилал")
        verbose_name_plural = _("ангилалууд")
        ordering = ["order", "name"]

    def __str__(self):
        return self.name

    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = unique_slugify(self, self.name)
        super().save(*args, **kwargs)


class Cuisine(models.Model):
    """Хоолны төрөл — Монгол, Солонгос, Итали, Вегетариан…"""

    name = models.CharField(_("нэр"), max_length=60, unique=True)
    slug = models.SlugField(max_length=70, unique=True, allow_unicode=True)
    emoji = models.CharField(max_length=8, blank=True)

    class Meta:
        verbose_name = _("хоолны төрөл")
        verbose_name_plural = _("хоолны төрлүүд")
        ordering = ["name"]

    def __str__(self):
        return self.name

    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = unique_slugify(self, self.name)
        super().save(*args, **kwargs)


class Amenity(models.Model):
    """Үйлчилгээний онцлог — Wi-Fi, зогсоол, террас, амьд хөгжим…"""

    name = models.CharField(_("нэр"), max_length=60, unique=True)
    slug = models.SlugField(max_length=70, unique=True, allow_unicode=True)
    icon = models.CharField(max_length=40, blank=True)
    # Болзоонд ач холбогдолтой эсэх (романтик орчин, тусгаарлагдсан ширээ…)
    is_date_friendly = models.BooleanField(default=False)

    class Meta:
        verbose_name = _("онцлог")
        verbose_name_plural = _("онцлогууд")
        ordering = ["name"]

    def __str__(self):
        return self.name

    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = unique_slugify(self, self.name)
        super().save(*args, **kwargs)


class PlaceQuerySet(models.QuerySet):
    def published(self):
        return self.filter(status=Place.Status.PUBLISHED, deleted_at__isnull=True)

    def with_relations(self):
        return (
            self.select_related("category")
            .prefetch_related("cuisines", "amenities", "photos")
            .with_open_status()
        )

    def with_open_status(self):
        """
        `is_open_annotated` талбар нэмнэ — яг одоо нээлттэй эсэх.

        Нэг дэд асуулгаар бодно. Place.is_open_now шинж чанарыг жагсаалтад
        дуудвал газар тутамд нэг асуулга явуулж N+1 үүсгэнэ.
        """
        from django.utils import timezone

        now = timezone.localtime()
        today_hours = OpeningHour.objects.filter(
            place=models.OuterRef("pk"),
            weekday=now.weekday(),
            is_closed=False,
            opens_at__lte=now.time(),
            closes_at__gte=now.time(),
        )
        return self.annotate(is_open_annotated=models.Exists(today_hours))

    def top_ranked(self):
        return self.published().order_by("-ranking_score", "-rating_avg")


class Place(TimeStampedModel, SoftDeleteModel, UUIDModel):
    """Ресторан, кафе, болзооны газар."""

    class Status(models.TextChoices):
        DRAFT = "draft", _("Ноорог")
        PENDING = "pending", _("Хянагдаж буй")
        PUBLISHED = "published", _("Нийтлэгдсэн")
        CLOSED = "closed", _("Хаагдсан")

    class PriceLevel(models.IntegerChoices):
        CHEAP = 1, "₮"
        MODERATE = 2, "₮₮"
        EXPENSIVE = 3, "₮₮₮"
        LUXURY = 4, "₮₮₮₮"

    # --- Үндсэн мэдээлэл ---
    name = models.CharField(_("нэр"), max_length=150, db_index=True)
    name_en = models.CharField(_("англи нэр"), max_length=150, blank=True)
    slug = models.SlugField(max_length=170, unique=True, allow_unicode=True)
    description = models.TextField(_("тайлбар"), blank=True)
    short_description = models.CharField(_("товч тайлбар"), max_length=200, blank=True)

    category = models.ForeignKey(
        Category, on_delete=models.PROTECT, related_name="places", verbose_name=_("ангилал")
    )
    cuisines = models.ManyToManyField(
        Cuisine, blank=True, related_name="places", verbose_name=_("хоолны төрөл")
    )
    amenities = models.ManyToManyField(
        Amenity, blank=True, related_name="places", verbose_name=_("онцлогууд")
    )

    # --- Байршил ---
    address = models.CharField(_("хаяг"), max_length=255)
    district = models.CharField(_("дүүрэг"), max_length=60, blank=True, db_index=True)
    city = models.CharField(_("хот"), max_length=60, default="Улаанбаатар", db_index=True)
    latitude = models.DecimalField(
        _("өргөрөг"),
        max_digits=9,
        decimal_places=6,
        validators=[MinValueValidator(Decimal("-90")), MaxValueValidator(Decimal("90"))],
        db_index=True,
    )
    longitude = models.DecimalField(
        _("уртраг"),
        max_digits=9,
        decimal_places=6,
        validators=[MinValueValidator(Decimal("-180")), MaxValueValidator(Decimal("180"))],
        db_index=True,
    )

    # --- Холбоо барих ---
    phone = models.CharField(_("утас"), max_length=30, blank=True)
    website = models.URLField(_("вэб"), blank=True)
    facebook = models.URLField(_("Facebook"), blank=True)
    instagram = models.CharField(_("Instagram"), max_length=100, blank=True)
    email = models.EmailField(blank=True)

    # --- Шинж чанар ---
    price_level = models.PositiveSmallIntegerField(
        _("үнийн түвшин"), choices=PriceLevel.choices, default=PriceLevel.MODERATE, db_index=True
    )
    average_check = models.PositiveIntegerField(
        _("дундаж чек (₮)"), null=True, blank=True, help_text="Нэг хүнд ногдох дундаж зарцуулалт"
    )
    capacity = models.PositiveIntegerField(_("багтаамж"), null=True, blank=True)
    accepts_reservation = models.BooleanField(_("захиалга авдаг"), default=False)
    has_delivery = models.BooleanField(_("хүргэлттэй"), default=False)

    # --- Төлөв ба эзэмшил ---
    status = models.CharField(
        _("төлөв"), max_length=12, choices=Status.choices, default=Status.PENDING, db_index=True
    )
    is_featured = models.BooleanField(_("онцлох"), default=False, db_index=True)
    is_verified = models.BooleanField(_("баталгаажсан"), default=False)
    owner = models.ForeignKey(
        "accounts.User",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="owned_places",
        verbose_name=_("эзэмшигч"),
    )
    submitted_by = models.ForeignKey(
        "accounts.User",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="submitted_places",
        verbose_name=_("нэмсэн хэрэглэгч"),
    )

    # --- Кэшлэсэн статистик (ranking апп бөглөнө) ---
    rating_avg = models.DecimalField(
        _("дундаж үнэлгээ"), max_digits=3, decimal_places=2, default=0, db_index=True
    )
    rating_count = models.PositiveIntegerField(_("үнэлгээний тоо"), default=0)
    ranking_score = models.FloatField(_("рэнкийн оноо"), default=0, db_index=True)
    favorite_count = models.PositiveIntegerField(_("хадгалсан тоо"), default=0)
    view_count = models.PositiveIntegerField(_("үзсэн тоо"), default=0)

    objects = PlaceQuerySet.as_manager()

    class Meta:
        verbose_name = _("газар")
        verbose_name_plural = _("газрууд")
        ordering = ["-ranking_score", "-rating_avg", "name"]
        indexes = [
            models.Index(fields=["status", "-ranking_score"], name="place_status_rank_idx"),
            models.Index(fields=["category", "status"], name="place_cat_status_idx"),
            models.Index(fields=["latitude", "longitude"], name="place_latlng_idx"),
            models.Index(fields=["city", "district"], name="place_city_district_idx"),
        ]
        constraints = [
            models.CheckConstraint(
                condition=models.Q(latitude__gte=-90) & models.Q(latitude__lte=90),
                name="place_lat_range",
            ),
            models.CheckConstraint(
                condition=models.Q(longitude__gte=-180) & models.Q(longitude__lte=180),
                name="place_lng_range",
            ),
        ]

    def __str__(self):
        return self.name

    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = unique_slugify(self, self.name)
        super().save(*args, **kwargs)

    @property
    def cover_photo(self):
        """
        Нүүр зураг.

        `.filter(...)` нь prefetch-ийн кэшийг ТОЙРЧ шинэ асуулга явуулдаг тул
        жагсаалтад газар тутамд нэг асуулга нэмж N+1 үүсгэнэ. Иймд
        `.all()`-оор кэшийг авч Python дээр шүүнэ.
        """
        photos = list(self.photos.all())
        if not photos:
            return None
        return next((p for p in photos if p.is_cover), photos[0])

    @property
    def is_open_now(self):
        """Яг одоо нээлттэй эсэх."""
        from django.utils import timezone

        now = timezone.localtime()
        today = now.weekday()
        return self.opening_hours.filter(
            weekday=today, is_closed=False, opens_at__lte=now.time(), closes_at__gte=now.time()
        ).exists()


class OpeningHour(models.Model):
    """Газрын 7 хоногийн цагийн хуваарь."""

    class Weekday(models.IntegerChoices):
        MONDAY = 0, _("Даваа")
        TUESDAY = 1, _("Мягмар")
        WEDNESDAY = 2, _("Лхагва")
        THURSDAY = 3, _("Пүрэв")
        FRIDAY = 4, _("Баасан")
        SATURDAY = 5, _("Бямба")
        SUNDAY = 6, _("Ням")

    place = models.ForeignKey(Place, on_delete=models.CASCADE, related_name="opening_hours")
    weekday = models.PositiveSmallIntegerField(_("гараг"), choices=Weekday.choices)
    opens_at = models.TimeField(_("нээх"), null=True, blank=True)
    closes_at = models.TimeField(_("хаах"), null=True, blank=True)
    is_closed = models.BooleanField(_("амардаг"), default=False)

    class Meta:
        verbose_name = _("цагийн хуваарь")
        verbose_name_plural = _("цагийн хуваарь")
        ordering = ["weekday"]
        constraints = [
            models.UniqueConstraint(fields=["place", "weekday"], name="unique_place_weekday")
        ]

    def __str__(self):
        if self.is_closed:
            return f"{self.get_weekday_display()}: амарна"
        return f"{self.get_weekday_display()}: {self.opens_at}–{self.closes_at}"


class PlacePhoto(TimeStampedModel):
    place = models.ForeignKey(Place, on_delete=models.CASCADE, related_name="photos")
    image = models.ImageField(_("зураг"), upload_to="places/%Y/%m/")
    caption = models.CharField(_("тайлбар"), max_length=200, blank=True)
    is_cover = models.BooleanField(_("нүүр зураг"), default=False)
    order = models.PositiveSmallIntegerField(default=0)
    uploaded_by = models.ForeignKey(
        "accounts.User",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="place_photos",
    )

    class Meta:
        verbose_name = _("зураг")
        verbose_name_plural = _("зургууд")
        ordering = ["-is_cover", "order", "-created_at"]

    def __str__(self):
        return f"{self.place.name} — зураг {self.pk}"

    def save(self, *args, **kwargs):
        # Нэг газарт ганц нүүр зураг
        if self.is_cover:
            PlacePhoto.objects.filter(place=self.place, is_cover=True).exclude(pk=self.pk).update(
                is_cover=False
            )
        super().save(*args, **kwargs)


class PlaceView(models.Model):
    """Үзэлтийн түүх — trending бодоход хэрэглэнэ."""

    place = models.ForeignKey(Place, on_delete=models.CASCADE, related_name="view_events")
    user = models.ForeignKey(
        "accounts.User",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="place_views",
    )
    session_key = models.CharField(max_length=64, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        verbose_name = _("үзэлт")
        verbose_name_plural = _("үзэлтүүд")
        indexes = [models.Index(fields=["place", "-created_at"], name="placeview_place_date_idx")]

    def __str__(self):
        return f"{self.place} үзэлт — {self.created_at:%Y-%m-%d}"
