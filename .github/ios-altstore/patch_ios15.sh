#!/usr/bin/env bash
# 把 iOS 工程的最低系统版本临时改成 iOS 15.0，只在 CI 编译前运行，不要提交改动。
#
# 上游 KikoFlu 的最低版本是 iOS 13，而 Xcode 27 最低只支持 iOS 15。iPhone Duo 要用
# iOS 27.1 SDK（Xcode 27）编译才能全屏显示，所以 fork 的安装包必须用 Xcode 27 编译。
# 这个改动不能提交到 main：以后同步上游、给上游开 PR 都会带上它。
#
# 找不到要改的地方时直接报错退出，提醒上游已经改了这些文件，需要更新本脚本。
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

podfile=ios/Podfile
pbxproj=ios/Runner.xcodeproj/project.pbxproj

replace() { # 文件 旧文本 新文本 至少出现几次
  local file=$1 old=$2 new=$3 min=$4 count
  count=$(grep -cF -- "$old" "$file" || true)
  if [ "$count" -lt "$min" ]; then
    if grep -qF -- "$new" "$file"; then
      echo "${file}：已经是「${new}」" >&2
      return 0
    fi
    echo "::error file=$file::找不到「${old}」（只有 $count 处，至少要 $min 处），上游可能改了 iOS 工程，请更新 $0" >&2
    exit 1
  fi
  OLD=$old NEW=$new perl -pi -e 's/\Q$ENV{OLD}\E/$ENV{NEW}/g' "$file"
  echo "${file}：$count 处「${old}」→「${new}」" >&2
}

replace "$podfile" "platform :ios, '13.0'" "platform :ios, '15.0'" 1
replace "$podfile" "config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'" \
  "config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'" 1
replace "$pbxproj" "IPHONEOS_DEPLOYMENT_TARGET = 13.0;" "IPHONEOS_DEPLOYMENT_TARGET = 15.0;" 3

if grep -qE "IPHONEOS_DEPLOYMENT_TARGET = 1[0-4]\.|IPHONEOS_DEPLOYMENT_TARGET'\] = '1[0-4]\." "$podfile" "$pbxproj"; then
  echo "::error::还有低于 iOS 15 的部署版本，请检查 $podfile 和 $pbxproj" >&2
  exit 1
fi
