function _fzf_search_git_worktree --description "Search for git worktrees and cd to the selected one."
    set -f raw_entries

    if git rev-parse --git-dir >/dev/null 2>&1
        set raw_entries (_fzf_format_worktrees "" (git worktree list --porcelain))
    else
        for dir in */
            set -f dir_name (string trim --right --chars='/' -- $dir)
            set --append raw_entries (_fzf_format_worktrees $dir_name (git -C $dir worktree list --porcelain 2>/dev/null))
        end
    end

    if test (count $raw_entries) -eq 0
        commandline --function repaint
        return
    end

    # Find max name width for column alignment
    set -f max_len 0
    for entry in $raw_entries
        set -f len (string length -- (string split --field 2 \t -- $entry))
        test $len -gt $max_len; and set max_len $len
    end

    # Pad names and merge into path\tdisplay entries
    set -f fzf_entries
    for entry in $raw_entries
        set -f parts (string split \t -- $entry)
        set -f padded_name (string pad --right --width $max_len -- $parts[2])
        set --append fzf_entries (printf '%s\t%s  %s' "$parts[1]" "$padded_name" "$parts[3]")
    end

    set -f selected (printf '%s\n' $fzf_entries | _fzf_wrapper \
        --delimiter=\t \
        --with-nth=2 \
        --prompt="Worktree> " \
        $fzf_git_worktree_opts
    )

    if test $status -eq 0
        set -f worktree_path (string split --field 1 \t -- $selected)
        cd -- $worktree_path
    end

    commandline --function repaint
end

function _fzf_format_worktrees --argument-names prefix --description "Parse git worktree list --porcelain into tab-delimited fzf entries."
    set -e argv[1]
    set -f wt_path ""
    set -f wt_hash ""
    set -f wt_branch ""

    set -f is_first true

    for line in $argv
        if string match --quiet "worktree *" -- $line
            if test -n "$wt_path"
                set -f wt_name (string replace --regex '.*/' '' -- $wt_path)
                if test -n "$prefix"
                    if test $is_first = true
                        set wt_name $prefix
                    else
                        set wt_name "⑂ $prefix/$wt_name"
                    end
                else
                    test $is_first = false; and set wt_name "⑂ $wt_name"
                end
                printf '%s\t%s\t%s\n' "$wt_path" "$wt_name" "$wt_hash [$wt_branch]"
                set is_first false
            end
            set wt_path (string replace "worktree " "" -- $line)
            set wt_hash ""
            set wt_branch ""
        else if string match --quiet "HEAD *" -- $line
            set wt_hash (string sub --length 7 -- (string replace "HEAD " "" -- $line))
        else if string match --quiet "branch *" -- $line
            set wt_branch (string replace "branch refs/heads/" "" -- $line)
        else if test "$line" = detached
            set wt_branch "detached HEAD"
        end
    end

    if test -n "$wt_path"
        set -f wt_name (string replace --regex '.*/' '' -- $wt_path)
        if test -n "$prefix"
            if test $is_first = true
                set wt_name $prefix
            else
                set wt_name "⑂ $prefix/$wt_name"
            end
        else
            test $is_first = false; and set wt_name "⑂ $wt_name"
        end
        printf '%s\t%s\t%s\n' "$wt_path" "$wt_name" "$wt_hash [$wt_branch]"
    end
end
