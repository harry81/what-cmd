#!/usr/bin/env zsh
# what-cmd.plugin.zsh - Natural language to shell command converter
# Version: 0.1.0

# ============================================================================
# 의존성 체크
# ============================================================================

_what_cmd_check_deps() {
    local missing=()

    command -v curl &>/dev/null || missing+=("curl")
    command -v jq &>/dev/null || missing+=("jq")
    command -v fzf &>/dev/null || missing+=("fzf")

    if [[ ${#missing[@]} -gt 0 ]]; then
        echo "what-cmd: Missing dependencies: ${missing[*]}" >&2
        echo "what-cmd: Please install them first." >&2
        return 1
    fi
    return 0
}

# 플러그인 로드 시 의존성 체크
if ! _what_cmd_check_deps; then
    return 1
fi

# ============================================================================
# 설정 변수 (Provider 설정)
# ============================================================================

: ${WHAT_CMD_MODEL:=local}
: ${WHAT_CMD_OLLAMA_HOST:=http://localhost:11434}
: ${WHAT_CMD_OLLAMA_MODEL:=llama3.2}

# LM Studio / OpenAI-compatible local server
: ${WHAT_CMD_LMSTUDIO_HOST:=http://192.168.219.105:1234}
: ${WHAT_CMD_LMSTUDIO_MODEL:=openai/gpt-oss-20b}

# ============================================================================
# 공통 함수
# ============================================================================

_what_cmd_get_os() {
    local os_name
    case "$(uname -s)" in
        Linux*)  os_name="Linux";;
        Darwin*) os_name="macOS";;
        CYGWIN*|MINGW*|MSYS*) os_name="Windows";;
        *)       os_name="Unknown";;
    esac
    echo "$os_name"
}

_what_cmd_spinner() {
    local pid=$1
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0

    while kill -0 "$pid" 2>/dev/null; do
        printf "\r%s Thinking..." "${spin:i++%${#spin}:1}"
        sleep 0.1
    done
    printf "\r\033[K"
}

_what_cmd_build_json() {
    # Build JSON safely using jq
    # Usage: _what_cmd_build_json key1 val1 key2 val2 ...
    local json="{}"
    while [[ $# -ge 2 ]]; do
        json=$(echo "$json" | jq --arg k "$1" --arg v "$2" '. + {($k): $v}')
        shift 2
    done
    echo "$json"
}

# ============================================================================
# API 호출 함수들
# ============================================================================

_what_cmd_call_local() {
    local prompt="$1"
    local escaped_prompt=$(_what_cmd_escape_json "$prompt")

    local response
    response=$(curl -s "${WHAT_CMD_OLLAMA_HOST}/api/generate" \
        -d "{\"model\":\"${WHAT_CMD_OLLAMA_MODEL}\",\"prompt\":\"${escaped_prompt}\",\"stream\":false}" \
        2>/dev/null)

    if [[ $? -ne 0 ]] || [[ -z "$response" ]]; then
        echo "Error: Failed to connect to Ollama at ${WHAT_CMD_OLLAMA_HOST}" >&2
        return 1
    fi

    printf '%s' "$response" | jq -r '.response // empty'
}

_what_cmd_call_lmstudio() {
    local prompt="$1"
    local system_prompt="$2"

    local json_body
    json_body=$(jq -n \
        --arg model "$WHAT_CMD_LMSTUDIO_MODEL" \
        --arg system "$system_prompt" \
        --arg user "$prompt" \
        '{
            model: $model,
            messages: [
                {role: "system", content: $system},
                {role: "user", content: $user}
            ]
        }')

    local response
    response=$(curl -s "${WHAT_CMD_LMSTUDIO_HOST}/v1/chat/completions" \
        -H "Content-Type: application/json" \
        -d "$json_body" 2>/dev/null)

    if [[ $? -ne 0 ]] || [[ -z "$response" ]]; then
        echo "Error: Failed to connect to LM Studio at ${WHAT_CMD_LMSTUDIO_HOST}" >&2
        return 1
    fi

    local error
    error=$(printf '%s' "$response" | jq -r '.error.message // empty')
    if [[ -n "$error" ]]; then
        echo "Error: $error" >&2
        return 1
    fi

    printf '%s' "$response" | jq -r '.choices[0].message.content // empty'
}

_what_cmd_call_chatgpt() {
    local prompt="$1"
    local system_prompt="$2"

    if [[ -z "$OPENAI_API_KEY" ]]; then
        echo "Error: OPENAI_API_KEY is not set" >&2
        return 1
    fi

    local json_body
    json_body=$(jq -n \
        --arg system "$system_prompt" \
        --arg user "$prompt" \
        '{
            model: "gpt-4o-mini",
            messages: [
                {role: "system", content: $system},
                {role: "user", content: $user}
            ]
        }')

    local response
    response=$(curl -s "https://api.openai.com/v1/chat/completions" \
        -H "Authorization: Bearer $OPENAI_API_KEY" \
        -H "Content-Type: application/json" \
        -d "$json_body" 2>/dev/null)

    if [[ $? -ne 0 ]] || [[ -z "$response" ]]; then
        echo "Error: Failed to call OpenAI API" >&2
        return 1
    fi

    local error
    error=$(printf '%s' "$response" | jq -r '.error.message // empty')
    if [[ -n "$error" ]]; then
        echo "Error: $error" >&2
        return 1
    fi

    printf '%s' "$response" | jq -r '.choices[0].message.content // empty'
}

_what_cmd_call_claude() {
    local prompt="$1"
    local system_prompt="$2"

    if [[ -z "$ANTHROPIC_API_KEY" ]]; then
        echo "Error: ANTHROPIC_API_KEY is not set" >&2
        return 1
    fi

    local json_body
    json_body=$(jq -n \
        --arg system "$system_prompt" \
        --arg user "$prompt" \
        '{
            model: "claude-sonnet-4-20250514",
            max_tokens: 1024,
            system: $system,
            messages: [
                {role: "user", content: $user}
            ]
        }')

    local response
    response=$(curl -s "https://api.anthropic.com/v1/messages" \
        -H "x-api-key: $ANTHROPIC_API_KEY" \
        -H "anthropic-version: 2023-06-01" \
        -H "Content-Type: application/json" \
        -d "$json_body" 2>/dev/null)

    if [[ $? -ne 0 ]] || [[ -z "$response" ]]; then
        echo "Error: Failed to call Anthropic API" >&2
        return 1
    fi

    local error
    error=$(printf '%s' "$response" | jq -r '.error.message // empty')
    if [[ -n "$error" ]]; then
        echo "Error: $error" >&2
        return 1
    fi

    printf '%s' "$response" | jq -r '.content[0].text // empty'
}

_what_cmd_call_gemini() {
    local prompt="$1"
    local system_prompt="$2"

    if [[ -z "$GEMINI_API_KEY" ]]; then
        echo "Error: GEMINI_API_KEY is not set" >&2
        return 1
    fi

    local json_body
    json_body=$(jq -n \
        --arg system "$system_prompt" \
        --arg user "$prompt" \
        '{
            system_instruction: {parts: [{text: $system}]},
            contents: [{parts: [{text: $user}]}]
        }')

    local response
    response=$(curl -s "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$GEMINI_API_KEY" \
        -H "Content-Type: application/json" \
        -d "$json_body" 2>/dev/null)

    if [[ $? -ne 0 ]] || [[ -z "$response" ]]; then
        echo "Error: Failed to call Gemini API" >&2
        return 1
    fi

    local error
    error=$(printf '%s' "$response" | jq -r '.error.message // empty')
    if [[ -n "$error" ]]; then
        echo "Error: $error" >&2
        return 1
    fi

    printf '%s' "$response" | jq -r '.candidates[0].content.parts[0].text // empty'
}

_what_cmd_api_request() {
    local prompt="$1"
    local system_prompt="$2"

    case "$WHAT_CMD_MODEL" in
        local|ollama)
            _what_cmd_call_local "${system_prompt}\n\n${prompt}"
            ;;
        lmstudio|lm)
            _what_cmd_call_lmstudio "$prompt" "$system_prompt"
            ;;
        chatgpt|openai|gpt)
            _what_cmd_call_chatgpt "$prompt" "$system_prompt"
            ;;
        claude|anthropic)
            _what_cmd_call_claude "$prompt" "$system_prompt"
            ;;
        gemini|google)
            _what_cmd_call_gemini "$prompt" "$system_prompt"
            ;;
        *)
            echo "Error: Unknown model '$WHAT_CMD_MODEL'. Use: local, lmstudio, chatgpt, claude, gemini" >&2
            return 1
            ;;
    esac
}

# ============================================================================
# ZLE 위젯
# ============================================================================

_what_cmd_generate() {
    local user_input="$BUFFER"

    if [[ -z "$user_input" ]]; then
        zle -M "what-cmd: Please enter a description first"
        return
    fi

    local os_name=$(_what_cmd_get_os)
    local system_prompt="You are a Zsh command expert. The user is on ${os_name}.
Given a natural language description, return 3-5 shell commands that accomplish the task.
Return ONLY the commands, one per line, no explanations, no markdown, no code blocks.
Each command should be a complete, ready-to-run shell command."

    # Clear line and show thinking indicator
    zle -M "Thinking..."
    zle -R

    # Call API in background and capture result
    local response
    response=$(_what_cmd_api_request "$user_input" "$system_prompt" 2>&1)

    if [[ $? -ne 0 ]] || [[ -z "$response" ]]; then
        zle -M "what-cmd: ${response:-Failed to get response}"
        return
    fi

    # Clean up response - remove markdown code blocks and empty lines
    local commands
    commands=$(echo "$response" | sed 's/^```.*//g' | sed 's/```$//g' | grep -v '^$' | grep -v '^#')

    if [[ -z "$commands" ]]; then
        zle -M "what-cmd: No commands generated"
        return
    fi

    # Use fzf to select a command
    local selected
    selected=$(echo "$commands" | fzf --height=40% --reverse --prompt="Select command > " --header="Generated commands:")

    if [[ -n "$selected" ]]; then
        BUFFER="$selected"
        CURSOR=${#BUFFER}
    fi

    zle -M ""
    zle redisplay
}

_what_cmd_explain() {
    local command="$BUFFER"

    if [[ -z "$command" ]]; then
        zle -M "what-cmd: Please enter a command first"
        return
    fi

    local os_name=$(_what_cmd_get_os)
    local system_prompt="You are a Zsh command explainer. The user is on ${os_name}.
Explain the following command in detail:
- Break down each part
- Explain flags and options
- Warn if the command is destructive (use a warning symbol)
Keep the explanation concise but clear. Use plain text, no markdown."

    # Show thinking indicator
    zle -M "Analyzing command..."
    zle -R

    # Call API
    local response
    response=$(_what_cmd_api_request "$command" "$system_prompt" 2>&1)

    if [[ $? -ne 0 ]] || [[ -z "$response" ]]; then
        zle -M "what-cmd: ${response:-Failed to get response}"
        return
    fi

    # Display explanation in a box
    echo
    echo "┌─────────────────────────────────────────────────────────────────────┐"
    echo "│ Command Explanation                                                 │"
    echo "├─────────────────────────────────────────────────────────────────────┤"
    echo "$response" | fold -w 69 -s | while IFS= read -r line; do
        printf "│ %-69s │\n" "$line"
    done
    echo "└─────────────────────────────────────────────────────────────────────┘"
    echo
    echo "Press any key to continue..."
    read -k 1

    zle reset-prompt
    zle redisplay
}

# ============================================================================
# ZLE 위젯 등록 및 키 바인딩
# ============================================================================

zle -N _what_cmd_generate
zle -N _what_cmd_explain

bindkey '^x^a' _what_cmd_generate
bindkey '^x^e' _what_cmd_explain

# Startup message
echo "what-cmd loaded. Use Ctrl+X,A to generate commands, Ctrl+X,E to explain."
