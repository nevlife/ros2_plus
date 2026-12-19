# 원본 ROS 2와의 차이

ros2_plus는 원본 ROS 2(`/opt/ros/<배포판>`) 위에 빌드하는 overlay다. 배포판을 표시하지 않은 항목은 Jazzy와 Lyrical에 모두 적용된다.

- 원본 헤더로 빌드한 프로그램은 다시 빌드하지 않아도 동작한다.
- 새 executor는 환경 변수로 활성화한다. 비활성화하면 원본의 executor를 사용한다.
- 지원 RMW는 rmw_zenoh_cpp(권장)와 rmw_cyclonedds_cpp다. 기본 RMW는 원본과 같은 Fast DDS이므로 `RMW_IMPLEMENTATION`으로 지정한다. 방법은 [README](../README.md)의 "실행"에 있다.

## 공통 executor

원본은 rclcpp와 rclpy의 executor를 따로 구현한다. ros2_plus에서 `ROS_EXECUTOR_CORE=1`을 지정하면 두 언어의 `SingleThreadedExecutor`와 `MultiThreadedExecutor`가 C로 구현한 공통 executor(rcl_executor)를 사용한다. 콜백 실행 순서는 원본 rclcpp와 같다.

## 성능

Jazzy에서 같은 컴퓨터로 원본과 ros2_plus를 번갈아 측정한 중앙값이다.

| 조건 | 원본 | ros2_plus |
| --- | --- | --- |
| rviz2에서 1920x1080 영상 8개(30 Hz)를 20초 동안 표시하는 경우의 rviz2 CPU 시간 | 22.8 s | 8.3 s |
| `MultiThreadedExecutor`에서 20 ms 콜백을 실행하는 경우의 CPU 사용률 | 81~84% | 2~4% |

## 추가된 기능

| 패키지 | 기능 |
| --- | --- |
| rosbag2 | 토픽별 녹화 빈도 제한(`--topic-throttle-frequency /imu=10`) |
| rosbag2 | 변환 시 토픽별 메시지 구간 선택 |
| rosbag2 | MCAP의 토픽별 chunk. 일부 토픽만 읽는 시간이 줄어든다 |
| rosbag2 | 노드의 처리 속도에 맞춘 재생(`--lockstep`) |
| launch | 노드를 시작하지 않고 최종 파라미터 출력(`--dump-params`) |
| launch | 여러 파라미터 파일의 병합 |
| rviz | PointCloud2의 거리와 필드 값에 따른 점 크기, 점 간격 |
| rviz | 영상 축소와 Bayer 영상 표시 |
| rclpy | `/clock`을 전용 스레드에서 받는 `use_clock_thread` |

## 수정된 원본 버그

환경 변수와 관계없이 적용된다. Lyrical 원본에 이미 포함된 수정은 [API 개요](api.md) 3절의 "배포판별 차이"에 있다.

| 패키지 | 원본의 동작 |
| --- | --- |
| rcl | 여러 스레드가 서비스나 클라이언트를 생성하고 삭제하면 메모리가 손상된다 |
| rclcpp | 실행 중인 콜백 그룹에 대기 작업이 있으면 `MultiThreadedExecutor`의 다른 스레드가 CPU를 계속 사용한다 |
| rclcpp | `EventsExecutor`에서 늦은 timer가 연속으로 여러 번 실행된다 |
| rclcpp | `EventsCBGExecutor`의 큐가 제한 없이 늘어난다 |
| rclcpp(Lyrical) | 노드를 생성한 직후 삭제하면 프로그램이 멈춘다 |
| rclcpp_action | 서버가 보유한 goal ID로 요청을 받으면 프로세스가 비정상 종료된다 |
| rclpy | Ctrl-C를 입력하면 멈추거나 `RCLError`가 발생한다 |
| rclpy | sim time에서 콜백을 실행하는 동안 ROS time이 멈춘다 |
| rmw_zenoh | 엔티티 삭제 시 교착이 발생한다 |
| rmw_zenoh | 잘못된 서비스 데이터를 받으면 프로세스가 비정상 종료된다 |
| rosbag2(Lyrical) | `ros2 bag record --topics chatter`처럼 `/`가 없는 토픽을 녹화하지 않는다 |
| ros2cli | `ros2 topic hz`와 `bw`가 큰 메시지의 값을 출력하지 않는다 |
| ros2cli | `ros2 topic echo`의 `--filter`가 임의 코드를 실행한다(CVE-2024-42002) |
| image_transport | namespace가 토픽 이름보다 긴 노드가 비정상 종료된다 |
| tf2_sensor_msgs | PCL 방식으로 패딩된 점군을 변환하지 못한다 |

전체 목록과 조건은 [API 개요](api.md) 3절, 버전별 변경은 [release notes](release-notes)에 있다.

## 제약

- 추가된 API를 사용하는 코드는 원본 ROS 2만으로는 빌드가 불가능하다.
- 수 MB 메시지를 주고받는 프로세스의 CPU 사용량이 크게 늘어나는 경우 glibc 할당기를 설정한다. 설정값은 [API 개요](api.md) 4절에 있다.
