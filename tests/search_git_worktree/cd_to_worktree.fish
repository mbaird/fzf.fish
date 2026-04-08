set worktree_name "fzf-fish-test-"(random)
git worktree add -q /tmp/$worktree_name HEAD
# resolve /tmp -> /private/tmp symlink on macOS
set worktree_path (realpath /tmp/$worktree_name)

mock commandline \* ""
set --export --append FZF_DEFAULT_OPTS "--filter=$worktree_name"

set original_pwd $PWD
_fzf_search_git_worktree

@test "cd to selected worktree" "$PWD" = "$worktree_path"

cd $original_pwd
git worktree remove --force $worktree_path 2>/dev/null
