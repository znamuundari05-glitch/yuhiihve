"""Газрын API-ийн үндсэн тестүүд."""

import io

import pytest
from django.core.files.uploadedfile import SimpleUploadedFile
from PIL import Image

from apps.places.models import Place

pytestmark = pytest.mark.django_db


def _image(name="test.jpg", size=(600, 400)):
    """Жинхэнэ JPEG үүсгэнэ — ImageField Pillow-оор задлан шалгадаг."""
    buffer = io.BytesIO()
    Image.new("RGB", size, (40, 120, 220)).save(buffer, "JPEG")
    return SimpleUploadedFile(name, buffer.getvalue(), content_type="image/jpeg")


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


def test_submitted_place_is_published_immediately(auth_api, category):
    """Хэрэглэгчийн нэмсэн газар хяналтгүйгээр шууд жагсаалтад орно."""
    response = auth_api.post(
        "/api/v1/places/",
        {
            "name": "Шууд нийтлэгдэх газар",
            "category": category.id,
            "address": "Тест гудамж 3",
            "latitude": "47.918800",
            "longitude": "106.917600",
        },
    )
    assert response.status_code == 201

    place = Place.objects.get(name="Шууд нийтлэгдэх газар")
    assert place.status == Place.Status.PUBLISHED
    # Оноо бодогдсон байх ёстой — үгүй бол жагсаалтын адагт сууна.
    assert place.ranking_score > 0

    listed = auth_api.get("/api/v1/places/?search=Шууд нийтлэгдэх")
    assert listed.data["count"] == 1


def test_submitted_place_keeps_uploaded_photos(auth_api, category, user):
    """Газар нэмэхэд зэрэг илгээсэн зураг хадгалагдаж, эхнийх нь нүүр зураг болно."""
    response = auth_api.post(
        "/api/v1/places/",
        {
            "name": "Зурагтай газар",
            "category": category.id,
            "address": "Тест гудамж 1",
            "latitude": "47.918800",
            "longitude": "106.917600",
            "photos": [_image("one.jpg"), _image("two.jpg")],
        },
        format="multipart",
    )
    assert response.status_code == 201

    place = Place.objects.get(name="Зурагтай газар")
    photos = list(place.photos.order_by("order"))
    assert len(photos) == 2
    assert photos[0].is_cover is True
    assert photos[1].is_cover is False
    assert photos[0].uploaded_by == user

    for photo in photos:
        photo.image.delete(save=False)


def test_place_can_be_submitted_without_photos(auth_api, category):
    """Зураг нь заавал биш — хуучин JSON хүсэлт хэвээр ажиллана."""
    response = auth_api.post(
        "/api/v1/places/",
        {
            "name": "Зураггүй газар",
            "category": category.id,
            "address": "Тест гудамж 2",
            "latitude": "47.918800",
            "longitude": "106.917600",
        },
    )
    assert response.status_code == 201
    assert Place.objects.get(name="Зураггүй газар").photos.count() == 0


def _submit(auth_api, category, name):
    response = auth_api.post(
        "/api/v1/places/",
        {
            "name": name,
            "category": category.id,
            "address": "Тест гудамж",
            "latitude": "47.918800",
            "longitude": "106.917600",
        },
    )
    assert response.status_code == 201
    return Place.objects.get(name=name)


def test_submitter_can_edit_own_place(auth_api, category):
    """Өөрийн нэмсэн газрын мэдээллийг засна."""
    place = _submit(auth_api, category, "Засагдах газар")

    response = auth_api.patch(
        f"/api/v1/places/{place.slug}/",
        {"short_description": "Шинэчилсэн тайлбар", "phone": "99112233"},
    )
    assert response.status_code == 200

    place.refresh_from_db()
    assert place.short_description == "Шинэчилсэн тайлбар"
    assert place.phone == "99112233"


def test_submitter_can_delete_own_place(auth_api, category):
    """Устгасан газар жагсаалтаас алга болох ба зөөлөн устгагдана."""
    place = _submit(auth_api, category, "Устгагдах газар")

    response = auth_api.delete(f"/api/v1/places/{place.slug}/")
    assert response.status_code == 204

    place.refresh_from_db()
    assert place.deleted_at is not None

    listed = auth_api.get("/api/v1/places/?search=Устгагдах")
    assert listed.data["count"] == 0


def test_other_user_cannot_edit_someone_elses_place(api, auth_api, category, django_user_model):
    """Бусдын нэмсэн газрыг засаж чадахгүй."""
    place = _submit(auth_api, category, "Бусдын газар")

    stranger = django_user_model.objects.create_user(
        email="stranger@yuhiihve.mn", password="stranger12345", display_name="Хэн нэгэн"
    )
    api.force_authenticate(user=stranger)

    response = api.patch(f"/api/v1/places/{place.slug}/", {"name": "Булаасан нэр"})
    assert response.status_code == 403

    place.refresh_from_db()
    assert place.name == "Бусдын газар"


def test_can_edit_flag_reflects_ownership(api, auth_api, category, django_user_model):
    """`can_edit` талбар нь UI-д засах товч харуулах эсэхийг хэлнэ."""
    place = _submit(auth_api, category, "Эзэнтэй газар")

    mine = auth_api.get(f"/api/v1/places/{place.slug}/")
    assert mine.data["can_edit"] is True

    stranger = django_user_model.objects.create_user(
        email="other@yuhiihve.mn", password="other12345", display_name="Өөр"
    )
    api.force_authenticate(user=stranger)
    theirs = api.get(f"/api/v1/places/{place.slug}/")
    assert theirs.data["can_edit"] is False


def test_anonymous_sees_can_edit_false(api, place):
    response = api.get(f"/api/v1/places/{place.slug}/")
    assert response.data["can_edit"] is False
