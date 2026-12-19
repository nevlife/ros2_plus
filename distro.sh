# Sourced by env.sh and install.sh: sets ROS2_PLUS_DISTRO to jazzy or lyrical.
#
# An already set ROS2_PLUS_DISTRO wins, then the ROS_DISTRO of the shell, then the only one of the
# two that /opt/ros holds.
if [ -z "${ROS2_PLUS_DISTRO:-}" ]; then
  ROS2_PLUS_DISTRO="${ROS_DISTRO:-}"
fi
if [ -z "$ROS2_PLUS_DISTRO" ]; then
  if [ -f /opt/ros/jazzy/setup.bash ] && [ -f /opt/ros/lyrical/setup.bash ]; then
    echo "ros2_plus: both jazzy and lyrical are installed, set ROS2_PLUS_DISTRO to one" >&2
    return 1
  elif [ -f /opt/ros/lyrical/setup.bash ]; then
    ROS2_PLUS_DISTRO=lyrical
  else
    ROS2_PLUS_DISTRO=jazzy
  fi
fi
case "$ROS2_PLUS_DISTRO" in
  jazzy | lyrical) ;;
  *) echo "ros2_plus: $ROS2_PLUS_DISTRO is not supported, only jazzy and lyrical" >&2; return 1 ;;
esac
if [ ! -f "/opt/ros/$ROS2_PLUS_DISTRO/setup.bash" ]; then
  echo "ros2_plus: /opt/ros/$ROS2_PLUS_DISTRO is missing" >&2
  return 1
fi
export ROS2_PLUS_DISTRO
