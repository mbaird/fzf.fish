set worktree_name "fzf-fish-test-"(random)
set worktree_path /tmp/$worktree_name
git worktree add -q $worktree_path HEAD

mock commandline \* ""

# Override fzf to capture what lines are sent to it
set --global fzf_lines
function fzf
    while read line
        set --append fzf_lines $line
    end
    return 1
end

_fzf_search_git_worktree

@test "lists at least 2 worktrees" (count $fzf_lines) -ge 2

set --global found_main false
set --global found_linked false
for line in $fzf_lines
    string match --quiet --regex '\[main\]' -- $line; and set found_main true
    string match --quiet "*$worktree_name*" -- $line; and set found_linked true
end

@test "includes main worktree" $found_main = true
@test "includes linked worktree" $found_linked = true

git worktree remove --force $worktree_path 2>/dev/null
functions --erase fzf
set --erase fzf_lines found_main found_linked
