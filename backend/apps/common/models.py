"""Бүх аппад хуваалцах суурь загварууд."""

import uuid

from django.db import models
from django.utils.text import slugify


class TimeStampedModel(models.Model):
    """created_at / updated_at талбартай суурь."""

    created_at = models.DateTimeField("үүссэн", auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField("шинэчилсэн", auto_now=True)

    class Meta:
        abstract = True


class UUIDModel(models.Model):
    """Гадагш ил гарах ID-г таамаглах боломжгүй болгоно."""

    uuid = models.UUIDField(default=uuid.uuid4, editable=False, unique=True, db_index=True)

    class Meta:
        abstract = True


class SoftDeleteQuerySet(models.QuerySet):
    def alive(self):
        return self.filter(deleted_at__isnull=True)

    def dead(self):
        return self.filter(deleted_at__isnull=False)

    def delete(self):
        from django.utils import timezone

        return self.update(deleted_at=timezone.now())


class SoftDeleteModel(models.Model):
    """Бодитоор устгахгүй, зөвхөн тэмдэглэнэ."""

    deleted_at = models.DateTimeField("устгасан", null=True, blank=True, db_index=True)

    objects = SoftDeleteQuerySet.as_manager()

    class Meta:
        abstract = True

    def delete(self, using=None, keep_parents=False):
        from django.utils import timezone

        self.deleted_at = timezone.now()
        self.save(update_fields=["deleted_at"])

    def restore(self):
        self.deleted_at = None
        self.save(update_fields=["deleted_at"])


def unique_slugify(instance, value, slug_field_name="slug", max_length=255):
    """Монгол нэрнээс давхардахгүй slug үүсгэнэ."""
    base = slugify(value, allow_unicode=True)[:max_length] or "ner"
    model = instance.__class__
    slug, suffix = base, 2
    qs = model._default_manager.all()
    if instance.pk:
        qs = qs.exclude(pk=instance.pk)
    while qs.filter(**{slug_field_name: slug}).exists():
        tail = f"-{suffix}"
        slug = f"{base[: max_length - len(tail)]}{tail}"
        suffix += 1
    return slug
