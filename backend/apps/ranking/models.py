from django.db import models
from django.utils.translation import gettext_lazy as _

from apps.common.models import TimeStampedModel


class RankingSnapshot(TimeStampedModel):
    """
    Рэнкийн түүх — "өнгөрсөн сараас 3 байр ахисан" гэх мэт харуулахад.
    Долоо хоног бүр нэг мөр үүснэ.
    """

    place = models.ForeignKey(
        "places.Place", on_delete=models.CASCADE, related_name="rank_snapshots"
    )
    category = models.ForeignKey(
        "places.Category",
        on_delete=models.CASCADE,
        related_name="rank_snapshots",
        null=True,
        blank=True,
    )
    position = models.PositiveIntegerField(_("байр"))
    score = models.FloatField(_("оноо"))
    rating_avg = models.DecimalField(max_digits=3, decimal_places=2, default=0)
    rating_count = models.PositiveIntegerField(default=0)
    captured_on = models.DateField(_("огноо"), db_index=True)

    class Meta:
        verbose_name = _("рэнкийн хувилбар")
        verbose_name_plural = _("рэнкийн түүх")
        ordering = ["-captured_on", "position"]
        constraints = [
            models.UniqueConstraint(
                fields=["place", "category", "captured_on"], name="unique_rank_snapshot"
            )
        ]


class TrendingPlace(TimeStampedModel):
    """Тухайн өдрийн trending жагсаалт — нүүр хуудсанд хурдан уншихад."""

    place = models.OneToOneField("places.Place", on_delete=models.CASCADE, related_name="trending")
    trend_score = models.FloatField(default=0, db_index=True)
    recent_views = models.PositiveIntegerField(default=0)
    recent_reviews = models.PositiveIntegerField(default=0)
    computed_for = models.DateField(db_index=True)

    class Meta:
        verbose_name = _("trending газар")
        verbose_name_plural = _("trending газрууд")
        ordering = ["-trend_score"]
