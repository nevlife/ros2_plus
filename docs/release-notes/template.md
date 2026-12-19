# ros2_plus <버전>

기준: ROS 2 Jazzy와 Lyrical overlay, [ros2_plus.jazzy.repos](../../ros2_plus.jazzy.repos)와 [ros2_plus.lyrical.repos](../../ros2_plus.lyrical.repos)의 포크 커밋 `<커밋 또는 태그>`.

<!--
  출시 시 unreleased.md의 이름을 <버전>.md로 바꾸고 이 템플릿으로 unreleased.md를 새로 생성한다.
  포크의 CHANGELOG.rst는 수정하지 않는다. 변경 기록은 이 파일에만 적는다.
  항목은 한 줄로 쓰고 영역(포크 패키지 이름) 순으로 정렬한다. 병합 충돌을 줄이기 위해서다.
  upstream 이슈나 PR을 적용한 항목에는 번호를 추가한다(예: rclcpp#2771).
  측정값과 설계 근거는 적지 않는다.
-->

## 기능

- `rclcpp`: 예시 문장

## 성능

- `rclcpp`: 예시 문장

## 버그 수정

- `rclcpp`: 예시 문장

## 워크플로

- `tools`: 예시 문장

## 호환성이 깨지는 변경

1. 예시

   ```python
   # 이전
   msg.data == [b'\x01', b'\x02']
   # 이후
   msg.data == b'\x01\x02'
   ```
