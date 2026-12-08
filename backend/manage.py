#!/usr/bin/env python
"""Django command-line utility for administrative tasks."""
import os
import sys


def main():
    # Windows консол анхдагчаар cp1252 кодчлолтой тул кирилл үсэг хэвлэхэд
    # унадаг. Командуудын гаралт монголоор байгаа тул UTF-8 руу шилжүүлнэ.
    if sys.platform == "win32":
        for stream in (sys.stdout, sys.stderr):
            reconfigure = getattr(stream, "reconfigure", None)
            if reconfigure is not None:
                reconfigure(encoding="utf-8", errors="replace")

    os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.dev")
    try:
        from django.core.management import execute_from_command_line
    except ImportError as exc:
        raise ImportError(
            "Django-г импортлож чадсангүй. Virtualenv идэвхжсэн эсэхийг шалгана уу."
        ) from exc
    execute_from_command_line(sys.argv)


if __name__ == "__main__":
    main()
