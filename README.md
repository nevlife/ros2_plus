# ros2_plus

ROS 2 Jazzy와 Lyrical 위에 설치하는 overlay다. 기능과 지원 RMW는 [원본 ROS 2와의 차이](docs/differences.md), 패키지별 API와 변경된 동작은 [API 개요](docs/api.md)에 있다.

## 설치

| 배포판 | Ubuntu | 저장소 목록 | 포크 브랜치 |
| --- | --- | --- | --- |
| Jazzy(`/opt/ros/jazzy`) | 24.04 | `ros2_plus.jazzy.repos` | `jazzy` |
| Lyrical(`/opt/ros/lyrical`) | 26.04 | `ros2_plus.lyrical.repos` | `lyrical` |

위 배포판 중 하나와 vcstool, rustup으로 설치한 cargo가 필요하다. cargo는 rmw_zenoh가 사용하는 zenoh-c를 빌드한다.

```bash
mkdir -p ~/ros2_plus_ws
cd ~/ros2_plus_ws
git clone -b main <URL> ros2_plus
ros2_plus/install.sh
```

`install.sh`는 설치된 배포판에 맞는 목록으로 저장소를 `src`에 내려받고, rosdep으로 의존성을 설치한 뒤 빌드한다. 워크스페이스는 배포판마다 따로 생성한다.

다음 환경 변수로 설정을 변경한다.

| 환경 변수 | 설정 | 기본값 |
| --- | --- | --- |
| `ROS2_PLUS_DISTRO` | 사용할 배포판. 두 배포판이 모두 설치된 경우 지정한다 | 설치된 배포판 |
| `ROS2_PLUS_WS` | 워크스페이스 경로 | `ros2_plus`의 상위 디렉터리 |
| `BUILD_JOBS` | 동시에 빌드하는 패키지 수 | CPU 수의 절반 |
| `WITH_NUMPY2` | `1`이면 NumPy 2 환경을 추가한다(Jazzy) | 비활성화 |

### NumPy 2(Jazzy)

Lyrical은 시스템 NumPy가 2이므로 이 설정이 필요 없다. Jazzy에서 NumPy 2를 사용하는 노드가 있으면 다음과 같이 설치한다.

```bash
WITH_NUMPY2=1 ros2_plus/install.sh
```

가상 환경 `.venv_np2`를 생성하고 cv_bridge를 NumPy 2 헤더로 다시 빌드한다. 이 cv_bridge는 NumPy 1과 2에서 모두 동작한다. NumPy 2로 노드를 실행하는 셸에서는 `source ros2_plus/env.sh numpy2`를 실행한다.

- apt의 `python3-opencv`는 NumPy 1용이므로 이 환경은 pip의 opencv-python을 사용한다.
- 이 환경은 시스템 Python 패키지도 사용한다. apt의 scipy처럼 NumPy 1용으로 빌드된 패키지는 import에 실패할 가능성이 있다.

### 수동 설치

`install.sh`를 사용하지 않으면 다음 명령을 실행한다. Lyrical에서는 명령의 `jazzy`를 모두 `lyrical`로 바꾼다.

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

rosdep 단계를 생략하면 `rosidl_runtime_c`가 테스트 의존성 `performance_test_fixture`를 찾지 못해 빌드에 실패한다. `cargo`는 rustup으로 설치한 것을 사용하고 Connext는 지원하지 않으므로 두 항목을 제외한다.

### 이전 설치에서 업데이트

`jazzy` 브랜치는 갱신하지 않는다. 다음 명령으로 `main`으로 전환한다.

```bash
cd ~/ros2_plus_ws/ros2_plus
git fetch origin
git switch main
```

ros2_rust(rclrs), rosidl_runtime_rs, rosidl_rust는 저장소 목록에서 제외됐다. `vcs import`는 목록에 없는 저장소를 삭제하지 않으므로, 이 저장소가 있는 워크스페이스에서는 남은 `rosidl_generator_rs`가 `/opt`의 생성기보다 먼저 사용된다. 새 셸에서 삭제한 뒤 다시 설치한다.

```bash
cd ~/ros2_plus_ws
rm -rf src/ros2/ros2_rust src/ros2/rosidl_runtime_rs src/ros2/rosidl_rust colcon_ext \
  {build,install}/{rclrs,rosidl_runtime_rs,rosidl_generator_rs}
ros2_plus/install.sh
```

## 실행

RMW는 zenoh를 권장한다. ROS 2의 기본 RMW는 Fast DDS이므로 셸마다 zenoh를 지정한다.

```bash
source ~/ros2_plus_ws/ros2_plus/env.sh
export RMW_IMPLEMENTATION=rmw_zenoh_cpp
```

zenoh는 라우터로 다른 노드를 찾는다. 컴퓨터마다 라우터 하나를 실행한다.

```bash
ros2 run rmw_zenoh_cpp rmw_zenohd
```

다른 컴퓨터와 통신하는 경우 한쪽 라우터를 다른 쪽 라우터에 연결한다.

```bash
ZENOH_CONFIG_OVERRIDE='connect/endpoints=["tcp/<다른 컴퓨터의 IP>:7447"]' ros2 run rmw_zenoh_cpp rmw_zenohd
```

Cyclone DDS를 사용하는 경우 `RMW_IMPLEMENTATION=rmw_cyclonedds_cpp`를 지정한다. 라우터는 필요 없다.
