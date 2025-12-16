#!/bin/bash
podman build --build-arg ROOT_PASSWORD="abc1234" -t debian-qnetd:v0.1 .
