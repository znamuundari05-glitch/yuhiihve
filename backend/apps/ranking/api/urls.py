from django.urls import path

from .views import leaderboard, place_rank_history, top_places, trending

app_name = "ranking"

urlpatterns = [
    path("top/", top_places, name="top"),
    path("trending/", trending, name="trending"),
    path("leaderboard/", leaderboard, name="leaderboard"),
    path("history/<slug:slug>/", place_rank_history, name="history"),
]
