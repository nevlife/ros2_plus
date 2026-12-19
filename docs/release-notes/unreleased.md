# ros2_plus 미출시

기준: ROS 2 Jazzy overlay, [ros2_plus.jazzy.repos](../../ros2_plus.jazzy.repos)의 포크 `jazzy` 브랜치. Lyrical은 [ros2_plus.lyrical.repos](../../ros2_plus.lyrical.repos)의 `lyrical` 브랜치다.

<!--
  변경을 커밋할 때마다 여기에 한 줄을 더한다. 형식은 template.md를 따른다.
  API와 동작의 상세는 ../api.md에 있다.
-->

## 기능

- `cv_bridge`: `ROSCvMatContainer` 이동, 수신 메시지를 참조하는 `convert_to_custom`
- `launch_ros`: `ros2 launch --dump-params`(launch_ros#584), `CombinedParameterFiles`와 frontend `<param><file/><file/></param>`(launch_ros#530)
- `rcl`: guard condition on-trigger callback, executor용 readiness callback 칸, timer 일정 변경 callback(rcl#1352)
- `rcl_executor`: rcl 아래 공통 executor core(rclcpp wait set 순서의 선택, 트레이스 앵커)
- `rclcpp`: `ROS_EXECUTOR_CORE=1`이면 기본 executor가 core로 돈다
- `rclcpp`: type adapter `convert_to_custom(shared_ptr)` hook
- `rclpy`: `ROS_EXECUTOR_CORE=1`이면 기본 executor가 core로 돈다, `use_clock_thread`
- `rosbag2`: 녹화 topic 주기 제한(rosbag2#2478), `ros2 bag convert` 메시지 범위(rosbag2#2500), MCAP `chunkByTopic`(rosbag2#2220)
- `rosbag2`: 설치되지 않은 타입 녹화(rmw_zenoh_cpp)와 재생(rosbag2#1373, rosbag2#1428)
- `rosbag2`: `ros2 bag play --lockstep` 노드가 처리하는 속도로 손실 없이 재생(트리거 뒤 노드 출력을 기다림)
- `rviz`: PointCloud2 `Depth Fade Points`(rviz#1648), `Size Field`(rviz#884), `Point Stride`, Image `Linear input`, Image와 Camera `Downsample`
- `rviz`: 환경 변수 `RVIZ_SKIP_HIDDEN_PANELS`, `RVIZ_AUTO_POINT_STRIDE`, `RVIZ_POINT_CLOUD_GEOMETRY_SHADER`(rviz#1901), `RVIZ_LATENCY_LOG`
- Lyrical을 지원한다

## 성능

- `launch`: substitution 파서 교체, 이벤트 handler 색인, 화면 출력 묶음, `find-pkg-share` 캐시, launch 확장 지연 로드, entry point 1회 읽기
- `launch_ros`: Node마다 하던 entry point 선택을 한 번으로
- `rclcpp`: `MultiThreadedExecutor`가 callback마다 guard condition을 깨우지 않는다(rclcpp#1148)
- `rclpy`: take가 오래 걸리는 구독은 C 단계 take 동안 GIL을 놓는다(rclpy#1025), 발행하는 동안 GIL을 놓는다
- `rmw_zenoh_cpp`: 같은 컴퓨터의 노드끼리 Unix 소켓으로 통신, 메시지마다 하던 메모리 할당 제거
- `rosbag2`: MCAP 읽기·재생·비압축 녹화의 payload 복사 제거, 분할마다 커지던 메타데이터(rosbag2#2490)
- `rviz`: PointCloud2 GLSL shader 경로, 16UC1·32FC1 정규화와 Bayer 변환 shader, map 부분 업로드(rviz#937), ROS 대기와 역직렬화를 `rviz_ros` 스레드로. 소프트웨어 렌더러(llvmpipe 등)에서는 shader 경로를 쓰지 않는다

## 버그 수정

- `cv_bridge`: numpy 2에서 byte swap
- `cv_bridge`: Bayer, YUY2 영상을 같은 encoding의 다른 bit depth로 바꾸지 못하던 것(vision_opencv#540의 일부, rolling에만 있던 수정)
- `image_transport`, `image_transport_plugins`: namespace가 토픽보다 긴 노드에서 죽던 것(image_transport_plugins#155)
- `launch_ros`: LoadNode 응답을 끝없이 기다리던 것(launch_ros#588)
- `rcl`: 여러 스레드가 서비스나 클라이언트를 만들고 지울 때 메모리가 깨지던 것(rcl#1384, rclcpp#3434)
- `rcl`: `rmw_create_subscription` 실패 원인이 "invalid allocator"로 덮이던 것
- `rcl_lifecycle`: 전이를 등록한 뒤 상태를 더하면 전이가 해제된 메모리를 가리키던 것(rcl#1336)
- `rclcpp`: `EventsExecutor` 늦은 timer 몰림(rclcpp#2771), `EventsCBGExecutor` 큐 무한 증가(rclcpp#3213), 소유하지 않은 wait set의 `remove_*`(rclcpp#3294)
- `rclcpp`: exclusive group이 바쁠 때 `MultiThreadedExecutor` busy loop, 구독 loan을 마지막 `shared_ptr`가 사라질 때 반환(rclcpp#3280 방식)
- `rclcpp`: `ROS_EXECUTOR_CORE=1`에서 정리 실패로 프로세스가 끝나던 것과 readiness callback의 예외가 알리는 쪽 스레드로 넘어가던 것
- `rclcpp`: timer를 가진 waitable이 알림을 놓치던 것, executor에 등록하는 중에 context가 꺼지면 spin이 끝나지 않던 것
- `rclcpp`: 노드를 만들자마자 지우면 시계 스레드가 끝나지 않던 것(rclcpp#2962, Lyrical만)
- `rclpy`: SIGINT 뒤 spin이 멈추거나 `RCLError`로 끝나던 것, rolling의 executor 수정(rclpy#1718, #1702, #1643, #1662, #1669), sim time에서 callback 중 `/clock` 멈춤(rclpy#792), EventsExecutor `(msg, info)` callback 인자
- `rclcpp_action`: 서버가 아직 들고 있는 goal ID의 요청에 abort하던 것(rclcpp#3120)
- `rmw_cyclonedds_cpp`: KEEP_ALL 구독에 등록 전 메시지 수를 0으로 알리던 것, 짧은 직렬화 버퍼의 crash(rmw_cyclonedds#625), 역직렬화 메모리 누수(rmw_cyclonedds#634), waitset을 다시 만들 때 event 분리(rmw_cyclonedds#632)
- `rmw_cyclonedds_cpp`: 노드나 domain 생성 실패의 원인을 알리지 않던 것(rmw_cyclonedds#624). `net.core.rmem_max`가 낮으면 경고한다(rmw_cyclonedds#590)
- `rmw_zenoh_cpp`: 엔티티 삭제 중 교착(rmw_zenoh#994), 잘못된 서비스 데이터에 abort하던 것(rmw_zenoh#1095), `rmw_serialize`가 알리는 길이(rmw_zenoh#1092), 초기화하지 않은 QoS 값(rmw_zenoh#1108)
- `rmw_zenoh_cpp`: Unix 소켓 연결에 성공해도 나오던 zenoh 경고
- `zenoh_security_tools`: 발행을 금지한 토픽이 막히지 않던 것(rmw_zenoh#1007)
- `ros2topic`: 큰 메시지에서 `hz`, `bw`가 값을 내지 않던 것, 공용 QoS preset을 제자리에서 바꾸던 것, `--filter`의 `eval()` 코드 실행(CVE-2024-42002)
- `rosbag2`: `/` 없이 적은 토픽이 녹화되지 않던 것(Lyrical만)
- `rosbag2`: 다른 cwd에서 녹화한 `bag_size`, `wstring` 필드 타입 정의 저장
- `tf2_sensor_msgs`: PCL 방식으로 패딩된 점군 변환이 `AssertionError`로 실패하던 것
- `rviz`: SIGINT 종료 때 use-after-free, 크기가 맞지 않는 map update의 heap 쓰기, swatch 누수(rviz#1843), 구독을 지운 display가 callback을 받던 것

## 워크플로

- `rcl`: rmw_zenoh_cpp에서 DDS를 전제한 시험 기대값 조정(rcl#1192, #1197, #1164)
- `system_tests`: 개편 스위치별 기대값과 개편 기능 시험 `test_overhaul`
- `install.sh`: 저장소 받기, rosdep, 빌드를 한 번에 한다. `WITH_NUMPY2=1`이면 numpy 2 가상 환경을 만들고 cv_bridge를 numpy 2 헤더로 다시 빌드한다
- `env.sh`: Jazzy와 워크스페이스를 불러오고 zenoh-c 빌드에 쓰는 rustup cargo를 `PATH`에 넣는다. `numpy2` 인자로 numpy 2 가상 환경을 켠다
- `install.sh`, `env.sh`: Jazzy와 Lyrical 가운데 설치된 배포판을 찾아 맞는 목록으로 설치한다. `ROS2_PLUS_DISTRO`로 정할 수 있다
- 브랜치가 `jazzy`에서 `main`으로, 목록 `ros2_plus.repos`가 `ros2_plus.jazzy.repos`로 바뀌었다. 기존 clone은 `git fetch origin && git switch main`으로 옮긴다
- 저장소 목록: ros2_rust(rclrs), rosidl_runtime_rs, rosidl_rust를 뺐다. Rust 클라이언트 라이브러리는 지원하지 않는다

## 호환성이 깨지는 변경

1. `rosbag2_transport::PlayOptions`에 lockstep 필드를 더해 구조체 크기가 바뀌었다. 이를 쓰는 C++ 코드는 다시 빌드해야 한다.
2. `rclcpp_action::Server`가 goal을 거절하는 판단은 헤더 템플릿에서 한다. 액션 서버를 만드는 패키지는 다시 빌드해야 rclcpp#3120 수정이 적용된다.
3. launch 확장은 그 이름이 나올 때 로드하고 entry point는 프로세스마다 한 번 읽는다. import 부작용에 기대는 확장과 launch 도중 설치한 패키지는 영향을 받는다.
4. rclrs와 Rust 메시지 생성기를 목록에서 뺐다. 이전 목록으로 설치한 워크스페이스는 README의 절차대로 그 저장소와 build, install을 지우고 다시 빌드한다.
