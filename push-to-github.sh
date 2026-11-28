#!/usr/bin/env bash
# 一键：把当前目录创建为你的 GitHub 新仓库并推送（全程不需要把 token 交给任何人）。
# 用法（Git Bash / macOS / Linux）：
#   GITHUB_USER=你的用户名 GITHUB_TOKEN=ghp_xxx REPO_NAME=doubaowork2api-ikuai bash push-to-github.sh
# GITHUB_TOKEN 用 GitHub 经典 PAT，勾选 repo 权限（需能创建仓库）。
set -euo pipefail

: "${GITHUB_USER:?请设置 GITHUB_USER，例如 GITHUB_USER=meirenrenshi}"
: "${GITHUB_TOKEN:?请设置 GITHUB_TOKEN（GitHub PAT，classic 勾选 repo）}"
REPO="${REPO_NAME:-doubaowork2api-ikuai}"
SRC="$(cd "$(dirname "$0")" && pwd)"
cd "$SRC"

echo "[1/4] 创建 GitHub 仓库 ${GITHUB_USER}/${REPO} ..."
if ! curl -fsS -X POST \
  -H "Authorization: Bearer ${GITHUB_TOKEN}" \
  -H "Accept: application/vnd.github+json" \
  https://api.github.com/user/repos \
  -d "{\"name\":\"${REPO}\",\"private\":false,\"description\":\"DoubaoWork2API iKuai/NAS compatible build\"}" \
  > /dev/null; then
  echo "      仓库可能已存在或无权创建，继续尝试推送。"
fi

echo "[2/4] 初始化本地 git 仓库 ..."
if [ ! -d .git ]; then git init -q; fi
git add -A
git -c user.name="WorkBuddy" -c user.email="workbuddy@local" \
  commit -qm "fix: tolerate iKuai/NAS bind mounts; add Docker Hub build workflow" \
  || echo "      没有新改动，跳过提交。"

echo "[3/4] 推送到 GitHub ..."
git push -f "https://${GITHUB_USER}:${GITHUB_TOKEN}@github.com/${GITHUB_USER}/${REPO}.git" HEAD:refs/heads/main

echo "[4/4] 完成：https://github.com/${GITHUB_USER}/${REPO}"
echo ""
echo "下一步："
echo "  1) 仓库 Settings -> Secrets and variables -> Actions 新增"
echo "     DOCKERHUB_USERNAME（Docker Hub 用户名）"
echo "     DOCKERHUB_TOKEN（Docker Hub Access Token，Read & Write，不是登录密码）"
echo "  2) Actions -> Build and push to Docker Hub -> Run workflow"
echo "  3) Docker Hub 网页把自动创建的仓库设为 Public，爱快才能匿名拉取"
echo "  4) 爱快删除旧镜像/换新 tag 重新拉取，运行用户保持默认（root）"
