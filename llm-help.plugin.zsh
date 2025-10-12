# LLM Help Plugin for oh-my-zsh
#
# Configuration:
# export LLM_HELP_API_KEY="your-api-key"
# export LLM_HELP_MODEL="claude-sonnet-4-20250514"  # optional, default shown
# export LLM_HELP_HISTORY_COUNT="15"  # optional, number of recent commands to include
# export LLM_HELP_TIMEOUT="10"  # optional, API timeout in seconds
# export LLM_HELP_CACHE_DIR="$HOME/.cache/llm-help"  # optional, cache directory
# export LLM_HELP_CACHE_TTL="86400"  # optional, cache TTL in seconds (default: 24h)
# export LLM_HELP_RATE_LIMIT="2"  # optional, minimum seconds between API calls
# export LLM_HELP_DEBUG="0"  # optional, set to 1 for debug output

# Default configuration
: ${LLM_HELP_MODEL:="claude-sonnet-4-20250514"}
: ${LLM_HELP_HISTORY_COUNT:="15"}
: ${LLM_HELP_TIMEOUT:="10"}
: ${LLM_HELP_CACHE_DIR:="$HOME/.cache/llm-help"}
: ${LLM_HELP_CACHE_TTL:="86400"}
: ${LLM_HELP_RATE_LIMIT:="2"}
: ${LLM_HELP_DEBUG:="0"}

# Cache and rate limit files
typeset -g _LLM_HELP_LAST_CALL_FILE="$LLM_HELP_CACHE_DIR/.last_call"

# Initialize cache directory
_llm_help_init_cache() {
    [[ ! -d "$LLM_HELP_CACHE_DIR" ]] && mkdir -p "$LLM_HELP_CACHE_DIR"
}

# Generate cache key from query
_llm_help_cache_key() {
    local query="$1"
    echo -n "$query" | shasum -a 256 | cut -d' ' -f1
}

# Check if cached response exists and is valid
_llm_help_get_cache() {
    local cache_key="$1"
    local cache_file="$LLM_HELP_CACHE_DIR/$cache_key"

    if [[ -f "$cache_file" ]]; then
        local cache_age=$(( $(date +%s) - $(date -r "$cache_file" +%s) ))
        if [[ $cache_age -lt $LLM_HELP_CACHE_TTL ]]; then
            [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Cache hit for key: $cache_key" >&2
            cat "$cache_file"
            return 0
        else
            [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Cache expired for key: $cache_key" >&2
            rm -f "$cache_file"
        fi
    fi
    return 1
}

# Save response to cache
_llm_help_set_cache() {
    local cache_key="$1"
    local command="$2"
    local cache_file="$LLM_HELP_CACHE_DIR/$cache_key"

    echo "$command" > "$cache_file"
    [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Cached command for key: $cache_key" >&2
}

# Check rate limiting
_llm_help_check_rate_limit() {
    if [[ -f "$_LLM_HELP_LAST_CALL_FILE" ]]; then
        local last_call=$(cat "$_LLM_HELP_LAST_CALL_FILE")
        local now=$(date +%s)
        local elapsed=$(( now - last_call ))

        if [[ $elapsed -lt $LLM_HELP_RATE_LIMIT ]]; then
            local wait_time=$(( LLM_HELP_RATE_LIMIT - elapsed ))
            echo "Rate limit: waiting ${wait_time}s..." >&2
            sleep $wait_time
        fi
    fi
}

# Update rate limit timestamp
_llm_help_update_rate_limit() {
    date +%s > "$_LLM_HELP_LAST_CALL_FILE"
}

# Parse JSON response (prefers jq, falls back to other methods)
_llm_help_parse_json() {
    local response="$1"
    local result=""

    # Try jq first (most reliable)
    if command -v jq &> /dev/null; then
        [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Using jq for JSON parsing" >&2
        result=$(printf '%s' "$response" | jq -r '.content[0].text' 2>/dev/null)
        if [[ "$result" != "null" && -n "$result" ]]; then
            printf '%s\n' "$result"
            return 0
        fi
    fi

    # Try perl
    if command -v perl &> /dev/null; then
        [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Using perl for JSON parsing" >&2
        result=$(printf '%s' "$response" | perl -0777 -ne 'if (/"text"\s*:\s*"((?:[^"\\]|\\.)*)"/s) { my $text = $1; $text =~ s/\\n/\n/g; $text =~ s/\\t/\t/g; $text =~ s/\\\\/\\/g; $text =~ s/\\"/"/g; print $text; }')
        if [[ -n "$result" ]]; then
            printf '%s\n' "$result"
            return 0
        fi
    fi

    # Try python3
    if command -v python3 &> /dev/null; then
        [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Using python3 for JSON parsing" >&2
        result=$(printf '%s' "$response" | python3 -c "import sys, json; data=json.load(sys.stdin); print(data['content'][0]['text'], end='')" 2>/dev/null)
        if [[ -n "$result" ]]; then
            printf '%s\n' "$result"
            return 0
        fi
    fi

    # Final fallback - just return error, can't parse multi-line reliably with grep/sed
    [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] No suitable JSON parser found" >&2
    return 1
}

# Main help function
llm_help() {
    local dry_run=0
    local query=""

    # Parse flags
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --dry-run|-n)
                dry_run=1
                shift
                ;;
            --debug|-d)
                LLM_HELP_DEBUG=1
                shift
                ;;
            *)
                query="$query $1"
                shift
                ;;
        esac
    done

    query="${query# }"  # Remove leading space

    if [[ -z "$query" ]]; then
        echo "Usage: help [--dry-run] [--debug] <natural language query>"
        echo ""
        echo "Examples:"
        echo "  help list all files modified in the last 7 days"
        echo "  help --dry-run find large files"
        echo "  help --debug show git log"
        echo ""
        echo "To explain a command, use: explain <command>"
        return 1
    fi

    if [[ -z "$LLM_HELP_API_KEY" ]]; then
        echo "Error: LLM_HELP_API_KEY not set"
        echo "Set it with: export LLM_HELP_API_KEY='your-api-key'"
        return 1
    fi

    # Initialize cache
    _llm_help_init_cache

    # Check cache first
    local cache_key=$(_llm_help_cache_key "$query|$LLM_HELP_MODEL")
    local command=$(_llm_help_get_cache "$cache_key")

    if [[ -n "$command" ]]; then
        echo "Command (cached): $command"
        [[ $dry_run -eq 0 ]] && print -z "$command"
        return 0
    fi

    # Check rate limiting
    _llm_help_check_rate_limit

    # Show loading indicator
    echo "Translating to shell command..."

    # Get recent shell history
    local recent_history=$(fc -l -n -$LLM_HELP_HISTORY_COUNT | sed 's/^[[:space:]]*//')

    # Prepare the prompt with history context
    local system_prompt="You are a shell command translator. Convert the user's natural language request into a single shell command. Output ONLY the command, with no explanations, no markdown, no code blocks, no additional text. The command should work in zsh on macOS or Linux.

IMPORTANT: Output must be a SINGLE LINE command with NO backslash continuations. Use semicolons or && to chain commands if needed, but everything must be on one line.

Recent shell history for context:
$recent_history

Use this history to understand the user's current working context, recently accessed files/directories, and patterns in their workflow. If the user's query relates to something in their recent history, tailor the command accordingly."

    # Escape JSON properly in pure zsh
    local escaped_query="${query//\\/\\\\}"
    escaped_query="${escaped_query//\"/\\\"}"
    escaped_query="${escaped_query//$'\n'/\\n}"

    local escaped_system="${system_prompt//\\/\\\\}"
    escaped_system="${escaped_system//\"/\\\"}"
    escaped_system="${escaped_system//$'\n'/\\n}"

    [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Making API call with timeout: ${LLM_HELP_TIMEOUT}s" >&2

    # Make API call with timeout
    local response=$(curl -s --max-time "$LLM_HELP_TIMEOUT" https://api.anthropic.com/v1/messages \
        -H "content-type: application/json" \
        -H "x-api-key: $LLM_HELP_API_KEY" \
        -H "anthropic-version: 2023-06-01" \
        -d "{
            \"model\": \"$LLM_HELP_MODEL\",
            \"max_tokens\": 1024,
            \"system\": \"$escaped_system\",
            \"messages\": [{
                \"role\": \"user\",
                \"content\": \"$escaped_query\"
            }]
        }" 2>&1)

    local curl_exit=$?

    # Update rate limit timestamp
    _llm_help_update_rate_limit

    # Check for timeout or connection errors
    if [[ $curl_exit -eq 28 ]]; then
        echo "Error: API request timed out after ${LLM_HELP_TIMEOUT}s"
        return 1
    elif [[ $curl_exit -ne 0 ]]; then
        echo "Error: API request failed (curl exit code: $curl_exit)"
        [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Response: $response" >&2
        return 1
    fi

    [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Raw API response: $response" >&2

    # Extract command using parser
    command=$(_llm_help_parse_json "$response")

    if [[ -z "$command" ]]; then
        echo "Error: Failed to parse response from API"
        [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Response: $response" >&2
        return 1
    fi

    # For help command, convert to single line
    command=$(echo "$command" | tr '\n' ' ' | sed 's/  */ /g')

    # Cache the result
    _llm_help_set_cache "$cache_key" "$command"

    # Show the command
    echo "Command: $command"

    # Push to input buffer unless dry-run
    if [[ $dry_run -eq 0 ]]; then
        print -z "$command"
    else
        echo "(dry-run mode: command not loaded into buffer)"
    fi
}

# Command explanation function
llm_explain() {
    local command_to_explain="$*"

    if [[ -z "$command_to_explain" ]]; then
        echo "Usage: explain <command>"
        echo "Example: explain 'find . -name \"*.pdf\" -type f'"
        return 1
    fi

    if [[ -z "$LLM_HELP_API_KEY" ]]; then
        echo "Error: LLM_HELP_API_KEY not set"
        echo "Set it with: export LLM_HELP_API_KEY='your-api-key'"
        return 1
    fi

    # Initialize cache
    _llm_help_init_cache

    # Check cache
    local cache_key=$(_llm_help_cache_key "explain:$command_to_explain|$LLM_HELP_MODEL")
    local explanation=$(_llm_help_get_cache "$cache_key")

    if [[ -n "$explanation" ]]; then
        echo "$explanation"
        return 0
    fi

    # Check rate limiting
    _llm_help_check_rate_limit

    echo "Explaining command..."

    local system_prompt="You are a shell command explainer. Explain what the given shell command does in clear, concise language. Break down each part of the command and explain any flags or options. Keep the explanation practical and easy to understand."

    # Escape JSON
    local escaped_command="${command_to_explain//\\/\\\\}"
    escaped_command="${escaped_command//\"/\\\"}"
    escaped_command="${escaped_command//$'\n'/\\n}"

    local escaped_system="${system_prompt//\\/\\\\}"
    escaped_system="${escaped_system//\"/\\\"}"
    escaped_system="${escaped_system//$'\n'/\\n}"

    # Make API call
    local response=$(curl -s --max-time "$LLM_HELP_TIMEOUT" https://api.anthropic.com/v1/messages \
        -H "content-type: application/json" \
        -H "x-api-key: $LLM_HELP_API_KEY" \
        -H "anthropic-version: 2023-06-01" \
        -d "{
            \"model\": \"$LLM_HELP_MODEL\",
            \"max_tokens\": 2048,
            \"system\": \"$escaped_system\",
            \"messages\": [{
                \"role\": \"user\",
                \"content\": \"$escaped_command\"
            }]
        }" 2>&1)

    local curl_exit=$?

    # Update rate limit
    _llm_help_update_rate_limit

    # Check for timeout or connection errors
    if [[ $curl_exit -eq 28 ]]; then
        echo "Error: API request timed out after ${LLM_HELP_TIMEOUT}s"
        return 1
    elif [[ $curl_exit -ne 0 ]]; then
        echo "Error: API request failed (curl exit code: $curl_exit)"
        [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Response: $response" >&2
        return 1
    fi

    [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Raw API response: $response" >&2

    explanation=$(_llm_help_parse_json "$response")

    if [[ -z "$explanation" ]]; then
        echo "Error: Failed to parse explanation from API"
        [[ "$LLM_HELP_DEBUG" == "1" ]] && echo "[DEBUG] Response: $response" >&2
        return 1
    fi

    # Cache the result
    _llm_help_set_cache "$cache_key" "$explanation"

    echo "$explanation"
}

# Update function
llm_help_update() {
    local plugin_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/llm-help"

    echo "🔄 Updating llm-help plugin..."

    if [[ ! -d "$plugin_dir" ]]; then
        echo "❌ Error: Plugin directory not found at $plugin_dir"
        echo "Please reinstall using:"
        echo "  curl -fsSL https://raw.githubusercontent.com/jonkhler/llm-help/main/install.sh | bash"
        return 1
    fi

    cd "$plugin_dir" || return 1

    # Check if it's a git repository
    if [[ ! -d .git ]]; then
        echo "❌ Error: Not a git repository"
        echo "Please reinstall using:"
        echo "  curl -fsSL https://raw.githubusercontent.com/jonkhler/llm-help/main/install.sh | bash"
        return 1
    fi

    # Check if we have the right remote
    if ! git remote get-url origin 2>/dev/null | grep -q "jonkhler/llm-help"; then
        echo "❌ Error: Wrong git repository"
        echo "Please reinstall using:"
        echo "  curl -fsSL https://raw.githubusercontent.com/jonkhler/llm-help/main/install.sh | bash"
        return 1
    fi

    # Fetch and show what will be updated
    echo "Fetching updates..."
    git fetch origin main 2>&1 | grep -v "^From"

    # Check if there are updates
    local_commit=$(git rev-parse HEAD)
    remote_commit=$(git rev-parse origin/main)

    if [[ "$local_commit" == "$remote_commit" ]]; then
        echo "✅ Already up to date!"
        echo "Current version: $(git rev-parse --short HEAD)"
        return 0
    fi

    # Show what's new
    echo ""
    echo "📋 Changes:"
    git log --oneline --decorate --color=always HEAD..origin/main | head -5

    echo ""
    echo "Updating from $(git rev-parse --short HEAD) to $(git rev-parse --short origin/main)..."

    # Pull updates
    if git pull origin main; then
        echo ""
        echo "✅ Update complete!"
        echo "Current version: $(git rev-parse --short HEAD)"
        echo ""
        echo "Please reload your shell to apply changes:"
        echo "  source ~/.zshrc"
        return 0
    else
        echo "❌ Update failed"
        return 1
    fi
}

# Disable the builtin help command and create aliases
# Using 'disable' to override zsh builtin
disable help 2>/dev/null

# Create aliases with noglob
alias help='noglob llm_help'
alias explain='noglob llm_explain'
alias llm-help-update='llm_help_update'

# Optional: Add short aliases
alias h='noglob llm_help'
alias ex='noglob llm_explain'
