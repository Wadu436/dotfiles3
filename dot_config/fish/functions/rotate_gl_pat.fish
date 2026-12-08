function rotate_gl_pat --description 'Rotate the GitLab PAT and store the new token in 1Password'
    set -l vault Employee
    set -l item "Gitlab API Token"
    # Without expires_at, GitLab expires a rotated token after one week.
    set -l days (set -q argv[1]; and echo $argv[1]; or echo 90)
    set -l expires_at (date -v+{$days}d +%Y-%m-%d)

    set -l old (op read "op://$vault/$item/password")
    or return 1

    set -l response (curl --silent --fail-with-body --request POST \
        --header "PRIVATE-TOKEN: $old" \
        "https://gitlab.com/api/v4/personal_access_tokens/self/rotate?expires_at=$expires_at")
    or begin
        echo "rotate_gl_pat: GitLab refused the rotation, old token still valid: $response" >&2
        return 1
    end

    set -l new (echo $response | jq -r .token)
    if not op item edit $item --vault $vault "password=$new" >/dev/null
        # The old token is already revoked, so the new one must not be lost.
        echo "rotate_gl_pat: 1Password update failed. Save this token by hand:" >&2
        echo $new
        return 1
    end

    echo "Rotated, expires $expires_at. Relaunch shells and Claude/Codex sessions to pick it up."
end
