---
title: 'Git and Version Control Study Guide'
description: 'Why version control matters, how Git works, the basic commit and push workflow, branching and merging, rolling back changes, and tagging releases with semantic versioning.'
slug: '/blog/git-version-control-study-guide'
date: '2026-11-16'
tags: ['Git', 'Version Control', 'DevOps']
draft: true
---

## Why version control?

A DevOps engineer needs Git for two reasons:

- You will fetch, build, test and deploy code that developers write, so you need to speak their language.
- You will constantly write text-based assets (scripts, automation, configuration, code), and all of it needs versioning.

### The problem Git solves

The manual approach is to copy a file with a timestamp in the name before editing it (for example `script.sh_27May2025_1430`). If the change breaks something, copy the backup over the original. This is **rollback**, and holding multiple copies of a file is **versioning**. It stops scaling once you have hundreds of backup files to store, compare and archive.

A **version control system (VCS)** automates this. It keeps a special database of every change, so you get a "time machine" for the whole project. In a team it also records **who** changed what, **when** and **why**, which is what makes collaboration possible.

### Three types of VCS

| Type        | How it works                                                                              | Examples                           | Weakness                                                           |
| ----------- | ----------------------------------------------------------------------------------------- | ---------------------------------- | ------------------------------------------------------------------ |
| Local       | Versions are kept on one person's machine                                                 | Manual backups, simple local tools | If your machine fails, the code is gone                            |
| Centralized | One server holds the full history; clients check out a working copy and push changes back | SVN, CVS, Perforce                 | Single point of failure: if the server is down, nobody can version |
| Distributed | Every user has a full copy of the repository, including history                           | Git, Mercurial                     | Requires syncing (push and pull) to share work                     |

In a distributed VCS you commit to your own local repository and sync with the remote only when you are ready. If the remote is down, you keep working. Your clone is just as good as the remote.

## What is Git?

Git is a distributed version control system created by **Linus Torvalds** (the creator of Linux), originally to version the Linux kernel. It is popular because it is fast, easy to use, supports non-linear development (branches), is fully distributed, and handles large projects.

Cloud hosts for remote Git repositories include **GitHub**, Bitbucket, AWS CodeCommit, Azure and Google Cloud.

### Core vocabulary

- **Clone:** download a complete copy of a remote repository to your machine.
- **Commit:** save a version in your local repository.
- **Push:** send your local commits to the remote repository.
- **Pull:** fetch changes others made on the remote and bring them into your local copy.

### Installing Git

- **Windows:** Git Bash (Git plus a terminal).
- **macOS:** `brew install git`
- **Linux:** `apt install git` (Ubuntu) or `yum install git` (Fedora and RHEL family)

Verify with `git --version`. A "command not found" error means Git is not installed.

## The basic workflow

### Setting up a repository

1. Set your identity once. This is a global setting and applies to every repository:

   ```bash
   git config --global user.name "Your Name"
   git config --global user.email "you@example.com"
   ```

   Use the same email as your GitHub account so commits are attributed to you.

2. Create a directory and move into it.
3. Run `git init`. This creates a hidden **`.git`** directory that stores all versions, history and configuration. The directory is now a repository.

Local settings apply to one repository; global settings apply to all repositories for that user.

### The three-step local cycle

1. **Modify** files in the working directory.
2. **Stage** with `git add <file>` (or `git add .` for everything in the current directory).
3. **Commit** with `git commit -m "message"`. Every commit needs a message.

Use `git status` at any point to see the current state: untracked files, modified files, staged changes, or "nothing to commit, working tree clean."

> Git tracks **files, not directories**. An empty directory will not be tracked, so make sure each directory contains at least one file.

### Connecting to a remote (GitHub)

There are two directions:

- **Remote to local:** `git clone <URL>`
- **Local to remote:** create an empty repository on GitHub, then run:

  ```bash
  git remote add origin <URL>
  git branch -M main
  git push -u origin main
  ```

  `remote add origin` stores the remote location in `.git/config`, `branch -M main` renames the branch from `master` to `main`, and `push -u origin main` pushes everything to the `main` branch on GitHub.

Things to know:

- GitHub repositories can be **public** (anyone can see) or **private** (authentication required).
- Each repository has two URLs: **HTTPS** and **SSH**.
- On your first push you authenticate (for example through a browser sign-in), and your credentials are then saved.
- `origin` is simply the conventional name for your remote.

### The day-to-day loop

```text
edit  ->  git add  ->  git commit -m  ->  git push origin main
```

To get changes someone else made, run `git pull`.

### Inspecting history

| Command                | What it shows                                                   |
| ---------------------- | --------------------------------------------------------------- |
| `git log`              | Commits in the current branch with ID, author, date and message |
| `git log --oneline`    | A compact list with short commit IDs                            |
| `git show <commit-id>` | The exact changes in one commit (lines added and removed)       |

GitHub shows the same information in its interface: green `+` lines were added, red lines were removed, and each commit has an ID used for versioning.

## Branches and merging

### What is a branch?

A branch is an independent line of development. The **main** branch (formerly `master`) holds the stable copy of the code. When a developer or team works on a feature or a sprint, they create a branch from main, make changes there, and leave main untouched. When the work is stable, the branch is **merged** back into main.

A new branch is like copying a folder: it starts with exactly the same data as its parent, then diverges as you make changes.

### Branch commands

| Command                                                | Purpose                                                     |
| ------------------------------------------------------ | ----------------------------------------------------------- |
| `git branch -a`                                        | List all branches (local and remote)                        |
| `git checkout <branch>` or `git switch <branch>`       | Switch to a branch                                          |
| `git checkout -b <branch>` or `git switch -c <branch>` | Create a new branch and switch to it                        |
| `git push origin <branch>`                             | Push a specific branch to GitHub                            |
| `git push --all origin`                                | Push all branches                                           |
| `git merge <branch>`                                   | Merge the named branch into the branch you are currently on |

### Example flow

1. From `main`, create `sprint1`. It contains the same data as main.
2. In `sprint1`, make changes, then add, commit and run `git push origin sprint1`.
3. On GitHub, create `sprint2` from `sprint1`. Run `git pull`, then `git checkout sprint2`, add files, commit and push.
4. Now `main`, `sprint1` and `sprint2` all contain different data.
5. To merge, switch to **main** first, then run `git merge sprint1`. Git opens an editor (vim) for the merge commit message; save and quit to accept it.

> You merge _into_ the branch you are standing on. To bring `sprint1` into `main`, be on `main`.

### Removing and renaming files the Git way

- `git rm <file>` removes the file **and** removes it from the index (staging area). Plain `rm` only removes it from disk.
- `git mv <old> <new>` renames or moves a file and stages the change.

### .gitignore

A `.gitignore` file lists paths or patterns that Git should ignore, such as `*.log` (any file ending in `.log`). Use it for files that should never be tracked, like logs or build output. Commit the `.gitignore` file itself.

### Before you merge

Run `git status` and make sure the working tree is clean. A merge can fail or behave unexpectedly if uncommitted changes are in the way.

### Cloning again

Because every clone is a full copy, you can delete your local repository and restore it with `git clone <HTTPS URL>`. Private repositories ask for authentication unless it is already saved; public ones do not.

## Rolling back changes

Be absolutely sure what a command does before you run it, because you will share the result with other engineers. Use `git diff` to see exactly what changed before deciding how to roll back.

### Rollback by stage

| Where are your changes?      | How to see them                                    | How to undo                                                                             |
| ---------------------------- | -------------------------------------------------- | --------------------------------------------------------------------------------------- |
| Edited, **not staged**       | `git diff`                                         | `git checkout <file>` (modern equivalent: `git restore <file>`)                         |
| **Staged** (after `git add`) | `git diff --cached`                                | `git restore --staged <file>` (moves it back to unstaged; the changes stay in the file) |
| **Committed**                | `git log --oneline`, `git diff <old-id>..<new-id>` | `git revert HEAD` or `git revert <commit-id>`, or `git reset --hard <commit-id>`        |

### Key commands

- **`git diff`** shows changes in the working directory that are not yet staged. Once a file is staged, plain `git diff` shows nothing, so use `git diff --cached`.
- **`git diff <commit1>..<commit2>`** compares two commits. This is useful for finding what broke after a recent change.
- **`HEAD`** is the pointer to the commit you are currently on.

### `git revert` vs `git reset --hard`

|              | `git revert`                                     | `git reset --hard <commit-id>`                  |
| ------------ | ------------------------------------------------ | ----------------------------------------------- |
| What it does | Creates a **new commit** that undoes the changes | Moves the branch back to that commit            |
| History      | **Preserved**; the revert appears in the log     | **Removed**; all later commits are discarded    |
| Style        | The softer, safer way                            | The more direct, destructive way                |
| Good for     | Shared branches where history matters            | Throwing away local work you do not want at all |

When you revert, Git asks for a commit message for the revert commit. Afterward, `git log --oneline` shows an extra commit and the file content matches the earlier version.

### Summary

1. Not staged: `git checkout <file>`
2. Staged: `git restore --staged <file>`
3. Committed: `git revert` (keeps history) or `git reset --hard` (erases history)
4. Always check what changed with `git diff` first.

## Git tags and semantic versioning

### Semantic versioning

Most software uses a three-number version: **MAJOR.MINOR.PATCH** (for example Brave 1.71.114 or VS Code 1.91.1).

| Part      | Increase it when                               | Example                                             |
| --------- | ---------------------------------------------- | --------------------------------------------------- |
| **PATCH** | A bug fix or slight improvement                | 3.5.2 to 3.5.3                                      |
| **MINOR** | A new feature or improvement is added          | 3.5.x to 3.6.0                                      |
| **MAJOR** | Big changes that are **backward incompatible** | A project moving from JDK 11 support to JDK 17 only |

### What is a Git tag?

A tag is simply **another name for a commit**. Developers use tags to mark releases, using the semantic version as the tag name. If you do not specify a commit ID, the tag is placed on the current commit.

### Tag commands

| Command                                      | Purpose                                                                   |
| -------------------------------------------- | ------------------------------------------------------------------------- |
| `git tag`                                    | List all tags                                                             |
| `git show <tag>`                             | Show details: who tagged it, the message and the commit                   |
| `git tag <name>`                             | Create a simple (lightweight) tag on the current commit                   |
| `git tag -a v3.5.3 -m "message" [commit-id]` | Create an **annotated** tag with a message (what developers normally use) |
| `git push origin <tagname>`                  | Push one tag to the remote                                                |
| `git push --tags`                            | Push all tags to the remote                                               |

> A normal push, or **Sync Changes** in VS Code, pushes commits but **not tags**. Push tags separately, or use **Git: Push (Follow Tags)** from the VS Code Command Palette to send both together.

### Hands-on exercise recap

1. Fork the `vprofile-project` repository to your own account and uncheck "copy the main branch only."
2. Clone it in VS Code (Source Control, then Clone Repository).
3. Switch to the `atom` branch, edit `README.md`, and commit.
4. List existing tags with `git tag`. The last one was 3.5.2.
5. Create the new tag with `git tag -a v3.5.3 -m "message"`.
6. Log in to GitHub from VS Code (GitHub Pull Requests extension) and push commits plus tags.
7. On GitHub, check the **Tags** page, then go to **Releases**, choose **Create a new release**, select your tag, add a title and publish.

Tagged releases become more useful once you reach CI/CD tools like Jenkins, where they feed into pipelines.

## Command cheat sheet

### Setup

```bash
git --version
git config --global user.name "..."
git config --global user.email "..."
git init
```

### Everyday workflow

```bash
git status
git add <file>            # or: git add .
git commit -m "message"
git log --oneline
git show <commit-id>
git diff                  # unstaged changes
git diff --cached         # staged changes
git diff <id1>..<id2>     # compare two commits
```

### Remote

```bash
git clone <URL>
git remote add origin <URL>
git push -u origin main
git push origin <branch>
git push --all origin
git pull
```

### Branching

```bash
git branch -a
git switch <branch>               # or: git checkout <branch>
git switch -c <branch>            # or: git checkout -b <branch>
git merge <branch>
git branch -M main
```

### Files

```bash
git rm <file>
git mv <old> <new>
```

### Rollback

```bash
git restore <file>                # or: git checkout <file>
git restore --staged <file>
git revert HEAD                   # or: git revert <commit-id>
git reset --hard <commit-id>
```

### Tags

```bash
git tag
git show <tag>
git tag -a vX.Y.Z -m "message" [commit-id]
git push origin <tag>
git push --tags
```

## Common pitfalls

- **Forgetting to set `user.name` and `user.email`:** the first commit fails until you do.
- **Empty directories are not tracked:** add a file to them.
- **Staging is separate from committing:** `git add` alone does not save a version.
- **Commit is local, push is remote:** nothing reaches GitHub until you push.
- **Merging from the wrong branch:** switch to the destination branch first.
- **Tags are not pushed automatically:** push them explicitly.
- **`git reset --hard` erases history:** prefer `git revert` on shared branches.
- **Plain `git diff` shows nothing for staged changes:** use `--cached`.
- **Branch name mismatch:** the default branch may be `master` or `main`; check with `git branch -a`.

## Practice questions

1. Give two reasons a DevOps engineer needs to learn Git.
2. What is the single point of failure in a centralized VCS? How does a distributed VCS avoid it?
3. What folder does `git init` create, and what does it store?
4. Put these in order: commit, modify, push, stage.
5. Why will Git not track an empty directory?
6. What is the difference between `git clone` and `git pull`?
7. You are on `main` and want the work from `sprint1` included. Which commands do you run?
8. What does `git rm file.py` do that plain `rm file.py` does not?
9. What does the pattern `*.log` do in a `.gitignore` file?
10. You edited a file but have not staged it. How do you discard the edit?
11. You staged a file by mistake. How do you unstage it?
12. Which command shows the difference for a _staged_ file?
13. Explain the difference between `git revert` and `git reset --hard`. Which preserves history?
14. In version 4.2.7, what does each number represent? What changes if a release breaks backward compatibility?
15. What is a Git tag, and what is the difference between `git push origin v1.0.0` and `git push --tags`?

## Answer key

1. You work with developers' code (fetch, build, test, deploy), and you write scripts and automation that need versioning.
2. The central server; if it is down, you cannot version. In a distributed VCS everyone has a full local repository, so you keep working and sync later.
3. A hidden `.git` directory holding all versions, history and configuration.
4. Modify, stage, commit, push.
5. Git tracks files, not directories.
6. `clone` downloads a full copy of a repository the first time. `pull` brings new remote changes into an existing local repository.
7. `git checkout main` (or `git switch main`), then `git merge sprint1`.
8. It also removes the file from the staging area (index), not just from disk.
9. It tells Git to ignore any file whose name ends in `.log`.
10. `git checkout <file>` (or `git restore <file>`).
11. `git restore --staged <file>`.
12. `git diff --cached`.
13. `revert` creates a new commit that undoes changes and preserves history. `reset --hard` moves back to a commit and removes all later history. Revert preserves history.
14. Major = 4 (backward-incompatible changes), Minor = 2 (new features), Patch = 7 (bug fixes). A breaking change means increasing the Major number.
15. A tag is another name for a commit, typically used to mark a release. `git push origin v1.0.0` pushes one named tag; `git push --tags` pushes all tags.

## References

- Course lecture transcripts: Introduction, Versioning, Branches and More, Rollback, and Git Tags and Semantic Versioning (lecture 5 was not included).
