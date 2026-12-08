import pytest
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient

from apps.places.models import Category, Place

User = get_user_model()


@pytest.fixture
def api():
    return APIClient()


@pytest.fixture
def user(db):
    return User.objects.create_user(
        email="test@yuhiihve.mn", password="test12345", display_name="Тест"
    )


@pytest.fixture
def auth_api(api, user):
    api.force_authenticate(user=user)
    return api


@pytest.fixture
def category(db):
    return Category.objects.create(name="Ресторан", name_en="Restaurant")


@pytest.fixture
def place(db, category):
    return Place.objects.create(
        name="Тест ресторан",
        category=category,
        address="Сүхбаатар дүүрэг, 1-р хороо",
        district="Сүхбаатар",
        latitude=47.9188,
        longitude=106.9176,
        status=Place.Status.PUBLISHED,
    )
