"""Газрын API-ийн үндсэн тестүүд."""

import pytest

from apps.places.models import Place

pytestmark = pytest.mark.django_db


def test_place_list_is_public(api, place):
    response = api.get("/api/v1/places/")
    assert response.status_code == 200
    assert response.data["count"] == 1


def test_unpublished_place_is_hidden(api, category):
    Place.objects.create(
        name="Ноорог газар",
        category=category,
        address="Хаяг",
        latitude=47.92,
        longitude=106.92,
        status=Place.Status.PENDING,
    )
    response = api.get("/api/v1/places/")
    assert response.data["count"] == 0


def test_place_detail_increments_view_count(api, place):
    api.get(f"/api/v1/places/{place.slug}/")
    place.refresh_from_db()
    assert place.view_count == 1


def test_anonymous_cannot_create_place(api, category):
    response = api.post("/api/v1/places/", {"name": "Шинэ", "category": category.id})
    assert response.status_code == 401


def test_favorite_toggle(auth_api, place):
    url = f"/api/v1/favorites/toggle/{place.slug}/"

    first = auth_api.post(url)
    assert first.data["favorited"] is True
    assert first.data["favorite_count"] == 1

    second = auth_api.post(url)
    assert second.data["favorited"] is False
    assert second.data["favorite_count"] == 0


def test_review_updates_place_rating(auth_api, place):
    response = auth_api.post(
        "/api/v1/reviews/",
        {"place": place.slug, "rating": 5, "body": "Маш сайхан"},
        format="json",
    )
    assert response.status_code == 201

    place.refresh_from_db()
    assert place.rating_count == 1
    assert float(place.rating_avg) == 5.0
    assert place.ranking_score > 0


def test_duplicate_review_rejected(auth_api, place):
    payload = {"place": place.slug, "rating": 4, "body": "Сайн"}
    auth_api.post("/api/v1/reviews/", payload, format="json")
    second = auth_api.post("/api/v1/reviews/", payload, format="json")
    assert second.status_code == 400


def test_nearby_requires_coordinates(api):
    response = api.get("/api/v1/places/nearby/")
    assert response.status_code == 400


def test_featured_does_not_outrank_better_rated_place(api, category, django_user_model):
    """
    "Онцлох" нь редакцийн байршуулалт — шилдгийн жагсаалтыг гуйвуулах ёсгүй.

    Муу үнэлгээтэй онцлох газар сайн үнэлгээтэй энгийн газрыг давж болохгүй.
    """
    from apps.reviews.models import Review

    featured = Place.objects.create(
        name="Онцлох муу газар",
        category=category,
        address="Хаяг 1",
        latitude=47.92,
        longitude=106.92,
        status=Place.Status.PUBLISHED,
        is_featured=True,
        is_verified=True,
    )
    plain = Place.objects.create(
        name="Энгийн сайн газар",
        category=category,
        address="Хаяг 2",
        latitude=47.93,
        longitude=106.93,
        status=Place.Status.PUBLISHED,
    )

    # Онцлох газарт муу үнэлгээ, энгийнд сайн үнэлгээ — тоо нь ижил
    for index in range(5):
        user_low = django_user_model.objects.create_user(
            email=f"low{index}@test.mn", password="x12345678"
        )
        Review.objects.create(place=featured, author=user_low, rating=2)

        user_high = django_user_model.objects.create_user(
            email=f"high{index}@test.mn", password="x12345678"
        )
        Review.objects.create(place=plain, author=user_high, rating=5)

    featured.refresh_from_db()
    plain.refresh_from_db()

    assert (
        plain.ranking_score > featured.ranking_score
    ), "Онцлох тэмдэг нь бодит үнэлгээний зөрүүг дарж байна"
