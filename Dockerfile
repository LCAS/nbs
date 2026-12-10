# Next-Best-Sense (NBS, RA-L 2020) -- offline MCDM exploration + RFID tag localization simulator.
#
# Build:
#   docker build --progress=plain -t osrr/lcas__nbs:demo .
# Run the headless demo (NBS and the random-frontier baseline on the INB_ENG and INB_3123 maps, prints "[demo] RESULT: PASS|FAIL"):
#   docker run --rm --name osrr_nbs osrr/lcas__nbs:demo
# Run one map only / pick maps:
#   docker run --rm --name osrr_nbs -e DEMO_MAPS="inbeng" osrr/lcas__nbs:demo
# Run the binary manually (see README for argument list):
#   docker run --rm -it --name osrr_nbs osrr/lcas__nbs:demo bash
#   ./build/mcdm_online_exploration ./Images/inbeng_small.pgm 1 55 41 180 12 180 0.99 0 1 \
#       ./config/tag_inbeng_2.yaml 902e6 0 0 0 0 1 0 /tmp/r.csv /tmp/c.csv /tmp/d.csv 1 /tmp/a.csv 1
#
# No ROS runtime is used: the CMake project only borrows ROS headers/libs (grid_map, cv_bridge)
# through find_package(catkin). CPU only.
# Ubuntu 18.04 / ROS Melodic: the code uses the OpenCV 3 C API (CV_LOAD_IMAGE_UNCHANGED), which
# was removed in OpenCV 4 (Noetic). gcc 7 also matches the 2020 toolchain.
FROM ros:melodic-ros-base-bionic

ENV DEBIAN_FRONTEND=noninteractive
# The ROS apt signing key shipped in the image expired in 2025: refresh it.
RUN rm -f /etc/apt/sources.list.d/ros*.list /usr/share/keyrings/ros*.gpg \
    && apt-get -o Acquire::AllowInsecureRepositories=true update || true; \
    apt-get install -y --no-install-recommends curl ca-certificates gnupg \
    && curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros/ubuntu bionic main" > /etc/apt/sources.list.d/ros1-latest.list
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake pkg-config \
        ros-melodic-grid-map-core ros-melodic-grid-map-ros ros-melodic-grid-map-msgs \
        ros-melodic-grid-map-cv ros-melodic-cv-bridge ros-melodic-sensor-msgs \
        libyaml-cpp-dev libeigen3-dev libboost-all-dev libopencv-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /nbs
COPY . /nbs

ARG JOBS=3
RUN . /opt/ros/melodic/setup.sh && rm -rf build && mkdir build && cd build \
    && cmake .. -DCMAKE_BUILD_TYPE=Release \
    && make -j${JOBS} mcdm_online_exploration random_walk random_frontier

RUN chmod +x /nbs/docker/run_demo.sh
CMD ["/nbs/docker/run_demo.sh"]
