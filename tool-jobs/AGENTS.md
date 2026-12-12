# Rules for every AI tool working under this folder

1. Read and write only inside your own job folder (tool-jobs\<tool name>). Never write anywhere else, including OneDrive, AI-Automation and .claude.
2. Each job uses exactly two files: read TASK.md, write the result and the checks you ran to KET-QUA.md. Overwrite both; never make copies (-v2, -old, -backup) or dated folders.
3. Do not copy source files here to compare them. Read them where they are and write only the differences into KET-QUA.md.
4. No shell commands, installs, commits, network or new folders unless TASK.md allows it.
5. If something is missing, write the question into KET-QUA.md and stop. Do not guess and do not create draft files.
6. Never send, post, sign in or solve a CAPTCHA.
7. For Claude when closing a job: run `git status --porcelain` in tool-jobs. Any file other than TASK.md and KET-QUA.md is junk: move it to the Recycle Bin. Write what is worth keeping as 1-2 lines in prompt-master references\tools.md, then commit so the next job starts clean. Do not copy old versions into _Archive: git already keeps them.
Reason: the owner spent four days removing duplicate and junk files. Tools are third parties and do not know this, so this file and the git check stop the mess from coming back.
