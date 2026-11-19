# The tools/heifpack.py image: Python, Pillow and pillow-heif (libheif, x265),
# and Perl for tests/heif-probe.pl. Versions pinned: the same sources give the
# same pictures.
FROM python:3.12-slim@sha256:5e2bdb1b0d542d5039cffb8181c65930093949194a65c365dfb1b0fe13a4fa5b
RUN apt-get update && apt-get install -y --no-install-recommends perl && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir pillow==13.0.0 pillow-heif==1.8.1
