import os

from celery import Celery
from celery.schedules import crontab

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.dev")

app = Celery("yuhiihve")
app.config_from_object("django.conf:settings", namespace="CELERY")
app.autodiscover_tasks()

app.conf.beat_schedule = {
    # Газруудын рэнкийг 6 цаг тутам дахин бодно
    "recompute-place-scores": {
        "task": "apps.ranking.tasks.recompute_all_scores",
        "schedule": crontab(minute=0, hour="*/6"),
    },
    # Өдөр бүр trending (сүүлийн 7 хоногийн идэвх) шинэчлэх
    "refresh-trending": {
        "task": "apps.ranking.tasks.refresh_trending",
        "schedule": crontab(minute=30, hour=3),
    },
}
