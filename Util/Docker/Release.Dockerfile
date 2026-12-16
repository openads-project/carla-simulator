# syntax=docker/dockerfile:1-labs
ARG UBUNTU_DISTRO="22.04"

FROM ubuntu:${UBUNTU_DISTRO}

RUN packages='libsdl2-2.0 xserver-xorg libvulkan1 libomp5' \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y $packages \
    && rm -rf /var/lib/apt/lists/*

# Install the `xdg-user-dir` tool so the Unreal Engine can use it to locate the user's Documents directory
RUN packages='xdg-user-dirs' \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y $packages \
    && rm -rf /var/lib/apt/lists/*

# Starting with Ubuntu 23.04, official Docker images include a default `ubuntu` user with UID 1000.
# Remove it so that the carla user keeps UID 1000, as on Ubuntu 22.04.
RUN id -u ubuntu > /dev/null 2>&1 && userdel -r ubuntu || true

RUN useradd -m carla

WORKDIR /workspace
COPY --chown=carla:carla . .

USER carla

ENV NVIDIA_VISIBLE_DEVICES=all
ENV NVIDIA_DRIVER_CAPABILITIES=all
ENV SDL_VIDEODRIVER="x11"

# You can also run CARLA in offscreen mode with -RenderOffScreen
CMD ["/bin/bash", "CarlaUnreal.sh", "-RenderOffScreen", "--ros2"]
