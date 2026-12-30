# ros2_plus 미출시

기준: [ros2_plus.jazzy.repos](../../ros2_plus.jazzy.repos)의 `jazzy` 브랜치와 [ros2_plus.lyrical.repos](../../ros2_plus.lyrical.repos)의 `lyrical` 브랜치. 배포판을 표시하지 않은 항목은 두 배포판에 모두 적용된다.

<!--
  변경을 커밋할 때마다 여기에 한 줄을 더한다. 형식은 template.md를 따른다.
  API와 동작의 상세는 ../api.md에 있다.
-->

## 기능

- Lyrical 지원
- `cv_bridge`: `ROSCvMatContainer`의 move, 받은 메시지를 참조하는 `convert_to_custom`
- `launch_ros`: `ros2 launch --dump-params`(launch_ros#584)
- `launch_ros`: 파라미터 파일을 병합하는 `CombinedParameterFiles`와 `<param><file/><file/></param>`(launch_ros#530)
- `rcl`: guard condition의 on-trigger 콜백, executor용 콜백, timer의 일정 변경 콜백(rcl#1352)
- `rcl_executor`: rclcpp와 rclpy의 공통 executor
- `rclcpp`, `rclpy`: 공통 executor를 활성화하는 `ROS_EXECUTOR_CORE=1`
- `rclcpp`: type adapter의 `convert_to_custom(shared_ptr)`
- `rclpy`: `/clock`을 전용 스레드에서 받는 `use_clock_thread`
- `rosbag2`: 토픽별 녹화 빈도 제한(rosbag2#2478), `ros2 bag convert`의 메시지 구간(rosbag2#2500), MCAP의 `chunkByTopic`(rosbag2#2220)
- `rosbag2`: 설치되지 않은 타입의 녹화(rmw_zenoh_cpp)와 재생(rosbag2#1373, rosbag2#1428)
- `rosbag2`: 노드의 처리 속도에 맞춰 재생하는 `ros2 bag play --lockstep`
- `rviz`: PointCloud2의 `Depth Fade Points`(rviz#1648), `Size Field`(rviz#884), `Point Stride`
- `rviz`: Image의 `Linear input`, Image와 Camera의 `Downsample`
- `rviz`: 환경 변수 `RVIZ_SKIP_HIDDEN_PANELS`, `RVIZ_AUTO_POINT_STRIDE`, `RVIZ_POINT_CLOUD_GEOMETRY_SHADER`(rviz#1901), `RVIZ_LATENCY_LOG`

## 성능

- `launch`: substitution 파서 교체, 이벤트 handler 색인, 화면 출력 병합, `find-pkg-share` 캐시
- `launch`: launch 확장의 지연 로드, entry point를 프로세스마다 한 번 읽기
- `launch_ros`: 노드마다 실행하던 entry point 선택을 한 번만 실행
- `rclcpp`: `MultiThreadedExecutor`가 콜백마다 guard condition을 trigger하지 않도록 변경(rclcpp#1148)
- `rclpy`: 발행과 100 us 이상 소요되는 take에서 GIL 해제(rclpy#1025)
- `rmw_zenoh_cpp`: 같은 컴퓨터의 노드 사이에 Unix 소켓 사용, 메시지마다 발생하던 메모리 할당 제거
- `rosbag2`: MCAP 읽기, 재생, 비압축 녹화의 페이로드 복사 제거
- `rosbag2`: bag 분할 시 누적되던 메타데이터 제한(rosbag2#2490)
- `rviz`: PointCloud2, 16UC1과 32FC1 정규화, Bayer 변환의 GPU 처리
- `rviz`: 지도의 변경된 칸만 업로드(rviz#937), 메시지 수신과 역직렬화를 별도 스레드에서 실행

## 버그 수정

- `cv_bridge`: NumPy 2에서 실패하던 byte swap
- `cv_bridge`: Bayer, YUY2 영상을 같은 encoding의 다른 bit depth로 변환하지 못하던 오류(vision_opencv#540의 일부)
- `image_transport`, `image_transport_plugins`: namespace가 토픽 이름보다 긴 노드의 비정상 종료(image_transport_plugins#155)
- `launch_ros`: LoadNode 응답을 제한 없이 기다리던 오류(launch_ros#588)
- `rcl`: 여러 스레드가 서비스나 클라이언트를 생성하고 삭제하는 경우의 메모리 손상(rcl#1384, rclcpp#3434)
- `rcl`: `rmw_create_subscription`의 실패 원인이 "invalid allocator"로 표시되던 오류
- `rcl_lifecycle`: 전이를 등록한 뒤 상태를 추가하면 해제된 메모리를 참조하던 오류(rcl#1336)
- `rclcpp`: `EventsExecutor`의 늦은 timer 연속 실행(rclcpp#2771), `EventsCBGExecutor` 큐의 제한 없는 증가(rclcpp#3213)
- `rclcpp`: 다른 wait set이 소유한 엔티티를 `remove_*`가 변경하던 오류(rclcpp#3294)
- `rclcpp`: 콜백 그룹이 실행 중인 경우 `MultiThreadedExecutor`의 busy loop
- `rclcpp`: 구독 loan을 마지막 `shared_ptr`의 해제 시점에 반납(rclcpp#3280)
- `rclcpp`: timer가 있는 waitable의 알림 누락
- `rclcpp`: executor 등록 중 context가 종료되면 spin이 종료되지 않던 오류
- `rclcpp`: 상호 배타 콜백 그룹에서 일부 콜백이 실행되지 않던 오류(rclcpp#2702)
- `rclcpp`: `ParameterEventHandler`의 콜백이 자신을 제거하면 발생하던 비정상 종료(rclcpp#3480, rclcpp#3357)
- `rclcpp`: intra-process 발행자의 삭제와 구독 추가가 겹치면 발생하던 교착(rclcpp#3478, rclcpp#3509)
- `rclcpp`: `get_graph_event()`가 실패한 노드를 삭제하면 발생하던 비정상 종료(rclcpp#3482)
- `rclcpp`: sim time에서 첫 `/clock` 전에 `EventsCBGExecutor`가 종료되지 않던 오류(rclcpp#3500)
- `rclcpp`(Lyrical): 노드를 생성한 직후 삭제하면 멈추던 오류(rclcpp#2962)
- `rclcpp_action`: 서버가 보유한 goal ID의 요청에 의한 비정상 종료(rclcpp#3120)
- `rclpy`: SIGINT 이후 spin이 멈추거나 `RCLError`가 발생하던 오류
- `rclpy`: executor의 task와 future 오류(rclpy#1718, #1702, #1643, #1662, #1669)
- `rclpy`: 취소 요청에 goal이 여러 개이면 일부 goal의 cancel 콜백을 호출하지 않던 오류(rclpy#1804)
- `rclpy`: `ParameterEventHandler`의 콜백이 다른 콜백을 추가하거나 제거하면 발생하던 교착(rclpy#1806)
- `rclpy`: sim time에서 콜백을 실행하는 동안 ROS time이 멈추던 오류(rclpy#792), `EventsExecutor`의 `(msg, info)` 콜백 인자
- `rmw_cyclonedds_cpp`: `KEEP_ALL` 구독의 콜백 등록 전 메시지 수를 0으로 전달하던 오류
- `rmw_cyclonedds_cpp`: 짧은 직렬화 데이터에 의한 비정상 종료(rmw_cyclonedds#625), 역직렬화의 메모리 누수(rmw_cyclonedds#634), waitset 재생성 시 이벤트 분리(rmw_cyclonedds#632)
- `rmw_cyclonedds_cpp`: 노드와 domain 생성 실패의 원인 전달(rmw_cyclonedds#624), 작은 `net.core.rmem_max`에 대한 경고(rmw_cyclonedds#590)
- `rmw_zenoh_cpp`: 엔티티 삭제 시 교착(rmw_zenoh#994), 잘못된 서비스 데이터에 의한 비정상 종료(rmw_zenoh#1095)
- `rmw_zenoh_cpp`: `rmw_serialize`가 전달하는 길이(rmw_zenoh#1092), 초기화하지 않은 QoS 값(rmw_zenoh#1108)
- `rmw_zenoh_cpp`: Unix 소켓 연결에 성공해도 출력되던 zenoh 경고
- `ros2topic`: 큰 메시지에서 `hz`와 `bw`가 값을 출력하지 않던 오류, 공용 QoS preset을 변경하던 오류
- `ros2topic`: `--filter`의 임의 코드 실행(CVE-2024-42002)
- `rosbag2`: 다른 디렉터리에서 녹화한 bag의 `bag_size`, `wstring` 필드가 있는 타입의 정의 저장
- `rosbag2`(Lyrical): `/`가 없는 토픽을 녹화하지 않던 오류
- `rosbag2`: 토픽을 찾는 동안 녹화를 종료하면 발생하던 오류(rosbag2#2589)
- `rosbag2`(Lyrical): 오래된 파일을 삭제하는 녹화에서, 삭제된 파일의 압축 파일이 남던 오류(rosbag2#2596)
- `rviz`: 종료 시 해제된 메모리 접근, 크기가 맞지 않는 map update의 메모리 손상, swatch 누수(rviz#1843)
- `rviz`: 구독을 삭제한 디스플레이가 콜백을 받던 오류
- `rviz`: Image와 Camera 디스플레이를 삭제해도 남던 렌더링 리소스(rviz#1885)
- `rviz`: LaserScan 디스플레이를 초기화해도 남던 시간 허용 오차(rviz#1700)
- `tf2_sensor_msgs`: PCL 방식으로 패딩된 점군을 변환하면 `AssertionError`가 발생하던 오류
- `tf2_ros_py`(Jazzy): `spin_thread`를 사용하는 노드를 다른 executor에서도 실행하면 TF 수신이 중단되던 오류(geometry2#1057)
- `zenoh_security_tools`: 발행을 금지한 토픽을 차단하지 않던 오류(rmw_zenoh#1007)

## 워크플로

- `install.sh`: 저장소 내려받기, 의존성 설치, 빌드를 한 번에 실행. `WITH_NUMPY2=1`이면 NumPy 2 환경 추가(Jazzy)
- `install.sh`, `env.sh`: 설치된 배포판을 찾아 적용. `ROS2_PLUS_DISTRO`로 지정 가능
- `rcl`: rmw_zenoh_cpp에서 DDS를 전제한 테스트 기댓값 조정(rcl#1192, #1197, #1164)
- `system_tests`: ros2_plus의 기능을 테스트하는 `test_overhaul`

## 호환성이 깨지는 변경

1. 기본 브랜치가 `jazzy`에서 `main`으로, `ros2_plus.repos`가 `ros2_plus.jazzy.repos`로 변경됐다. 전환 방법은 [README](../../README.md)의 "이전 설치에서 업데이트"에 있다.
2. `rosbag2_transport::PlayOptions`의 크기가 변경됐다. `PlayOptions`를 사용하는 C++ 코드는 다시 빌드한다.
3. rclcpp#3120 수정은 헤더 템플릿에 있다. 액션 서버를 생성하는 패키지는 다시 빌드해야 적용된다.
4. launch 확장은 이름을 처음 사용하는 시점에 로드하고, entry point는 프로세스마다 한 번 읽는다. import만으로 다른 동작을 변경하는 확장과 launch 실행 중에 설치한 패키지가 영향을 받는다.
5. ros2_rust(rclrs), rosidl_runtime_rs, rosidl_rust를 저장소 목록에서 제외했다. 삭제 방법은 README에 있다.
