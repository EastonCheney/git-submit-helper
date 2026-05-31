# Git 提交助手

这是一个 Windows PowerShell 小工具，用菜单封装常用 Git 命令，避免每次都记命令。

## 安装

在 PowerShell 中运行：

```powershell
cd F:\JavaProject\GoodIdea\git-submit-helper
.\install.ps1
```

如果系统提示脚本不能运行，可以临时执行：

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

安装后重新打开 PowerShell，在任意项目目录运行：

```powershell
git-helper
```

菜单会显示中文。如果你看到乱码，通常是脚本编码问题；当前版本的 `git-helper.ps1` 已按 UTF-8 BOM 写入，适配 Windows PowerShell。

## 功能菜单

```text
1. 初始化当前目录为 Git 项目
2. 取消该项目的 Git 管理（还原）
3. 关联远程仓库
4. 提交
5. 推送
6. 提交并推送
7. 创建新分支
8. 查看分支
9. 切换分支
10. 删除分支
11. 查看当前项目状态
12. 查看最近提交记录
13. 退出
```

## 常用流程

### 只把本地项目交给 Git 管理

```powershell
cd F:\JavaProject\GoodIdea\your-project
git-helper
```

选择：

```text
1. 初始化当前目录为 Git 项目
```

工具会执行：

```text
git init -b main
```

这一步只会让当前目录变成 Git 项目，不会自动提交。后续需要提交时，再使用菜单 `4. 提交`。

### 后续上传到 GitHub

先在 GitHub 网页新建一个空仓库，复制 HTTPS 地址，例如：

```text
https://github.com/你的用户名/你的仓库名.git
```

然后在本地项目目录运行：

```powershell
git-helper
```

选择：

```text
3. 关联远程仓库
5. 推送
```

### 日常提交

进入项目目录：

```powershell
cd F:\JavaProject\GoodIdea\your-project
git-helper
```

常用选择：

```text
4. 提交
5. 推送
```

或者直接：

```text
6. 提交并推送
```

### 分支管理

创建新分支：

```text
7. 创建新分支
```

查看分支：

```text
8. 查看分支
```

切换分支：

```text
9. 切换分支
```

删除本地分支：

```text
10. 删除分支
```

删除分支会要求输入 `DELETE-BRANCH` 二次确认，并且不能删除当前所在分支。

切换分支前，如果当前项目有未提交改动，工具会先提醒你确认。

## 安全说明

- `2. 取消该项目的 Git 管理（还原）` 会删除当前目录下的 `.git` 文件夹。
- 删除 `.git` 后，代码文件还在，但本地 Git 提交历史、分支、远程仓库配置会消失。
- 取消 Git 管理需要输入 `DELETE-GIT` 二次确认。
- 删除分支默认使用 `git branch -d`，不会默认强制删除未合并分支。
- 提交会使用 `git add -A`，会暂存当前项目内所有未忽略的改动。
- 使用任何操作前，请确认当前目录是你真正要操作的项目根目录。
