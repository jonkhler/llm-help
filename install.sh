#!/bin/bash
# Installation script for llm-help oh-my-zsh plugin

set -e

PLUGIN_NAME="llm-help"
PLUGIN_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/$PLUGIN_NAME"

echo "📦 Installing $PLUGIN_NAME plugin for oh-my-zsh..."

# Create plugin directory
mkdir -p "$PLUGIN_DIR"

# Create plugin file
cat > "$PLUGIN_DIR/$PLUGIN_NAME.plugin.zsh" << 'EOF'
# LLM Help Plugin for oh-my-zsh
#
# Configuration:
# export LLM_HELP_API_KEY="your-api-key"
# export LLM_HELP_MODEL="claude-sonnet-4-20250514"  # optional, default shown
# export LLM_HELP_HISTORY_COUNT="15"  # optional, number of recent commands to include

# Default configuration
: ${LLM_HELP_MODEL:="claude-sonnet-4-20250514"}
: ${LLM_HELP_HISTORY_COUNT:="15"}

help() {
    local query="$*"
    
    if [[ -z "$query" ]]; then
        echo "Usage: help <natural language query>"
        echo "Example: help list all files modified in the last 7 days"
        return 1
    fi
    
    if [[ -z "$LLM_HELP_API_KEY" ]]; then
        echo "Error: LLM_HELP_API_KEY not set"
        echo "Set it with: export LLM_HELP_API_KEY='your-api-key'"
        return 1
    fi
    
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
    
    # Make API call
    local response=$(curl -s https://api.anthropic.com/v1/messages \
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
        }")
    
    # Extract command using pure zsh (parse JSON response)
    # Use perl for better JSON string handling (handles escaped characters)
    local command=$(echo "$response" | perl -ne 'if (/"text"\s*:\s*"([^"\\]*(\\.[^"\\]*)*)"/) { my $text = $1; $text =~ s/\\n/ /g; $text =~ s/\\t/ /g; $text =~ s/\\\\/\\/g; $text =~ s/\\"/"/g; print $text; exit; }')
    
    # Fallback to simpler extraction if perl not available
    if [[ -z "$command" ]] && command -v python3 &> /dev/null; then
        command=$(echo "$response" | python3 -c "import sys, json; data=json.load(sys.stdin); print(data['content'][0]['text'].replace('\n', ' '))" 2>/dev/null)
    fi
    
    # Final fallback to basic grep/sed
    if [[ -z "$command" ]]; then
        command=$(echo "$response" | grep -o '"text"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed 's/"text"[[:space:]]*:[[:space:]]*"\(.*\)"/\1/' | tr '\n' ' ')
    fi
    
    if [[ -z "$command" ]]; then
        echo "Error: Failed to get response from API"
        echo "Response: $response"
        return 1
    fi
    
    # Show the command
    echo "Command: $command"
    
    # Push to input buffer (user can edit or execute)
    print -z "$command"
}

# Disable globbing for the help command to handle special characters
alias help='noglob help'

# Optional: Add short alias
alias h='noglob help'
EOF

echo "✅ Plugin file created at: $PLUGIN_DIR/$PLUGIN_NAME.plugin.zsh"

# Check if plugin is already in .zshrc
ZSHRC="$HOME/.zshrc"
if grep -q "plugins=.*$PLUGIN_NAME" "$ZSHRC" 2>/dev/null; then
    echo "✅ Plugin already enabled in .zshrc"
else
    echo ""
    echo "📝 To enable the plugin, add it to your .zshrc plugins array:"
    echo "   plugins=(... $PLUGIN_NAME)"
    echo ""
    read -p "Would you like me to add it automatically? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        # Backup .zshrc
        cp "$ZSHRC" "$ZSHRC.backup.$(date +%Y%m%d_%H%M%S)"
        
        # Add plugin to plugins array
        if grep -q "^plugins=(" "$ZSHRC"; then
            # Replace plugins=(...) with plugins=(... llm-help)
            sed -i.bak "s/plugins=(\(.*\))/plugins=(\1 $PLUGIN_NAME)/" "$ZSHRC"
            echo "✅ Plugin added to .zshrc (backup created)"
        else
            echo "⚠️  Could not find plugins array in .zshrc"
            echo "   Please add manually: plugins=(... $PLUGIN_NAME)"
        fi
    fi
fi

# Prompt for API key
echo ""
echo "🔑 Configuration:"
if [[ -n "$LLM_HELP_API_KEY" ]]; then
    echo "✅ LLM_HELP_API_KEY is already set"
else
    echo "⚠️  API key not set. Add to your .zshrc:"
    echo "   export LLM_HELP_API_KEY='sk-ant-your-key-here'"
    echo ""
    read -p "Enter your Anthropic API key (or press Enter to skip): " api_key
    if [[ -n "$api_key" ]]; then
        echo "" >> "$ZSHRC"
        echo "# LLM Help Plugin Configuration" >> "$ZSHRC"
        echo "export LLM_HELP_API_KEY='$api_key'" >> "$ZSHRC"
        echo "✅ API key added to .zshrc"
    fi
fi

echo ""
echo "🎉 Installation complete!"
echo ""
echo "Next steps:"
echo "  1. Restart your shell or run: source ~/.zshrc"
echo "  2. Try: help list all PDF files"
echo ""
echo "Optional configuration (add to .zshrc):"
echo "  export LLM_HELP_MODEL='claude-sonnet-4-20250514'"
echo "  export LLM_HELP_HISTORY_COUNT='20'"