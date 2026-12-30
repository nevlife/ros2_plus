# API 개요

ros2_plus가 원본 ROS 2에 추가하거나 변경한 API와 동작이다. 포크 목록은 [ros2_plus.jazzy.repos](../ros2_plus.jazzy.repos)와 [ros2_plus.lyrical.repos](../ros2_plus.lyrical.repos)에 있다.

- 2절의 API는 별도 표시가 없으면 원본 Jazzy와 Lyrical에 없다. 이 API를 사용하는 코드는 ros2_plus가 있어야 빌드되고 실행된다.
- 원본의 공개 구조체 배치와 export 심볼은 유지한다. 예외는 2.5의 `PlayOptions`다.
- 함수의 인자와 반환값은 rosdoc2로 생성한 레퍼런스에 있다.

레퍼런스는 rosdoc2(`rosdoc2==0.2.1`)와 doxygen으로 생성한다. 워크스페이스를 빌드하고 `install/setup.bash`를 source한 뒤 패키지마다 실행한다. 결과는 `docs_build/out/<패키지>/index.html`이다.

```bash
rosdoc2 build -p src/ros2/rcl/rcl -o docs_build/out -d docs_build/work
```

## 1. 환경 변수

모두 기본으로 비활성화되어 있다.

| 변수 | 활성화되는 기능 |
| --- | --- |
| `ROS_EXECUTOR_CORE=1` | rclcpp와 rclpy의 `SingleThreadedExecutor`, `MultiThreadedExecutor`가 공통 executor를 사용한다 |
| `RVIZ_SKIP_HIDDEN_PANELS=1` | 보이지 않는 Image, Camera 패널의 영상을 GPU에 업로드하지 않는다 |
| `RVIZ_AUTO_POINT_STRIDE=1` | rviz2의 프레임이 느려지면 GPU로 그리는 점의 수를 최대 1/16까지 줄인다 |
| `RVIZ_POINT_CLOUD_GEOMETRY_SHADER=1` | Squares, Flat Squares, Spheres, Boxes를 geometry shader로 그린다 |
| `RVIZ_LATENCY_LOG=<파일>` | 영상과 점군이 GPU에 도달한 시점의 지연을 us 단위로 파일에 기록한다 |

- `ROS_EXECUTOR_CORE`는 executor 생성 시 읽는다. `rclcpp::spin`에도 적용되며 rmw_zenoh_cpp와 rmw_cyclonedds_cpp에서 지원한다.
- `RVIZ_LATENCY_LOG`의 지연은 시스템 시각에서 메시지의 header stamp를 뺀 값이다.

## 2. 추가된 API

### 2.1 rcl

| 함수 | 기능 |
| --- | --- |
| `rcl_guard_condition_set_on_trigger_callback` | `rcl_trigger_guard_condition()`이 성공할 때마다 콜백을 호출한다 |
| `rcl_subscription_set_executor_callback` | 구독에 executor용 콜백을 등록한다 |
| `rcl_service_set_executor_callback` | 서비스에 executor용 콜백을 등록한다 |
| `rcl_client_set_executor_callback` | 클라이언트에 executor용 콜백을 등록한다 |
| `rcl_event_set_executor_callback` | QoS 이벤트에 executor용 콜백을 등록한다 |
| `rcl_timer_set_on_schedule_change_callback` | `RCL_ROS_TIME` timer의 다음 호출 시각이 변경되면 콜백을 호출한다. 원본 소스에도 있다(rcl#1352) |

- 함수는 엔티티별 헤더에 선언되어 있다. 예: `rcl/guard_condition.h`, `rcl/subscription.h`, `rcl/timer.h`.
- guard condition의 콜백 등록 전에 발생한 trigger는 등록 시 전달된다. rmw가 직접 trigger하는 graph guard condition에는 콜백이 호출되지 않는다.
- executor용 콜백은 `rcl_*_set_on_new_*_callback`으로 등록한 사용자 콜백을 덮어쓰지 않는다. 두 콜백이 모두 호출된다.
- executor는 처리하지 않은 알림을 엔티티에 반납할 수 있다. 콜백에 `NULL`, `user_data`에 알림 수(`size_t`)의 주소를 지정한다. 이 호출은 등록된 콜백을 제거하지 않으며, 반납한 알림은 등록된 콜백이나 다음에 등록하는 콜백에 전달된다.
- timer의 일정 변경 콜백은 시간 점프와 ROS time의 활성화, 비활성화 시 호출된다. 이 경우 on-reset 콜백은 호출되지 않는다.

### 2.2 rcl_executor

콜백 그룹, timer, 대기를 C ABI로 제공하는 공통 executor다. rcl 저장소에 있으며 CMake 대상은 `rcl_executor::rcl_executor`다.

| 분류 | 함수(`rcl_executor/executor.h`) |
| --- | --- |
| 생성, 해제 | `rcl_executor_create`, `rcl_executor_destroy`, `rcl_executor_reset` |
| 설정 | `rcl_executor_set_order` |
| 등록 | `rcl_executor_add_group`, `rcl_executor_remove_group`, `rcl_executor_add`, `rcl_executor_remove` |
| 알림 | `rcl_executor_notify` |
| 실행 | `rcl_executor_wait`, `rcl_executor_next`, `rcl_executor_next_excluding`, `rcl_executor_complete` |
| signal handler에서 호출 가능한 핸들 | `rcl_executor_get_handle`, `rcl_executor_handle_destroy`, `rcl_executor_wake`, `rcl_executor_interrupt`, `rcl_executor_stop` |

- 실행 순서는 rclcpp wait set과 같은 timer, 구독, 서비스, 클라이언트, waitable 순이다. 한 라운드에 엔티티마다 한 번 실행하고, 라운드 중에 준비된 엔티티는 다음 라운드에 실행한다.
- 등록이 끝난 뒤 `notify`, `wait`, `next`, `complete`는 메모리를 할당하지 않는다.
- 오류는 예외 없이 반환 코드로 전달한다.
- timer의 rcl 콜백은 executor의 잠금 밖에서 호출된다. 이 콜백에서 executor 함수를 호출하는 것이 가능하다.
- 제거하지 못한 콜백이 남아 있으면 `rcl_executor_destroy`는 executor를 해제하지 않는다.
- `rcl_executor/trace.h`는 트레이싱 도구가 사용하는 `rcl_executor_trace_*` 함수를 제공한다.

### 2.3 rclcpp

| API | 기능 |
| --- | --- |
| `TypeAdapter<...>::convert_to_custom(std::shared_ptr<const ros_message_type>)` | const 콜백을 사용하는 구독이 ROS 메시지를 복사하지 않고 참조하는 custom 객체를 받는다 |

이 함수의 구현은 선택 사항이다.

### 2.4 rclpy

| API | 기능 |
| --- | --- |
| `Node(..., use_clock_thread=False)` | `use_sim_time`인 경우 `/clock`을 전용 스레드에서 받는다 |
| `TimeSource(..., use_clock_thread=False)` | 위와 같은 기능을 `TimeSource`에 적용한다 |
| `Future.add_done_callback(callback, *, unique=False)` | `unique=True`이면 이미 등록된 콜백을 중복 등록하지 않는다. 원본 Lyrical에도 있다 |

`use_clock_thread=True`이면 콜백을 실행하는 동안에도 ROS time이 갱신된다.

### 2.5 rosbag2

#### 녹화 빈도 제한

선택한 토픽의 녹화 빈도를 제한한다. 첫 메시지를 저장한 뒤 수신 시각이 한 주기 이상 지난 메시지만 저장한다. `--use-sim-time`을 사용하면 sim time으로 계산한다.

| 인터페이스 | 이름 |
| --- | --- |
| 명령 | `ros2 bag record --topic-throttle-frequency TOPIC=HZ [TOPIC=HZ ...]` |
| composable recorder의 파라미터 | `record.topic_throttle_frequency`(string 배열, 예: `/imu=10`) |
| Python | `rosbag2_py.RecordOptions.topic_throttle_frequencies: Dict[str, float]` |

```bash
ros2 bag record -a --topic-throttle-frequency /imu=10 /camera/image_raw=2
```

#### 메시지 구간 변환

`ros2 bag convert`가 토픽마다 지정한 구간의 메시지만 저장한다. 구간은 0부터 시작하는 `{start, end}`이고 `end`를 포함한다. 범위를 벗어난 index, 없는 토픽, `start`가 `end`보다 큰 구간은 변환 전에 오류를 반환한다.

```yaml
output_bags:
- uri: selected_samples
  storage_id: mcap
  all_topics: true
  topic_message_ranges:
    /camera/image_raw: {start: 10, end: 42}
```

C++에서는 `rosbag2_transport::TopicMessageRanges`를 인자로 받는 `bag_rewrite`를 사용한다. `ReadersManager::get_all_message_definitions`는 모든 reader의 메시지 정의를 반환한다.

#### 토픽별 MCAP chunk

MCAP storage 설정 파일에 `chunkByTopic: true`를 지정하면 토픽마다 별도의 chunk에 저장한다. 일부 토픽을 읽는 경우 해당 chunk만 읽고 압축을 해제한다. 파일에 저장되는 메시지는 log time 순서가 아니다.

`chunkByTopicMaxDelayMs`(기본 1000)는 chunk 하나에 저장하는 최대 시간 범위다.

```bash
ros2 bag record -a -s mcap --storage-config-file chunk_by_topic.yaml
```

#### lockstep 재생

테스트할 노드의 처리 속도에 맞춰 bag을 재생한다. 트리거 토픽의 메시지를 발행한 뒤, 완료 토픽의 header stamp가 트리거의 stamp 이상이 되면 다음 메시지를 발행한다.

```bash
ros2 bag play run1 --lockstep /velodyne_points /cloud_registered_body
```

| 옵션 | 기본값 |
| --- | --- |
| `--lockstep TRIGGER_TOPIC DONE_TOPIC` | 비활성화 |
| `--lockstep-timeout` | 1 s |
| `--lockstep-probe` | 0.02 s |
| `--lockstep-gap` | 0.0002 s |

- 두 토픽의 메시지는 `std_msgs/Header`로 시작해야 한다.
- 완료 토픽은 노드가 트리거 하나를 처리하면서 마지막으로 발행하는 토픽을 지정한다. 처리 도중에 발행하는 토픽을 지정하면 다음 메시지가 일찍 발행되어 구독 큐가 넘칠 가능성이 있다.
- ROS 시계의 timer로 처리하는 노드는 `use_sim_time:=false`로 실행한다. 재생을 기다리는 동안 sim time이 진행되지 않아 timer가 실행되지 않기 때문이다.

C++은 `PlayOptions`, composable player는 `play.lockstep_*` 파라미터, Python은 `rosbag2_py.PlayOptions`를 사용한다. 필드 이름은 `lockstep_trigger_topic`, `lockstep_done_topic`, `lockstep_timeout`, `lockstep_probe`, `lockstep_gap`이다.

> **주의:** `PlayOptions`의 크기가 원본과 다르다. `PlayOptions`를 사용하는 C++ 코드는 다시 빌드한다.

### 2.6 launch, launch_ros

| API | 기능 |
| --- | --- |
| `ros2 launch <package> <file> --dump-params` | 프로세스를 시작하지 않고 노드별 최종 파라미터를 YAML로 출력한다. composable node도 포함한다 |
| `ros2launch.api.dump_params_of_a_launch_file` | `--dump-params`의 Python API다. 성공하면 0을 반환한다 |
| `launch_ros.descriptions.CombinedParameterFiles` | 여러 파라미터 파일을 하나로 병합한다. 같은 파라미터는 뒤 파일의 값을 사용한다 |
| `launch.utilities.select_entry_points` | 설치된 entry point를 프로세스마다 한 번 읽고 group을 선택한다 |

launch 파일에서는 다음과 같이 파라미터 파일을 병합한다.

```xml
<param><file path="a.yaml"/><file path="b.yaml"/></param>
```

```yaml
param: [{file: [{path: a.yaml}, {path: b.yaml}]}]
```

launch 확장에서 `--dump-params`를 지원하려면 `launch_ros.utilities`의 `DumpParamsCollector`, `DumpParamsError`, `attach_dump_params_collector`, `get_dump_params_collector`, `is_dump_params_mode`를 사용한다.

### 2.7 ros2cli

| API | 기능 |
| --- | --- |
| `ros2topic.api.sensor_qos_matching_publishers`(Jazzy) | 발행자가 모두 reliable이면 reliable로 설정한 sensor data QoS를 반환한다 |

### 2.8 cv_bridge

| API | 기능 |
| --- | --- |
| `ROSCvMatContainer`의 이동 생성자와 이동 대입 연산자 | 영상을 복사하지 않고 move한다 |
| `ROSCvMatContainer` type adapter의 `convert_to_custom(std::shared_ptr<const Image>)` | 받은 메시지를 복사하지 않고 참조하는 컨테이너를 생성한다 |

### 2.9 rviz

| 디스플레이 | 속성 | 기능 |
| --- | --- | --- |
| PointCloud2 | Style의 `Depth Fade Points` | 거리에 따라 점 크기를 조절하고, 1픽셀보다 작은 점은 투명하게 그린다 |
| PointCloud2 | `Size Field` | 선택한 필드의 값으로 점 크기를 조절한다 |
| PointCloud2 | `Point Stride` | N개마다 점 하나만 그린다. 기본값 1은 모든 점을 그린다 |
| Image, Camera | `Downsample` | 패널보다 작아지지 않는 정수 배율로 영상을 축소해 GPU에 업로드한다. 기본값은 `Off`다 |
| Image | `Linear input` | Bayer 영상을 linear light로 해석해 sRGB로 표시한다 |

- `Size Field`의 범위는 하위 속성 `Min Scale`, `Max Scale`, `Autocompute Value Bounds`, `Min Value`, `Max Value`로 설정한다.
- `Size Field`와 `Point Stride`는 GPU로 그리는 Points, Squares, Flat Squares, Spheres, Depth Fade Points에만 적용된다.
- `Downsample`은 8비트 mono, RGB, RGBA 영상에 적용된다. 하위 속성 `Max Texture Width`로 최소 너비를 지정하는 것이 가능하다.
- `Linear input`은 Bayer 영상을 받는 경우에만 표시된다.

## 3. 변경된 동작

환경 변수와 관계없이 적용된다.

### rcl, rcl_lifecycle

- 여러 스레드가 같은 노드에서 서비스와 클라이언트를 동시에 생성하고 삭제하는 것이 가능하다(rcl#1384).
- lifecycle 전이를 등록한 뒤 상태를 추가해도 전이가 해제된 메모리를 참조하지 않는다(rcl#1336).

### rclcpp, rclcpp_action

- `MultiThreadedExecutor`의 대기 스레드는 실행 중인 mutually exclusive 그룹의 작업 때문에 깨어나지 않는다. 20 ms 콜백을 실행하는 경우 CPU 사용률이 81~84%에서 2~4%로 줄어든다.
- `experimental::executors::EventsExecutor`에서 늦은 timer는 연속으로 여러 번 실행되지 않는다(rclcpp#2771).
- `executors::EventsCBGExecutor`는 `KEEP_LAST` 구독의 대기 이벤트를 depth까지만 저장한다(rclcpp#3213).
- 구독의 loan 메시지는 마지막 `shared_ptr`가 해제되는 시점에 반납된다(rclcpp#3280). 콜백이 끝난 뒤에도 메시지를 보유하는 것이 가능하다. 원본 헤더로 빌드한 프로그램은 콜백 직후 반납한다.
- 액션 서버는 보유한 goal ID와 같은 요청을 거절하고 경고를 출력한다(rclcpp#3120). 사용자 콜백은 호출하지 않는다. 액션 서버를 생성하는 패키지를 다시 빌드해야 적용된다.
- 노드를 생성한 직후 삭제해도 멈추지 않는다(Lyrical, rclcpp#2962).

### rclpy

- Ctrl-C로 context가 종료되면 executor는 `ExternalShutdownException`으로 종료된다. 원본에서는 멈추거나 `RCLError`가 발생할 가능성이 있다.
- `spin_until_future_complete`를 반복 호출해도 콜백이 누적되지 않는다(rclpy#1702).
- `EventsExecutor`는 guard condition을 지원하고 `(msg, info)` 콜백에 두 인자를 전달한다.
- `MultiThreadedExecutor`는 sim time에서 콜백을 실행하는 동안에도 ROS time을 갱신한다. `/clock` 구독이 별도의 콜백 그룹을 사용하기 때문이다.
- 메시지를 발행하는 동안 GIL을 해제한다. 직전 take가 100 us 이상 소요된 구독은 take하는 동안에도 GIL을 해제한다.

### rmw_zenoh_cpp

- 엔티티 삭제 시 교착이 발생하지 않는다(rmw_zenoh#994).
- 잘못된 서비스 데이터를 받아도 프로세스가 종료되지 않는다(rmw_zenoh#1095).
- 같은 컴퓨터의 노드는 Unix 소켓으로 통신한다. 소켓 파일은 `$XDG_RUNTIME_DIR/rmw_zenoh_<PID>_<번호>.sock`이고, `XDG_RUNTIME_DIR`이 없으면 `/tmp`에 생성된다.
- 소켓에 연결이 불가능한 다른 컴퓨터, 사용자, 컨테이너의 노드와는 TCP로 통신한다. 설정의 `listen/endpoints`를 변경하면 Unix 소켓을 사용하지 않는다.
- `ZENOH_RUNTIME`을 지정하지 않으면 zenoh의 스레드 수를 줄인 값을 사용한다.

### rmw_cyclonedds_cpp

- `KEEP_ALL` 구독은 콜백 등록 전에 도착한 메시지 수를 정확히 전달한다.
- 4바이트보다 짧은 직렬화 데이터는 오류를 반환한다(rmw_cyclonedds#625).
- C 시퀀스를 역직렬화하는 경우 메모리가 누수되지 않는다(rmw_cyclonedds#634).
- `net.core.rmem_max`가 8388608보다 작으면 경고를 출력한다(rmw_cyclonedds#590).

### ros2cli

- `ros2 topic echo`와 `hz`의 `--filter`는 메시지 필드, 문자열과 리스트의 메서드, 일부 내장 함수만 허용한다. 그 외의 식에는 `ValidationException`이 발생한다(CVE-2024-42002).
- `ros2 topic hz`와 `bw`는 발행자가 모두 reliable이면 reliable로 구독한다. 8 MiB처럼 큰 메시지도 측정한다.
- `ros2 topic hz`는 `EventsExecutor`를 사용해 수 kHz 토픽의 빈도를 정확히 측정한다(ros2cli#1365).

### launch

- launch 파일의 로드와 실행이 빨라진다.
- launch 확장은 해당 이름을 처음 사용하는 시점에 로드한다. import만으로 다른 동작을 변경하는 확장은 그 시점까지 적용되지 않는다.
- entry point는 프로세스마다 한 번 읽는다. launch 실행 중에 설치한 패키지의 entry point는 사용되지 않는다.

### rosbag2

- 설치되지 않은 타입의 토픽도 녹화한다. 발행 노드의 `get_type_description` 서비스로 타입 정의를 받으며 rmw_zenoh_cpp에서만 지원한다(rosbag2#1373).
- 설치되지 않은 타입의 메시지를 bag에 저장된 정의로 재생한다(rosbag2#1428).
- MCAP의 읽기, 재생, 비압축 녹화에서 페이로드를 복사하지 않는다.
- bag을 분할해도 메타데이터가 누적되지 않는다(rosbag2#2490).
- `bag_size`는 명령을 실행한 디렉터리와 관계없이 정확하다.
- `wstring` 필드가 있는 타입의 정의를 `.msg` 형식으로 저장한다.
- `ros2 bag record --topics chatter`처럼 `/`가 없는 토픽을 녹화한다(Lyrical).

### rviz

- 메시지 수신과 역직렬화는 별도 스레드에서, 콜백은 GUI 스레드에서 실행한다. 큰 영상과 점군을 표시하는 동안 GUI의 응답 시간이 줄어든다.
- PointCloud2, 16UC1과 32FC1 영상의 정규화, Bayer 변환을 GPU에서 처리한다.
- Boxes, Tiles, RGBF32, 외부 transformer, float32가 아닌 xyz는 CPU에서 처리한다. 소프트웨어 렌더러와 GLSL 1.30을 지원하지 않는 환경에서도 CPU를 사용한다.
- 지도는 변경된 칸만 업로드한다. 크기가 맞지 않는 map update는 거부한다.
- 점군의 Style이나 색을 변경해도 점을 중복해서 그리지 않는다(rviz#1902).
- SIGINT를 받으면 정상 종료된다.

### image_transport, cv_bridge, tf2_sensor_msgs

- image_transport는 토픽 이름이 노드의 namespace로 시작하는 경우에만 namespace를 제거한다. namespace 밖의 절대 토픽은 transport 파라미터 이름이 `p.enable_pub_plugins` 형식으로 변경된다.
- cv_bridge의 Python byte swap은 NumPy 2에서 동작한다.
- tf2_sensor_msgs는 점군을 변환하는 경우 `point_step`을 유지한다. `PointXYZI`처럼 PCL 방식으로 패딩된 점군의 변환이 가능하다.

### 배포판별 차이

다음 동작은 원본 Lyrical에도 있다.

| 패키지 | 동작 |
| --- | --- |
| rclcpp | 구독 loan의 반납 시점 |
| rclpy | `spin_until_future_complete`의 콜백 누적 수정, `EventsExecutor`의 `(msg, info)` 콜백 |
| rmw_zenoh_cpp | 엔티티 삭제 시 교착 수정 |
| rmw_cyclonedds_cpp | `KEEP_ALL` 구독의 메시지 수, 짧은 직렬화 데이터의 검사, C 시퀀스의 역직렬화 |
| ros2cli | `ros2 topic hz`와 `bw`의 QoS, `hz`의 `EventsExecutor` |
| rosbag2 | `wstring` 필드가 있는 타입의 정의 저장 |
| cv_bridge | NumPy 2의 byte swap |
| tf2_sensor_msgs | `point_step` 유지 |

## 4. 제약

### 공통 executor의 콜백

`ROS_EXECUTOR_CORE=1`이면 executor가 guard condition의 on-trigger 콜백과 timer의 on-reset, 일정 변경 콜백을 사용한다. 이 콜백을 직접 등록하면 executor에 추가되어 있는 동안 덮어써진다. 구독, 서비스, 클라이언트, QoS 이벤트의 사용자 콜백은 영향을 받지 않는다.

### 큰 메시지와 glibc 할당기

수 MB 영상이나 점군을 계속 주고받는 프로세스에서는 glibc가 해제된 메모리를 커널에 반환하고, 다음 메시지에서 페이지 폴트가 다시 발생한다. CPU 사용량이 크게 늘어나는 경우 두 값을 함께 설정한다.

```bash
export GLIBC_TUNABLES=glibc.malloc.mmap_threshold=33554432:glibc.malloc.trim_threshold=268435456
```

rclpy로 1920x1080 rgb8 영상을 30 Hz로 20초 동안 구독하는 경우의 변화는 다음과 같다.

| 항목 | 설정 전 | 설정 후 |
| --- | --- | --- |
| 페이지 폴트 | 약 270만 번 | 4번 |
| 구독 프로세스의 CPU 사용량 | 1 | 약 1/3 |
| RSS | 기준 | 약 24 MiB 증가 |

- 두 값 중 하나만 설정하면 glibc의 동적 조정이 비활성화되어 CPU 사용량이 늘어날 가능성이 있다.
- 같은 조건의 rclcpp 구독과 발행에는 차이가 없다.

### Cyclone DDS와 큰 메시지

rmw_cyclonedds_cpp로 수 MB 메시지를 주고받는 경우 다음 설정을 사용한다.

| 설정 | 설정하지 않은 경우 |
| --- | --- |
| `AllowMulticast`를 `spdp`로 지정 | 구독자가 둘 이상이면 데이터가 multicast로 네트워크에 전송된다 |
| `net.core.rmem_max`를 32 MiB 이상으로, `SocketReceiveBufferSize`를 16 MB로 지정 | 수신 버퍼가 넘쳐 메시지가 손실된다 |
| `MaxMessageSize`를 `65500B`로 지정 | 메시지가 더 많은 조각으로 나뉘어 CPU 사용량이 늘어난다 |

```bash
sudo sysctl -w net.core.rmem_max=33554432
export CYCLONEDDS_URI='<CycloneDDS><Domain><General><AllowMulticast>spdp</AllowMulticast><MaxMessageSize>65500B</MaxMessageSize></General><Internal><SocketReceiveBufferSize min="16MB"/></Internal></Domain></CycloneDDS>'
```

> **주의:** `net.core.rmem_max`를 먼저 변경한다. `rmem_max`가 `SocketReceiveBufferSize`의 `min`보다 작으면 노드 생성에 실패한다. `sysctl -w`의 값은 재부팅하면 초기화된다.

1 GbE 환경에서 1920x1080 rgb8 영상(6.2 MB)으로 측정한 결과다.

| 항목 | 설정 전 | 설정 후 |
| --- | --- | --- |
| 발행 한 번의 소요 시간(`AllowMulticast`) | 43~54 ms | 약 4~5 ms |
| 발행 한 번의 소요 시간(`MaxMessageSize` 추가) | 약 4~5 ms | 약 2.4 ms |
| 영상 4개를 한 프로세스가 구독하는 경우의 수신율(수신 버퍼) | 약 2/3 | 99% |

### 빌드와 실행 환경

- 2절의 API를 사용해 빌드한 프로그램은 원본 ROS 2에서 심볼을 찾지 못해 실행에 실패한다.
- Jazzy에서 NumPy 2를 사용하는 경우 cv_bridge를 NumPy 2 헤더로 빌드한다. `WITH_NUMPY2=1 ros2_plus/install.sh`가 이 작업을 실행한다.
- rmw_zenoh_cpp는 원본과 같이 deadline, liveliness, incompatible QoS 이벤트를 지원하지 않으며 모든 QoS 조합을 호환으로 처리한다.
