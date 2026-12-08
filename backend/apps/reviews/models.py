from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models
from django.utils.translation import gettext_lazy as _

from apps.common.models import SoftDeleteModel, TimeStampedModel, UUIDModel


class ReviewQuerySet(models.QuerySet):
    def visible(self):
        return self.filter(deleted_at__isnull=True, is_hidden=False)


class Review(TimeStampedModel, SoftDeleteModel, UUIDModel):
    """Газрын үнэлгээ ба сэтгэгдэл."""

    place = models.ForeignKey(
        "places.Place", on_delete=models.CASCADE, related_name="reviews", verbose_name=_("газар")
    )
    author = models.ForeignKey(
        "accounts.User", on_delete=models.CASCADE, related_name="reviews", verbose_name=_("зохиогч")
    )

    rating = models.PositiveSmallIntegerField(
        _("ерөнхий үнэлгээ"),
        validators=[MinValueValidator(1), MaxValueValidator(5)],
        db_index=True,
    )
    # Дэд үнэлгээ — заавал биш
    rating_food = models.PositiveSmallIntegerField(
        _("хоол"), null=True, blank=True, validators=[MinValueValidator(1), MaxValueValidator(5)]
    )
    rating_service = models.PositiveSmallIntegerField(
        _("үйлчилгээ"),
        null=True,
        blank=True,
        validators=[MinValueValidator(1), MaxValueValidator(5)],
    )
    rating_ambience = models.PositiveSmallIntegerField(
        _("орчин"), null=True, blank=True, validators=[MinValueValidator(1), MaxValueValidator(5)]
    )
    rating_value = models.PositiveSmallIntegerField(
        _("үнийн зохистой байдал"),
        null=True,
        blank=True,
        validators=[MinValueValidator(1), MaxValueValidator(5)],
    )

    title = models.CharField(_("гарчиг"), max_length=150, blank=True)
    body = models.TextField(_("сэтгэгдэл"), max_length=3000, blank=True)
    visited_at = models.DateField(_("очсон огноо"), null=True, blank=True)

    helpful_count = models.PositiveIntegerField(_("хэрэгтэй санал"), default=0)
    is_hidden = models.BooleanField(_("нуусан"), default=False, help_text="Модератор нуусан эсэх")

    objects = ReviewQuerySet.as_manager()

    class Meta:
        verbose_name = _("үнэлгээ")
        verbose_name_plural = _("үнэлгээнүүд")
        ordering = ["-created_at"]
        constraints = [
            # Нэг хүн нэг газарт нэг л үнэлгээ
            models.UniqueConstraint(
                fields=["place", "author"],
                condition=models.Q(deleted_at__isnull=True),
                name="unique_active_review_per_user_place",
            )
        ]
        indexes = [
            models.Index(fields=["place", "-created_at"], name="review_place_date_idx"),
            models.Index(fields=["author", "-created_at"], name="review_author_date_idx"),
        ]

    def __str__(self):
        return f"{self.place.name} — {self.rating}★ ({self.author})"


class ReviewPhoto(TimeStampedModel):
    review = models.ForeignKey(Review, on_delete=models.CASCADE, related_name="photos")
    image = models.ImageField(upload_to="reviews/%Y/%m/")
    caption = models.CharField(max_length=200, blank=True)

    class Meta:
        verbose_name = _("үнэлгээний зураг")
        verbose_name_plural = _("үнэлгээний зургууд")
        ordering = ["created_at"]


class ReviewVote(TimeStampedModel):
    """\"Хэрэгтэй\" санал — нэг хэрэглэгч нэг удаа."""

    review = models.ForeignKey(Review, on_delete=models.CASCADE, related_name="votes")
    user = models.ForeignKey("accounts.User", on_delete=models.CASCADE, related_name="review_votes")

    class Meta:
        verbose_name = _("хэрэгтэй санал")
        verbose_name_plural = _("хэрэгтэй саналууд")
        constraints = [
            models.UniqueConstraint(fields=["review", "user"], name="unique_review_vote")
        ]


class ReviewReport(TimeStampedModel):
    """Зохисгүй сэтгэгдлийг мэдээлэх."""

    class Reason(models.TextChoices):
        SPAM = "spam", _("Спам / зар")
        OFFENSIVE = "offensive", _("Доромжилсон")
        FAKE = "fake", _("Хуурамч")
        IRRELEVANT = "irrelevant", _("Хамааралгүй")
        OTHER = "other", _("Бусад")

    review = models.ForeignKey(Review, on_delete=models.CASCADE, related_name="reports")
    reporter = models.ForeignKey(
        "accounts.User", on_delete=models.CASCADE, related_name="review_reports"
    )
    reason = models.CharField(max_length=20, choices=Reason.choices)
    note = models.TextField(blank=True, max_length=500)
    is_resolved = models.BooleanField(default=False)

    class Meta:
        verbose_name = _("гомдол")
        verbose_name_plural = _("гомдлууд")
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(fields=["review", "reporter"], name="unique_review_report")
        ]
