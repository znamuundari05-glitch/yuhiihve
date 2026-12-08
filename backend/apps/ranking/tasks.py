"""Celery даалгаврууд — рэнкийг background-д дахин бодох."""

import logging

from celery import shared_task
from django.utils import timezone

logger = logging.getLogger(__name__)


@shared_task(name="apps.ranking.tasks.recompute_all_scores")
def recompute_all_scores():
    """Бүх газрын рэнкийн оноог дахин бодно (6 цаг тутам)."""
    from .services import recompute_all

    count = recompute_all()
    logger.info("Рэнк дахин бодогдлоо: %s газар", count)
    return count


@shared_task(name="apps.ranking.tasks.recompute_one")
def recompute_one(place_id: int):
    """Нэг газрын оноог шинэчилнэ — үнэлгээ нэмэгдсэн үед дуудна."""
    from apps.places.models import Place

    from .services import recompute_place_score

    place = Place.objects.filter(pk=place_id).first()
    if place:
        return recompute_place_score(place)
    return None


@shared_task(name="apps.ranking.tasks.refresh_trending")
def refresh_trending(days: int = 7, limit: int = 50):
    """Өдөр бүрийн trending жагсаалтыг шинэчилнэ."""
    from .models import TrendingPlace
    from .services import trending_places

    today = timezone.localdate()
    places = list(trending_places(days=days, limit=limit))

    TrendingPlace.objects.exclude(place__in=places).delete()
    for place in places:
        TrendingPlace.objects.update_or_create(
            place=place,
            defaults={
                "trend_score": getattr(place, "trend_score", 0),
                "recent_views": getattr(place, "recent_views", 0),
                "recent_reviews": getattr(place, "recent_reviews", 0),
                "computed_for": today,
            },
        )
    logger.info("Trending шинэчлэгдлээ: %s газар", len(places))
    return len(places)


@shared_task(name="apps.ranking.tasks.capture_weekly_snapshot")
def capture_weekly_snapshot():
    """Долоо хоног бүрийн байрлалыг түүхэнд хадгална."""
    from apps.places.models import Category, Place

    from .models import RankingSnapshot

    today = timezone.localdate()
    created = 0

    for category in Category.objects.filter(is_active=True):
        qs = Place.objects.published().filter(category=category).order_by("-ranking_score")
        for position, place in enumerate(qs[:100], start=1):
            RankingSnapshot.objects.update_or_create(
                place=place,
                category=category,
                captured_on=today,
                defaults={
                    "position": position,
                    "score": place.ranking_score,
                    "rating_avg": place.rating_avg,
                    "rating_count": place.rating_count,
                },
            )
            created += 1
    logger.info("Рэнкийн түүх хадгалагдлаа: %s мөр", created)
    return created
