"""
pg_trgm өргөтгөлийг асаана — кирилл бичгийн алдаа тэвчсэн хайлтад шаардлагатай.

Энэ миграц ажиллахын тулд DB хэрэглэгч superuser эрхтэй байх ёстой.
Эрхгүй бол DBA-аар дараах командыг гүйцэтгүүлнэ:
    CREATE EXTENSION IF NOT EXISTS pg_trgm;
"""
from django.contrib.postgres.operations import TrigramExtension
from django.db import migrations


class Migration(migrations.Migration):
    initial = True

    dependencies = []

    operations = [
        TrigramExtension(),
    ]
