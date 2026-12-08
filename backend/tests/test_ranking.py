"""Рэнкийн логикийн тест — DB шаардахгүй цэвэр функцууд."""

import pytest
from django.utils import timezone

from apps.ranking.services import bayesian_rating, freshness_score, popularity_score


def test_bayesian_rating_pulls_few_votes_toward_prior():
    """1 ширхэг 5.0 үнэлгээ бүтэн 5.0 болж гарч ирэхгүй."""
    score = bayesian_rating(avg=5.0, count=1)
    assert 3.8 < score < 4.3


def test_bayesian_rating_trusts_many_votes():
    """Олон үнэлгээтэй бол бодит дундаждаа ойртоно."""
    score = bayesian_rating(avg=4.6, count=500)
    assert score == pytest.approx(4.6, abs=0.05)


def test_bayesian_rating_with_no_votes_returns_prior():
    assert bayesian_rating(avg=0, count=0) == pytest.approx(3.8)


def test_popularity_is_capped():
    """Асар их үзэлттэй ч 1.0-ээс хэтрэхгүй."""
    assert popularity_score(100_000, 100_000, 10_000_000) <= 1.0


def test_popularity_grows_with_engagement():
    low = popularity_score(5, 2, 50)
    high = popularity_score(200, 150, 5000)
    assert high > low


def test_freshness_decays_over_time():
    now = timezone.now()
    recent = freshness_score(now)
    old = freshness_score(now - timezone.timedelta(days=90))
    assert recent > old
    assert recent == pytest.approx(1.0, abs=0.01)


def test_freshness_without_activity_is_zero():
    assert freshness_score(None) == 0.0


def test_verified_bonus_is_additive_not_multiplicative():
    """
    Баталгаажуулалт нь тэнцүү үед л ялгах ёстой.

    Үржүүлэгч байсан бол муу үнэлгээтэй газар сайныг дарах эрсдэлтэй —
    тийм учраас settings-д оноон дээр НЭМЭГДЭХ жижиг утга байлгадаг.
    """
    from django.conf import settings

    assert (
        settings.RANKING["VERIFIED_BONUS"] <= 2.0
    ), "Хэт том нэмэгдэл нь бодит үнэлгээний зөрүүг дарна"
