# Source in each shell after ros2_plus/install.sh:
#
#   source ros2_plus/env.sh [numpy2]
#
# It loads /opt/ros/<distribution> (distro.sh), the workspace that holds this clone and the rustup
# cargo that a later zenoh-c rebuild needs. With "numpy2" it also activates the numpy 2 virtual
# environment that WITH_NUMPY2=1 install.sh created. ROS2_PLUS_WS overrides the workspace.
_ros2_plus_dir="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$_ros2_plus_dir/distro.sh" || return 1
_ros2_plus_ws="${ROS2_PLUS_WS:-$(cd -P "$_ros2_plus_dir/.." && pwd)}"
source "/opt/ros/$ROS2_PLUS_DISTRO/setup.bash"
# Missing only before the first build.
[ -f "$_ros2_plus_ws/install/setup.bash" ] && source "$_ros2_plus_ws/install/setup.bash"
export PATH="$HOME/.cargo/bin:$PATH"
if [ "${1:-}" = numpy2 ]; then
  if [ -f "$_ros2_plus_ws/.venv_np2/bin/activate" ]; then
    source "$_ros2_plus_ws/.venv_np2/bin/activate"
    # Node entry points start with #!/usr/bin/python3, so the environment also goes in PYTHONPATH.
    export PYTHONPATH="$(echo "$VIRTUAL_ENV"/lib/python3.*/site-packages):$PYTHONPATH"
  else
    echo "ros2_plus/env.sh: no .venv_np2, run WITH_NUMPY2=1 ros2_plus/install.sh" >&2
  fi
fi
unset _ros2_plus_ws _ros2_plus_dir
