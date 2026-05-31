param(
    [switch]$Once
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()

function Write-Title {
    param([string]$Text)
    Write-Host ""
    Write-Host "==== $Text ====" -ForegroundColor Cyan
}

function Pause-Back {
    Write-Host ""
    Read-Host "按 Enter 返回菜单"
}

function Confirm-Text {
    param(
        [string]$Prompt,
        [string]$Expected
    )

    $answer = Read-Host $Prompt
    return $answer -eq $Expected
}

function Test-CommandExists {
    param([string]$Name)
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

function Test-GitCommandSuccess {
    param([string[]]$Arguments)

    $oldErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        & git @Arguments *> $null
        return $LASTEXITCODE -eq 0
    } finally {
        $ErrorActionPreference = $oldErrorActionPreference
    }
}

function Test-GitRepository {
    if (-not (Test-CommandExists "git")) {
        Write-Host "未找到 git 命令。请先安装 Git for Windows。" -ForegroundColor Red
        return $false
    }

    if (-not (Test-GitCommandSuccess @("rev-parse", "--is-inside-work-tree"))) {
        Write-Host "当前目录不是 Git 项目。请先 cd 到项目根目录。" -ForegroundColor Yellow
        Write-Host "当前目录：$(Get-Location)"
        return $false
    }

    return $true
}

function Test-IsGitRepositoryQuiet {
    if (-not (Test-CommandExists "git")) {
        return $false
    }

    return Test-GitCommandSuccess @("rev-parse", "--is-inside-work-tree")
}

function Get-CurrentBranch {
    $branch = git branch --show-current
    if ([string]::IsNullOrWhiteSpace($branch)) {
        return ""
    }

    return $branch.Trim()
}

function Test-HasChanges {
    $status = git status --porcelain
    return -not [string]::IsNullOrWhiteSpace(($status -join "`n"))
}

function Show-Status {
    Write-Title "当前状态"
    if (-not (Test-GitRepository)) { return }

    git status --short --branch
}

function Show-Log {
    Write-Title "最近提交"
    if (-not (Test-GitRepository)) { return }

    git log --oneline -10
}

function Show-Branches {
    Write-Title "分支列表"
    if (-not (Test-GitRepository)) { return }

    git branch --all
}

function Invoke-Commit {
    param([switch]$PushAfterCommit)

    Write-Title "提交代码"
    if (-not (Test-GitRepository)) { return $false }

    git status --short --branch

    if (-not (Test-HasChanges)) {
        Write-Host "没有可提交的改动。" -ForegroundColor Yellow
        return $false
    }

    Write-Host ""
    git diff --stat

    Write-Host ""
    $confirm = Read-Host "是否暂存全部改动并提交？输入 y 确认"
    if ($confirm -ne "y" -and $confirm -ne "Y") {
        Write-Host "已取消提交。" -ForegroundColor Yellow
        return $false
    }

    $message = ""
    while ([string]::IsNullOrWhiteSpace($message)) {
        $message = Read-Host "请输入提交说明"
        if ([string]::IsNullOrWhiteSpace($message)) {
            Write-Host "提交说明不能为空。" -ForegroundColor Yellow
        }
    }

    git add -A
    if ($LASTEXITCODE -ne 0) {
        Write-Host "git add 失败。" -ForegroundColor Red
        return $false
    }

    git commit -m $message
    if ($LASTEXITCODE -ne 0) {
        Write-Host "git commit 失败。" -ForegroundColor Red
        return $false
    }

    if ($PushAfterCommit) {
        Invoke-Push
    }

    return $true
}

function Invoke-Push {
    Write-Title "推送到 GitHub"
    if (-not (Test-GitRepository)) { return }

    $branch = Get-CurrentBranch
    if ([string]::IsNullOrWhiteSpace($branch)) {
        Write-Host "当前不是普通分支，无法自动推送。" -ForegroundColor Red
        return
    }

    if (-not (Test-GitCommandSuccess @("remote", "get-url", "origin"))) {
        Write-Host "当前仓库没有 origin 远程地址。" -ForegroundColor Yellow
        Write-Host "请先执行：git remote add origin 仓库地址"
        return
    }

    if (Test-GitCommandSuccess @("rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}")) {
        git push
    } else {
        Write-Host "当前分支还没有上游分支，将执行：git push -u origin $branch" -ForegroundColor Yellow
        git push -u origin $branch
    }
}

function New-BranchAndPush {
    Write-Title "创建新分支"
    if (-not (Test-GitRepository)) { return }

    $branch = Read-Host "请输入新分支名，例如 v1.0.0 或 feature/login"
    if ([string]::IsNullOrWhiteSpace($branch)) {
        Write-Host "分支名不能为空。" -ForegroundColor Yellow
        return
    }

    git switch -c $branch
    if ($LASTEXITCODE -ne 0) {
        Write-Host "创建分支失败。" -ForegroundColor Red
        return
    }
}

function Initialize-RepositoryOnly {
    Write-Title "初始化当前目录为 Git 项目"

    if (-not (Test-CommandExists "git")) {
        Write-Host "未找到 git 命令。请先安装 Git for Windows。" -ForegroundColor Red
        return
    }

    if (Test-IsGitRepositoryQuiet) {
        Write-Host "当前目录已经是 Git 项目，不需要初始化。" -ForegroundColor Yellow
        Write-Host "如果只是提交代码，请使用：4. 提交；如果要提交并推送，请使用：6. 提交并推送"
        return
    }

    $currentPath = (Get-Location).Path
    Write-Host "当前目录：$currentPath"
    Write-Host ""
    Write-Host "这个操作会在当前目录执行："
    Write-Host "git init -b main"
    Write-Host ""
    Write-Host "请确认你现在位于真正要交给 Git 管理的项目根目录。" -ForegroundColor Yellow

    $confirm = Read-Host "确认初始化当前目录？输入 y 确认"
    if ($confirm -ne "y" -and $confirm -ne "Y") {
        Write-Host "已取消初始化。" -ForegroundColor Yellow
        return
    }

    git init -b main
    if ($LASTEXITCODE -ne 0) {
        Write-Host "git init 失败。" -ForegroundColor Red
        return
    }

    Write-Host "本地 Git 初始化完成。后续可用菜单 4 提交，菜单 3 关联远程仓库，菜单 5 推送。" -ForegroundColor Green
}

function Remove-GitManagement {
    Write-Title "取消该项目的 Git 管理"

    if (-not (Test-GitRepository)) { return }

    $gitDir = Join-Path (Get-Location) ".git"
    if (-not (Test-Path $gitDir)) {
        Write-Host "没有找到当前目录下的 .git 文件夹。为避免误删，不会继续操作。" -ForegroundColor Yellow
        return
    }

    Write-Host "这个操作会删除当前项目下的 .git 文件夹。" -ForegroundColor Yellow
    Write-Host "代码文件会保留，但 Git 提交历史、分支、远程仓库配置都会从本地移除。" -ForegroundColor Yellow
    Write-Host "目标目录：$gitDir"
    Write-Host ""

    if (-not (Confirm-Text "确认取消 Git 管理？请输入 DELETE-GIT" "DELETE-GIT")) {
        Write-Host "已取消操作。" -ForegroundColor Yellow
        return
    }

    Remove-Item -LiteralPath $gitDir -Recurse -Force
    Write-Host "已取消当前项目的 Git 管理。" -ForegroundColor Green
}

function Connect-RemoteRepository {
    Write-Title "关联远程仓库"

    if (-not (Test-GitRepository)) { return }

    if (Test-GitCommandSuccess @("remote", "get-url", "origin")) {
        $origin = git remote get-url origin
        Write-Host "当前已经存在 origin：$origin" -ForegroundColor Yellow
        $confirmReplace = Read-Host "是否替换 origin？输入 y 确认"
        if ($confirmReplace -ne "y" -and $confirmReplace -ne "Y") {
            Write-Host "已取消关联远程仓库。" -ForegroundColor Yellow
            return
        }

        git remote remove origin
        if ($LASTEXITCODE -ne 0) {
            Write-Host "移除旧 origin 失败。" -ForegroundColor Red
            return
        }
    }

    $remoteUrl = ""
    while ([string]::IsNullOrWhiteSpace($remoteUrl)) {
        $remoteUrl = Read-Host "请输入 GitHub 仓库 HTTPS 地址，例如 https://github.com/user/repo.git"
        if ([string]::IsNullOrWhiteSpace($remoteUrl)) {
            Write-Host "远程仓库地址不能为空。" -ForegroundColor Yellow
        }
    }

    git remote add origin $remoteUrl
    if ($LASTEXITCODE -ne 0) {
        Write-Host "添加 origin 失败。请检查仓库地址。" -ForegroundColor Red
        return
    }

    Write-Host "远程仓库已关联。" -ForegroundColor Green
}

function Delete-Branch {
    Write-Title "删除分支"
    if (-not (Test-GitRepository)) { return }

    git branch
    Write-Host ""
    $branch = Read-Host "请输入要删除的本地分支名"
    if ([string]::IsNullOrWhiteSpace($branch)) {
        Write-Host "分支名不能为空。" -ForegroundColor Yellow
        return
    }

    $currentBranch = Get-CurrentBranch
    if ($branch -eq $currentBranch) {
        Write-Host "不能删除当前所在分支。请先切换到其他分支。" -ForegroundColor Red
        return
    }

    if (-not (Confirm-Text "确认删除本地分支 $branch？请输入 DELETE-BRANCH" "DELETE-BRANCH")) {
        Write-Host "已取消删除分支。" -ForegroundColor Yellow
        return
    }

    git branch -d $branch
    if ($LASTEXITCODE -ne 0) {
        Write-Host "普通删除失败。如果你确定要强制删除，可手动执行：git branch -D $branch" -ForegroundColor Yellow
    }
}

function Switch-Branch {
    Write-Title "切换分支"
    if (-not (Test-GitRepository)) { return }

    git branch --all
    Write-Host ""

    if (Test-HasChanges) {
        Write-Host "当前项目有未提交改动。切换分支可能失败，或影响你的工作区。" -ForegroundColor Yellow
        $confirm = Read-Host "仍然继续切换？输入 y 确认"
        if ($confirm -ne "y" -and $confirm -ne "Y") {
            Write-Host "已取消切换分支。" -ForegroundColor Yellow
            return
        }
    }

    $branch = Read-Host "请输入要切换到的分支名"
    if ([string]::IsNullOrWhiteSpace($branch)) {
        Write-Host "分支名不能为空。" -ForegroundColor Yellow
        return
    }

    git switch $branch
    if ($LASTEXITCODE -ne 0) {
        Write-Host "切换分支失败。请确认分支名是否存在。" -ForegroundColor Red
    }
}

function Show-Menu {
    Clear-Host
    Write-Host "Git 提交助手" -ForegroundColor Cyan
    Write-Host "当前目录：$(Get-Location)"
    Write-Host ""
    Write-Host "1. 初始化当前目录为 Git 项目"
    Write-Host "2. 取消该项目的 Git 管理（还原）"
    Write-Host "3. 关联远程仓库"
    Write-Host "4. 提交"
    Write-Host "5. 推送"
    Write-Host "6. 提交并推送"
    Write-Host "7. 创建新分支"
    Write-Host "8. 查看分支"
    Write-Host "9. 切换分支"
    Write-Host "10. 删除分支"
    Write-Host "11. 查看当前项目状态"
    Write-Host "12. 查看最近提交记录"
    Write-Host "13. 退出"
    Write-Host ""
}

do {
    Show-Menu
    $choice = Read-Host "请选择操作"

    switch ($choice) {
        "1" { Initialize-RepositoryOnly; Pause-Back }
        "2" { Remove-GitManagement; Pause-Back }
        "3" { Connect-RemoteRepository; Pause-Back }
        "4" { Invoke-Commit; Pause-Back }
        "5" { Invoke-Push; Pause-Back }
        "6" { Invoke-Commit -PushAfterCommit; Pause-Back }
        "7" { New-BranchAndPush; Pause-Back }
        "8" { Show-Branches; Pause-Back }
        "9" { Switch-Branch; Pause-Back }
        "10" { Delete-Branch; Pause-Back }
        "11" { Show-Status; Pause-Back }
        "12" { Show-Log; Pause-Back }
        "13" { break }
        default { Write-Host "无效选项。" -ForegroundColor Yellow; Pause-Back }
    }
} while (-not $Once)
