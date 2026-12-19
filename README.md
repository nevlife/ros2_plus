# ros2_plus

ROS 2 Jazzy와 Lyrical overlay.

## 원본 ROS 2와의 차이

기능, 지원 RMW, 런타임 스위치는 [docs/differences.md](docs/differences.md), 패키지별 API와 바뀐 동작은 [docs/api.md](docs/api.md)에 있다.

## 설치

다음 둘 중 하나와 vcstool, rustup으로 설치한 cargo(rmw_zenoh의 zenoh-c 빌드용)가 필요하다.

| 배포판 | Ubuntu | 저장소 목록 | 포크 브랜치 |
| --- | --- | --- | --- |
| Jazzy(`/opt/ros/jazzy`) | 24.04 | `ros2_plus.jazzy.repos` | `jazzy` |
| Lyrical(`/opt/ros/lyrical`) | 26.04 | `ros2_plus.lyrical.repos` | `lyrical` |

이 저장소는 `main` 브랜치 하나로 두 배포판을 지원한다. 옛 `jazzy` 브랜치는 갱신하지 않는다. `install.sh`와 `env.sh`는 설치된 배포판을 찾아 맞는 목록을 쓴다. 둘 다 설치돼 있으면 `ROS2_PLUS_DISTRO=lyrical`처럼 정한다. 워크스페이스는 배포판마다 따로 만든다.

```bash
mkdir -p ~/ros2_plus_ws
cd ~/ros2_plus_ws
git clone -b main <URL> ros2_plus
ros2_plus/install.sh
source ros2_plus/env.sh
```

`install.sh`는 아래 절차를 그대로 실행한다. 저장소를 `src`에 받고, rosdep으로 의존성을 설치한 뒤 빌드한다. 동시에 빌드하는 패키지 수는 `BUILD_JOBS`(기본은 CPU 수의 절반)로 정한다. 셸마다 `source ros2_plus/env.sh`를 불러온다. `env.sh`는 `/opt/ros/<배포판>`과 이 워크스페이스를 불러오고, zenoh-c를 다시 빌드할 때 쓰도록 `~/.cargo/bin`을 `PATH`에 넣는다. 워크스페이스 위치가 이 구조와 다르면 `ROS2_PLUS_WS`로 정한다.

Lyrical은 시스템 numpy가 이미 2라서 이 문단이 필요 없다. Jazzy에서 numpy 2가 필요한 노드가 있으면 `WITH_NUMPY2=1 ros2_plus/install.sh`로 설치한다. 이 경우 numpy 2 가상 환경 `.venv_np2`를 만들고, cv_bridge를 numpy 2 헤더로 다시 빌드한다. numpy 2 헤더로 빌드한 cv_bridge는 numpy 1과 2에서 모두 돈다. numpy 2로 노드를 띄울 셸에서는 `source ros2_plus/env.sh numpy2`를 불러온다. apt의 `python3-opencv`는 numpy 1용이라 이 환경에서는 pip의 opencv-python을 쓴다. 이 환경은 시스템 Python 패키지도 함께 보는데, apt의 scipy처럼 numpy 1용으로 빌드된 패키지는 numpy 2에서 import하지 못할 수 있다.

### 실행

이 overlay가 시험하고 개선하는 미들웨어는 zenoh다. ROS 2의 기본값은 Fast DDS이므로 셸마다 zenoh를 지정하고, 컴퓨터마다 라우터를 하나 띄운다. 라우터가 없으면 노드가 서로를 찾지 못한다.

```bash
source ~/ros2_plus_ws/ros2_plus/env.sh
export RMW_IMPLEMENTATION=rmw_zenoh_cpp
ros2 run rmw_zenoh_cpp rmw_zenohd
```

다른 컴퓨터와 통신하려면 한쪽 라우터가 다른 쪽 라우터에 접속하게 한다.

```bash
ZENOH_CONFIG_OVERRIDE='connect/endpoints=["tcp/<다른 컴퓨터의 IP>:7447"]' ros2 run rmw_zenoh_cpp rmw_zenohd
```

Cyclone DDS를 쓰려면 `RMW_IMPLEMENTATION=rmw_cyclonedds_cpp`로 정한다. 이때는 라우터가 필요 없다.

### 손으로 설치

손으로 설치하려면 다음을 실행한다. Lyrical이면 목록을 `ros2_plus.lyrical.repos`로, `jazzy`로 적힌 배포판 이름을 `lyrical`로 바꾼다.

```bash
mkdir -p ~/ros2_plus_ws/src
cd ~/ros2_plus_ws
git clone -b main <URL> ros2_plus
vcs import src < ros2_plus/ros2_plus.jazzy.repos
source /opt/ros/jazzy/setup.bash
rosdep install --from-paths src --ignore-src --rosdistro jazzy -y --skip-keys "cargo rmw_connextdds"
colcon build --base-paths src --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=RelWithDebInfo
source install/setup.bash
```

워크스페이스 위치(`~/ros2_plus_ws`)는 바꿔도 된다.

rosdep은 빌드와 시험 의존성을 apt로 설치한다. 빠지면 `rosidl_runtime_c`가 시험 의존성(`performance_test_fixture`)을 찾지 못해 실패한다. `cargo`는 rustup으로 설치한 것을 쓰고, Connext는 지원하지 않는 RMW라서 건너뛴다.

rclrs(ros2_rust), rosidl_runtime_rs, rosidl_rust는 목록에서 빠졌다. 메시지 패키지는 원본처럼 `/opt`의 `rosidl_generator_rs`로 생성한다. 이전 목록으로 설치한 워크스페이스에는 이 저장소들이 남는다(`vcs import`는 목록에 없는 저장소를 지우지 않는다). 남은 `rosidl_generator_rs`는 계속 빌드되어 `/opt`의 생성기를 가리므로, 새 셸에서 다음처럼 지운 뒤 다시 설치한다.

```bash
cd ~/ros2_plus_ws
rm -rf src/ros2/ros2_rust src/ros2/rosidl_runtime_rs src/ros2/rosidl_rust colcon_ext \
  {build,install}/{rclrs,rosidl_runtime_rs,rosidl_generator_rs}
ros2_plus/install.sh
```
