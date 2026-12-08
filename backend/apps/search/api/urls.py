from django.urls import path

from .views import autocomplete, search_places

app_name = "search"

urlpatterns = [
    path("", search_places, name="search"),
    path("autocomplete/", autocomplete, name="autocomplete"),
]
