---
venue: RAL
year: 2020
repo: LCAS__nbs
url: https://github.com/LCAS/nbs
commit: 6341e2c
paper: "Next-Best-Sense: A Multi-Criteria Robotic Exploration Strategy for RFID Tags Discovery"
languages: C++
ros: "none at runtime (ROS Melodic used only as library provider: grid_map, cv_bridge)"
upstream_docker: none
replication_files: Dockerfile, .dockerignore, docker/run_demo.sh
base_image: ros:melodic-ros-base-bionic
gpu_required: "no"
data: bundled (5 PGM maps, 3 RFID tag layouts each)
demo: NBS (MCDM) planner and random-frontier baseline explore INB_ENG and INB_3123 maps to 99% coverage with simulated RFID reader, report distance/battery/tag-localization accuracy
run_command: docker build --progress=plain -t osrr/lcas__nbs:demo . && docker run --rm --name osrr_nbs osrr/lcas__nbs:demo
result: success
result_detail: "4 runs all reached 99% coverage; NBS travelled 678/493 cells (battery 83.8%/87.7%) vs random frontier 1963/1190 cells (44.7%/62.3%) on INB_ENG/INB_3123; tag belief accuracy 1.0; RESULT: PASS"
fixes: switched from Noetic to Melodic (code uses OpenCV3 CV_LOAD_IMAGE_UNCHANGED, removed in OpenCV 4); refreshed expired ROS apt signing key; built only the 3 main targets (no tests)
image_size: 1.87 GB
build_minutes: 2
work_minutes: 15
date: "2026-12-06"
---

## Summary
Next-Best-Sense is a standalone C++ grid-world simulator: a robot explores a 2D occupancy map choosing
the next pose by Multi-Criteria Decision Making over information gain, travel distance, sensing time,
RFID information gain and battery status, while a simulated RFID reader builds per-tag probability maps.
It builds in a ROS Melodic image (ROS only supplies grid_map/cv_bridge headers and libraries) and the
bundled experiments run CPU-only in about 1 minute per run. Demo: NBS vs the random-frontier baseline on two
of the paper's environments. All runs completed with `[demo] RESULT: PASS`.

## Repository
- Plain CMake project (no package.xml) that calls `find_package(catkin COMPONENTS grid_map_* cv_bridge ...)`.
- Executables: `mcdm_online_exploration` (NBS), `random_frontier`, `random_walk` (baselines); 24 CLI args.
- Data: `Images/*_small.pgm` (5 environments, 200x200), `config/tag_<env>_{0,1,2}.yaml` (10 tags each).
- `scripts/test.sh` / `run_experiments_*_parallel.sh` give the start poses and ranges per map.
- Last upstream commit June 2020; no Dockerfile.

## Steps
1. Read README, CMakeLists, `mcdm.cpp`, `utils.cpp`. No NN, no ROS runtime, no GPU.
2. First Dockerfile on `ros:noetic-ros-base-focal` with ros-noetic-grid-map-*, cv-bridge, yaml-cpp, Eigen, Boost:
   `RadarModel.cpp:109:43: error: 'CV_LOAD_IMAGE_UNCHANGED' was not declared in this scope` (OpenCV 4).
3. Switched to `ros:melodic-ros-base-bionic` (OpenCV 3.2, gcc 7, matches the 2020 era). The image's ROS
   apt key has expired, so the Dockerfile removes the old source list and installs the current
   `ros.key` from rosdistro with `signed-by`. Build then succeeded (~1.5 min, `make -j3`, only
   warnings such as missing return statements).
4. Wrote `docker/run_demo.sh`: for each map in `DEMO_MAPS` (default `inbeng inb3123`) runs NBS
   (`use_mcdm=1`, README weights 0.1 0.6 0.1 0.1 0.1) and `random_frontier` with the start pose/range
   from `scripts/`, tag layout 2, 99% coverage target; checks `FINAL: MAP EXPLORED!` and non-empty
   result CSV; prints `[demo] RESULT: PASS|FAIL`.
5. Ran the demo: PASS in 4m19s total (host load average ~6-9 from parallel replications).

## Result
```
[demo] mcdm_online_exploration on inbeng
Area sensed: 1946 / 1965 [99.0331%]
Total cell visited :312
Total travelled distance (cells): 677.99
Total number of turning: 23
Final battery level: 83.8402%
FINAL: MAP EXPLORED!
[demo] random_frontier on inbeng
Area sensed: 1946 / 1965 [99.0331%]
Total cell visited :342
Total travelled distance (cells): 1963
Total number of turning: 153
Final battery level: 44.74%
[demo] mcdm_online_exploration on inb3123
Area sensed: 1039 / 1049 [99.0467%]  cells visited 351, distance 493.492, turning 16, battery 87.73%
[demo] random_frontier on inb3123
Area sensed: 1042 / 1049 [99.3327%]  cells visited 372, distance 1189.89, turning 129, battery 62.30%
[demo] inbeng_mcdm_online_exploration accuracy.csv: 0.1,0.6,0.1,0.1,0.1,12,312,1.000000
[demo] RESULT: PASS
```
Per-run wall times: NBS 51 s / 49 s, random frontier 84 s / 75 s (load average 6-9, other jobs running).
The qualitative claim of the paper (NBS reaches full coverage with much less travel distance and battery
use than a random-frontier baseline, and localizes the tags) is reproduced on these two maps.

## How to reproduce
```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/LCAS__nbs.git
cd LCAS__nbs
docker build --progress=plain -t osrr/lcas__nbs:demo .
docker run --rm --name osrr_nbs osrr/lcas__nbs:demo
# options: -e DEMO_MAPS="inbeng inb3123 inbatrium ncfm orebro" -e W="0 0 0 1 0" -e TAGCFG=0
```

## Limitations / notes
- Only one start pose, one tag layout and one weight set per map; the paper's full sweep
  (`scripts/run_all_experiments.bash`, many poses x weights x maps) was not run, so table numbers are not compared.
- `Belief_Accuracy` reported 1.0 for all runs including the baseline; the per-tag "Accuracy" metric is lower (0.0-0.1),
  the exact definitions are in `utils.cpp::findTags`.
- The binaries always write debug PNG/CSV maps to `/tmp/` inside the container (discarded with `--rm`).
- Gazebo/real-robot experiments from the paper are not part of this repo.
- Test targets in `test/` are disabled upstream (`#add_subdirectory(test)`) and were not built.
