function __auto_venv --on-variable PWD
    set -l dir $PWD
    while test "$dir" != "/"
        if test -d "$dir/.venv"
            source "$dir/.venv/bin/activate.fish"
            return
        end
        set dir (path dirname $dir)
    end
    if set -q VIRTUAL_ENV
        deactivate
    end
end
