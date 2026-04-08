set worktree_name "fzf-fish-test-"(random)
set worktree_path /tmp/$worktree_name
git worktree add -q -b $worktree_name $worktree_path HEAD

mock commandline \* ""

set --global fzf_lines
function fzf
    while read line
        set --append fzf_lines $line
    end
    return 1
end

_fzf_search_git_worktree

# Find the linked worktree line and check its display format
set --global linked_line ""
for line in $fzf_lines
    if string match --quiet "*$worktree_name*" -- $line
        set linked_line $line
    end
end

# Display field (after first tab) contains padded name + hash + branch
set display (string split --field 2 \t -- $linked_line)
string match --quiet --regex '\w{7} \[' -- $display
@test "display includes short commit hash" $status -eq 0
string match --quiet "*[$worktree_name]*" -- $display
@test "display includes branch name" $status -eq 0

git worktree remove --force $worktree_path 2>/dev/null
git branch -D $worktree_name 2>/dev/null
functions --erase fzf
set --erase fzf_lines linked_line
