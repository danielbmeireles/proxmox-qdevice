#!/bin/bash
set -euo pipefail

ROOT_PASSWORD="${ROOT_PASSWORD:-abc1234}"
IMAGE_TAG="${IMAGE_TAG:-debian-qnetd:v0.1}"

container build --build-arg "ROOT_PASSWORD=${ROOT_PASSWORD}" --tag "${IMAGE_TAG}" .
