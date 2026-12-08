"""Үнэлгээ өөрчлөгдөх бүрт газрын статистик ба рэнкийг шинэчилнэ."""

from django.db.models.signals import post_delete, post_save
from django.dispatch import receiver

from .models import Review


def _refresh(place):
    from apps.ranking.services import recompute_place_score

    recompute_place_score(place)


@receiver(post_save, sender=Review)
def on_review_saved(sender, instance, **kwargs):
    _refresh(instance.place)


@receiver(post_delete, sender=Review)
def on_review_deleted(sender, instance, **kwargs):
    _refresh(instance.place)
