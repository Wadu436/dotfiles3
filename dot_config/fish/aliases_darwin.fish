alias mintlify "pnpm dlx mintlify"

function ensure_env
    if not test -n "$_OP_ENV_LOADED"
        opl
    end
end

function yoink -a file
    set -l absolute_path $(realpath $file)
    osascript -e "set the clipboard to (POSIX file \"$absolute_path\")"
    echo "Copied \"$file\" to clipboard."
end
alias y yoink

function claude --wraps=claude --description 'Run Claude Code with 1Password-resolved env'
    ensure_env
    # Utility QoS, inherited by every process Claude starts, yields the CPU to interactive apps.
    taskpolicy -c utility (command -s claude) $argv
end

function codex --wraps=codex --description 'Run Codex with 1Password-resolved env'
    ensure_env
    command codex $argv
end

function Codex --wraps=codex --description 'Run Codex with 1Password-resolved env'
    ensure_env
    command codex $argv
end

function glab --wraps=glab --description "Run Gitlab with the 1Password-resolved env"
    ensure_env
    command glab $argv
end

function terragrunt_declared_account --description 'Print the AWS account id declared by the nearest account.hcl or env.hcl'
    set -l directory $PWD
    while test "$directory" != /
        for file in $directory/account.hcl $directory/env.hcl
            test -f $file
            or continue
            set -l account_id (string match -rg '^\s*(?:aws_)?account_id\s*=\s*"(\d{12})"' <$file)
            if set -q account_id[1]
                echo $account_id[1]
                return
            end
        end
        set directory (path dirname $directory)
    end
    return 1
end

function current_aws_account
    aws sts get-caller-identity --query Account --output text 2>/dev/null
end

function ensure_aws_credentials --description 'Ensure valid AWS credentials, for the account the current directory declares if any'
    set -l target_account (terragrunt_declared_account)
    set -l account (current_aws_account)

    if set -q target_account[1]; and test "$account" != "$target_account"
        set -l profiles (awk -v id=$target_account '/^\[profile /{ profile = $2; sub("]", "", profile) } $1 == "sso_account_id" && $3 == id { print profile }' ~/.aws/config)
        if not set -q profiles[1]
            echo "ensure_aws_credentials: no profile in ~/.aws/config for declared account $target_account" >&2
            return 1
        end
        awsl '^('(string join '|' $profiles)')$'
        set account (current_aws_account)
    else if test -z "$account"
        awsl
        set account (current_aws_account)
    end

    if test -z "$account"
        echo "ensure_aws_credentials: no valid AWS credentials after awsl" >&2
        return 1
    end
    if set -q target_account[1]; and test "$account" != "$target_account"
        echo "ensure_aws_credentials: using account $account, directory declares $target_account" >&2
        return 1
    end
    echo "AWS account $account ($AWS_PROFILE)" >&2
end

function terragrunt --wraps=terragrunt --description 'Run Terragrunt with 1Password-resolved env and AWS credentials'
    ensure_env
    ensure_aws_credentials
    or return
    command terragrunt $argv
end
