from django.db import models
from django.utils.translation import gettext_lazy as _

from apps.common.models import TimeStampedModel, UUIDModel, unique_slugify


class Favorite(TimeStampedModel):
    """Хэрэглэгчийн хадгалсан газар."""

    user = models.ForeignKey("accounts.User", on_delete=models.CASCADE, related_name="favorites")
    place = models.ForeignKey("places.Place", on_delete=models.CASCADE, related_name="favorited_by")
    note = models.CharField(_("тэмдэглэл"), max_length=200, blank=True)

    class Meta:
        verbose_name = _("хадгалсан газар")
        verbose_name_plural = _("хадгалсан газрууд")
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(fields=["user", "place"], name="unique_user_place_favorite")
        ]
        indexes = [models.Index(fields=["user", "-created_at"], name="favorite_user_date_idx")]

    def __str__(self):
        return f"{self.user} ♥ {self.place}"


class Collection(TimeStampedModel, UUIDModel):
    """
    Хэрэглэгчийн өөрийн жагсаалт — \"Эхний болзоонд\", \"Найзуудтай\", \"Ажлын уулзалт\" гэх мэт.
    Нийтэд нээлттэй бол бусад хүмүүс үзэж болно.
    """

    owner = models.ForeignKey("accounts.User", on_delete=models.CASCADE, related_name="collections")
    name = models.CharField(_("нэр"), max_length=100)
    slug = models.SlugField(max_length=120, allow_unicode=True)
    description = models.TextField(_("тайлбар"), blank=True, max_length=500)
    cover = models.ImageField(upload_to="collections/", blank=True, null=True)
    is_public = models.BooleanField(_("нийтэд нээлттэй"), default=False, db_index=True)
    places = models.ManyToManyField(
        "places.Place", through="CollectionItem", related_name="collections", blank=True
    )

    class Meta:
        verbose_name = _("жагсаалт")
        verbose_name_plural = _("жагсаалтууд")
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(fields=["owner", "slug"], name="unique_owner_collection_slug")
        ]

    def __str__(self):
        return self.name

    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = unique_slugify(self, self.name)
        super().save(*args, **kwargs)

    @property
    def place_count(self):
        return self.items.count()


class CollectionItem(models.Model):
    collection = models.ForeignKey(Collection, on_delete=models.CASCADE, related_name="items")
    place = models.ForeignKey(
        "places.Place", on_delete=models.CASCADE, related_name="collection_items"
    )
    note = models.CharField(max_length=200, blank=True)
    order = models.PositiveSmallIntegerField(default=0)
    added_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["order", "added_at"]
        constraints = [
            models.UniqueConstraint(fields=["collection", "place"], name="unique_collection_place")
        ]

    def __str__(self):
        return f"{self.collection}: {self.place}"
