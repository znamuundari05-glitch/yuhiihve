"""
Рэнкийн оноо бодох логик.

Гурван бүрэлдэхүүн:
  1. rating   — Bayesian дундаж. Цөөн үнэлгээтэй газар 5.0-оор дээш гарахаас сэргийлнэ.
  2. popularity — үнэлгээ/хадгалалт/үзэлтийн логарифм (цөөн тооны зөрүүг хэт томсгохгүй).
  3. freshness  — сүүлийн үеийн идэвх. Экспоненциал задралтай.

Эцсийн оноо 0–100 хооронд. Жин нь settings.RANKING-д.
"""

import math
from datetime import timedelta

from django.conf import settings
from django.db.models import Avg, Count, F, Q
from django.utils import timezone


def bayesian_rating(avg: float, count: int) -> float:
    """
    Жинлэсэн дундаж:
        (v / (v + m)) * R  +  (m / (v + m)) * C

    v = үнэлгээний тоо, m = prior жин, R = бодит дундаж, C = нийт дундаж таамаг.
    """
    conf = settings.RANKING
    m = conf["PRIOR_VOTES"]
    c = conf["PRIOR_RATING"]
    if count <= 0:
        return c
    return (count / (count + m)) * float(avg) + (m / (count + m)) * c


def popularity_score(rating_count: int, favorite_count: int, view_count: int) -> float:
    """Логарифм — 1000 үзэлттэй газар 100 үзэлттэйгээс 10 дахин дээш гарахгүй."""
    raw = (
        math.log1p(rating_count) * 3.0
        + math.log1p(favorite_count) * 2.0
        + math.log1p(view_count) * 1.0
    )
    # ~0–1 руу хэвийшүүлэх (log1p(10000)*6 ≈ 55 орчим дээд хязгаар гэж үзэв)
    return min(raw / 40.0, 1.0)


def freshness_score(last_activity) -> float:
    """Сүүлийн идэвхээс хойш хэдий удсаныг экспоненциалаар задална."""
    if last_activity is None:
        return 0.0
    half_life = settings.RANKING["FRESHNESS_HALFLIFE_DAYS"]
    days = max((timezone.now() - last_activity).total_seconds() / 86400.0, 0.0)
    return 0.5 ** (days / half_life)


def compute_score(place) -> dict:
    """Газрын статистикийг дахин бодож, оноог буцаана (DB-д хадгалахгүй)."""
    from apps.reviews.models import Review

    stats = (
        Review.objects.visible().filter(place=place).aggregate(avg=Avg("rating"), count=Count("id"))
    )
    avg = stats["avg"] or 0
    count = stats["count"] or 0

    latest = (
        Review.objects.visible()
        .filter(place=place)
        .order_by("-created_at")
        .values_list("created_at", flat=True)
        .first()
    )

    conf = settings.RANKING
    r = bayesian_rating(avg, count) / 5.0  # 0–1
    p = popularity_score(count, place.favorite_count, place.view_count)
    f = freshness_score(latest)

    score = (
        conf["WEIGHT_RATING"] * r + conf["WEIGHT_POPULARITY"] * p + conf["WEIGHT_FRESHNESS"] * f
    ) * 100.0

    # Баталгаажсан газарт бага зэрэг итгэлийн нэмэгдэл.
    #
    # Энэ нь ҮРЖҮҮЛЭГЧ биш НЭМЭГДЭЛ байх нь чухал: баталгаажуулалт гэдэг нь
    # "уг газар үнэхээр оршин байгааг шалгасан" гэсэн утгатай болохоос
    # "чанар нь 5% дээр" гэсэн үг биш. Тэнцүү үед л ялгана, бодит үнэлгээний
    # зөрүүг дарж чадахгүй.
    if place.is_verified:
        score += conf["VERIFIED_BONUS"]

    # ЖИЧ: is_featured-ийг ЗОРИУДААР оруулаагүй. Онцлох нь редакцийн
    # байршуулалт (нүүр хуудсанд тусдаа хэсэгтэй, картан дээр тэмдэгтэй).
    # Үүнийг оноонд оруулбал 3.0★ газар 4.3★ газрыг давж, шилдгийн
    # жагсаалт худал болно.

    return {
        "rating_avg": round(float(avg), 2),
        "rating_count": count,
        "ranking_score": round(min(score, 100.0), 4),
    }


def recompute_place_score(place, save: bool = True) -> dict:
    """Нэг газрын оноог бодож, шаардвал хадгална."""
    from apps.places.models import Place

    result = compute_score(place)
    if save:
        Place.objects.filter(pk=place.pk).update(**result)
    return result


def recompute_all(queryset=None, batch_size: int = 500) -> int:
    """Бүх газрын оноог багцаар дахин бодно."""
    from apps.places.models import Place

    qs = queryset if queryset is not None else Place.objects.filter(deleted_at__isnull=True)
    updated = []
    for place in qs.iterator(chunk_size=batch_size):
        result = compute_score(place)
        place.rating_avg = result["rating_avg"]
        place.rating_count = result["rating_count"]
        place.ranking_score = result["ranking_score"]
        updated.append(place)
        if len(updated) >= batch_size:
            Place.objects.bulk_update(updated, ["rating_avg", "rating_count", "ranking_score"])
            updated = []
    if updated:
        Place.objects.bulk_update(updated, ["rating_avg", "rating_count", "ranking_score"])
    return qs.count()


def trending_places(days: int = 7, limit: int = 20):
    """Сүүлийн хэдэн хоногийн үзэлт/үнэлгээгээр хурдацтай өсөж буй газрууд."""
    from apps.places.models import Place

    since = timezone.now() - timedelta(days=days)
    return (
        Place.objects.published()
        .with_relations()
        .annotate(
            recent_views=Count(
                "view_events", filter=Q(view_events__created_at__gte=since), distinct=True
            ),
            recent_reviews=Count(
                "reviews", filter=Q(reviews__created_at__gte=since), distinct=True
            ),
        )
        .annotate(trend_score=F("recent_views") + F("recent_reviews") * 5)
        .filter(trend_score__gt=0)
        .order_by("-trend_score", "-ranking_score")[:limit]
    )
