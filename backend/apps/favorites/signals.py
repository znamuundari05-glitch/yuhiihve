"""favorite_count-ийг газрын мөрөнд кэшлэнэ."""

from django.db.models import F
from django.db.models.signals import post_delete, post_save
from django.dispatch import receiver

from apps.places.models import Place

from .models import Favorite


@receiver(post_save, sender=Favorite)
def increment_favorite_count(sender, instance, created, **kwargs):
    if created:
        Place.objects.filter(pk=instance.place_id).update(favorite_count=F("favorite_count") + 1)


@receiver(post_delete, sender=Favorite)
def decrement_favorite_count(sender, instance, **kwargs):
    Place.objects.filter(pk=instance.place_id, favorite_count__gt=0).update(
        favorite_count=F("favorite_count") - 1
    )
